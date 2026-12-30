import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/quiz_session_config.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../widgets/retry_quiz_bottom_sheet.dart';

class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  final QuizRepository _repository = getIt<QuizRepository>();
  List<QuizAttemptModel> _attempts = const [];
  bool _isLoading = true;
  bool _isRegenerating = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final attempts = await _repository.getLearningHistory();
    if (mounted) {
      setState(() {
        _attempts = attempts;
        _isLoading = false;
      });
    }
  }

  Map<String, List<QuizAttemptModel>> get _attemptsBySeries {
    final map = <String, List<QuizAttemptModel>>{};
    for (final attempt in _attempts) {
      map.putIfAbsent(attempt.seriesId, () => []).add(attempt);
    }
    return map;
  }

  Future<void> _handleRetry(
    QuizAttemptModel attempt,
    QuizGenerationMode mode,
    QuizDifficulty difficulty,
  ) async {
    var baseQuiz = await _repository.getQuizById(attempt.quizId);
    baseQuiz ??= _reconstructQuizFromAttempt(attempt);

    if (mode == QuizGenerationMode.sameQuestions) {
      final nextNum = await _repository.getNextAttemptNumber(baseQuiz.seriesId);
      final retryQuiz = baseQuiz.copyWith(
        config: baseQuiz.config.copyWith(difficulty: difficulty),
      );
      if (!mounted) return;
      await AppRouter.goToQuiz(
        context,
        quiz: retryQuiz,
        attemptNumber: nextNum,
        initialConfig: const QuizSessionConfig(
          generationMode: QuizGenerationMode.sameQuestions,
        ),
      );
      _loadHistory();
      return;
    }

    setState(() => _isRegenerating = true);
    try {
      final newQuiz = await _repository.generateNewQuestionsForRetry(
        baseQuiz: baseQuiz,
        targetDifficulty: difficulty,
      );
      final nextNum = await _repository.getNextAttemptNumber(newQuiz.seriesId);
      if (!mounted) return;
      setState(() => _isRegenerating = false);
      await AppRouter.goToQuiz(
        context,
        quiz: newQuiz,
        attemptNumber: nextNum,
        initialConfig: const QuizSessionConfig(
          generationMode: QuizGenerationMode.newQuestions,
        ),
      );
      _loadHistory();
    } catch (e) {
      if (mounted) {
        setState(() => _isRegenerating = false);
        AppSnackBar.showError(
          context,
          LocaleKeys.quizCouldNotGenerateNew.tr(namedArgs: {'error': '$e'}),
        );
      }
    }
  }

  GeneratedQuizModel _reconstructQuizFromAttempt(QuizAttemptModel attempt) {
    final questions = attempt.answers
        .map(
          (a) => QuizQuestionModel(
            id: a.questionId,
            type: a.questionType,
            question: a.questionText,
            options: a.options,
            correctOptionIndex: a.correctOptionIndex,
            correctAnswer: a.correctAnswerText,
            explanation: a.explanation,
            topicTag: a.academicTopic,
            difficulty: a.difficulty,
          ),
        )
        .toList();

    return GeneratedQuizModel(
      id: attempt.quizId,
      seriesId: attempt.seriesId,
      userId: attempt.userId,
      title: attempt.quizTitle,
      knowledgeDomain: attempt.knowledgeDomain,
      sourceFileName: attempt.quizTitle,
      sourceFileSizeBytes: 0,
      sourceUnitCount: 1,
      config: QuizConfigModel(
        subjectTitle: attempt.quizTitle,
        knowledgeDomain: attempt.knowledgeDomain,
        questionCount: questions.length,
        difficulty: attempt.difficulty,
      ),
      questions: questions,
      creditsConsumed: 0,
      createdAt: attempt.completedAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _attemptsBySeries;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.quizLearningHistory.tr(),
              showBackButton: true,
              onBackTap: Navigator.of(context).maybePop,
              actions: [
                TextButton.icon(
                  onPressed: () => AppRouter.goToRevisionList(context),
                  icon: Icon(
                    Icons.bookmark_outline_rounded,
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
                IconButton(
                  tooltip: LocaleKeys.quizBackToHome.tr(),
                  onPressed: () => AppRouter.goHome(context),
                  icon: Icon(
                    Icons.home_outlined,
                    color: AppColors.textPrimary,
                    size: 21.sp,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Stack(
                children: [
                  _isLoading
                      ? const QuizCardShimmerList(itemCount: 5)
                      : _attempts.isEmpty
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.w),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 48.sp,
                                  color: AppColors.textMuted,
                                ),
                                SizedBox(height: 12.h),
                                Text(
                                  LocaleKeys.quizNoCompletedAttempts.tr(),
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15.5.sp,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  LocaleKeys.quizNoCompletedAttemptsDesc.tr(),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadHistory,
                          color: AppColors.primaryLight,
                          child: ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                              AppConstants.horizontalPadding.w,
                              8.h,
                              AppConstants.horizontalPadding.w,
                              24.h,
                            ),
                            itemCount: _attempts.length,
                            itemBuilder: (context, index) {
                              final attempt = _attempts[index];
                              final seriesAttempts =
                                  grouped[attempt.seriesId] ?? const [];
                              return Padding(
                                padding: EdgeInsets.only(bottom: 12.h),
                                child: _HistoryAttemptCard(
                                  attempt: attempt,
                                  seriesAttempts: seriesAttempts,
                                  onReviewTap: () => AppRouter.goToQuizReview(
                                    context,
                                    attempt: attempt,
                                  ),
                                  onRetryTap: () {
                                    RetryQuizBottomSheet.show(
                                      context,
                                      currentDifficulty: attempt.difficulty,
                                      lastScore: attempt.roundedScore,
                                      onConfirm: (mode, diff) =>
                                          _handleRetry(attempt, mode, diff),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                  if (_isRegenerating)
                    Positioned.fill(
                      child: QuizPhaseShimmerView(
                        title: LocaleKeys.quizGeneratingNewQuestions.tr(),
                        subtitle: LocaleKeys.quizCreatingFreshQuizDesc.tr(),
                        icon: Icons.auto_awesome_rounded,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryAttemptCard extends StatelessWidget {
  final QuizAttemptModel attempt;
  final List<QuizAttemptModel> seriesAttempts;
  final VoidCallback onReviewTap;
  final VoidCallback onRetryTap;

  const _HistoryAttemptCard({
    required this.attempt,
    required this.seriesAttempts,
    required this.onReviewTap,
    required this.onRetryTap,
  });

  @override
  Widget build(BuildContext context) {
    final scoreColor = attempt.scorePercentage >= 80
        ? AppColors.success
        : (attempt.scorePercentage >= 50
              ? AppColors.tertiaryLight
              : AppColors.error);

    final sortedSeries = List<QuizAttemptModel>.from(seriesAttempts)
      ..sort((a, b) => a.attemptNumber.compareTo(b.attemptNumber));

    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  LocaleKeys.quizAttemptNumberDiff.tr(
                    namedArgs: {
                      'number': attempt.attemptNumber.trNum(context),
                      'diff': attempt.difficulty.value.toUpperCase(),
                    },
                  ),
                  style: TextStyle(
                    color: AppColors.primaryLight,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${attempt.roundedScore.trNum(context)}%',
                style: TextStyle(
                  color: scoreColor,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            attempt.quizTitle.trNum(context),
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            LocaleKeys.quizHistoryStatLine.tr(
              namedArgs: {
                'correct': attempt.correctCount.trNum(context),
                'total': attempt.totalQuestions.trNum(context),
                'time': attempt.formattedCompletionTime.trNum(context),
                'xp': attempt.xpEarned.trNum(context),
              },
            ),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.sp),
          ),
          if (sortedSeries.length > 1) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LocaleKeys.quizAttemptComparisonRuns.tr(
                      namedArgs: {'count': sortedSeries.length.trNum(context)},
                    ),
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 4.h,
                    children: sortedSeries.map((s) {
                      final isThis = s.id == attempt.id;
                      return Text(
                        '#${s.attemptNumber.trNum(context)}: ${s.roundedScore.trNum(context)}% (${s.difficulty.value})',
                        style: TextStyle(
                          color: isThis
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          fontSize: 11.sp,
                          fontWeight: isThis
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReviewTap,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    LocaleKeys.quizReview.tr(),
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: onRetryTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    LocaleKeys.quizRetryQuiz.tr(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
