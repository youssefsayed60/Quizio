import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// Modern floating SnackBar helper with clear success/error iconography and colors.
abstract class AppSnackBar {
  static void showSuccess(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.success,
      icon: Icons.check_circle_rounded,
    );
  }

  static void showError(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.error,
      icon: Icons.error_rounded,
    );
  }

  static void showInfo(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.surfaceElevated,
      icon: Icons.info_rounded,
      iconColor: AppColors.primaryLight,
      textColor: AppColors.textPrimary,
      borderColor: AppColors.primaryLight.withValues(alpha: 0.45),
    );
  }

  /// Variants that take an already-resolved [ScaffoldMessengerState], for
  /// use after the calling route has been popped (its context is gone).
  static void showSuccessOn(ScaffoldMessengerState messenger, String message) {
    _showMessenger(
      messenger,
      message: message,
      backgroundColor: AppColors.success,
      icon: Icons.check_circle_rounded,
    );
  }

  static void showErrorOn(ScaffoldMessengerState messenger, String message) {
    _showMessenger(
      messenger,
      message: message,
      backgroundColor: AppColors.error,
      icon: Icons.error_rounded,
    );
  }

  static void showInfoOn(ScaffoldMessengerState messenger, String message) {
    _showMessenger(
      messenger,
      message: message,
      backgroundColor: AppColors.surfaceElevated,
      icon: Icons.info_rounded,
      iconColor: AppColors.primaryLight,
      textColor: AppColors.textPrimary,
      borderColor: AppColors.primaryLight.withValues(alpha: 0.45),
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required Color backgroundColor,
    required IconData icon,
    Color iconColor = Colors.white,
    Color textColor = Colors.white,
    Color? borderColor,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    _showMessenger(
      messenger,
      message: message,
      backgroundColor: backgroundColor,
      icon: icon,
      iconColor: iconColor,
      textColor: textColor,
      borderColor: borderColor,
    );
  }

  static void _showMessenger(
    ScaffoldMessengerState messenger, {
    required String message,
    required Color backgroundColor,
    required IconData icon,
    Color iconColor = Colors.white,
    Color textColor = Colors.white,
    Color? borderColor,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          backgroundColor: backgroundColor,
          margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
            side: BorderSide(
              color: borderColor ?? Colors.white.withValues(alpha: 0.18),
            ),
          ),
          content: Row(
            children: [
              Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 18.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
