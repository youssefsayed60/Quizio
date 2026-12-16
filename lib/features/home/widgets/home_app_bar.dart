import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../models/user_stats_model.dart';

class HomeAppBar extends StatelessWidget {
  final UserStatsModel stats;
  final VoidCallback onNotificationTap;
  final VoidCallback onAvatarTap;
  final VoidCallback onLanguageToggle;

  const HomeAppBar({
    super.key,
    required this.stats,
    required this.onNotificationTap,
    required this.onAvatarTap,
    required this.onLanguageToggle,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding.w,
        vertical: 10.h,
      ),
      child: Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.35),
              ),
            ),
            child: Image.asset(
              AppConstants.logoAsset,
              fit: BoxFit.contain,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppConstants.appName,
                  style: textTheme.labelLarge?.copyWith(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  LocaleKeys.homeSubtitle.tr(),
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onLanguageToggle,
            borderRadius: BorderRadius.circular(AppConstants.pillRadius),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppConstants.pillRadius),
                border: Border.all(
                  color: AppColors.tertiary.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 15.sp,
                    color: AppColors.tertiaryLight,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    LocaleKeys.streakShort.tr(
                      namedArgs: {'days': '${stats.streakDays}'},
                    ),
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tertiaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 8.w),
          InkWell(
            onTap: onNotificationTap,
            borderRadius: BorderRadius.circular(AppConstants.pillRadius),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    size: 19.sp,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (stats.hasUnreadNotifications)
                  Positioned(
                    top: 2.h,
                    right: 2.w,
                    child: Container(
                      width: 8.w,
                      height: 8.w,
                      decoration: BoxDecoration(
                        color: AppColors.tertiary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.background,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          InkWell(
            onTap: onAvatarTap,
            borderRadius: BorderRadius.circular(AppConstants.pillRadius),
            child: Container(
              width: 36.w,
              height: 36.w,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.primaryLight, AppColors.secondary],
                ),
              ),
              child: CircleAvatar(
                backgroundColor: AppColors.surface,
                child: Text(
                  stats.userName.isNotEmpty
                      ? stats.userName[0].toUpperCase()
                      : 'Q',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
