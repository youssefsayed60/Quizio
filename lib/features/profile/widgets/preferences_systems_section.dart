import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/user_profile_model.dart';

class PreferencesSystemsSection extends StatelessWidget {
  final UserProfileModel profile;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<bool> onThemeToggled;
  final ValueChanged<bool> onPushAlertsToggled;
  final VoidCallback onSignOutTap;
  final VoidCallback onDeleteAccountTap;
  final bool isDeletingAccount;
  final ValueChanged<String> onItemInfoTap;

  const PreferencesSystemsSection({
    super.key,
    required this.profile,
    required this.onLanguageChanged,
    required this.onThemeToggled,
    required this.onPushAlertsToggled,
    required this.onSignOutTap,
    required this.onDeleteAccountTap,
    required this.isDeletingAccount,
    required this.onItemInfoTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final currentLang = context.locale.languageCode.toUpperCase();
    final personaSubtitle = profile.aiPersonaSubtitleKey != null
        ? profile.aiPersonaSubtitleKey!.tr()
        : profile.aiPersonaSubtitle;
    final privacySubtitle = profile.privacySummaryKey != null
        ? profile.privacySummaryKey!.tr()
        : profile.privacySummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          LocaleKeys.preferencesAndSystems.tr(),
          style: textTheme.titleMedium?.copyWith(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: 12.h),
        _SettingsGroupCard(
          children: [
            _SettingsTile(
              icon: Icons.hub_outlined,
              iconColor: AppColors.primaryLight,
              title: LocaleKeys.aiStudyPersona.tr(),
              subtitle: personaSubtitle,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppBadge(
                    label: _difficultyLabel(profile.aiPersonaDifficulty),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    textColor: AppColors.primaryContainer,
                    borderColor: AppColors.primaryLight.withValues(alpha: 0.35),
                    fontSize: 10.sp,
                  ),
                  SizedBox(width: 6.w),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18.sp,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              onTap: () => onItemInfoTap(LocaleKeys.aiStudyPersona.tr()),
            ),
            _SettingsTile(
              icon: Icons.language_rounded,
              iconColor: AppColors.primaryLight,
              title: LocaleKeys.displayLanguage.tr(),
              subtitle: LocaleKeys.displayLanguageSubtitle.tr(),
              trailing: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.8),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currentLang,
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16.sp,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              onTap: () {
                final next = context.locale.languageCode == 'en' ? 'ar' : 'en';
                onLanguageChanged(next);
              },
            ),
            _SettingsTile(
              icon: Icons.nightlight_round,
              iconColor: AppColors.secondaryLight,
              title: LocaleKeys.themeMode.tr(),
              subtitle: profile.isDarkTheme
                  ? LocaleKeys.themeModeDarkSubtitle.tr()
                  : LocaleKeys.themeModeLightSubtitle.tr(),
              trailing: Switch(
                value: profile.isDarkTheme,
                onChanged: onThemeToggled,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
              ),
              onTap: () => onThemeToggled(!profile.isDarkTheme),
            ),
            _SettingsTile(
              icon: Icons.notifications_none_rounded,
              iconColor: AppColors.primaryLight,
              title: LocaleKeys.pushAlerts.tr(),
              subtitle: LocaleKeys.pushAlertsSubtitle.tr(),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    profile.pushAlertsEnabled
                        ? LocaleKeys.alertsAllActive.tr()
                        : LocaleKeys.alertsPaused.tr(),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: profile.pushAlertsEnabled
                          ? AppColors.primaryLight
                          : AppColors.textMuted,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18.sp,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              onTap: () => onPushAlertsToggled(!profile.pushAlertsEnabled),
            ),
            _SettingsTile(
              icon: Icons.verified_user_outlined,
              iconColor: AppColors.textSecondary,
              title: LocaleKeys.privacyVisibility.tr(),
              subtitle: privacySubtitle,
              trailing: Icon(
                Icons.chevron_right_rounded,
                size: 18.sp,
                color: AppColors.textMuted,
              ),
              onTap: () => onItemInfoTap(LocaleKeys.privacyVisibility.tr()),
            ),
          ],
        ),
        SizedBox(height: 14.h),
        _SettingsGroupCard(
          children: [
            _SettingsTile(
              icon: Icons.help_outline_rounded,
              iconColor: AppColors.textSecondary,
              title: LocaleKeys.helpCenterFaqs.tr(),
              trailing: Icon(
                Icons.open_in_new_rounded,
                size: 17.sp,
                color: AppColors.textMuted,
              ),
              onTap: () => onItemInfoTap(LocaleKeys.helpCenterFaqs.tr()),
            ),
            _SettingsTile(
              icon: Icons.admin_panel_settings_outlined,
              iconColor: AppColors.textSecondary,
              title: LocaleKeys.accountSecurityPasskeys.tr(),
              trailing: Icon(
                Icons.chevron_right_rounded,
                size: 18.sp,
                color: AppColors.textMuted,
              ),
              onTap: () =>
                  onItemInfoTap(LocaleKeys.accountSecurityPasskeys.tr()),
            ),
            _SettingsTile(
              icon: Icons.delete_forever_outlined,
              iconColor: AppColors.error,
              iconBgColor: AppColors.error.withValues(alpha: 0.14),
              title: LocaleKeys.deleteAccount.tr(),
              subtitle: LocaleKeys.deleteAccountSubtitle.tr(),
              titleColor: AppColors.error,
              trailing: isDeletingAccount
                  ? SizedBox(
                      width: 18.sp,
                      height: 18.sp,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.error,
                      ),
                    )
                  : Icon(
                      Icons.arrow_forward_rounded,
                      size: 18.sp,
                      color: AppColors.error,
                    ),
              onTap: isDeletingAccount ? () {} : onDeleteAccountTap,
            ),
            _SettingsTile(
              icon: Icons.logout_rounded,
              iconColor: AppColors.error,
              iconBgColor: AppColors.error.withValues(alpha: 0.14),
              title: LocaleKeys.signOutFromApp.tr(
                namedArgs: {'app': AppConstants.appName},
              ),
              titleColor: AppColors.error,
              trailing: Icon(
                Icons.arrow_forward_rounded,
                size: 18.sp,
                color: AppColors.error,
              ),
              onTap: onSignOutTap,
            ),
          ],
        ),
        SizedBox(height: 20.h),
        Center(
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6.w,
                    height: 6.w,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    LocaleKeys.neuralEngineOnline.tr(
                      namedArgs: {'version': AppConstants.engineVersion},
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4.h),
              Text(
                LocaleKeys.encryptedKnowledgeBase.tr(
                  namedArgs: {'app': AppConstants.appName},
                ),
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10.sp,
                  color: AppColors.textMuted.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _difficultyLabel(String raw) {
    return switch (raw.toLowerCase()) {
      'easy' => LocaleKeys.difficultyEasy.tr(),
      'medium' => LocaleKeys.difficultyMedium.tr(),
      _ => LocaleKeys.difficultyHard.tr(),
    };
  }
}

class _SettingsGroupCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroupCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.border.withValues(alpha: 0.45),
              ),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color? iconBgColor;
  final String title;
  final Color? titleColor;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    this.iconBgColor,
    required this.title,
    this.titleColor,
    this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
        child: Row(
          children: [
            Container(
              width: 34.w,
              height: 34.w,
              decoration: BoxDecoration(
                color: iconBgColor ?? AppColors.surface,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.45),
                ),
              ),
              child: Icon(icon, size: 18.sp, color: iconColor),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 11.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 8.w),
            trailing,
          ],
        ),
      ),
    );
  }
}
