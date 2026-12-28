import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../bloc/battle_session_bloc.dart';
import '../bloc/battle_session_event.dart';
import '../bloc/battle_session_state.dart';
import '../models/battle_models.dart';
import '../repository/arena_repository.dart';
import '../widgets/battle_countdown_view.dart';
import '../widgets/battle_live_view.dart';
import '../widgets/battle_results_view.dart';
import '../widgets/battle_waiting_lobby_view.dart';

class BattleRoomScreen extends StatelessWidget {
  final String battleId;
  final List<ArenaPlayerModel> friends;
  final VoidCallback? onStartAnotherBattle;

  const BattleRoomScreen({
    super.key,
    required this.battleId,
    this.friends = const [],
    this.onStartAnotherBattle,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BattleSessionBloc>(
      create: (_) => BattleSessionBloc(repository: getIt<ArenaRepository>())
        ..add(BattleSessionStarted(battleId)),
      child: _BattleRoomView(
        friends: friends,
        onStartAnotherBattle: onStartAnotherBattle,
      ),
    );
  }
}

class _BattleRoomView extends StatelessWidget {
  final List<ArenaPlayerModel> friends;
  final VoidCallback? onStartAnotherBattle;

  const _BattleRoomView({
    required this.friends,
    this.onStartAnotherBattle,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BattleSessionBloc, BattleSessionState>(
      listenWhen: (prev, curr) =>
          prev.infoMessage != curr.infoMessage ||
          prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        final msg = state.errorMessage ?? state.infoMessage;
        if (msg != null && msg.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor: state.errorMessage != null
                    ? AppColors.error
                    : AppColors.surfaceCard,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      builder: (context, state) {
        final room = state.room;
        if (room == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Column(
                children: [
                  AppTopBar(
                    title: LocaleKeys.duelArena.tr(),
                    showBackButton: true,
                  ),
                  const Expanded(
                    child: Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primaryLight),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                AppTopBar(
                  title: room.category,
                  showBackButton: true,
                  actions: [
                    Padding(
                      padding: EdgeInsets.only(right: 12.w),
                      child: AppBadge(
                        label: room.roomCode,
                        backgroundColor: AppColors.surfaceCard,
                        textColor: AppColors.primaryLight,
                        borderColor: AppColors.border,
                      ),
                    ),
                  ],
                ),
                if (state.isConnectionInterrupted)
                Container(
                  width: double.infinity,
                  color: AppColors.error.withValues(alpha: 0.2),
                  padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 16.w),
                  child: Text(
                    'Temporary connection interruption. Reconnecting...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Expanded(
                child: switch (room.status) {
                  BattleStatus.waiting => WaitingLobbyView(
                      room: room,
                      friends: friends,
                    ),
                  BattleStatus.countdown => CountdownView(
                      room: room,
                      secondsLeft: state.countdownSecondsLeft,
                    ),
                  BattleStatus.inProgress => LiveBattleView(
                      state: state,
                      room: room,
                    ),
                  BattleStatus.completed => BattleResultsView(
                      state: state,
                      room: room,
                      onStartAnotherBattle: onStartAnotherBattle,
                    ),
                  BattleStatus.cancelled || BattleStatus.expired => Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cancel_outlined,
                              size: 48.sp,
                              color: AppColors.error,
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              LocaleKeys.roomExpired.tr(),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            SizedBox(height: 16.h),
                            ElevatedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Back to Arena'),
                            ),
                          ],
                        ),
                      ),
                    ),
                },
              ),
            ],
          ),
        ),
        );
      },
    );
  }
}
