import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/gradient_progress_bar.dart';
import '../models/user_profile_model.dart';

class MasteryRankingSection extends StatelessWidget {
  final UserProfileModel profile;

  const MasteryRankingSection({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final formattedXp = NumberFormat.decimalPattern().format(profile.totalXp);
    final levelPct = (profile.levelProgress * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LocaleKeys.masteryAndRanking.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              AppConstants.seasonLabel,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  topLeft: _CircleIcon(
                    icon: Icons.bolt_rounded,
                    color: AppColors.primaryLight,
                    bgColor: AppColors.primary.withValues(alpha: 0.2),
                  ),
                  topRight: AppBadge(
                    label: LocaleKeys.lvlShort.tr(
                      namedArgs: {'level': '${profile.level}'},
                    ),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    textColor: AppColors.primaryContainer,
                    borderColor:
                        AppColors.primaryLight.withValues(alpha: 0.35),
                    fontSize: 10.sp,
                  ),
                  valueWidget: Text(
                    formattedXp,
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: LocaleKeys.totalXpEarned.tr(),
                  footer: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              LocaleKeys.toNextLevelMaster.tr(
                                namedArgs: {'level': '${profile.level + 1}'},
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 10.5.sp,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            '$levelPct%',
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      GradientProgressBar(
                        progress: profile.levelProgress,
                        height: 5.h,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _StatCard(
                  topLeft: _CircleIcon(
                    icon: Icons.local_fire_department_rounded,
                    color: AppColors.tertiaryLight,
                    bgColor: AppColors.tertiary.withValues(alpha: 0.16),
                  ),
                  topRight: AppBadge(
                    label: profile.isStreakFrozen
                        ? LocaleKeys.streakFrozen.tr()
                        : LocaleKeys.streakActive.tr(),
                    backgroundColor: AppColors.tertiary.withValues(alpha: 0.14),
                    textColor: AppColors.tertiaryLight,
                    borderColor: AppColors.tertiary.withValues(alpha: 0.35),
                    leading: Icon(
                      profile.isStreakFrozen
                          ? Icons.ac_unit_rounded
                          : Icons.shield_outlined,
                      size: 11.sp,
                      color: AppColors.tertiaryLight,
                    ),
                    fontSize: 10.sp,
                  ),
                  valueWidget: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${profile.streakDays} ',
                          style: textTheme.headlineSmall?.copyWith(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.tertiaryLight,
                          ),
                        ),
                        TextSpan(
                          text: LocaleKeys.daysUnit.tr(),
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  subtitle: LocaleKeys.consistentStreak.tr(),
                  footer: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 4.h),
                        child: const StatusDot(
                          color: AppColors.tertiaryLight,
                          size: 5,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          LocaleKeys.profileNextMilestone.tr(
                            namedArgs: {
                              'days': '${profile.nextMilestoneDays}',
                              'xp': '${profile.nextMilestoneXp}',
                            },
                          ),
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10.5.sp,
                            color: AppColors.textMuted,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  topLeft: _CircleIcon(
                    icon: Icons.workspace_premium_outlined,
                    color: AppColors.secondaryLight,
                    bgColor: AppColors.secondary.withValues(alpha: 0.2),
                  ),
                  topRight: AppBadge(
                    label: LocaleKeys.topPercent.tr(
                      namedArgs: {'percent': '${profile.topPercent}'},
                    ),
                    backgroundColor: AppColors.secondary.withValues(alpha: 0.2),
                    textColor: AppColors.secondaryContainer,
                    borderColor:
                        AppColors.secondaryLight.withValues(alpha: 0.35),
                    fontSize: 10.sp,
                  ),
                  valueWidget: Text(
                    profile.rankTier,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: LocaleKeys.rankInCohort.tr(
                    namedArgs: {'rank': '${profile.cohortRank}'},
                  ),
                  footer: Row(
                    children: [
                      Icon(
                        Icons.arrow_upward_rounded,
                        size: 13.sp,
                        color: AppColors.secondaryLight,
                      ),
                      SizedBox(width: 4.w),
                      Expanded(
                        child: Text(
                          LocaleKeys.promotedDaysAgo.tr(
                            namedArgs: {'days': '${profile.promotedDaysAgo}'},
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10.5.sp,
                            color: AppColors.secondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _StatCard(
                  topLeft: _CircleIcon(
                    icon: Icons.track_changes_rounded,
                    color: AppColors.primaryLight,
                    bgColor: AppColors.primary.withValues(alpha: 0.16),
                  ),
                  topRight: Text(
                    LocaleKeys.testsCount.tr(
                      namedArgs: {'count': '${profile.testsCount}'},
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                  valueWidget: Text(
                    '${profile.avgAccuracy.toStringAsFixed(1)}%',
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: LocaleKeys.avgAccuracy.tr(),
                  footer: _SegmentedAccuracyBars(
                    bars: profile.recentAccuracyBars,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final Widget topLeft;
  final Widget topRight;
  final Widget valueWidget;
  final String subtitle;
  final Widget footer;

  const _StatCard({
    required this.topLeft,
    required this.topRight,
    required this.valueWidget,
    required this.subtitle,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              topLeft,
              Flexible(child: topRight),
            ],
          ),
          SizedBox(height: 12.h),
          valueWidget,
          SizedBox(height: 3.h),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5.sp,
                  color: AppColors.textSecondary,
                ),
          ),
          const Spacer(),
          SizedBox(height: 12.h),
          footer,
        ],
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _CircleIcon({
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32.w,
      height: 32.w,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 17.sp, color: color),
    );
  }
}

class _SegmentedAccuracyBars extends StatelessWidget {
  final List<double> bars;

  const _SegmentedAccuracyBars({required this.bars});

  @override
  Widget build(BuildContext context) {
    final items = bars.isEmpty ? const [0.3, 0.4, 0.7, 0.85, 0.95, 1.0] : bars;

    return Row(
      children: List.generate(items.length, (index) {
        final strength = items[index].clamp(0.0, 1.0);
        final color = strength < 0.55
            ? AppColors.border
            : Color.lerp(
                AppColors.primary,
                AppColors.primaryContainer,
                (strength - 0.55) / 0.45,
              )!;

        return Expanded(
          child: Container(
            height: 6.h,
            margin: EdgeInsetsDirectional.only(
              end: index == items.length - 1 ? 0 : 4.w,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppConstants.pillRadius),
            ),
          ),
        );
      }),
    );
  }
}
