import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../bloc/quiz_session_bloc.dart';
import '../bloc/quiz_session_event.dart';
import '../bloc/quiz_session_state.dart';
import '../screens/quiz_review_screen.dart';
import 'achievement_celebration_header.dart';
import 'retry_quiz_bottom_sheet.dart';

class QuizResultsView extends StatelessWidget {
  final QuizSessionState state;
  final bool isCalculating;

  const QuizResultsView({
    super.key,
    required this.state,
    this.isCalculating = false,
  });

  String _performanceBadgeLabel(double score) {
    if (score == 100) return LocaleKeys.quizBadgePerfectMastery.tr();
    if (score >= 80) return LocaleKeys.quizBadgeNeuralBenchmark.tr();
    if (score >= 50) return LocaleKeys.quizBadgeKnowledgeCheckpoint.tr();
    return LocaleKeys.quizBadgeRevisionRecommended.tr();
  }

  String _rankTierLabel(double score) {
    if (score >= 90) return LocaleKeys.quizRankTop5.tr();
    if (score >= 80) return LocaleKeys.quizRankTop15.tr();
    if (score >= 65) return LocaleKeys.quizRankTop35.tr();
    return LocaleKeys.quizRankBuilding.tr();
  }

  @override
  Widget build(BuildContext context) {
    final attempt = state.completedAttempt;
    final showShimmer = isCalculating || attempt == null;

    if (showShimmer) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) AppRouter.goHome(context);
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                AppTopBar(
                  title: LocaleKeys.quizQuizResults.tr(),
                  showBackButton: false,
                  actions: [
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
                const Expanded(child: _QuizResultsShimmerBody()),
              ],
            ),
          ),
        ),
      );
    }

    final bloc = context.read<QuizSessionBloc>();
    final priorAttempts = state.attemptHistoryForSeries
        .where((a) => a.id != attempt.id)
        .toList();
    final previousAttempt = priorAttempts.isNotEmpty
        ? priorAttempts.last
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          AppRouter.goHome(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              AppTopBar(
                title: LocaleKeys.quizQuizResults.tr(),
                actions: [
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
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppConstants.horizontalPadding.w,
                    16.h,
                    AppConstants.horizontalPadding.w,
                    28.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Hero Trophy / Achievement Animation Header (Image 1)
                      AchievementCelebrationHeader(
                        scorePercentage: attempt.scorePercentage,
                        userName: state.userName,
                        badgeLabel: _performanceBadgeLabel(
                          attempt.scorePercentage,
                        ),
                      ),
                      SizedBox(height: 16.h),

                      // 2. Main Circular Score + 2x2 Bento Stats Card (Image 1)
                      Container(
                        padding: EdgeInsets.all(20.w),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(22.r),
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Column(
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0,
                                end: (attempt.scorePercentage / 100.0).clamp(
                                  0.0,
                                  1.0,
                                ),
                              ),
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) {
                                return SizedBox(
                                  width: 152.w,
                                  height: 152.w,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 152.w,
                                        height: 152.w,
                                        child: CircularProgressIndicator(
                                          value: value,
                                          strokeWidth: 12.w,
                                          backgroundColor: AppColors.surface,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                attempt.scorePercentage >= 70
                                                    ? AppColors.primaryContainer
                                                    : (attempt.scorePercentage >=
                                                              40
                                                          ? AppColors
                                                                .tertiaryLight
                                                          : AppColors.error),
                                              ),
                                          strokeCap: StrokeCap.round,
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${((value * 100).round()).trNum(context)}%',
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 34.sp,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            LocaleKeys.quizCorrectOutOfTotal.tr(
                                              namedArgs: {
                                                'correct': attempt.correctCount
                                                    .trNum(context),
                                                'total': attempt.totalQuestions
                                                    .trNum(context),
                                              },
                                            ),
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 12.5.sp,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: 18.h),

                            // Breakdown Strip: Total, Correct, Incorrect, Unanswered
                            Row(
                              children: [
                                Expanded(
                                  child: _CountBadge(
                                    label: LocaleKeys.quizTotal.tr(),
                                    value: attempt.totalQuestions.trNum(
                                      context,
                                    ),
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: _CountBadge(
                                    label: LocaleKeys.quizCorrect.tr(),
                                    value: attempt.correctCount.trNum(context),
                                    color: AppColors.success,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: _CountBadge(
                                    label: LocaleKeys.quizIncorrect.tr(),
                                    value: attempt.incorrectCount.trNum(
                                      context,
                                    ),
                                    color: AppColors.error,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: _CountBadge(
                                    label: LocaleKeys.quizSkipped.tr(),
                                    value: attempt.unansweredCount.trNum(
                                      context,
                                    ),
                                    color: AppColors.tertiaryLight,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16.h),

                            // 2x2 Bento Stat Grid (matching Image 1)
                            Row(
                              children: [
                                Expanded(
                                  child: _ResultBentoStatTile(
                                    icon: Icons.bolt_rounded,
                                    iconColor: AppColors.tertiaryLight,
                                    label: LocaleKeys.quizXpEarnedLabel.tr(),
                                    value:
                                        '+${attempt.xpEarned.trNum(context)} XP',
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _ResultBentoStatTile(
                                    icon: Icons.timer_outlined,
                                    iconColor: AppColors.primaryLight,
                                    label: LocaleKeys.quizPace.tr(),
                                    value: attempt.formattedCompletionTime
                                        .trNum(context),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                            Row(
                              children: [
                                Expanded(
                                  child: _ResultBentoStatTile(
                                    icon: Icons.local_fire_department_rounded,
                                    iconColor: AppColors.tertiary,
                                    label: LocaleKeys.quizStreak.tr(),
                                    value:
                                        'Day ${state.currentStreakDays.trNum(context)} 🔥',
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _ResultBentoStatTile(
                                    icon: Icons.military_tech_outlined,
                                    iconColor: AppColors.secondaryLight,
                                    label: LocaleKeys.quizRank.tr(),
                                    value: _rankTierLabel(
                                      attempt.scorePercentage,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // 3. Achievement Unlocks (when applicable)
                      if (attempt.unlockedAchievements.isNotEmpty) ...[
                        SizedBox(height: 14.h),
                        _UnlockedAchievementsCard(
                          achievements: attempt.unlockedAchievements,
                        ),
                      ],

                      // 4. Attempt Comparison Card (if prior attempts exist)
                      if (previousAttempt != null) ...[
                        SizedBox(height: 14.h),
                        _AttemptComparisonCard(
                          current: attempt,
                          previous: previousAttempt,
                          allAttempts: state.attemptHistoryForSeries,
                        ),
                      ],

                      SizedBox(height: 20.h),

                      // 5. Action Buttons
                      if (attempt.incorrectCount > 0) ...[
                        SizedBox(
                          height: 50.h,
                          child: ElevatedButton.icon(
                            onPressed: () => _openReviewScreen(
                              context,
                              bloc,
                              attempt,
                              initialFilter: QuizReviewFilter.incorrect,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error.withValues(
                                alpha: 0.16,
                              ),
                              foregroundColor: AppColors.error,
                              elevation: 0,
                              side: BorderSide(
                                color: AppColors.error.withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppConstants.pillRadius,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.error_outline_rounded),
                            label: Text(
                              LocaleKeys.quizReviewMistakes.tr(
                                namedArgs: {
                                  'count': attempt.incorrectCount.trNum(
                                    context,
                                  ),
                                },
                              ),
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 10.h),
                      ],

                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48.h,
                              child: OutlinedButton.icon(
                                onPressed: () => _openReviewScreen(
                                  context,
                                  bloc,
                                  attempt,
                                  initialFilter: QuizReviewFilter.all,
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  side: BorderSide(color: AppColors.border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.pillRadius,
                                    ),
                                  ),
                                ),
                                icon: Icon(
                                  Icons.fact_check_outlined,
                                  color: AppColors.textPrimary,
                                  size: 18.sp,
                                ),
                                label: Text(
                                  LocaleKeys.quizReviewAnswers.tr(),
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: SizedBox(
                              height: 48.h,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.pillRadius,
                                  ),
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.secondary,
                                    ],
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.pillRadius,
                                    ),
                                    onTap: () => RetryQuizBottomSheet.show(
                                      context,
                                      currentDifficulty: state.activeDifficulty,
                                      lastScore: attempt.roundedScore,
                                      onConfirm: (mode, difficulty) {
                                        bloc.add(
                                          RetryQuizRequested(
                                            mode: mode,
                                            difficulty: difficulty,
                                          ),
                                        );
                                      },
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.replay_rounded,
                                          color: Colors.white,
                                          size: 18.sp,
                                        ),
                                        SizedBox(width: 6.w),
                                        Text(
                                          LocaleKeys.quizRetryQuiz.tr(),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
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
                      SizedBox(height: 10.h),

                      Row(
                        children: [
                          Expanded(
                            child: TextButton.icon(
                              onPressed: () =>
                                  AppRouter.goToQuizHistory(context),
                              icon: Icon(
                                Icons.history_rounded,
                                color: AppColors.primaryLight,
                                size: 18.sp,
                              ),
                              label: Text(
                                LocaleKeys.quizLearningHistory.tr(),
                                style: TextStyle(
                                  color: AppColors.primaryLight,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextButton.icon(
                              onPressed: () => AppRouter.goHome(context),
                              icon: Icon(
                                Icons.home_rounded,
                                color: AppColors.textPrimary,
                                size: 18.sp,
                              ),
                              label: Text(
                                LocaleKeys.quizBackToHome.tr(),
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openReviewScreen(
    BuildContext context,
    QuizSessionBloc bloc,
    QuizAttemptModel attempt, {
    required QuizReviewFilter initialFilter,
  }) {
    AppRouter.goToQuizReview(
      context,
      attempt: attempt,
      initialFilter: initialFilter,
      sessionBloc: bloc,
    );
  }
}

class _CountBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CountBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 6.w),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultBentoStatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _ResultBentoStatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14.sp, color: iconColor),
              SizedBox(width: 6.w),
              Text(
                label,
                style: TextStyle(
                  color: iconColor,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnlockedAchievementsCard extends StatelessWidget {
  final List<QuizAchievementUnlock> achievements;

  const _UnlockedAchievementsCard({required this.achievements});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, anim, child) {
        return Opacity(
          opacity: anim.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - anim) * 16),
            child: child,
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(18.r),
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
                  Icons.workspace_premium_rounded,
                  color: AppColors.tertiaryLight,
                  size: 18.sp,
                ),
                SizedBox(width: 8.w),
                Text(
                  LocaleKeys.quizAchievementsUnlocked.tr(),
                  style: TextStyle(
                    color: AppColors.tertiaryLight,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: achievements.map((ach) {
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 7.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.tertiaryLight.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ach.title.trNum(context),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        ach.subtitle.trNum(context),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10.5.sp,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttemptComparisonCard extends StatelessWidget {
  final QuizAttemptModel current;
  final QuizAttemptModel previous;
  final List<QuizAttemptModel> allAttempts;

  const _AttemptComparisonCard({
    required this.current,
    required this.previous,
    required this.allAttempts,
  });

  @override
  Widget build(BuildContext context) {
    final scoreDiff = (current.scorePercentage - previous.scorePercentage)
        .round();
    final timeDiff =
        current.completionTimeSeconds - previous.completionTimeSeconds;
    final scoreLabel = scoreDiff >= 0
        ? '+${scoreDiff.trNum(context)}%'
        : '${scoreDiff.trNum(context)}%';
    final timeLabel = timeDiff <= 0
        ? LocaleKeys.quizFasterSecs.tr(
            namedArgs: {'secs': timeDiff.abs().trNum(context)},
          )
        : LocaleKeys.quizSlowerSecs.tr(
            namedArgs: {'secs': timeDiff.trNum(context)},
          );

    return Container(
      padding: EdgeInsets.all(14.w),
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
              Icon(
                Icons.trending_up_rounded,
                color: AppColors.primaryLight,
                size: 18.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                LocaleKeys.quizAttemptComparison.tr(),
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                LocaleKeys.quizAttemptsCount.tr(
                  namedArgs: {'count': allAttempts.length.trNum(context)},
                ),
                style: TextStyle(color: AppColors.textMuted, fontSize: 11.5.sp),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: _DeltaChip(
                  label: LocaleKeys.quizScoreVs.tr(
                    namedArgs: {
                      'number': previous.attemptNumber.trNum(context),
                    },
                  ),
                  value: scoreLabel,
                  isPositive: scoreDiff >= 0,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _DeltaChip(
                  label: LocaleKeys.quizPaceVs.tr(
                    namedArgs: {
                      'number': previous.attemptNumber.trNum(context),
                    },
                  ),
                  value: timeLabel,
                  isPositive: timeDiff <= 0,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          ...allAttempts.reversed.take(3).map((a) {
            final isCurr = a.id == current.id;
            return Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Row(
                children: [
                  Text(
                    'Attempt #${a.attemptNumber.trNum(context)}',
                    style: TextStyle(
                      color: isCurr
                          ? AppColors.primaryLight
                          : AppColors.textSecondary,
                      fontSize: 11.5.sp,
                      fontWeight: isCurr ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    a.difficulty.value.toUpperCase(),
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${a.roundedScore.trNum(context)}% • ${a.formattedCompletionTime.trNum(context)}',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _DeltaChip extends StatelessWidget {
  final String label;
  final String value;
  final bool isPositive;

  const _DeltaChip({
    required this.label,
    required this.value,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? AppColors.success : AppColors.error;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: AppColors.textMuted, fontSize: 10.5.sp),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shimmer skeleton matching the exact Quiz Results layout while calculating scores & XP.
class _QuizResultsShimmerBody extends StatelessWidget {
  const _QuizResultsShimmerBody();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppConstants.horizontalPadding.w,
        16.h,
        AppConstants.horizontalPadding.w,
        28.h,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live status banner above shimmer cards
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primaryLight,
                  size: 16.sp,
                ),
                SizedBox(width: 8.w),
                Text(
                  LocaleKeys.quizCalculatingResults.tr(),
                  style: TextStyle(
                    color: AppColors.primaryContainer,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),

          AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero celebration card skeleton
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 22.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      ShimmerBox(width: 74.w, height: 74.w, borderRadius: 999),
                      SizedBox(height: 14.h),
                      ShimmerBox(width: 170.w, height: 24.h, borderRadius: 999),
                      SizedBox(height: 12.h),
                      ShimmerBox(width: 190.w, height: 26.h, borderRadius: 8),
                      SizedBox(height: 8.h),
                      ShimmerBox(width: 240.w, height: 14.h, borderRadius: 6),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),

                // Main Circular Ring + 4-Breakdown + 2x2 Bento Stats skeleton
                Container(
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      ShimmerBox(
                        width: 152.w,
                        height: 152.w,
                        borderRadius: 999,
                      ),
                      SizedBox(height: 18.h),
                      Row(
                        children: [
                          Expanded(
                            child: ShimmerBox(height: 48.h, borderRadius: 12),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ShimmerBox(height: 48.h, borderRadius: 12),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ShimmerBox(height: 48.h, borderRadius: 12),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ShimmerBox(height: 48.h, borderRadius: 12),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      Row(
                        children: [
                          Expanded(
                            child: ShimmerBox(height: 68.h, borderRadius: 16),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: ShimmerBox(height: 68.h, borderRadius: 16),
                          ),
                        ],
                      ),
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          Expanded(
                            child: ShimmerBox(height: 68.h, borderRadius: 16),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: ShimmerBox(height: 68.h, borderRadius: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
                Row(
                  children: [
                    Expanded(
                      child: ShimmerBox(height: 48.h, borderRadius: 999),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: ShimmerBox(height: 48.h, borderRadius: 999),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
