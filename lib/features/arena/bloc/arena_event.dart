import 'package:equatable/equatable.dart';

import '../models/battle_models.dart';

abstract class ArenaEvent extends Equatable {
  const ArenaEvent();
  @override
  List<Object?> get props => [];
}

class ArenaStarted extends ArenaEvent {
  const ArenaStarted();
}

class ArenaRefreshed extends ArenaEvent {
  const ArenaRefreshed();
}

class ArenaSearchPlayersChanged extends ArenaEvent {
  final String query;
  const ArenaSearchPlayersChanged(this.query);
  @override
  List<Object?> get props => [query];
}

class ArenaSendFriendRequest extends ArenaEvent {
  final ArenaPlayerModel target;
  const ArenaSendFriendRequest(this.target);
  @override
  List<Object?> get props => [target];
}

class ArenaAcceptFriendRequest extends ArenaEvent {
  final FriendRequestModel request;
  const ArenaAcceptFriendRequest(this.request);
  @override
  List<Object?> get props => [request];
}

class ArenaRejectOrCancelRequest extends ArenaEvent {
  final String otherUid;
  const ArenaRejectOrCancelRequest(this.otherUid);
  @override
  List<Object?> get props => [otherUid];
}

class ArenaRemoveFriend extends ArenaEvent {
  final String friendUid;
  const ArenaRemoveFriend(this.friendUid);
  @override
  List<Object?> get props => [friendUid];
}

class ArenaRespondToInvitation extends ArenaEvent {
  final BattleInvitationModel invitation;
  final bool accept;
  const ArenaRespondToInvitation({
    required this.invitation,
    required this.accept,
  });
  @override
  List<Object?> get props => [invitation, accept];
}

class ArenaMarkNotificationsRead extends ArenaEvent {
  const ArenaMarkNotificationsRead();
}

class ArenaClearFeedback extends ArenaEvent {
  const ArenaClearFeedback();
}

class ArenaFriendsUpdated extends ArenaEvent {
  final List<ArenaPlayerModel> friends;
  const ArenaFriendsUpdated(this.friends);

  @override
  List<Object?> get props => [friends];
}

class ArenaRequestsUpdated extends ArenaEvent {
  final List<FriendRequestModel> requests;
  const ArenaRequestsUpdated(this.requests);

  @override
  List<Object?> get props => [requests];
}

class ArenaInvitationsUpdated extends ArenaEvent {
  final List<BattleInvitationModel> invitations;
  const ArenaInvitationsUpdated(this.invitations);

  @override
  List<Object?> get props => [invitations];
}

class ArenaNotificationsUpdated extends ArenaEvent {
  final List<ArenaNotificationModel> notifications;
  const ArenaNotificationsUpdated(this.notifications);

  @override
  List<Object?> get props => [notifications];
}

class ArenaMyOpenRoomUpdated extends ArenaEvent {
  final BattleRoomModel? room;
  const ArenaMyOpenRoomUpdated(this.room);

  @override
  List<Object?> get props => [room];
}
