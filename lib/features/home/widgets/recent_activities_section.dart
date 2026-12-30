import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../quiz/data/models/quiz_attempt_model.dart';

class RecentActivitiesSection extends StatelessWidget {
  final List<QuizAttemptModel> activities;
  final VoidCallback onViewAllTap;
  final ValueChanged<QuizAttemptModel> onActivityTap;

  const RecentActivitiesSection({
    super.key,
    required this.activities,
    required this.onViewAllTap,
    required this.onActivityTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayActivities = activities.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.history_rounded,
              size: 18.sp,
              color: AppColors.primaryLight,
            ),
            SizedBox(width: 8.w),
            Text(
              LocaleKeys.recentActivities.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            if (activities.isNotEmpty)
              InkWell(
                onTap: onViewAllTap,
                borderRadius: BorderRadius.circular(8.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  child: Text(
                    LocaleKeys.homeViewAll.tr(),
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 12.h),
        if (displayActivities.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.history_toggle_off_rounded,
                  size: 30.sp,
                  color: AppColors.textMuted,
                ),
                SizedBox(height: 8.h),
                Text(
                  LocaleKeys.noRecentActivities.tr(),
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5.sp,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayActivities.length,
            separatorBuilder: (_, _) => SizedBox(height: 10.h),
            itemBuilder: (context, index) {
              final attempt = displayActivities[index];
              return _RecentActivityTile(
                attempt: attempt,
                onTap: () => onActivityTap(attempt),
              );
            },
          ),
      ],
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  final QuizAttemptModel attempt;
  final VoidCallback onTap;

  const _RecentActivityTile({required this.attempt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isRevision = attempt.quizTitle.toLowerCase().startsWith('revision');
    final dateText = DateFormat.MMMd()
        .add_jm()
        .format(attempt.completedAt)
        .trNum(context);
    final scorePct = attempt.scorePercentage.round();
    final scoreColor = scorePct >= 75
        ? AppColors.success
        : (scorePct >= 50 ? AppColors.tertiaryLight : AppColors.error);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: (isRevision ? AppColors.tertiary : AppColors.primary)
                      .withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isRevision ? Icons.style_outlined : Icons.quiz_outlined,
                  size: 18.sp,
                  color: isRevision
                      ? AppColors.tertiaryLight
                      : AppColors.primaryLight,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attempt.quizTitle.trNum(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Row(
                      children: [
                        Text(
                          isRevision
                              ? LocaleKeys.activityTypeRevision.tr()
                              : LocaleKeys.activityTypeQuiz.tr(),
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11.sp,
                            color: AppColors.primaryLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          ' • $dateText',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11.sp,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppBadge(
                    label: '${scorePct.trNum(context)}%',
                    backgroundColor: scoreColor.withValues(alpha: 0.15),
                    textColor: scoreColor,
                    borderColor: scoreColor.withValues(alpha: 0.35),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    '${attempt.correctCount.trNum(context)}/${attempt.totalQuestions.trNum(context)} • +${attempt.xpEarned.trNum(context)} XP',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
