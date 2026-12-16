import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import 'crossed_swords_icon.dart';

enum QuickActionType { upload, generateQuiz, arena }

class QuickActionsSection extends StatelessWidget {
  final ValueChanged<QuickActionType> onActionTap;

  const QuickActionsSection({
    super.key,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LocaleKeys.quickActions.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              LocaleKeys.aiPowered.tr(),
              style: textTheme.labelSmall?.copyWith(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                title: LocaleKeys.actionUploadTitle.tr(),
                subtitle: LocaleKeys.actionUploadSubtitle.tr(),
                subtitleColor: AppColors.textMuted,
                iconBgColor: AppColors.primary.withValues(alpha: 0.22),
                icon: Icon(
                  Icons.note_add_outlined,
                  color: AppColors.primaryLight,
                  size: 22.sp,
                ),
                onTap: () => onActionTap(QuickActionType.upload),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _QuickActionCard(
                title: LocaleKeys.actionGenQuizTitle.tr(),
                subtitle: LocaleKeys.actionGenQuizSubtitle.tr(),
                subtitleColor: AppColors.secondaryContainer,
                iconBgColor: AppColors.secondaryLight.withValues(alpha: 0.26),
                isHighlighted: true,
                icon: Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.textPrimary,
                  size: 22.sp,
                ),
                onTap: () => onActionTap(QuickActionType.generateQuiz),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _QuickActionCard(
                title: LocaleKeys.actionArenaTitle.tr(),
                subtitle: LocaleKeys.actionArenaSubtitle.tr(),
                subtitleColor: AppColors.tertiaryLight,
                iconBgColor: AppColors.tertiary.withValues(alpha: 0.16),
                icon: CrossedSwordsIcon(
                  size: 20.sp,
                  color: AppColors.tertiaryLight,
                ),
                onTap: () => onActionTap(QuickActionType.arena),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final Color iconBgColor;
  final Widget icon;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
    required this.iconBgColor,
    required this.icon,
    this.isHighlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: isHighlighted ? null : AppColors.surfaceCard,
            gradient: isHighlighted
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.secondary.withValues(alpha: 0.55),
                      AppColors.primary.withValues(alpha: 0.28),
                    ],
                  )
                : null,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
            border: Border.all(
              color: isHighlighted
                  ? AppColors.secondaryLight.withValues(alpha: 0.55)
                  : AppColors.border.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Center(child: icon),
              ),
              SizedBox(height: 12.h),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 11.sp,
                  color: subtitleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
