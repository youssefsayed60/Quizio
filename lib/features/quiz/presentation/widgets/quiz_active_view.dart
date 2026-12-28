import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/gradient_progress_bar.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../bloc/quiz_session_bloc.dart';
import '../bloc/quiz_session_event.dart';
import '../bloc/quiz_session_state.dart';

class QuizActiveView extends StatefulWidget {
  final QuizSessionState state;

  const QuizActiveView({super.key, required this.state});

  @override
  State<QuizActiveView> createState() => _QuizActiveViewState();
}

class _QuizActiveViewState extends State<QuizActiveView> {
  final TextEditingController _fillBlankController = TextEditingController();
  String? _lastQuestionId;

  @override
  void dispose() {
    _fillBlankController.dispose();
    super.dispose();
  }

  void _syncFillBlankText(
    QuizQuestionModel? question,
    QuestionAnswerDraft? draft,
  ) {
    if (question == null) return;
    if (_lastQuestionId != question.id) {
      _lastQuestionId = question.id;
      _fillBlankController.text = draft?.selectedAnswerText ?? '';
    }
  }

  String _formatTimer(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final bloc = context.read<QuizSessionBloc>();
    final question = state.currentQuestion;
    final draft = state.currentDraft;

    _syncFillBlankText(question, draft);

    if (question == null) {
      return QuizPhaseShimmerView(
        title: LocaleKeys.quizLoadingQuestion.tr(),
        subtitle: LocaleKeys.quizPreparingSession.tr(),
        icon: Icons.quiz_outlined,
      );
    }

    final totalCount = state.quiz.questionCount;
    final progress = totalCount > 0
        ? (state.currentQuestionIndex + 1) / totalCount
        : 0.0;
    final isLowTime = state.remainingSeconds <= 10;
    final isCriticalTime = state.remainingSeconds <= 5;
    final showImmediateOutcome =
        state.sessionConfig.isImmediateFeedback &&
        draft != null &&
        draft.isSubmitted;
    final topicLabel =
        (question.topicTag != null && question.topicTag!.trim().isNotEmpty)
        ? question.topicTag!.trim()
        : state.quiz.knowledgeDomain;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar matching Image 2
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => _confirmExit(context),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                        size: 22.sp,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            LocaleKeys.quizQuestionProgress.tr(
                              namedArgs: {
                                'current': (state.currentQuestionIndex + 1)
                                    .trNum(context),
                                'total': totalCount.trNum(context),
                              },
                            ),
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14.5.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            state.quiz.knowledgeDomain.isNotEmpty
                                ? state.quiz.knowledgeDomain.trNum(context)
                                : state.quiz.title.trNum(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: EdgeInsets.symmetric(
                        horizontal: 11.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: isCriticalTime
                            ? AppColors.error.withValues(alpha: 0.22)
                            : isLowTime
                            ? AppColors.tertiary.withValues(alpha: 0.2)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isCriticalTime
                              ? AppColors.error
                              : isLowTime
                              ? AppColors.tertiaryLight
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 14.sp,
                            color: isCriticalTime
                                ? AppColors.error
                                : isLowTime
                                ? AppColors.tertiaryLight
                                : AppColors.textSecondary,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            _formatTimer(state.remainingSeconds).trNum(context),
                            style: TextStyle(
                              color: isCriticalTime
                                  ? AppColors.error
                                  : isLowTime
                                  ? AppColors.tertiaryLight
                                  : AppColors.textPrimary,
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Progress bar right below header
              GradientProgressBar(
                progress: progress,
                height: 4.h,
                borderRadius: BorderRadius.circular(0),
              ),

              // Scrollable Question Body
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 20.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (topicLabel.isNotEmpty) ...[
                        Text(
                          topicLabel.trNum(context),
                          style: TextStyle(
                            color: AppColors.primaryLight,
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8.h),
                      ],

                      Text(
                        question.question.trNum(context),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 19.sp,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      SizedBox(height: 22.h),

                      // Answer Choices
                      if (question.type != QuizQuestionType.fillInBlank &&
                          question.options.isNotEmpty)
                        ...question.options.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final optionText = entry.value;
                          final isSelected = draft?.selectedOptionIndex == idx;
                          final isCorrectOption =
                              idx == question.correctOptionIndex;

                          return Padding(
                            padding: EdgeInsets.only(bottom: 12.h),
                            child: _AnswerOptionCard(
                              letter: String.fromCharCode(65 + idx),
                              text: optionText.trNum(context),
                              isSelected: isSelected,
                              isCorrectOption: isCorrectOption,
                              showImmediateOutcome: showImmediateOutcome,
                              isLocked: state.isCurrentQuestionLocked,
                              onTap: () => bloc.add(SelectOptionRequested(idx)),
                            ),
                          );
                        })
                      else
                        _FillInBlankAnswerBox(
                          controller: _fillBlankController,
                          isLocked: state.isCurrentQuestionLocked,
                          showImmediateOutcome: showImmediateOutcome,
                          isCorrect: draft?.isCorrect ?? false,
                          correctAnswer: question.correctAnswer.trNum(context),
                          onSubmit: () => bloc.add(
                            SubmitFillInBlankRequested(
                              _fillBlankController.text,
                            ),
                          ),
                        ),

                      // AI Hint Section (only if enabled)
                      if (state.sessionConfig.enableAiHints) ...[
                        SizedBox(height: 8.h),
                        _AiHintSection(
                          hintText: state.currentHint?.trNum(context),
                          isLoading: state.isLoadingHint,
                          isQuestionAnswered: showImmediateOutcome,
                          onRequestHint: () =>
                              bloc.add(const RequestAiHintRequested()),
                        ),
                      ],

                      // Immediate Feedback + Explanation Card
                      if (showImmediateOutcome) ...[
                        SizedBox(height: 16.h),
                        _ImmediateFeedbackCard(
                          isCorrect: draft.isCorrect,
                          timedOut: draft.timedOut,
                          correctAnswer: question.correctAnswer.trNum(context),
                          explanation: question.explanation.trNum(context),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Previous / Next Question navigation bar (matching Image 2)
              Container(
                padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 16.h),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  border: Border(
                    top: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48.h,
                        child: OutlinedButton.icon(
                          onPressed: state.currentQuestionIndex > 0
                              ? () =>
                                    bloc.add(const PreviousQuestionRequested())
                              : null,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            disabledBackgroundColor: AppColors.surface
                                .withValues(alpha: 0.4),
                            side: BorderSide(
                              color: AppColors.border.withValues(alpha: 0.6),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppConstants.pillRadius,
                              ),
                            ),
                          ),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            size: 18.sp,
                            color: state.currentQuestionIndex > 0
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                          ),
                          label: Text(
                            LocaleKeys.quizPrevious.tr(),
                            style: TextStyle(
                              color: state.currentQuestionIndex > 0
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48.h,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppConstants.pillRadius,
                            ),
                            gradient:
                                (state.isLastQuestion ||
                                    draft?.hasAnswer == true)
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.secondary,
                                    ],
                                  )
                                : LinearGradient(
                                    colors: [
                                      AppColors.surface.withValues(alpha: 0.5),
                                      AppColors.surface.withValues(alpha: 0.5),
                                    ],
                                  ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                AppConstants.pillRadius,
                              ),
                              onTap:
                                  (state.isLastQuestion ||
                                      draft?.hasAnswer == true)
                                  ? () => bloc.add(
                                      state.isLastQuestion
                                          ? const FinishQuizRequested()
                                          : const NextQuestionRequested(),
                                    )
                                  : null,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    state.isLastQuestion
                                        ? LocaleKeys.quizFinishQuiz.tr()
                                        : LocaleKeys.quizNextQuestion.tr(),
                                    style: TextStyle(
                                      color:
                                          (state.isLastQuestion ||
                                              draft?.hasAnswer == true)
                                          ? Colors.white
                                          : AppColors.textMuted,
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Icon(
                                    state.isLastQuestion
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.arrow_forward_rounded,
                                    color:
                                        (state.isLastQuestion ||
                                            draft?.hasAnswer == true)
                                        ? Colors.white
                                        : AppColors.textMuted,
                                    size: 18.sp,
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
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final shouldLeave = await AppDialogs.showConfirm(
      context,
      title: LocaleKeys.quizExitQuizTitle.tr(),
      message: LocaleKeys.quizExitQuizDesc.tr(),
      confirmLabel: LocaleKeys.quizExitQuiz.tr(),
      cancelLabel: LocaleKeys.quizStay.tr(),
      icon: Icons.exit_to_app_rounded,
      isDestructive: true,
    );

    if (shouldLeave && context.mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _AnswerOptionCard extends StatelessWidget {
  final String letter;
  final String text;
  final bool isSelected;
  final bool isCorrectOption;
  final bool showImmediateOutcome;
  final bool isLocked;
  final VoidCallback onTap;

  const _AnswerOptionCard({
    required this.letter,
    required this.text,
    required this.isSelected,
    required this.isCorrectOption,
    required this.showImmediateOutcome,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color borderColor = AppColors.border.withValues(alpha: 0.65);
    Color fillColor = AppColors.surfaceCard;
    Color badgeColor = AppColors.surface;
    Color badgeTextColor = AppColors.textSecondary;
    Widget? trailingIcon;

    if (showImmediateOutcome) {
      if (isCorrectOption) {
        borderColor = AppColors.success;
        fillColor = AppColors.success.withValues(alpha: 0.14);
        badgeColor = AppColors.success;
        badgeTextColor = Colors.white;
        trailingIcon = Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 20.sp,
        );
      } else if (isSelected && !isCorrectOption) {
        borderColor = AppColors.error;
        fillColor = AppColors.error.withValues(alpha: 0.14);
        badgeColor = AppColors.error;
        badgeTextColor = Colors.white;
        trailingIcon = Icon(
          Icons.cancel_rounded,
          color: AppColors.error,
          size: 20.sp,
        );
      }
    } else if (isSelected) {
      borderColor = AppColors.primaryLight;
      fillColor = AppColors.primary.withValues(alpha: 0.18);
      badgeColor = AppColors.primaryContainer;
      badgeTextColor = AppColors.background;
      trailingIcon = Icon(
        Icons.check_circle_rounded,
        color: AppColors.primaryContainer,
        size: 20.sp,
      );
    }

    return InkWell(
      onTap: isLocked ? null : onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: borderColor,
            width: (isSelected || (showImmediateOutcome && isCorrectOption))
                ? 1.6
                : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30.w,
              height: 30.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeColor,
              ),
              child: Center(
                child: Text(
                  letter,
                  style: TextStyle(
                    color: badgeTextColor,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14.sp,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ),
            if (trailingIcon != null) ...[SizedBox(width: 10.w), trailingIcon],
          ],
        ),
      ),
    );
  }
}

class _FillInBlankAnswerBox extends StatelessWidget {
  final TextEditingController controller;
  final bool isLocked;
  final bool showImmediateOutcome;
  final bool isCorrect;
  final String correctAnswer;
  final VoidCallback onSubmit;

  const _FillInBlankAnswerBox({
    required this.controller,
    required this.isLocked,
    required this.showImmediateOutcome,
    required this.isCorrect,
    required this.correctAnswer,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = showImmediateOutcome
        ? (isCorrect ? AppColors.success : AppColors.error)
        : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          enabled: !isLocked,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: LocaleKeys.quizTypeAnswerHint.tr(),
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14.sp),
            filled: true,
            fillColor: AppColors.surfaceCard,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: const BorderSide(
                color: AppColors.primaryLight,
                width: 1.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: borderColor, width: 1.5),
            ),
          ),
          onSubmitted: isLocked ? null : (_) => onSubmit(),
        ),
        if (!isLocked) ...[
          SizedBox(height: 10.h),
          ElevatedButton.icon(
            onPressed: onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: EdgeInsets.symmetric(vertical: 12.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            icon: const Icon(Icons.check_rounded, color: Colors.white),
            label: Text(
              LocaleKeys.quizSubmitAnswer.tr(),
              style: TextStyle(
                color: Colors.white,
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AiHintSection extends StatelessWidget {
  final String? hintText;
  final bool isLoading;
  final bool isQuestionAnswered;
  final VoidCallback onRequestHint;

  const _AiHintSection({
    required this.hintText,
    required this.isLoading,
    required this.isQuestionAnswered,
    required this.onRequestHint,
  });

  @override
  Widget build(BuildContext context) {
    if (hintText != null && hintText!.isNotEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: AppColors.tertiary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.tertiaryLight.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.tertiaryLight,
              size: 18.sp,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LocaleKeys.quizAiHint.tr(),
                    style: TextStyle(
                      color: AppColors.tertiaryLight,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    hintText!,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.sp,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (isQuestionAnswered) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: isLoading ? null : onRequestHint,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          side: BorderSide(
            color: AppColors.tertiaryLight.withValues(alpha: 0.45),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        ),
        icon: isLoading
            ? SizedBox(
                width: 14.w,
                height: 14.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.tertiaryLight,
                ),
              )
            : Icon(
                Icons.lightbulb_outline_rounded,
                color: AppColors.tertiaryLight,
                size: 16.sp,
              ),
        label: Text(
          isLoading
              ? LocaleKeys.quizGeneratingHint.tr()
              : LocaleKeys.quizRequestAiHint.tr(),
          style: TextStyle(
            color: AppColors.tertiaryLight,
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ImmediateFeedbackCard extends StatelessWidget {
  final bool isCorrect;
  final bool timedOut;
  final String correctAnswer;
  final String explanation;

  const _ImmediateFeedbackCard({
    required this.isCorrect,
    required this.timedOut,
    required this.correctAnswer,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = timedOut
        ? AppColors.tertiaryLight
        : (isCorrect ? AppColors.success : AppColors.error);
    final statusLabel = timedOut
        ? LocaleKeys.quizTimesUp.tr()
        : (isCorrect
              ? LocaleKeys.quizCorrectAnswerExclamation.tr()
              : LocaleKeys.quizIncorrectAnswer.tr());
    final statusIcon = timedOut
        ? Icons.timer_off_outlined
        : (isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: statusColor.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: 19.sp),
              SizedBox(width: 8.w),
              Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!isCorrect && correctAnswer.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                LocaleKeys.quizCorrectAnswerLabel.tr(
                  namedArgs: {'answer': correctAnswer.trNum(context)},
                ),
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (explanation.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              LocaleKeys.quizExplanation.tr(),
              style: TextStyle(
                color: AppColors.primaryLight,
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              explanation.trNum(context),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.sp,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
