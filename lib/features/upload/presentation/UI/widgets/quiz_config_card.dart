import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/app_number_formatter.dart';
import '../../../data/models/quiz_config_model.dart';

class QuizConfigCard extends StatelessWidget {
  final QuizConfigModel config;
  final int estimatedMinutes;
  final ValueChanged<int> onQuestionCountChanged;
  final ValueChanged<QuizDifficulty> onDifficultyChanged;
  final ValueChanged<QuizQuestionType> onQuestionTypeToggled;
  final ValueChanged<bool>? onPublicToggled;

  const QuizConfigCard({
    super.key,
    required this.config,
    required this.estimatedMinutes,
    required this.onQuestionCountChanged,
    required this.onDifficultyChanged,
    required this.onQuestionTypeToggled,
    this.onPublicToggled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleKeys.uploadQuizConfigHeader.tr(),
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                Icons.tune_rounded,
                size: 18.sp,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleKeys.uploadQuestionQuantity.tr(),
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                LocaleKeys.uploadQuestionsTimeEstimate.tr(
                  namedArgs: {
                    'count': config.questionCount.trNum(context),
                    'mins': estimatedMinutes.trNum(context),
                  },
                ),
                style: TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              for (final count in QuizConfigModel.presetQuestionCounts)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3.w),
                    child: InkWell(
                      onTap: () => onQuestionCountChanged(count),
                      borderRadius: BorderRadius.circular(8.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        decoration: BoxDecoration(
                          color: config.questionCount == count
                              ? AppColors.primaryLight
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: config.questionCount == count
                                ? AppColors.primaryLight
                                : AppColors.border.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            count.trNum(context),
                            style: TextStyle(
                              color: config.questionCount == count
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontSize: 13.sp,
                              fontWeight: config.questionCount == count
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 16.h),
          Text(
            LocaleKeys.uploadTargetRigor.tr(),
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              for (final diff in QuizDifficulty.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3.w),
                    child: InkWell(
                      onTap: () => onDifficultyChanged(diff),
                      borderRadius: BorderRadius.circular(8.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        decoration: BoxDecoration(
                          color: config.difficulty == diff
                              ? AppColors.surface
                              : AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: config.difficulty == diff
                                ? AppColors.tertiary
                                : AppColors.border.withValues(alpha: 0.5),
                            width: config.difficulty == diff ? 1.5 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _getDifficultyLabel(diff),
                            style: TextStyle(
                              color: config.difficulty == diff
                                  ? AppColors.tertiary
                                  : AppColors.textSecondary,
                              fontSize: 12.sp,
                              fontWeight: config.difficulty == diff
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 16.h),
          Text(
            LocaleKeys.uploadQuestionArchetypes.tr(),
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8.h),
          ArchetypeOptionTile(
            type: QuizQuestionType.multipleChoice,
            titleKey: LocaleKeys.uploadArchetypeMcq,
            badgeKey: LocaleKeys.uploadBadgePrimary,
            badgeColor: AppColors.primaryLight.withValues(alpha: 0.25),
            badgeTextColor: AppColors.primaryLight,
            isSelected: config.questionTypes.contains(
              QuizQuestionType.multipleChoice,
            ),
            onTap: () => onQuestionTypeToggled(QuizQuestionType.multipleChoice),
          ),
          SizedBox(height: 6.h),
          ArchetypeOptionTile(
            type: QuizQuestionType.trueFalse,
            titleKey: LocaleKeys.uploadArchetypeTf,
            badgeKey: LocaleKeys.uploadBadgeIncluded,
            badgeColor: AppColors.secondary.withValues(alpha: 0.25),
            badgeTextColor: AppColors.secondaryLight,
            isSelected: config.questionTypes.contains(
              QuizQuestionType.trueFalse,
            ),
            onTap: () => onQuestionTypeToggled(QuizQuestionType.trueFalse),
          ),
          SizedBox(height: 6.h),
          ArchetypeOptionTile(
            type: QuizQuestionType.fillInBlank,
            titleKey: LocaleKeys.uploadArchetypeFitb,
            badgeKey: LocaleKeys.uploadBadgeOptional,
            badgeColor: AppColors.surface,
            badgeTextColor: AppColors.textMuted,
            isSelected: config.questionTypes.contains(
              QuizQuestionType.fillInBlank,
            ),
            onTap: () => onQuestionTypeToggled(QuizQuestionType.fillInBlank),
          ),
          if (onPublicToggled != null) ...[
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: config.isPublic
                      ? AppColors.success.withValues(alpha: 0.55)
                      : AppColors.border.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.public_rounded,
                      color: AppColors.success,
                      size: 18.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.uploadMakePublicTitle.tr(),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          LocaleKeys.uploadMakePublicSubtitle.tr(),
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.sp,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Switch.adaptive(
                    value: config.isPublic,
                    activeThumbColor: AppColors.success,
                    activeTrackColor: AppColors.success.withValues(alpha: 0.45),
                    onChanged: onPublicToggled,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getDifficultyLabel(QuizDifficulty diff) => switch (diff) {
    QuizDifficulty.easy => LocaleKeys.uploadRigorEasy.tr(),
    QuizDifficulty.medium => LocaleKeys.uploadRigorMedium.tr(),
    QuizDifficulty.hard => LocaleKeys.uploadRigorHard.tr(),
  };
}

class ArchetypeOptionTile extends StatelessWidget {
  final QuizQuestionType type;
  final String titleKey;
  final String badgeKey;
  final Color badgeColor;
  final Color badgeTextColor;
  final bool isSelected;
  final VoidCallback onTap;

  const ArchetypeOptionTile({
    super.key,
    required this.type,
    required this.titleKey,
    required this.badgeKey,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryLight.withValues(alpha: 0.6)
                : AppColors.border.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18.sp,
              color: isSelected
                  ? AppColors.primaryLight
                  : AppColors.textSecondary,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                titleKey.tr(),
                style: TextStyle(
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                badgeKey.tr(),
                style: TextStyle(
                  color: badgeTextColor,
                  fontSize: 9.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
