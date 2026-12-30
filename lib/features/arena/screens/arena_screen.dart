import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../bloc/arena_bloc.dart';
import '../bloc/arena_event.dart';
import '../bloc/arene_state.dart';
import '../models/battle_models.dart';
import '../repository/arena_repository.dart';
import '../widgets/arena_battle_history_section.dart';
import '../widgets/arena_duel_hub_view.dart';
import '../widgets/arena_friends_and_search_section.dart';
import '../widgets/arena_live_dot.dart';
import '../widgets/arena_notification_bell.dart';
import '../widgets/arena_notifications_sheet.dart';
import '../widgets/arena_pending_invitations_section.dart';
import '../widgets/arena_sub_tab_bar.dart';
import '../widgets/open_room_reminder_card.dart';
import 'battle_room_screen.dart';
import 'create_battle_sheet.dart';
import 'join_battle_sheet.dart';
import 'public_rooms_screen.dart';

class ArenaScreen extends StatelessWidget {
  const ArenaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ArenaBloc>(
      create: (_) => getIt<ArenaBloc>()..add(const ArenaStarted()),
      child: const _ArenaView(),
    );
  }
}

class _ArenaView extends StatefulWidget {
  const _ArenaView();

  @override
  State<_ArenaView> createState() => _ArenaViewState();
}

