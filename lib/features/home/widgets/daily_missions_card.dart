import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/gradient_progress_bar.dart';
import '../models/daily_mission_model.dart';
import '../models/home_data_model.dart';
import 'crossed_swords_icon.dart';

class DailyMissionsCard extends StatelessWidget {
  final HomeDataModel data;
  final ValueChanged<String> onMissionActionTap;

  const DailyMissionsCard({
    super.key,
    required this.data,
    required this.onMissionActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
            children: [
              Icon(
                Icons.fact_check_outlined,
                size: 18.sp,
                color: AppColors.primaryLight,
              ),
              SizedBox(width: 8.w),
              Text(
                LocaleKeys.dailyMissions.tr(),
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                LocaleKeys.missionsDoneCount.tr(
                  namedArgs: {
                    'done': '${data.completedMissionsCount}',
                    'total': '${data.missions.length}',
                  },
                ),
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 12.sp,
                  color: data.allDailyGoalsCompleted
                      ? AppColors.success
                      : AppColors.textSecondary,
                  fontWeight: data.allDailyGoalsCompleted
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          GradientProgressBar(
            progress: data.dailyGoalsProgress,
            height: 6.h,
            colors: data.allDailyGoalsCompleted
                ? const [AppColors.success, AppColors.secondaryLight]
                : const [AppColors.primaryLight, AppColors.secondaryLight],
          ),
          if (data.allDailyGoalsCompleted) ...[
            SizedBox(height: 10.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.celebration_rounded,
                    size: 16.sp,
                    color: AppColors.success,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      LocaleKeys.dailyGoalBannerDone.tr(),
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 14.h),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: data.missions.length,
            separatorBuilder: (_, _) => SizedBox(height: 10.h),
            itemBuilder: (context, index) {
              final mission = data.missions[index];
              return _MissionItemTile(
                mission: mission,
                onActionTap: () => onMissionActionTap(mission.id),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MissionItemTile extends StatelessWidget {
  final DailyMissionModel mission;
  final VoidCallback onActionTap;

  const _MissionItemTile({
    required this.mission,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleText = mission.titleKey != null
        ? mission.titleKey!.tr()
        : mission.title;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildLeadingIcon(),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleText,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: mission.isCompleted
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration: mission.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: AppColors.textMuted,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      _subtitleText(),
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 11.sp,
                        color: _subtitleColor(),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              _buildTrailing(textTheme),
            ],
          ),
          if (mission.showProgressBar && !mission.isCompleted) ...[
            SizedBox(height: 10.h),
            GradientProgressBar(
              progress: mission.progress,
              height: 5.h,
              colors: const [AppColors.primaryLight, AppColors.secondaryLight],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLeadingIcon() {
    if (mission.isCompleted) {
      return Container(
        width: 34.w,
        height: 34.w,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 18.sp,
        ),
      );
    }

    return Container(
      width: 34.w,
      height: 34.w,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.6),
        ),
      ),
      child: Center(
        child: switch (mission.type) {
          MissionType.battle => CrossedSwordsIcon(
              size: 16.sp,
              color: AppColors.textSecondary,
            ),
          MissionType.quiz => Icon(
              Icons.quiz_outlined,
              size: 17.sp,
              color: AppColors.primaryLight,
            ),
          MissionType.revision => Icon(
              Icons.style_outlined,
              size: 17.sp,
              color: AppColors.tertiaryLight,
            ),
          MissionType.study => Icon(
              Icons.bolt_rounded,
              size: 17.sp,
              color: AppColors.secondaryLight,
            ),
        },
      ),
    );
  }

  String _subtitleText() {
    if (mission.isCompleted) {
      return LocaleKeys.missionDoneXp.tr(
        namedArgs: {'xp': '${mission.xpReward}'},
      );
    }
    if (mission.hasActionButton) {
      return LocaleKeys.missionRewardXp.tr(
        namedArgs: {'xp': '${mission.xpReward}'},
      );
    }
    return LocaleKeys.missionXpOnly.tr(
      namedArgs: {'xp': '${mission.xpReward}'},
    );
  }

  Color _subtitleColor() {
    if (mission.isCompleted) return AppColors.success;
    if (mission.hasActionButton) return AppColors.tertiaryLight;
    return AppColors.textMuted;
  }

  Widget _buildTrailing(TextTheme textTheme) {
    if (mission.hasActionButton && !mission.isCompleted) {
      return InkWell(
        onTap: onActionTap,
        borderRadius: BorderRadius.circular(AppConstants.pillRadius),
        child: AppBadge(
          label: mission.type == MissionType.battle
              ? LocaleKeys.missionFight.tr()
              : LocaleKeys.goalStartAction.tr(),
          backgroundColor: AppColors.primary.withValues(alpha: 0.18),
          textColor: AppColors.primaryLight,
          borderColor: AppColors.primaryLight.withValues(alpha: 0.45),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    if (mission.showProgressBar && !mission.isCompleted) {
      return Text(
        mission.type == MissionType.study
            ? LocaleKeys.goalXpProgress.tr(
                namedArgs: {
                  'current': '${mission.currentProgress}',
                  'target': '${mission.targetProgress}',
                },
              )
            : LocaleKeys.goalSessionsProgress.tr(
                namedArgs: {
                  'current': '${mission.currentProgress}',
                  'target': '${mission.targetProgress}',
                },
              ),
        style: textTheme.labelMedium?.copyWith(
          fontSize: 11.5.sp,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Text(
      '${mission.currentProgress}/${mission.targetProgress}',
      style: textTheme.labelMedium?.copyWith(
        fontSize: 12.sp,
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
