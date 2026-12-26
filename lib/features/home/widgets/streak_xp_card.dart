import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/gradient_progress_bar.dart';
import '../models/user_stats_model.dart';

class StreakXpCard extends StatelessWidget {
  final UserStatsModel stats;

  const StreakXpCard({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final formattedXp = NumberFormat.decimalPattern().format(stats.totalXp);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48.w,
                height: 48.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.tertiary.withValues(alpha: 0.28),
                      AppColors.tertiary.withValues(alpha: 0.1),
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.tertiary.withValues(alpha: 0.4),
                  ),
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.tertiaryLight,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            LocaleKeys.dayStreak.tr(
                              namedArgs: {'days': '${stats.streakDays}'},
                            ),
                            style: textTheme.titleMedium?.copyWith(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        AppBadge(
                          label: LocaleKeys.hotBadge.tr(),
                          backgroundColor:
                              AppColors.tertiary.withValues(alpha: 0.16),
                          textColor: AppColors.tertiaryLight,
                          borderColor:
                              AppColors.tertiary.withValues(alpha: 0.35),
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      LocaleKeys.nextMilestone.tr(
                        namedArgs: {
                          'days': '${stats.nextMilestoneDays}',
                          'xp': '${stats.nextMilestoneXp}',
                        },
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 18.sp,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 2.w),
                      Text(
                        formattedXp,
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    LocaleKeys.levelLabel.tr(
                      namedArgs: {'level': '${stats.level}'},
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    stats.rankTitleKey.tr(),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleKeys.streakShieldActive.tr(),
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 11.5.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                LocaleKeys.daysProgress.tr(
                  namedArgs: {
                    'current': '${stats.streakShieldDays}',
                    'target': '${stats.streakShieldMaxDays}',
                  },
                ),
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.tertiaryLight,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          GradientProgressBar(
            progress: stats.streakShieldProgress,
            height: 6.h,
            colors: const [
              AppColors.tertiaryLight,
              AppColors.secondaryLight,
            ],
          ),
          SizedBox(height: 14.h),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    LocaleKeys.levelProgressLabel.tr(),
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11.5.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${(stats.levelProgress * 100).round()}%',
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              GradientProgressBar(
                progress: stats.levelProgress,
                height: 6.h,
                colors: const [
                  AppColors.primaryLight,
                  AppColors.secondaryLight,
                ],
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.quiz_outlined,
                  size: 15.sp,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    LocaleKeys.completedQuizzesCount.tr(
                      namedArgs: {'count': '${stats.testsCount}'},
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                AppBadge(
                  label: LocaleKeys.avgAccuracyShort.tr(
                    namedArgs: {
                      'accuracy': stats.avgAccuracy.toStringAsFixed(1),
                    },
                  ),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.22),
                  textColor: AppColors.primaryContainer,
                  borderColor: AppColors.primaryLight.withValues(alpha: 0.3),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  fontSize: 10.5.sp,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
