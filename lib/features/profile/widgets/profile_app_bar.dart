import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../models/user_profile_model.dart';

class ProfileAppBar extends StatelessWidget {
  final UserProfileModel profile;
  final VoidCallback onNotificationTap;

  const ProfileAppBar({
    super.key,
    required this.profile,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initials = _getInitials(profile.displayName);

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
                  LocaleKeys.profileSubtitle.tr(),
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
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
                    namedArgs: {'days': '${profile.streakDays}'},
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
                if (profile.hasUnreadNotifications)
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
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.55),
                width: 1.4,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: textTheme.labelMedium?.copyWith(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'QZ';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}
