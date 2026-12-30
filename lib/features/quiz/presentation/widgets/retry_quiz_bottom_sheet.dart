import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_session_config.dart';

typedef RetryConfirmCallback = void Function(
  QuizGenerationMode mode,
  QuizDifficulty difficulty,
);

class RetryQuizBottomSheet extends StatefulWidget {
  final QuizDifficulty currentDifficulty;
  final int? lastScore;
  final RetryConfirmCallback onConfirm;

  const RetryQuizBottomSheet({
    super.key,
    required this.currentDifficulty,
    required this.onConfirm,
    this.lastScore,
  });

  static Future<void> show(
    BuildContext context, {
    required QuizDifficulty currentDifficulty,
    required RetryConfirmCallback onConfirm,
    int? lastScore,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => RetryQuizBottomSheet(
        currentDifficulty: currentDifficulty,
        lastScore: lastScore,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<RetryQuizBottomSheet> createState() => _RetryQuizBottomSheetState();
}

class _RetryQuizBottomSheetState extends State<RetryQuizBottomSheet> {
  QuizGenerationMode _selectedMode = QuizGenerationMode.sameQuestions;
  late QuizDifficulty _selectedDifficulty;

  @override
  void initState() {
    super.initState();
    _selectedDifficulty = widget.currentDifficulty;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20.w,
        14.h,
        20.w,
        MediaQuery.of(context).viewInsets.bottom + 24.h,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Text(
                LocaleKeys.quizRetryQuiz.tr(),
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 19.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (widget.lastScore != null)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    LocaleKeys.quizLastScore.tr(
                      namedArgs: {'score': widget.lastScore!.trNum(context)},
                    ),
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            LocaleKeys.quizRetryQuizDesc.tr(),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.sp),
          ),
          SizedBox(height: 16.h),

          Text(
            LocaleKeys.quizQuestionSet.tr(),
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8.h),

          _ModeOptionTile(
            icon: Icons.repeat_rounded,
            title: LocaleKeys.quizRetrySameQuestions.tr(),
            subtitle: LocaleKeys.quizRetrySameQuestionsDesc.tr(),
            isSelected: _selectedMode == QuizGenerationMode.sameQuestions,
            onTap: () => setState(
              () => _selectedMode = QuizGenerationMode.sameQuestions,
            ),
          ),
          SizedBox(height: 8.h),
          _ModeOptionTile(
            icon: Icons.auto_awesome_rounded,
            title: LocaleKeys.quizGenerateNewQuestions.tr(),
            subtitle: LocaleKeys.quizGenerateNewQuestionsDesc.tr(),
            isSelected: _selectedMode == QuizGenerationMode.newQuestions,
            onTap: () =>
                setState(() => _selectedMode = QuizGenerationMode.newQuestions),
          ),

          SizedBox(height: 16.h),
          Text(
            LocaleKeys.quizDifficultyLevel.tr(),
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8.h),

          Row(
            children: QuizDifficulty.values.map((diff) {
              final isSelected = _selectedDifficulty == diff;
              final (label, color) = switch (diff) {
                QuizDifficulty.easy => (
                  LocaleKeys.quizDiffEasy.tr(),
                  AppColors.success,
                ),
                QuizDifficulty.medium => (
                  LocaleKeys.quizDiffMedium.tr(),
                  AppColors.tertiaryLight,
                ),
                QuizDifficulty.hard => (
                  LocaleKeys.quizDiffHard.tr(),
                  AppColors.error,
                ),
              };

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w),
                  child: InkWell(
                    onTap: () => setState(() => _selectedDifficulty = diff),
                    borderRadius: BorderRadius.circular(12.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 11.h),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color.withValues(alpha: 0.16)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isSelected
                              ? color
                              : AppColors.border.withValues(alpha: 0.5),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: isSelected ? color : AppColors.textSecondary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 20.h),

          SizedBox(
            width: double.infinity,
            height: 50.h,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConstants.pillRadius),
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppConstants.pillRadius),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onConfirm(_selectedMode, _selectedDifficulty);
                  },
                  child: Center(
                    child: Text(
                      _selectedMode == QuizGenerationMode.newQuestions
                          ? LocaleKeys.quizGenerateAndConfigureRetry.tr()
                          : LocaleKeys.quizContinueToSetup.tr(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.all(13.w),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.16)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryLight
                : AppColors.border.withValues(alpha: 0.55),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppColors.primaryLight
                  : AppColors.textSecondary,
              size: 22.sp,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected ? AppColors.primaryLight : AppColors.textMuted,
              size: 19.sp,
            ),
          ],
        ),
      ),
    );
  }
}
