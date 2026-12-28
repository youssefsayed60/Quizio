import 'package:equatable/equatable.dart';

import '../models/battle_models.dart';

class BattleSessionState extends Equatable {
  final BattleRoomModel? room;
  final String currentUid;
  final int countdownSecondsLeft;
  final int questionSecondsLeft;
  final bool isSubmitting;
  final bool isConnectionInterrupted;
  final int xpEarned;
  final String? infoMessage;
  final String? errorMessage;

  const BattleSessionState({
    this.room,
    this.currentUid = '',
    this.countdownSecondsLeft = 3,
    this.questionSecondsLeft = 20,
    this.isSubmitting = false,
    this.isConnectionInterrupted = false,
    this.xpEarned = 0,
    this.infoMessage,
    this.errorMessage,
  });

  bool get isHost => room != null && room!.hostUid == currentUid;

  bool get hasAnsweredCurrent {
    final r = room;
    if (r == null) return false;
    final myAnswers = isHost ? r.hostAnswers : r.guestAnswers;
    return myAnswers.containsKey(r.currentQuestionIndex);
  }

  bool get hasOpponentAnsweredCurrent {
    final r = room;
    if (r == null) return false;
    final oppAnswers = isHost ? r.guestAnswers : r.hostAnswers;
    return oppAnswers.containsKey(r.currentQuestionIndex);
  }

  BattleSessionState copyWith({
    BattleRoomModel? room,
    String? currentUid,
    int? countdownSecondsLeft,
    int? questionSecondsLeft,
    bool? isSubmitting,
    bool? isConnectionInterrupted,
    int? xpEarned,
    String? infoMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return BattleSessionState(
      room: room ?? this.room,
      currentUid: currentUid ?? this.currentUid,
      countdownSecondsLeft: countdownSecondsLeft ?? this.countdownSecondsLeft,
      questionSecondsLeft: questionSecondsLeft ?? this.questionSecondsLeft,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isConnectionInterrupted:
      isConnectionInterrupted ?? this.isConnectionInterrupted,
      xpEarned: xpEarned ?? this.xpEarned,
      infoMessage: clearMessages ? null : (infoMessage ?? this.infoMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    room,
    currentUid,
    countdownSecondsLeft,
    questionSecondsLeft,
    isSubmitting,
    isConnectionInterrupted,
    xpEarned,
    infoMessage,
    errorMessage,
  ];
}
