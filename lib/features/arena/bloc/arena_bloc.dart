import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/localization/locale_keys.dart';
import '../models/battle_models.dart';
import '../repository/arena_repository.dart';
import 'arena_event.dart';
import 'arene_state.dart';

class ArenaBloc extends Bloc<ArenaEvent, ArenaState> {
  final ArenaRepository _repository;

  StreamSubscription<List<ArenaPlayerModel>>? _friendsSub;
  StreamSubscription<List<FriendRequestModel>>? _requestsSub;
  StreamSubscription<List<BattleInvitationModel>>? _invitesSub;
  StreamSubscription<List<ArenaNotificationModel>>? _notifsSub;
  StreamSubscription<BattleRoomModel?>? _myRoomSub;

  ArenaBloc({required ArenaRepository repository})
      : _repository = repository,
        super(const ArenaState()) {
    on<ArenaStarted>(_onStarted);
    on<ArenaRefreshed>(_onRefreshed);
    on<ArenaSearchPlayersChanged>(_onSearchPlayers);
    on<ArenaSendFriendRequest>(_onSendFriendRequest);
    on<ArenaAcceptFriendRequest>(_onAcceptFriendRequest);
    on<ArenaRejectOrCancelRequest>(_onRejectOrCancelRequest);
    on<ArenaRemoveFriend>(_onRemoveFriend);
    on<ArenaRespondToInvitation>(_onRespondToInvitation);
    on<ArenaMarkNotificationsRead>(_onMarkNotificationsRead);
    on<ArenaClearFeedback>(_onClearFeedback);
    on<ArenaFriendsUpdated>(
      (e, emit) => emit(state.copyWith(friends: e.friends)),
    );
    on<ArenaRequestsUpdated>(
      (e, emit) => emit(state.copyWith(friendRequests: e.requests)),
    );
    on<ArenaInvitationsUpdated>(
      (e, emit) => emit(state.copyWith(pendingInvitations: e.invitations)),
    );
    on<ArenaNotificationsUpdated>(
      (e, emit) => emit(state.copyWith(notifications: e.notifications)),
    );
    on<ArenaMyOpenRoomUpdated>(
      (e, emit) => emit(
        e.room == null
            ? state.copyWith(clearMyOpenRoom: true)
            : state.copyWith(myOpenRoom: e.room),
      ),
    );
  }

  Future<void> _onStarted(ArenaStarted event, Emitter<ArenaState> emit) async {
    emit(state.copyWith(isLoading: true));
    _bindStreams();
    try {
      await _repository.cleanupExpiredRooms();
      await _repository.expireStaleInvitations();
    } catch (e) {
      debugPrint('[ARENA] expire invitations: $e');
    }
    await _loadSnapshot(emit);
  }

  Future<void> _onRefreshed(
    ArenaRefreshed event,
    Emitter<ArenaState> emit,
  ) async {
    await _loadSnapshot(emit);
  }

  void _bindStreams() {
    _friendsSub?.cancel();
    _requestsSub?.cancel();
    _invitesSub?.cancel();
    _notifsSub?.cancel();
    _myRoomSub?.cancel();

    _friendsSub = _repository.watchFriends().listen(
          (list) => add(ArenaFriendsUpdated(list)),
          onError: (e) => debugPrint('[ARENA] friends stream error: $e'),
        );
    _requestsSub = _repository.watchFriendRequests().listen(
          (list) => add(ArenaRequestsUpdated(list)),
          onError: (e) => debugPrint('[ARENA] requests stream error: $e'),
        );
    _invitesSub = _repository.watchPendingInvitations().listen(
          (list) => add(ArenaInvitationsUpdated(list)),
          onError: (e) => debugPrint('[ARENA] invitations stream error: $e'),
        );
    _notifsSub = _repository.watchNotifications().listen(
          (list) => add(ArenaNotificationsUpdated(list)),
          onError: (e) => debugPrint('[ARENA] notifications stream error: $e'),
        );
    _myRoomSub = _repository.watchMyOpenRoom().listen(
          (room) => add(ArenaMyOpenRoomUpdated(room)),
          onError: (e) => debugPrint('[ARENA] myRoom stream error: $e'),
        );
  }

  Future<void> _loadSnapshot(Emitter<ArenaState> emit) async {
    try {
      final player = await _repository.getCurrentPlayer();
      final history = await _repository.fetchBattleHistory();
      emit(
        state.copyWith(
          isLoading: false,
          currentPlayer: player,
          battleHistory: history,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onSearchPlayers(
    ArenaSearchPlayersChanged event,
    Emitter<ArenaState> emit,
  ) async {
    final query = event.query;
    if (query.trim().isEmpty) {
      emit(state.copyWith(searchQuery: '', searchResults: const [], isSearching: false));
      return;
    }
    emit(state.copyWith(searchQuery: query, isSearching: true));
    try {
      final results = await _repository.searchPlayers(query);
      emit(state.copyWith(searchResults: results, isSearching: false));
    } catch (e) {
      emit(
        state.copyWith(
          isSearching: false,
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onSendFriendRequest(
    ArenaSendFriendRequest event,
    Emitter<ArenaState> emit,
  ) async {
    try {
      await _repository.sendFriendRequest(event.target);
      emit(
        state.copyWith(
          feedbackMessage: LocaleKeys.friendRequestSentTo.tr(
            namedArgs: {'name': event.target.displayName},
          ),
          isErrorFeedback: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onAcceptFriendRequest(
    ArenaAcceptFriendRequest event,
    Emitter<ArenaState> emit,
  ) async {
    try {
      await _repository.acceptFriendRequest(event.request);
      emit(
        state.copyWith(
          feedbackMessage: LocaleKeys.friendAdded.tr(
            namedArgs: {'name': event.request.otherName},
          ),
          isErrorFeedback: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onRejectOrCancelRequest(
    ArenaRejectOrCancelRequest event,
    Emitter<ArenaState> emit,
  ) async {
    try {
      await _repository.rejectOrCancelFriendRequest(event.otherUid);
    } catch (e) {
      emit(
        state.copyWith(
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onRemoveFriend(
    ArenaRemoveFriend event,
    Emitter<ArenaState> emit,
  ) async {
    try {
      await _repository.removeFriend(event.friendUid);
      emit(
        state.copyWith(
          feedbackMessage: LocaleKeys.friendRemoved.tr(),
          isErrorFeedback: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onRespondToInvitation(
    ArenaRespondToInvitation event,
    Emitter<ArenaState> emit,
  ) async {
    try {
      final joinedRoom = await _repository.respondToInvitation(
        invitation: event.invitation,
        accept: event.accept,
      );
      if (event.accept && joinedRoom != null) {
        emit(state.copyWith(joinedBattleFromInvite: joinedRoom));
      }
    } catch (e) {
      emit(
        state.copyWith(
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> _onMarkNotificationsRead(
    ArenaMarkNotificationsRead event,
    Emitter<ArenaState> emit,
  ) async {
    await _repository.markNotificationsRead();
  }

  void _onClearFeedback(ArenaClearFeedback event, Emitter<ArenaState> emit) {
    emit(state.copyWith(clearFeedback: true, clearJoinedBattle: true));
  }

  @override
  Future<void> close() {
    _friendsSub?.cancel();
    _requestsSub?.cancel();
    _invitesSub?.cancel();
    _notifsSub?.cancel();
    _myRoomSub?.cancel();
    return super.close();
  }
}
