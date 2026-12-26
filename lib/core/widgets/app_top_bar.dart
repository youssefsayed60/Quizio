import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

/// A shared App Bar / Header component used across Quizio screens.
/// Keeps background color solid [AppColors.background] regardless of scroll.
class AppTopBar extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final String? title;
  final String? subtitle;
  final List<Widget>? actions;

  const AppTopBar({
    super.key,
    this.showBackButton = false,
    this.onBackTap,
    this.title,
    this.subtitle,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.horizontalPadding.w,
        vertical: 10.h,
      ),
      child: Row(
        children: [
          if (showBackButton) ...[
            AppBackIconButton(onTap: onBackTap),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title ?? AppConstants.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          ...?actions,
        ],
      ),
    );
  }
}

/// Consistent bordered back button matching Quizio's top bar aesthetic.
class AppBackIconButton extends StatelessWidget {
  final VoidCallback? onTap;

  const AppBackIconButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.55),
          ),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 17.sp,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Builds a standardized, scroll-stable AppBar matching [AppTheme.darkTheme].
PreferredSizeWidget buildQuizioAppBar(
  BuildContext context, {
  required String title,
  VoidCallback? onBackTap,
  List<Widget>? actions,
  bool showBackButton = true,
}) {
  return AppBar(
    backgroundColor: AppColors.background,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
    centerTitle: true,
    automaticallyImplyLeading: false,
    leadingWidth: showBackButton ? 58.w : 0,
    leading: showBackButton
        ? Padding(
            padding: EdgeInsets.only(left: 14.w),
            child: Center(child: AppBackIconButton(onTap: onBackTap)),
          )
        : null,
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 17.sp,
        fontWeight: FontWeight.w700,
      ),
    ),
    actions: actions,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(
        height: 1,
        color: AppColors.border.withValues(alpha: 0.3),
      ),
    ),
  );
}
