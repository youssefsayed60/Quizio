import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/locale_keys.dart';
import '../models/battle_models.dart';
import '../repository/arena_repository.dart';
import 'battle_session_event.dart';
import 'battle_session_state.dart';

class BattleSessionBloc extends Bloc<BattleSessionEvent, BattleSessionState> {
  final ArenaRepository _repository;
  StreamSubscription<BattleRoomModel?>? _roomSub;
  Timer? _tickTimer;
  Timer? _reconnectTimer;
  String? _battleId;
  bool _resultsRecorded = false;
  bool _timeoutTriggeredForCurrentQuestion = false;
  int _lastObservedQuestionIndex = -1;

  BattleSessionBloc({required ArenaRepository repository})
      : _repository = repository,
        super(BattleSessionState(currentUid: repository.currentUid ?? '')) {
    on<BattleSessionStarted>(_onStarted);
    on<BattleOptionSelected>(_onOptionSelected);
    on<BattleInviteFriendPressed>(_onInviteFriend);
    on<BattleCancelPressed>(_onCancel);
    on<BattleRoomUpdated>(_onRoomUpdated);
    on<BattleStreamErrored>(_onStreamErrored);
    on<BattleTimerTicked>(_onTimerTicked);
  }

  Future<void> _onStarted(
    BattleSessionStarted event,
    Emitter<BattleSessionState> emit,
  ) async {
    await _roomSub?.cancel();
    _tickTimer?.cancel();
    _reconnectTimer?.cancel();
    _battleId = event.battleId;
    _listenToRoom();

    _tickTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => add(const BattleTimerTicked()),
    );
  }

  void _listenToRoom() {
    final battleId = _battleId;
    if (battleId == null) return;
    _roomSub?.cancel();
    _roomSub = _repository.watchBattle(battleId).listen(
      (room) => add(BattleRoomUpdated(room)),
      onError: (err) {
        add(BattleStreamErrored(err.toString()));
        _scheduleReconnect();
      },
      onDone: _scheduleReconnect,
    );
  }

  void _scheduleReconnect() {
    if (isClosed || _battleId == null) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      if (isClosed) return;
      debugPrint('[ARENA] Reconnecting battle stream...');
      _listenToRoom();
    });
  }

  Future<void> _onRoomUpdated(
    BattleRoomUpdated event,
    Emitter<BattleSessionState> emit,
  ) async {
    final room = event.room;
    if (room == null) {
      if (state.room != null) {
        emit(
          state.copyWith(
            errorMessage: LocaleKeys.roomUnavailable.tr(),
          ),
        );
      }
      return;
    }

    if (room.currentQuestionIndex != _lastObservedQuestionIndex) {
      _lastObservedQuestionIndex = room.currentQuestionIndex;
      _timeoutTriggeredForCurrentQuestion = false;
    }

    var earnedXp = state.xpEarned;
    if (room.status == BattleStatus.completed && !_resultsRecorded) {
      _resultsRecorded = true;
      earnedXp = await _repository.recordBattleResultIfNeeded(room.id);
    }

    emit(
      state.copyWith(
        room: room,
        isConnectionInterrupted: false,
        xpEarned: earnedXp,
        questionSecondsLeft: _computeQuestionSecondsLeft(room),
        countdownSecondsLeft: _computeCountdownSecondsLeft(room),
      ),
    );
  }

  void _onStreamErrored(
    BattleStreamErrored event,
    Emitter<BattleSessionState> emit,
  ) {
    emit(
      state.copyWith(
        isConnectionInterrupted: true,
        errorMessage: LocaleKeys.connectionReconnecting.tr(),
      ),
    );
  }

  Future<void> _onTimerTicked(
    BattleTimerTicked event,
    Emitter<BattleSessionState> emit,
  ) async {
    final room = state.room;
    if (room == null) return;

    if (room.status == BattleStatus.countdown) {
      final left = _computeCountdownSecondsLeft(room);
      if (left != state.countdownSecondsLeft) {
        emit(state.copyWith(countdownSecondsLeft: left));
      }
      if (left <= 0) {
        await _repository.startBattleIfReady(room.id);
      }
      return;
    }

    if (room.status == BattleStatus.inProgress) {
      final left = _computeQuestionSecondsLeft(room);
      if (left != state.questionSecondsLeft) {
        emit(state.copyWith(questionSecondsLeft: left));
      }
      if (left <= 0 && !_timeoutTriggeredForCurrentQuestion) {
        _timeoutTriggeredForCurrentQuestion = true;
        await _repository.advanceQuestionOnTimeout(
          battleId: room.id,
          questionIndex: room.currentQuestionIndex,
        );
      }
    }
  }

  Future<void> _onOptionSelected(
    BattleOptionSelected event,
    Emitter<BattleSessionState> emit,
  ) async {
    final room = state.room;
    if (room == null ||
        room.status != BattleStatus.inProgress ||
        state.hasAnsweredCurrent ||
        state.questionSecondsLeft <= 0 ||
        state.isSubmitting) {
      return;
    }

    emit(state.copyWith(isSubmitting: true, clearMessages: true));
    try {
      await _repository.submitAnswer(
        battleId: room.id,
        questionIndex: room.currentQuestionIndex,
        selectedOptionIndex: event.optionIndex,
      );
      emit(state.copyWith(isSubmitting: false));
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onInviteFriend(
    BattleInviteFriendPressed event,
    Emitter<BattleSessionState> emit,
  ) async {
    final room = state.room;
    if (room == null) return;
    try {
      await _repository.sendBattleInvitation(
        battle: room,
        friend: event.friend,
      );
      emit(
        state.copyWith(
          infoMessage: LocaleKeys.invitationSent.tr(
            namedArgs: {'name': event.friend.displayName},
          ),
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onCancel(
    BattleCancelPressed event,
    Emitter<BattleSessionState> emit,
  ) async {
    final room = state.room;
    if (room == null) return;
    await _repository.cancelBattle(room.id);
  }

  int _computeCountdownSecondsLeft(BattleRoomModel room) {
    final startAt = room.startedAt;
    if (startAt == null) return 3;
    final diff = startAt.difference(DateTime.now()).inSeconds;
    return diff.clamp(0, 5);
  }

  int _computeQuestionSecondsLeft(BattleRoomModel room) {
    final qStart = room.questionStartedAt;
    if (qStart == null) return room.questionTimeLimitSeconds;
    final elapsed = DateTime.now().difference(qStart).inSeconds;
    return (room.questionTimeLimitSeconds - elapsed)
        .clamp(0, room.questionTimeLimitSeconds);
  }

  @override
  Future<void> close() {
    _roomSub?.cancel();
    _tickTimer?.cancel();
    _reconnectTimer?.cancel();
    return super.close();
  }
}
