import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/user_stats_model.dart';

class GreetingCard extends StatelessWidget {
  final UserStatsModel stats;
  final bool allDailyGoalsCompleted;

  const GreetingCard({
    super.key,
    required this.stats,
    this.allDailyGoalsCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayName = stats.userName.trim().isNotEmpty
        ? stats.userName.trim()
        : 'Student';

    final motivationalMessage = allDailyGoalsCompleted
        ? LocaleKeys.motivationAllGoalsDone.tr()
        : stats.streakDays > 0
            ? LocaleKeys.motivationKeepStreak.tr(
                namedArgs: {'days': '${stats.streakDays}'},
              )
            : LocaleKeys.motivationStartToday.tr();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceCard,
            AppColors.primary.withValues(alpha: 0.14),
          ],
        ),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleKeys.greetingTitle.tr(
                    namedArgs: {'name': displayName},
                  ),
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  motivationalMessage,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.sp,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                if (stats.academicTrack.isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Text(
                    stats.academicTrack,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.sp,
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                LocaleKeys.neuralSync.tr(),
                textAlign: TextAlign.end,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 9.5.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                  height: 1.25,
                ),
              ),
              SizedBox(height: 6.h),
              AppBadge(
                label: LocaleKeys.statusOptimal.tr(),
                backgroundColor: AppColors.primary.withValues(alpha: 0.25),
                textColor: AppColors.primaryContainer,
                borderColor: AppColors.primaryLight.withValues(alpha: 0.35),
                leading: const StatusDot(color: AppColors.secondaryLight),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                fontSize: 11.sp,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
