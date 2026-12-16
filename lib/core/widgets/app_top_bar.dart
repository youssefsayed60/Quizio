import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

/// A shared App Bar / Header component used across all screens in Quizio.
class AppTopBar extends StatelessWidget {
  final bool hasUnreadNotifications;
  final VoidCallback? onNotificationTap;

  const AppTopBar({
    super.key,
    this.hasUnreadNotifications = false,
    this.onNotificationTap,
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
              color: Colors.black,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.35),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7.r),
              child: Image.asset(
                AppConstants.logoAsset,
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              AppConstants.appName,
              style: textTheme.labelLarge?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (onNotificationTap != null)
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
                  if (hasUnreadNotifications)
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
        ],
      ),
    );
  }
}
