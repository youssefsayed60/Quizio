import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../bloc/battle_session_state.dart';
import '../models/battle_models.dart';
import 'player_avatar.dart';

class BattleResultsView extends StatelessWidget {
  final BattleSessionState state;
  final BattleRoomModel room;
  final VoidCallback? onStartAnotherBattle;

  const BattleResultsView({
    super.key,
    required this.state,
    required this.room,
    this.onStartAnotherBattle,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final outcome = room.outcomeFor(state.currentUid);
    final (title, color, icon) = switch (outcome) {
      BattleOutcome.win => (
          LocaleKeys.victory.tr(),
          AppColors.success,
          Icons.emoji_events_rounded
        ),
      BattleOutcome.loss => (
          LocaleKeys.defeat.tr(),
          AppColors.error,
          Icons.sentiment_dissatisfied_rounded
        ),
      BattleOutcome.draw => (
          LocaleKeys.draw.tr(),
          AppColors.tertiaryLight,
          Icons.handshake_rounded
        ),
    };

    final duration = room.battleDuration;
    final durationStr =
        '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

    final hostIncorrect = room.questionCount - room.hostCorrectCount;
    final guestIncorrect = room.questionCount - room.guestCorrectCount;

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(22.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(color: color.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Icon(icon, size: 52.sp, color: color),
                SizedBox(height: 10.h),
                Text(
                  title,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                if (room.winnerUid != null && !room.isDraw) ...[
                  SizedBox(height: 4.h),
                  Text(
                    LocaleKeys.winnerLabel.tr(
                      namedArgs: {
                        'name': room.winnerUid == room.hostUid
                            ? room.hostName
                            : (room.guestName ?? LocaleKeys.opponent.tr()),
                      },
                    ),
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                SizedBox(height: 12.h),
                if (state.xpEarned > 0)
                  AppBadge(
                    label: LocaleKeys.xpReward.tr(
                      namedArgs: {'xp': '${state.xpEarned}'},
                    ),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    textColor: AppColors.primaryLight,
                    borderColor: AppColors.primaryLight.withValues(alpha: 0.4),
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: ResultPlayerCard(
                        name: room.hostName,
                        photoUrl: room.hostPhotoUrl,
                        score: room.hostScore,
                        correct: room.hostCorrectCount,
                        incorrect: hostIncorrect,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ResultPlayerCard(
                        name: room.guestName ?? LocaleKeys.opponent.tr(),
                        photoUrl: room.guestPhotoUrl ?? '',
                        score: room.guestScore,
                        correct: room.guestCorrectCount,
                        incorrect: guestIncorrect,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                Text(
                  '${LocaleKeys.battleDuration.tr()}: $durationStr',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                onStartAnotherBattle?.call();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: Text(LocaleKeys.startAnotherBattle.tr()),
            ),
          ),
          SizedBox(height: 10.h),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(LocaleKeys.backToArena.tr()),
          ),
        ],
      ),
    );
  }
}

class ResultPlayerCard extends StatelessWidget {
  final String name;
  final String photoUrl;
  final int score;
  final int correct;
  final int incorrect;

  const ResultPlayerCard({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.score,
    required this.correct,
    required this.incorrect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          PlayerAvatar(name: name, photoUrl: photoUrl, radius: 22.r),
          SizedBox(height: 8.h),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.sp,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            LocaleKeys.pointsShort.tr(namedArgs: {'score': '$score'}),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16.sp,
              color: AppColors.primaryLight,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            '$correct ${LocaleKeys.correctAnswers.tr()} • $incorrect ${LocaleKeys.incorrectAnswers.tr()}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5.sp,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
