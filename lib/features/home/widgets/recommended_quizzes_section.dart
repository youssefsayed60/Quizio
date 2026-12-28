import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/recommended_quiz_model.dart';

class RecommendedQuizzesSection extends StatelessWidget {
  final List<RecommendedQuizModel> quizzes;
  final ValueChanged<RecommendedQuizModel> onStartQuizTap;
  final VoidCallback? onGenerateQuizTap;

  const RecommendedQuizzesSection({
    super.key,
    required this.quizzes,
    required this.onStartQuizTap,
    this.onGenerateQuizTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 22.w,
              height: 22.w,
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_fire_department_rounded,
                size: 14.sp,
                color: AppColors.tertiaryLight,
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              LocaleKeys.recommendedForYou.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              LocaleKeys.adaptiveDifficulty.tr(),
              style: textTheme.labelSmall?.copyWith(
                fontSize: 11.5.sp,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        if (quizzes.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              children: [
                Text(
                  LocaleKeys.noRecommendations.tr(),
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5.sp,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                if (onGenerateQuizTap != null) ...[
                  SizedBox(height: 12.h),
                  OutlinedButton.icon(
                    onPressed: onGenerateQuizTap,
                    icon: Icon(Icons.auto_awesome_rounded, size: 17.sp),
                    label: Text(LocaleKeys.actionGenQuizTitle.tr()),
                  ),
                ],
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quizzes.length,
            separatorBuilder: (_, _) => SizedBox(height: 14.h),
            itemBuilder: (context, index) {
              final quiz = quizzes[index];
              return _RecommendedQuizCard(
                quiz: quiz,
                onStartTap: () => onStartQuizTap(quiz),
              );
            },
          ),
      ],
    );
  }
}

class _RecommendedQuizCard extends StatelessWidget {
  final RecommendedQuizModel quiz;
  final VoidCallback onStartTap;

  const _RecommendedQuizCard({
    required this.quiz,
    required this.onStartTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryText = quiz.categoryKey != null
        ? quiz.categoryKey!.tr()
        : quiz.category;
    final titleText = quiz.titleKey != null ? quiz.titleKey!.tr() : quiz.title;
    final descText = quiz.descriptionKey != null
        ? quiz.descriptionKey!.tr()
        : quiz.description;

    final isNeuro = quiz.iconType == QuizIconType.neuro;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppBadge(
                label: categoryText,
                backgroundColor: (isNeuro
                        ? AppColors.primary
                        : AppColors.tertiary)
                    .withValues(alpha: 0.18),
                textColor: isNeuro
                    ? AppColors.primaryContainer
                    : AppColors.tertiaryLight,
                borderColor: (isNeuro
                        ? AppColors.primaryLight
                        : AppColors.tertiary)
                    .withValues(alpha: 0.35),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
              ),
              SizedBox(width: 8.w),
              _buildDifficultyBadge(),
              const Spacer(),
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.6),
                  ),
                ),
                child: Icon(
                  isNeuro ? Icons.psychology_outlined : Icons.science_outlined,
                  size: 18.sp,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            titleText,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            descText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12.5.sp,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              _MetaItem(
                icon: Icons.access_time_rounded,
                label: LocaleKeys.minutesShort.tr(
                  namedArgs: {'minutes': '${quiz.durationMinutes}'},
                ),
              ),
              SizedBox(width: 14.w),
              _MetaItem(
                icon: Icons.help_outline_rounded,
                label: LocaleKeys.questionsShort.tr(
                  namedArgs: {'count': '${quiz.questionCount}'},
                ),
              ),
              SizedBox(width: 14.w),
              _MetaItem(
                icon: Icons.stars_rounded,
                iconColor: AppColors.tertiaryLight,
                textColor: AppColors.tertiaryLight,
                label: LocaleKeys.xpShort.tr(
                  namedArgs: {'xp': '${quiz.xpReward}'},
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          _StartQuizButton(
            isPrimary: quiz.isPrimaryCta,
            onTap: onStartTap,
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyBadge() {
    switch (quiz.difficulty) {
      case QuizDifficulty.easy:
        return AppBadge(
          label: LocaleKeys.difficultyEasy.tr(),
          backgroundColor: AppColors.success.withValues(alpha: 0.14),
          textColor: AppColors.success,
          borderColor: AppColors.success.withValues(alpha: 0.35),
          fontSize: 10.5.sp,
        );
      case QuizDifficulty.medium:
        return AppBadge(
          label: LocaleKeys.difficultyMedium.tr(),
          backgroundColor: AppColors.surface,
          textColor: AppColors.textSecondary,
          borderColor: AppColors.border,
          fontSize: 10.5.sp,
        );
      case QuizDifficulty.hard:
        return AppBadge(
          label: LocaleKeys.difficultyHard.tr(),
          backgroundColor: AppColors.error.withValues(alpha: 0.14),
          textColor: AppColors.error,
          borderColor: AppColors.error.withValues(alpha: 0.35),
          fontSize: 10.5.sp,
        );
    }
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? iconColor;
  final Color? textColor;

  const _MetaItem({
    required this.icon,
    required this.label,
    this.iconColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.sp, color: iconColor ?? AppColors.textMuted),
        SizedBox(width: 4.w),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 11.5.sp,
                color: textColor ?? AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}

class _StartQuizButton extends StatelessWidget {
  final bool isPrimary;
  final VoidCallback onTap;

  const _StartQuizButton({
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.pillRadius),
        child: Container(
          width: double.infinity,
          height: 44.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.pillRadius),
            gradient: isPrimary
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  )
                : null,
            color: isPrimary ? null : AppColors.background.withValues(alpha: 0.7),
            border: Border.all(
              color: isPrimary
                  ? AppColors.primaryLight.withValues(alpha: 0.4)
                  : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                LocaleKeys.startQuiz.tr(),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
              ),
              SizedBox(width: 6.w),
              Icon(
                Icons.play_arrow_outlined,
                size: 18.sp,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
