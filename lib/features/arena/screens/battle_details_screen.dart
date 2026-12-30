import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../models/battle_models.dart';
import '../widgets/battle_player_stat_col.dart';

class BattleDetailsScreen extends StatelessWidget {
  final BattleRoomModel battle;
  final String currentUid;

  const BattleDetailsScreen({
    super.key,
    required this.battle,
    required this.currentUid,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isHost = battle.hostUid == currentUid;
    final myScore = isHost ? battle.hostScore : battle.guestScore;
    final oppScore = isHost ? battle.guestScore : battle.hostScore;
    final myCorrect =
        isHost ? battle.hostCorrectCount : battle.guestCorrectCount;
    final oppCorrect =
        isHost ? battle.guestCorrectCount : battle.hostCorrectCount;
    final oppName = isHost
        ? (battle.guestName ?? LocaleKeys.opponent.tr())
        : battle.hostName;
    final outcome = battle.outcomeFor(currentUid);

    final (outcomeLabel, outcomeColor) = switch (outcome) {
      BattleOutcome.win => (LocaleKeys.victory.tr(), AppColors.success),
      BattleOutcome.loss => (LocaleKeys.defeat.tr(), AppColors.error),
      BattleOutcome.draw => (LocaleKeys.draw.tr(), AppColors.tertiaryLight),
    };

    final duration = battle.battleDuration;
    final durationStr =
        '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.battleResults.tr(),
              showBackButton: true,
            ),
            Expanded(
              child: ListView(
        padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(
                color: outcomeColor.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                AppBadge(
                  label: outcomeLabel,
                  backgroundColor: outcomeColor.withValues(alpha: 0.16),
                  textColor: outcomeColor,
                  borderColor: outcomeColor.withValues(alpha: 0.4),
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
                SizedBox(height: 10.h),
                Text(
                  '${battle.category} • ${battle.difficulty.localizedLabel.toUpperCase()}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 14.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    BattlePlayerStatCol(
                      name: LocaleKeys.you.tr(),
                      score: myScore,
                      correct: myCorrect,
                      total: battle.questionCount,
                    ),
                    Text(
                      'VS',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    BattlePlayerStatCol(
                      name: oppName,
                      score: oppScore,
                      correct: oppCorrect,
                      total: battle.questionCount,
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  '${LocaleKeys.battleDuration.tr()}: $durationStr',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 18.h),
          Text(
            LocaleKeys.questionBreakdown.tr(),
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 10.h),
          ...battle.questions.asMap().entries.map((entry) {
            final idx = entry.key;
            final q = entry.value;
            final myAns =
                isHost ? battle.hostAnswers[idx] : battle.guestAnswers[idx];
            final isRight = myAns?.isCorrect ?? false;
            return Container(
              margin: EdgeInsets.only(bottom: 10.h),
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: (isRight ? AppColors.success : AppColors.error)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${LocaleKeys.questionNumbered.tr(namedArgs: {'index': '${idx + 1}'})} ${q.question}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    LocaleKeys.answerLabel.tr(
                      namedArgs: {'answer': q.correctAnswer},
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  }
}
