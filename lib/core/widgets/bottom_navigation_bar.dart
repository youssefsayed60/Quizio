import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/app_constants.dart';
import '../di/service_locator.dart';
import '../localization/locale_keys.dart';
import '../theme/app_colors.dart';
import '../../features/home/bloc/home_bloc.dart';
import '../../features/home/widgets/crossed_swords_icon.dart';

class AppBottomNavigationBar extends StatelessWidget {
  final int? currentIndex;
  final ValueChanged<int> onTap;
  final bool? isSchool;

  const AppBottomNavigationBar({
    super.key,
    this.currentIndex,
    required this.onTap,
    this.isSchool,
  });

  bool? _resolveIsSchool() {
    if (isSchool != null) return isSchool;
    try {
      if (getIt.isRegistered<HomeBloc>()) {
        return getIt<HomeBloc>().state.data?.stats.isSchool;
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final resolvedIsSchool = _resolveIsSchool();
    final communityLabel = switch (resolvedIsSchool) {
      true => LocaleKeys.navSchool.tr(),
      false => LocaleKeys.navUniversity.tr(),
      null => LocaleKeys.navCommunity.tr(),
    };

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(
          top: BorderSide(
            color: AppColors.border.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                label: LocaleKeys.navHome.tr(),
                isSelected: currentIndex == 0,
                icon: Icon(
                  currentIndex == 0
                      ? Icons.home_rounded
                      : Icons.home_outlined,
                  size: 22.sp,
                  color: currentIndex == 0
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,
                ),
                onTap: () => onTap(0),
              ),
              _NavItem(
                label: LocaleKeys.navLibrary.tr(),
                isSelected: currentIndex == 1,
                icon: Icon(
                  Icons.menu_book_rounded,
                  size: 21.sp,
                  color: currentIndex == 1
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,
                ),
                onTap: () => onTap(1),
              ),
              _NavItem(
                label: LocaleKeys.navArena.tr(),
                isSelected: currentIndex == 2,
                badgeText: LocaleKeys.hotBadge.tr(),
                icon: CrossedSwordsIcon(
                  size: 20.sp,
                  color: currentIndex == 2
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,
                ),
                onTap: () => onTap(2),
              ),
              _NavItem(
                label: communityLabel,
                isSelected: currentIndex == 3,
                icon: Icon(
                  currentIndex == 3
                      ? Icons.groups_rounded
                      : Icons.groups_outlined,
                  size: 22.sp,
                  color: currentIndex == 3
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,
                ),
                onTap: () => onTap(3),
              ),
              _NavItem(
                label: LocaleKeys.navProfile.tr(),
                isSelected: currentIndex == 4,
                icon: Icon(
                  Icons.person_outline_rounded,
                  size: 22.sp,
                  color: currentIndex == 4
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,
                ),
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final Widget icon;
  final bool isSelected;
  final String? badgeText;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isSelected ? AppColors.primaryLight : AppColors.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  icon,
                  if (badgeText != null)
                    PositionedDirectional(
                      top: -6.h,
                      end: -14.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 5.w,
                          vertical: 1.5.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(
                            AppConstants.pillRadius,
                          ),
                        ),
                        child: Text(
                          badgeText!,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontSize: 8.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.0,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 4.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 10.5.sp,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
