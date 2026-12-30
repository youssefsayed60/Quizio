import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../profile/widgets/profile_avatar_image.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_session_config.dart';
import '../bloc/quiz_session_bloc.dart';
import '../bloc/quiz_session_event.dart';
import '../bloc/quiz_session_state.dart';

class QuizSetupView extends StatelessWidget {
  final QuizSessionState state;

  const QuizSetupView({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<QuizSessionBloc>();
    final quiz = state.quiz;
    final config = state.sessionConfig;
    final timerMode = config.timerMode;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.quizQuizSetup.tr(),
              showBackButton: true,
              onBackTap: Navigator.of(context).maybePop,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppConstants.horizontalPadding.w,
                  8.h,
                  AppConstants.horizontalPadding.w,
                  24.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _QuizSummaryHeaderCard(
                      title: quiz.title.trNum(context),
                      domain: quiz.knowledgeDomain.trNum(context),
                      sourceFileName: quiz.sourceFileName.trNum(context),
                      totalQuestions: quiz.questionCount,
                      difficulty: state.activeDifficulty,
                      attemptNumber: state.attemptNumber,
                      generationMode: config.generationMode,
                      isPublic: quiz.isPublic,
                      isOwner: state.isOwner,
                      ownerName: quiz.ownerName,
                      ownerPhotoUrl: quiz.ownerPhotoUrl,
                      ownerXp: quiz.ownerXp,
                    ),
                    SizedBox(height: 18.h),

                    // Mandatory Timer Configuration
                    Row(
                      children: [
                        Text(
                          LocaleKeys.quizTimerMode.tr(),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (timerMode == null
                                        ? AppColors.error
                                        : AppColors.primaryLight)
                                    .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color:
                                  (timerMode == null
                                          ? AppColors.error
                                          : AppColors.primaryLight)
                                      .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            timerMode == null
                                ? LocaleKeys.quizMandatory.tr()
                                : LocaleKeys.quizConfigured.tr(),
                            style: TextStyle(
                              color: timerMode == null
                                  ? AppColors.error
                                  : AppColors.primaryLight,
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      LocaleKeys.quizTimerModeDesc.tr(),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                      ),
                    ),
                    SizedBox(height: 12.h),

                    Row(
                      children: [
                        Expanded(
                          child: _TimerModeOptionCard(
                            icon: Icons.timer_outlined,
                            title: LocaleKeys.quizTotalQuizTime.tr(),
                            subtitle: LocaleKeys.quizTotalTimeSubtitle.tr(
                              namedArgs: {
                                'mins': config.totalTimeMinutes.trNum(context),
                              },
                            ),
                            isSelected: timerMode == QuizTimerMode.totalQuiz,
                            onTap: () => bloc.add(
                              const TimerModeSelected(QuizTimerMode.totalQuiz),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: _TimerModeOptionCard(
                            icon: Icons.hourglass_bottom_rounded,
                            title: LocaleKeys.quizPerQuestion.tr(),
                            subtitle: LocaleKeys.quizPerQuestionSubtitle.tr(
                              namedArgs: {
                                'secs': config.perQuestionSeconds.trNum(
                                  context,
                                ),
                              },
                            ),
                            isSelected: timerMode == QuizTimerMode.perQuestion,
                            onTap: () => bloc.add(
                              const TimerModeSelected(
                                QuizTimerMode.perQuestion,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (timerMode == QuizTimerMode.totalQuiz) ...[
                      SizedBox(height: 12.h),
                      _DurationPresetCard(
                        label: LocaleKeys.quizSelectTotalMinutes.tr(),
                        unitSuffix: 'm',
                        presets: QuizSessionConfig.totalMinutesPresets,
                        selectedValue: config.totalTimeMinutes,
                        minValue: 1,
                        maxValue: 120,
                        onChanged: (val) => bloc.add(TotalMinutesChanged(val)),
                      ),
                    ] else if (timerMode == QuizTimerMode.perQuestion) ...[
                      SizedBox(height: 12.h),
                      _DurationPresetCard(
                        label: LocaleKeys.quizSelectSecondsPerQuestion.tr(),
                        unitSuffix: 's',
                        presets: QuizSessionConfig.perQuestionSecondsPresets,
                        selectedValue: config.perQuestionSeconds,
                        minValue: 10,
                        maxValue: 300,
                        step: 5,
                        onChanged: (val) =>
                            bloc.add(PerQuestionSecondsChanged(val)),
                      ),
                    ],

                    SizedBox(height: 18.h),

                    // AI Hints Toggle
                    _OptionSwitchCard(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: AppColors.tertiaryLight,
                      title: LocaleKeys.quizEnableAiHints.tr(),
                      subtitle: LocaleKeys.quizEnableAiHintsDesc.tr(),
                      value: config.enableAiHints,
                      onChanged: (val) => bloc.add(AiHintsToggled(val)),
                    ),
                    SizedBox(height: 12.h),

                    // Feedback Mode Toggle
                    _OptionSwitchCard(
                      icon: Icons.fact_check_outlined,
                      iconColor: AppColors.primaryLight,
                      title: LocaleKeys.quizImmediateFeedback.tr(),
                      subtitle: config.isImmediateFeedback
                          ? LocaleKeys.quizImmediateFeedbackDesc.tr()
                          : LocaleKeys.quizExamModeDesc.tr(),
                      value: config.isImmediateFeedback,
                      onChanged: (val) => bloc.add(
                        FeedbackModeChanged(
                          val
                              ? QuizFeedbackMode.immediate
                              : QuizFeedbackMode.endOfQuiz,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Start Quiz Session CTA
            Container(
              padding: EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding.w,
                12.h,
                AppConstants.horizontalPadding.w,
                16.h,
              ),
              decoration: BoxDecoration(
                color: AppColors.background,
                border: Border(
                  top: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52.h,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      AppConstants.pillRadius,
                    ),
                    gradient: config.isValid
                        ? const LinearGradient(
                            colors: [AppColors.primary, AppColors.secondary],
                          )
                        : null,
                    color: config.isValid ? null : AppColors.surface,
                    border: Border.all(
                      color: config.isValid
                          ? AppColors.primaryLight.withValues(alpha: 0.45)
                          : AppColors.border,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        AppConstants.pillRadius,
                      ),
                      onTap: () => bloc.add(const StartQuizSessionRequested()),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            LocaleKeys.quizStartQuizSession.tr(),
                            style: TextStyle(
                              color: config.isValid
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Icon(
                            Icons.play_arrow_rounded,
                            color: config.isValid
                                ? Colors.white
                                : AppColors.textSecondary,
                            size: 22.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizSummaryHeaderCard extends StatelessWidget {
  final String title;
  final String domain;
  final String sourceFileName;
  final int totalQuestions;
  final QuizDifficulty difficulty;
  final int attemptNumber;
  final QuizGenerationMode generationMode;
  final bool isPublic;
  final bool isOwner;
  final String? ownerName;
  final String? ownerPhotoUrl;
  final int? ownerXp;

  const _QuizSummaryHeaderCard({
    required this.title,
    required this.domain,
    required this.sourceFileName,
    required this.totalQuestions,
    required this.difficulty,
    required this.attemptNumber,
    required this.generationMode,
    this.isPublic = false,
    this.isOwner = true,
    this.ownerName,
    this.ownerPhotoUrl,
    this.ownerXp,
  });

  @override
  Widget build(BuildContext context) {
    final (diffLabel, diffColor) = switch (difficulty) {
      QuizDifficulty.easy => ('Easy', AppColors.success),
      QuizDifficulty.medium => ('Medium', AppColors.tertiaryLight),
      QuizDifficulty.hard => ('Hard', AppColors.error),
    };

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              if (domain.isNotEmpty)
                _PillTag(
                  label: domain.toUpperCase(),
                  color: AppColors.primaryLight,
                ),
              _PillTag(
                label: 'Attempt #${attemptNumber.trNum(context)}',
                color: AppColors.secondaryLight,
              ),
              if (isPublic)
                _PillTag(
                  label: LocaleKeys.quizPublicBadge.tr(),
                  color: AppColors.success,
                ),
              if (generationMode == QuizGenerationMode.newQuestions)
                const _PillTag(
                  label: 'New Questions',
                  color: AppColors.success,
                ),
            ],
          ),
          if (!isOwner &&
              ownerName != null &&
              ownerName!.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 28.w,
                      height: 28.w,
                      child: ProfileAvatarImage(
                        photoUrl: ownerPhotoUrl,
                        fallback: Container(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          alignment: Alignment.center,
                          child: Text(
                            ownerName!.trim()[0].toUpperCase(),
                            style: TextStyle(
                              color: AppColors.primaryLight,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      ownerName!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (ownerXp != null)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tertiary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        LocaleKeys.communityOwnerXp.tr(
                          namedArgs: {'xp': ownerXp!.trNum(context)},
                        ),
                        style: TextStyle(
                          color: AppColors.tertiaryLight,
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(height: 12.h),
          Text(
            title,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20.sp,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          if (sourceFileName.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 14.sp,
                  color: AppColors.textMuted,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    sourceFileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: _MetricChipBox(
                  icon: Icons.help_outline_rounded,
                  label: LocaleKeys.quizQuestions.tr(),
                  value: totalQuestions.trNum(context),
                  accentColor: AppColors.primaryLight,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _MetricChipBox(
                  icon: Icons.speed_rounded,
                  label: LocaleKeys.quizDifficulty.tr(),
                  value: diffLabel,
                  accentColor: diffColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  final String label;
  final Color color;

  const _PillTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricChipBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

  const _MetricChipBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 32.w,
            height: 32.w,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: accentColor, size: 17.sp),
          ),
          SizedBox(width: 10.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: AppColors.textMuted, fontSize: 10.5.sp),
              ),
              Text(
                value,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerModeOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _TimerModeOptionCard({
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
      borderRadius: BorderRadius.circular(16.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.16)
              : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryLight
                : AppColors.border.withValues(alpha: 0.65),
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,
                  size: 22.sp,
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isSelected
                      ? AppColors.primaryLight
                      : AppColors.textMuted,
                  size: 18.sp,
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text(
              title,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              subtitle,
              style: TextStyle(
                color: isSelected
                    ? AppColors.primaryContainer
                    : AppColors.textSecondary,
                fontSize: 11.5.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationPresetCard extends StatelessWidget {
  final String label;
  final String unitSuffix;
  final List<int> presets;
  final int selectedValue;
  final int minValue;
  final int maxValue;
  final int step;
  final ValueChanged<int> onChanged;

  const _DurationPresetCard({
    required this.label,
    required this.unitSuffix,
    required this.presets,
    required this.selectedValue,
    required this.minValue,
    required this.maxValue,
    this.step = 1,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  _StepButton(
                    icon: Icons.remove_rounded,
                    onTap: selectedValue - step >= minValue
                        ? () => onChanged(selectedValue - step)
                        : null,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    child: Text(
                      '${selectedValue.trNum(context)}$unitSuffix',
                      style: TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _StepButton(
                    icon: Icons.add_rounded,
                    onTap: selectedValue + step <= maxValue
                        ? () => onChanged(selectedValue + step)
                        : null,
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: presets.map((preset) {
              final isSelected = selectedValue == preset;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3.w),
                  child: InkWell(
                    onTap: () => onChanged(preset),
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 9.h),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryLight
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryLight
                              : AppColors.border.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${preset.trNum(context)}$unitSuffix',
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontSize: 12.sp,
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
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        width: 28.w,
        height: 28.w,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(
          icon,
          size: 16.sp,
          color: onTap != null ? AppColors.textPrimary : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _OptionSwitchCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _OptionSwitchCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: value
              ? iconColor.withValues(alpha: 0.45)
              : AppColors.border.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(icon, color: iconColor, size: 20.sp),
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
                SizedBox(height: 3.h),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5.sp,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Switch.adaptive(
            value: value,
            activeThumbColor: AppColors.primaryLight,
            activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
