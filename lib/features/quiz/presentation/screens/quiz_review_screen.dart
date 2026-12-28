import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/revision_question_model.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../bloc/quiz_session_bloc.dart';
import '../bloc/quiz_session_event.dart';

enum QuizReviewFilter { all, incorrect, unanswered, correct }

class QuizReviewScreen extends StatefulWidget {
  final QuizAttemptModel attempt;
  final QuizReviewFilter initialFilter;

  const QuizReviewScreen({
    super.key,
    required this.attempt,
    this.initialFilter = QuizReviewFilter.all,
  });

  @override
  State<QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<QuizReviewScreen> {
  late QuizReviewFilter _activeFilter;
  Set<String> _revisionIds = {};
  final QuizRepository _repository = getIt<QuizRepository>();

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.initialFilter;
    _loadRevisionIds();
  }

  Future<void> _loadRevisionIds() async {
    final items = await _repository.getRevisionList();
    if (mounted) {
      setState(() {
        _revisionIds = items.map((e) => e.questionId).toSet();
      });
    }
  }

  Future<void> _toggleRevision(QuestionAttemptResult result) async {
    QuizSessionBloc? sessionBloc;
    try {
      sessionBloc = context.read<QuizSessionBloc>();
    } catch (_) {
      sessionBloc = null;
    }

    if (sessionBloc != null) {
      sessionBloc.add(ToggleRevisionQuestionRequested(result));
    } else {
      if (_revisionIds.contains(result.questionId)) {
        await _repository.removeFromRevisionList(result.questionId);
      } else {
        final uid =
            FirebaseAuth.instance.currentUser?.uid ?? widget.attempt.userId;
        await _repository.addToRevisionList(
          RevisionQuestionModel(
            id: const Uuid().v4(),
            userId: uid,
            quizId: widget.attempt.quizId,
            quizTitle: widget.attempt.quizTitle,
            knowledgeDomain: widget.attempt.knowledgeDomain,
            academicTopic: result.academicTopic,
            questionId: result.questionId,
            questionType: result.questionType,
            question: result.questionText,
            options: result.options,
            userSelectedAnswer: result.displaySelectedAnswer,
            correctOptionIndex: result.correctOptionIndex,
            correctAnswer: result.correctAnswerText,
            explanation: result.explanation,
            difficulty: result.difficulty,
            addedAt: DateTime.now(),
          ),
        );
      }
    }

    setState(() {
      if (_revisionIds.contains(result.questionId)) {
        _revisionIds.remove(result.questionId);
      } else {
        _revisionIds.add(result.questionId);
      }
    });

    if (mounted) {
      final added = _revisionIds.contains(result.questionId);
      if (added) {
        AppSnackBar.showSuccess(
          context,
          LocaleKeys.quizAddedToRevision.tr(
            namedArgs: {'topic': result.academicTopic},
          ),
        );
      } else {
        AppSnackBar.showInfo(context, LocaleKeys.quizRemovedFromRevision.tr());
      }
    }
  }

