import 'package:equatable/equatable.dart';

import '../models/battle_models.dart';

abstract class BattleSessionEvent extends Equatable {
  const BattleSessionEvent();
  @override
  List<Object?> get props => [];
}

class BattleSessionStarted extends BattleSessionEvent {
  final String battleId;
  const BattleSessionStarted(this.battleId);
  @override
  List<Object?> get props => [battleId];
}

class BattleOptionSelected extends BattleSessionEvent {
  final int optionIndex;
  const BattleOptionSelected(this.optionIndex);
  @override
  List<Object?> get props => [optionIndex];
}

class BattleInviteFriendPressed extends BattleSessionEvent {
  final ArenaPlayerModel friend;
  const BattleInviteFriendPressed(this.friend);
  @override
  List<Object?> get props => [friend];
}

class BattleCancelPressed extends BattleSessionEvent {
  const BattleCancelPressed();
}

class BattleRoomUpdated extends BattleSessionEvent {
  final BattleRoomModel? room;
  const BattleRoomUpdated(this.room);
}

class BattleStreamErrored extends BattleSessionEvent {
  final String error;
  const BattleStreamErrored(this.error);
}

class BattleTimerTicked extends BattleSessionEvent {
  const BattleTimerTicked();
}
