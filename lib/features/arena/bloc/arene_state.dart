import 'package:equatable/equatable.dart';

import '../models/battle_models.dart';

class ArenaState extends Equatable {
  final bool isLoading;
  final ArenaPlayerModel? currentPlayer;
  final List<ArenaPlayerModel> friends;
  final List<FriendRequestModel> friendRequests;
  final List<BattleInvitationModel> pendingInvitations;
  final List<ArenaNotificationModel> notifications;
  final BattleRoomModel? myOpenRoom;
  final List<BattleRoomModel> battleHistory;
  final List<ArenaPlayerModel> searchResults;
  final bool isSearching;
  final String searchQuery;
  final BattleRoomModel? joinedBattleFromInvite;
  final String? feedbackMessage;
  final bool isErrorFeedback;

  const ArenaState({
    this.isLoading = true,
    this.currentPlayer,
    this.friends = const [],
    this.friendRequests = const [],
    this.pendingInvitations = const [],
    this.notifications = const [],
    this.myOpenRoom,
    this.battleHistory = const [],
    this.searchResults = const [],
    this.isSearching = false,
    this.searchQuery = '',
    this.joinedBattleFromInvite,
    this.feedbackMessage,
    this.isErrorFeedback = false,
  });

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length + pendingInvitations.length;

  ArenaState copyWith({
    bool? isLoading,
    ArenaPlayerModel? currentPlayer,
    List<ArenaPlayerModel>? friends,
    List<FriendRequestModel>? friendRequests,
    List<BattleInvitationModel>? pendingInvitations,
    List<ArenaNotificationModel>? notifications,
    BattleRoomModel? myOpenRoom,
    bool clearMyOpenRoom = false,
    List<BattleRoomModel>? battleHistory,
    List<ArenaPlayerModel>? searchResults,
    bool? isSearching,
    String? searchQuery,
    BattleRoomModel? joinedBattleFromInvite,
    bool clearJoinedBattle = false,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isErrorFeedback,
  }) {
    return ArenaState(
      isLoading: isLoading ?? this.isLoading,
      currentPlayer: currentPlayer ?? this.currentPlayer,
      friends: friends ?? this.friends,
      friendRequests: friendRequests ?? this.friendRequests,
      pendingInvitations: pendingInvitations ?? this.pendingInvitations,
      notifications: notifications ?? this.notifications,
      myOpenRoom:
          clearMyOpenRoom ? null : (myOpenRoom ?? this.myOpenRoom),
      battleHistory: battleHistory ?? this.battleHistory,
      searchResults: searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      searchQuery: searchQuery ?? this.searchQuery,
      joinedBattleFromInvite: clearJoinedBattle
          ? null
          : (joinedBattleFromInvite ?? this.joinedBattleFromInvite),
      feedbackMessage:
      clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isErrorFeedback: isErrorFeedback ?? this.isErrorFeedback,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    currentPlayer,
    friends,
    friendRequests,
    pendingInvitations,
    notifications,
    myOpenRoom,
    battleHistory,
    searchResults,
    isSearching,
    searchQuery,
    joinedBattleFromInvite,
    feedbackMessage,
    isErrorFeedback,
  ];
}
