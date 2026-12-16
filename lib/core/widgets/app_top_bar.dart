import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

/// A shared App Bar / Header component used across all screens in Quizio.
class AppTopBar extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final String? title;

  const AppTopBar({
    super.key,
    this.showBackButton = false,
    this.onBackTap,
    this.title,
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
          if (showBackButton) ...[
            InkWell(
              onTap: onBackTap ?? () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(10.r),
              child: Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18.sp,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            SizedBox(width: 10.w),
          ],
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
              title ?? AppConstants.appName,
              style: textTheme.labelLarge?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
