import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../home/widgets/crossed_swords_icon.dart';
import '../models/achievement_model.dart';
import '../models/user_profile_model.dart';

class AchievementsSection extends StatelessWidget {
  final UserProfileModel profile;
  final VoidCallback onViewAllTap;

  const AchievementsSection({
    super.key,
    required this.profile,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                LocaleKeys.achievements.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Flexible(
              child: AppBadge(
                label: LocaleKeys.unlockedCount.tr(
                  namedArgs: {
                    'unlocked': '${profile.unlockedAchievementsCount}',
                    'total': '${profile.totalAchievementsCount}',
                  },
                ),
                backgroundColor: AppColors.surfaceCard,
                textColor: AppColors.textSecondary,
                borderColor: AppColors.border.withValues(alpha: 0.7),
                fontSize: 10.sp,
              ),
            ),
            const Spacer(),
            InkWell(
              onTap: onViewAllTap,
              borderRadius: BorderRadius.circular(8.r),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    LocaleKeys.viewAll.tr(),
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16.sp,
                    color: AppColors.primaryLight,
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        SizedBox(
          height: 124.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: profile.achievements.length,
            separatorBuilder: (_, _) => SizedBox(width: 10.w),
            itemBuilder: (context, index) {
              return _AchievementCard(achievement: profile.achievements[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final AchievementModel achievement;

  const _AchievementCard({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleText = achievement.titleKey != null
        ? achievement.titleKey!.tr()
        : achievement.title;
    final subtitleText = achievement.subtitleKey != null
        ? achievement.subtitleKey!.tr()
        : achievement.subtitle;

    final isUnlocked = achievement.isUnlocked;
    final accentColor = switch (achievement.iconType) {
      AchievementIconType.ai => AppColors.primary,
      AchievementIconType.duel => AppColors.tertiary,
      AchievementIconType.vault => AppColors.border,
    };

    return Container(
      width: 132.w,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withValues(alpha: isUnlocked ? 1 : 0.65),
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: isUnlocked ? 0.75 : 0.45),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? accentColor.withValues(alpha: 0.24)
                      : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isUnlocked
                        ? accentColor.withValues(alpha: 0.5)
                        : AppColors.border,
                  ),
                ),
                child: Center(child: _buildIcon(isUnlocked)),
              ),
              if (isUnlocked)
                Positioned(
                  bottom: -2.h,
                  right: -2.w,
                  child: Container(
                    width: 16.w,
                    height: 16.w,
                    decoration: BoxDecoration(
                      color: AppColors.tertiaryLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surfaceCard,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 10.sp,
                      color: AppColors.background,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            titleText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelMedium?.copyWith(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: isUnlocked ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            subtitleText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10.5.sp,
              color: isUnlocked ? AppColors.textSecondary : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIcon(bool isUnlocked) {
    final color = isUnlocked ? Colors.white : AppColors.textMuted;
    return switch (achievement.iconType) {
      AchievementIconType.ai => Icon(
        Icons.smart_toy_outlined,
        size: 21.sp,
        color: isUnlocked ? AppColors.primaryContainer : AppColors.textMuted,
      ),
      AchievementIconType.duel => CrossedSwordsIcon(
        size: 19.sp,
        color: isUnlocked ? AppColors.tertiaryLight : AppColors.textMuted,
      ),
      AchievementIconType.vault => Icon(
        Icons.menu_book_outlined,
        size: 20.sp,
        color: color,
      ),
    };
  }
}
