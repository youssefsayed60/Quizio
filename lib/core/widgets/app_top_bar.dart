import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/app_constants.dart';
import '../di/service_locator.dart';
import '../localization/locale_keys.dart';
import '../navigation/app_router.dart';
import '../theme/app_colors.dart';
import '../../features/profile/repository/profile_repository.dart';

/// A shared App Bar / Header component used across Quizio screens.
/// Keeps background color solid [AppColors.background] regardless of scroll.
class AppTopBar extends StatefulWidget implements PreferredSizeWidget {
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final String? title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showProfileAction;

  const AppTopBar({
    super.key,
    this.showBackButton = false,
    this.onBackTap,
    this.title,
    this.subtitle,
    this.actions,
    this.showProfileAction = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  State<AppTopBar> createState() => _AppTopBarState();
}

class _AppTopBarState extends State<AppTopBar> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.background,
      child: Container(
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
            if (widget.showBackButton) ...[
              AppBackIconButton(onTap: widget.onBackTap),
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
                child: Image.asset(AppConstants.logoAsset, fit: BoxFit.cover),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title ?? LocaleKeys.appName.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                    Text(
                      widget.subtitle!,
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
            ...?widget.actions,
            if (widget.showProfileAction) ...[
              SizedBox(width: 8.w),
              const _ProfileAction(),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileAction extends StatefulWidget {
  const _ProfileAction();

  @override
  State<_ProfileAction> createState() => _ProfileActionState();
}

class _ProfileActionState extends State<_ProfileAction> {
  late final Future<String?> _photoFuture = _loadProfilePhoto();

  Future<String?> _loadProfilePhoto() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      final profile = await getIt<ProfileRepository>().fetchUserProfile(
        userId: user.uid,
      );
      return profile.photoUrl ?? user.photoURL;
    } catch (_) {
      try {
        return FirebaseAuth.instance.currentUser?.photoURL;
      } catch (_) {
        return null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person_outline_rounded,
      color: AppColors.textSecondary,
      size: 21.sp,
    );

    return Semantics(
      button: true,
      label: LocaleKeys.navProfile.tr(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => AppRouter.goToProfile(context),
          child: Container(
            width: 38.w,
            height: 38.w,
            padding: EdgeInsets.all(2.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.6),
              ),
            ),
            child: ClipOval(
              child: FutureBuilder<String?>(
                future: _photoFuture,
                builder: (context, snapshot) {
                  final photo = snapshot.data?.trim() ?? '';
                  if (photo.isEmpty) {
                    return ColoredBox(
                      color: AppColors.surface,
                      child: Center(child: fallback),
                    );
                  }

                  if (photo.startsWith('data:image')) {
                    final commaIndex = photo.indexOf(',');
                    if (commaIndex > 0) {
                      try {
                        return Image.memory(
                          base64Decode(photo.substring(commaIndex + 1)),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallback,
                        );
                      } catch (_) {}
                    }
                    return ColoredBox(
                      color: AppColors.surface,
                      child: Center(child: fallback),
                    );
                  }

                  return Image.network(
                    photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  );
                },
              ),
            ),
          ),
        ),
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
          border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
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
  String? subtitle,
  VoidCallback? onBackTap,
  List<Widget>? actions,
  bool showBackButton = true,
  bool showProfileAction = true,
}) {
  return AppTopBar(
    title: title,
    subtitle: subtitle,
    showBackButton: showBackButton,
    onBackTap: onBackTap,
    actions: actions,
    showProfileAction: showProfileAction,
  );
}