  List<QuestionAttemptResult> get _filteredAnswers {
    return switch (_activeFilter) {
      QuizReviewFilter.all => widget.attempt.answers,
      QuizReviewFilter.incorrect =>
        widget.attempt.answers.where((a) => a.isIncorrect).toList(),
      QuizReviewFilter.unanswered =>
        widget.attempt.answers.where((a) => a.isUnanswered).toList(),
      QuizReviewFilter.correct =>
        widget.attempt.answers.where((a) => a.isCorrect).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.attempt;
    final filtered = _filteredAnswers;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.quizAnswerReview.tr(),
              actions: [
                TextButton.icon(
                  onPressed: () async {
                    await AppRouter.goToRevisionList(context);
                    _loadRevisionIds();
                  },
                  icon: Icon(
                    Icons.bookmark_added_outlined,
                    color: AppColors.tertiaryLight,
                    size: 18.sp,
                  ),
                  label: Text(
                    LocaleKeys.quizRevision.tr(),
                    style: TextStyle(
                      color: AppColors.tertiaryLight,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            // Filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.horizontalPadding.w,
                vertical: 8.h,
              ),
              child: Row(
                children: [
                  _FilterChip(
                    label: LocaleKeys.quizReviewAllCount.tr(
                      namedArgs: {
                        'total': attempt.totalQuestions.trNum(context),
                      },
                    ),
                    isSelected: _activeFilter == QuizReviewFilter.all,
                    onTap: () =>
                        setState(() => _activeFilter = QuizReviewFilter.all),
                  ),
                  SizedBox(width: 8.w),
                  _FilterChip(
                    label: LocaleKeys.quizReviewIncorrectCount.tr(
                      namedArgs: {
                        'count': attempt.incorrectCount.trNum(context),
                      },
                    ),
                    isSelected: _activeFilter == QuizReviewFilter.incorrect,
                    activeColor: AppColors.error,
                    onTap: () => setState(
                      () => _activeFilter = QuizReviewFilter.incorrect,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _FilterChip(
                    label: LocaleKeys.quizReviewSkippedCount.tr(
                      namedArgs: {
                        'count': attempt.unansweredCount.trNum(context),
                      },
                    ),
                    isSelected: _activeFilter == QuizReviewFilter.unanswered,
                    activeColor: AppColors.tertiaryLight,
                    onTap: () => setState(
                      () => _activeFilter = QuizReviewFilter.unanswered,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _FilterChip(
                    label: LocaleKeys.quizReviewCorrectCount.tr(
                      namedArgs: {'count': attempt.correctCount.trNum(context)},
                    ),
                    isSelected: _activeFilter == QuizReviewFilter.correct,
                    activeColor: AppColors.success,
                    onTap: () => setState(
                      () => _activeFilter = QuizReviewFilter.correct,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: AppColors.success,
                              size: 46.sp,
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              LocaleKeys.quizNoQuestionsInCategory.tr(),
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppConstants.horizontalPadding.w,
                        8.h,
                        AppConstants.horizontalPadding.w,
                        24.h,
                      ),
                      itemCount:
                          filtered.length +
                          (attempt.weakTopics.isNotEmpty ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (attempt.weakTopics.isNotEmpty && index == 0) {
                          return Padding(
                            padding: EdgeInsets.only(bottom: 14.h),
                            child: _WeakTopicsBanner(
                              weakTopics: attempt.weakTopics,
                            ),
                          );
                        }
                        final itemIndex = attempt.weakTopics.isNotEmpty
                            ? index - 1
                            : index;
                        final item = filtered[itemIndex];
                        final originalNum = attempt.answers.indexOf(item) + 1;
                        final inRevision = _revisionIds.contains(
                          item.questionId,
                        );

                        return Padding(
                          padding: EdgeInsets.only(bottom: 14.h),
                          child: _ReviewQuestionCard(
                            questionNumber: originalNum > 0
                                ? originalNum
                                : itemIndex + 1,
                            result: item,
                            isInRevisionList: inRevision,
                            onToggleRevision: () => _toggleRevision(item),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    this.activeColor = AppColors.primaryLight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.2)
              : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? activeColor
                : AppColors.border.withValues(alpha: 0.6),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? activeColor : AppColors.textSecondary,
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _WeakTopicsBanner extends StatelessWidget {
  final Map<String, int> weakTopics;

  const _WeakTopicsBanner({required this.weakTopics});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: AppColors.tertiaryLight.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_graph_rounded,
                color: AppColors.tertiaryLight,
                size: 18.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                LocaleKeys.quizTopicsToFocusOn.tr(),
                style: TextStyle(
                  color: AppColors.tertiaryLight,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            LocaleKeys.quizWeakTopicsDesc.tr(),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5.sp),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: weakTopics.entries.map((entry) {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  LocaleKeys.quizWeakTopicMissed.tr(
                    namedArgs: {
                      'topic': entry.key,
                      'count': entry.value.trNum(context),
                    },
                  ),
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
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

class _ReviewQuestionCard extends StatelessWidget {
  final int questionNumber;
  final QuestionAttemptResult result;
  final bool isInRevisionList;
  final VoidCallback onToggleRevision;

  const _ReviewQuestionCard({
    required this.questionNumber,
    required this.result,
    required this.isInRevisionList,
    required this.onToggleRevision,
  });

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = result.isUnanswered
        ? (LocaleKeys.quizStatusSkipped.tr(), AppColors.tertiaryLight)
        : (result.isCorrect
              ? (LocaleKeys.quizStatusCorrect.tr(), AppColors.success)
              : (LocaleKeys.quizStatusIncorrect.tr(), AppColors.error));

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Question # + Academic Topic + Status
          Row(
            children: [
              Text(
                'Q${questionNumber.trNum(context)}',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    result.academicTopic.trNum(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Original Question
          Text(
            result.questionText.trNum(context),
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14.5.sp,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          SizedBox(height: 12.h),

          // User's Selected Answer
          _AnswerComparisonBox(
            label: LocaleKeys.quizYourAnswer.tr(),
            value: result.displaySelectedAnswer.trNum(context),
            color: result.isCorrect
                ? AppColors.success
                : (result.isUnanswered
                      ? AppColors.tertiaryLight
                      : AppColors.error),
          ),

          if (!result.isCorrect) ...[
            SizedBox(height: 8.h),
            _AnswerComparisonBox(
              label: LocaleKeys.quizCorrectAnswer.tr(),
              value: result.correctAnswerText.trNum(context),
              color: AppColors.success,
            ),
          ],

          if (result.explanation.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: AppColors.primaryLight,
                    size: 16.sp,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      result.explanation.trNum(context),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5.sp,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (!result.isCorrect) ...[
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onToggleRevision,
                style: OutlinedButton.styleFrom(
                  backgroundColor: isInRevisionList
                      ? AppColors.tertiary.withValues(alpha: 0.16)
                      : AppColors.surface,
                  side: BorderSide(
                    color: isInRevisionList
                        ? AppColors.tertiaryLight
                        : AppColors.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                icon: Icon(
                  isInRevisionList
                      ? Icons.bookmark_added_rounded
                      : Icons.bookmark_add_outlined,
                  color: isInRevisionList
                      ? AppColors.tertiaryLight
                      : AppColors.textPrimary,
                  size: 18.sp,
                ),
                label: Text(
                  isInRevisionList
                      ? LocaleKeys.quizSavedInRevision.tr()
                      : LocaleKeys.quizAddToRevision.tr(),
                  style: TextStyle(
                    color: isInRevisionList
                        ? AppColors.tertiaryLight
                        : AppColors.textPrimary,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnswerComparisonBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _AnswerComparisonBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
