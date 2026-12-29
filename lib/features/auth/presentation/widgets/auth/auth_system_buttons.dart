import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/di/service_locator.dart';
import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/state/app_settings_cubit.dart';
import '../../../../../core/theme/app_colors.dart';

/// Compact theme + language switchers shown at the top of the auth pages.
class AuthSystemButtons extends StatelessWidget {
  const AuthSystemButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      bloc: getIt<AppSettingsCubit>(),
      builder: (context, settings) {
        final isDark = settings.isDark;
        final isArabic = context.locale.languageCode == 'ar';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SystemButton(
              icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              tooltip: isDark
                  ? LocaleKeys.authLightMode.tr()
                  : LocaleKeys.authDarkMode.tr(),
              onTap: () => getIt<AppSettingsCubit>().setDarkTheme(!isDark),
            ),
            SizedBox(width: 8.w),
            _SystemButton(
              icon: Icons.translate_rounded,
              tooltip: isArabic
                  ? LocaleKeys.authSwitchToEnglish.tr()
                  : LocaleKeys.authSwitchToArabic.tr(),
              label: isArabic ? 'EN' : 'عربي',
              onTap: () => context.setLocale(Locale(isArabic ? 'en' : 'ar')),
            ),
          ],
        );
      },
    );
  }
}

class _SystemButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String? label;
  final VoidCallback onTap;

  const _SystemButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: label != null ? 12.w : 10.w,
              vertical: 8.h,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17.sp, color: AppColors.primaryLight),
                if (label != null) ...[
                  SizedBox(width: 6.w),
                  Text(
                    label!,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