class _ArenaViewState extends State<_ArenaView> {
  int _subTabIndex = 0;
  bool _isQuickMatching = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateBattle(
      BuildContext context,
      ArenaState state, {
        ArenaPlayerModel? preselectedFriend,
      }) async {
    final bloc = context.read<ArenaBloc>();
    final room = await showModalBottomSheet<BattleRoomModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateBattleSheet(
        friends: state.friends,
        preselectedFriend: preselectedFriend,
      ),
    );
    if (room != null && context.mounted) {
      await _enterBattleRoom(context, bloc, room.id, state.friends);
    }
  }

  Future<void> _openJoinBattle(BuildContext context, ArenaState state) async {
    final bloc = context.read<ArenaBloc>();
    final room = await showModalBottomSheet<BattleRoomModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const JoinBattleSheet(),
    );
    if (room != null && context.mounted) {
      await _enterBattleRoom(context, bloc, room.id, state.friends);
    }
  }

  Future<void> _handleQuickMatch(BuildContext context, ArenaState state) async {
    if (_isQuickMatching) return;
    final bloc = context.read<ArenaBloc>();
    setState(() => _isQuickMatching = true);
    try {
      final room = await getIt<ArenaRepository>().quickMatch();
      if (!context.mounted) return;
      setState(() => _isQuickMatching = false);
      await _enterBattleRoom(context, bloc, room.id, state.friends);
    } catch (e) {
      if (mounted) {
        setState(() => _isQuickMatching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _closeOpenRoom(
      BuildContext context,
      ArenaBloc bloc,
      BattleRoomModel room,
      ) async {
    try {
      await getIt<ArenaRepository>().deleteBattleRoom(room.id);
      bloc.add(const ArenaMyOpenRoomUpdated(null));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleKeys.roomClosed.tr()),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _openPublicRooms(
      BuildContext context,
      ArenaState state,
      ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicRoomsScreen(friends: state.friends),
      ),
    );
    if (context.mounted) {
      context.read<ArenaBloc>().add(const ArenaRefreshed());
    }
  }

  Future<void> _enterBattleRoom(
      BuildContext context,
      ArenaBloc bloc,
      String battleId,
      List<ArenaPlayerModel> friends,
      ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BattleRoomScreen(
          battleId: battleId,
          friends: friends,
          onStartAnotherBattle: () => _openCreateBattle(context, bloc.state),
        ),
      ),
    );
    bloc.add(const ArenaRefreshed());
  }

  void _showNotificationsSheet(BuildContext context, ArenaState state) {
    final bloc = context.read<ArenaBloc>();
    bloc.add(const ArenaMarkNotificationsRead());

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ArenaNotificationsSheet(
        notifications: state.notifications,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BlocConsumer<ArenaBloc, ArenaState>(
      listenWhen: (prev, curr) =>
      prev.feedbackMessage != curr.feedbackMessage ||
          prev.joinedBattleFromInvite != curr.joinedBattleFromInvite,
      listener: (context, state) {
        final bloc = context.read<ArenaBloc>();
        if (state.joinedBattleFromInvite != null) {
          final room = state.joinedBattleFromInvite!;
          bloc.add(const ArenaClearFeedback());
          _enterBattleRoom(context, bloc, room.id, state.friends);
          return;
        }
        if (state.feedbackMessage != null &&
            state.feedbackMessage!.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.feedbackMessage!),
                backgroundColor: state.isErrorFeedback
                    ? AppColors.error
                    : AppColors.surfaceElevated,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            );
          bloc.add(const ArenaClearFeedback());
        }
      },
      builder: (context, state) {
        return Column(
          children: [
            AppTopBar(
              title: LocaleKeys.arenaTitle.tr(),
              subtitle: LocaleKeys.arenaSubtitle.tr(),
              actions: [
                ArenaNotificationBell(
                  count: state.unreadNotificationCount,
                  onTap: () => _showNotificationsSheet(context, state),
                ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async =>
                    context.read<ArenaBloc>().add(const ArenaRefreshed()),
                child: ListView(
                  padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
                  children: [
                  Row(
                      children: [
                        const ArenaLiveDot(),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            LocaleKeys.liveBattleTitle.tr(),
                            style: textTheme.titleLarge?.copyWith(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        AppBadge(
                          label: LocaleKeys.rankedBadge.tr(),
                          leading: Icon(
                            Icons.bolt_rounded,
                            size: 13.sp,
                            color: AppColors.primaryLight,
                          ),
                          backgroundColor:
                          AppColors.primary.withValues(alpha: 0.2),
                          textColor: AppColors.primaryLight,
                          borderColor:
                          AppColors.primaryLight.withValues(alpha: 0.4),
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ],
                    ),
                    SizedBox(height: 14.h),

                    if (state.myOpenRoom != null) ...[
                      OpenRoomReminderCard(
                        room: state.myOpenRoom!,
                        onReenter: () => _enterBattleRoom(
                          context,
                          context.read<ArenaBloc>(),
                          state.myOpenRoom!.id,
                          state.friends,
                        ),
                        onClose: () => _closeOpenRoom(
                          context,
                          context.read<ArenaBloc>(),
                          state.myOpenRoom!,
                        ),
                      ),
                      SizedBox(height: 14.h),
                    ],

                   ArenaSubTabBar(
                      index: _subTabIndex,
                      onChanged: (i) => setState(() => _subTabIndex = i),
                      labels: [
                        LocaleKeys.duelHubTab.tr(),
                        LocaleKeys.myFriends.tr(),
                        LocaleKeys.battleHistory.tr(),
                      ],
                      icons: const [
                        Icons.sports_esports_rounded,
                        Icons.people_alt_rounded,
                        Icons.history_rounded,
                      ],
                    ),
                    SizedBox(height: 14.h),

                   if (state.pendingInvitations.isNotEmpty) ...[
                      PendingInvitationsSection(
                        invitations: state.pendingInvitations,
                      ),
                      SizedBox(height: 14.h),
                    ],

                   if (_subTabIndex == 0)
                      DuelHubView(
                        state: state,
                        isQuickMatching: _isQuickMatching,
                        onCreateBattle: () => _openCreateBattle(context, state),
                        onJoinBattle: () => _openJoinBattle(context, state),
                        onQuickMatch: () => _handleQuickMatch(context, state),
                        onViewPublicRooms: () =>
                            _openPublicRooms(context, state),
                        onViewHistory: () => setState(() => _subTabIndex = 2),
                        onRematch: () => _openCreateBattle(context, state),
                      )
                    else if (_subTabIndex == 1)
                      FriendsAndSearchSection(
                        state: state,
                        searchController: _searchCtrl,
                        onChallengeFriend: (friend) => _openCreateBattle(
                          context,
                          state,
                          preselectedFriend: friend,
                        ),
                      )
                    else
                      BattleHistorySection(
                        history: state.battleHistory,
                        currentUid: state.currentPlayer?.uid ?? '',
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

