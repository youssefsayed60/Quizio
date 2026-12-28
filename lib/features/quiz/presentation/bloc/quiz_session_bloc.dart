import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/quiz_session_config.dart';
import '../../data/models/revision_question_model.dart';
import '../../domain/repositories/quiz_repository.dart';
import 'quiz_session_event.dart';
import 'quiz_session_state.dart';

class QuizSessionBloc extends Bloc<QuizSessionEvent, QuizSessionState> {
  final QuizRepository _repository;
  final Uuid _uuid;
  Timer? _timer;

  QuizSessionBloc({
    required this._repository,
    required GeneratedQuizModel quiz,
    QuizSessionConfig? initialConfig,
    int attemptNumber = 1,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(
          QuizSessionState(
            phase: QuizSessionPhase.setup,
            quiz: quiz,
            activeDifficulty: quiz.config.difficulty,
            sessionConfig: initialConfig ??
                QuizSessionConfig(
                  totalTimeMinutes: quiz.estimatedMinutes,
                ),
            attemptNumber: attemptNumber,
            isOwner: _resolveIsOwner(quiz),
          ),
        ) {
    on<QuizSessionInitialized>(_onInitialized);
    on<TimerModeSelected>(_onTimerModeSelected);
    on<TotalMinutesChanged>(_onTotalMinutesChanged);
    on<PerQuestionSecondsChanged>(_onPerQuestionSecondsChanged);
    on<AiHintsToggled>(_onAiHintsToggled);
    on<FeedbackModeChanged>(_onFeedbackModeChanged);
    on<StartQuizSessionRequested>(_onStartQuizSessionRequested);
    on<QuizTimerTicked>(_onTimerTicked);
    on<SelectOptionRequested>(_onSelectOptionRequested);
    on<SubmitFillInBlankRequested>(_onSubmitFillInBlankRequested);
    on<RequestAiHintRequested>(_onRequestAiHintRequested);
    on<NextQuestionRequested>(_onNextQuestionRequested);
    on<PreviousQuestionRequested>(_onPreviousQuestionRequested);
    on<FinishQuizRequested>(_onFinishQuizRequested);
    on<ToggleRevisionQuestionRequested>(_onToggleRevisionQuestionRequested);
    on<RetryQuizRequested>(_onRetryQuizRequested);
    on<ClearQuizSessionError>(_onClearError);
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }

  static bool _resolveIsOwner(GeneratedQuizModel quiz) {
    try {
      final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      return quiz.userId.isEmpty ||
          currentUid.isEmpty ||
          quiz.userId == currentUid;
    } catch (_) {
      return true;
    }
  }

  Future<void> _onInitialized(
    QuizSessionInitialized event,
    Emitter<QuizSessionState> emit,
  ) async {
    debugPrint(
      '[QUIZ_FLOW] Setup screen initialized for quiz="${state.quiz.title}" '
      '(id=${state.quiz.id}, questions=${state.quiz.questionCount}, '
      'difficulty=${state.activeDifficulty.value})',
    );
    try {
      await _repository.saveQuizLocally(state.quiz);
      final nextAttemptNum =
          await _repository.getNextAttemptNumber(state.quiz.seriesId);
      final history =
          await _repository.getAttemptsForSeries(state.quiz.seriesId);
      final revisionItems = await _repository.getRevisionList();
      final userMeta = await _loadUserSummary();

      emit(
        state.copyWith(
          attemptNumber:
              state.attemptNumber > nextAttemptNum ? state.attemptNumber : nextAttemptNum,
          attemptHistoryForSeries: history,
          revisionQuestionIds: revisionItems.map((e) => e.questionId).toSet(),
          userName: userMeta.$1,
          currentStreakDays: userMeta.$2,
          isOwner: _resolveIsOwner(state.quiz),
        ),
      );
    } catch (e) {
      debugPrint('[QuizSessionBloc] init warning: $e');
    }
  }

  Future<(String, int)> _loadUserSummary() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return ('Student', 1);
      final snap = await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .get();
      final data = snap.data();
      final rawName = (data?['displayName'] ??
              data?['name'] ??
              user.displayName ??
              user.email?.split('@').first)
          ?.toString()
          .trim();
      final name = (rawName != null && rawName.isNotEmpty)
          ? rawName.split(' ').first
          : 'Student';
      final streak = (data?['streakDays'] as num?)?.toInt() ?? 1;
      return (name, streak < 1 ? 1 : streak);
    } catch (_) {
      return ('Student', 1);
    }
  }

  void _onTimerModeSelected(
    TimerModeSelected event,
    Emitter<QuizSessionState> emit,
  ) {
    emit(
      state.copyWith(
        sessionConfig: state.sessionConfig.copyWith(timerMode: event.timerMode),
        clearError: true,
      ),
    );
  }

  void _onTotalMinutesChanged(
    TotalMinutesChanged event,
    Emitter<QuizSessionState> emit,
  ) {
    if (event.minutes <= 0) return;
    emit(
      state.copyWith(
        sessionConfig: state.sessionConfig.copyWith(
          timerMode: QuizTimerMode.totalQuiz,
          totalTimeMinutes: event.minutes,
        ),
        clearError: true,
      ),
    );
  }

  void _onPerQuestionSecondsChanged(
    PerQuestionSecondsChanged event,
    Emitter<QuizSessionState> emit,
  ) {
    if (event.seconds <= 0) return;
    emit(
      state.copyWith(
        sessionConfig: state.sessionConfig.copyWith(
          timerMode: QuizTimerMode.perQuestion,
          perQuestionSeconds: event.seconds,
        ),
        clearError: true,
      ),
    );
  }

  void _onAiHintsToggled(
    AiHintsToggled event,
    Emitter<QuizSessionState> emit,
  ) {
    emit(
      state.copyWith(
        sessionConfig: state.sessionConfig.copyWith(enableAiHints: event.enabled),
      ),
    );
  }

  void _onFeedbackModeChanged(
    FeedbackModeChanged event,
    Emitter<QuizSessionState> emit,
  ) {
    emit(
      state.copyWith(
        sessionConfig: state.sessionConfig.copyWith(feedbackMode: event.mode),
      ),
    );
  }

  void _onStartQuizSessionRequested(
    StartQuizSessionRequested event,
    Emitter<QuizSessionState> emit,
  ) {
    if (!state.sessionConfig.isValid) {
      debugPrint('[QUIZ_FLOW] Start blocked: mandatory timer mode not configured.');
      emit(
        state.copyWith(
          errorMessage:
              'Please select a timer mode (Total Quiz Time or Per-Question Time) before starting.',
        ),
      );
      return;
    }

    if (state.quiz.questions.isEmpty) {
      debugPrint('[QUIZ_FLOW] Start blocked: quiz has 0 questions.');
      emit(
        state.copyWith(
          errorMessage: 'This quiz has no questions available.',
        ),
      );
      return;
    }

    _timer?.cancel();
    final initialSeconds = state.sessionConfig.initialTimerSeconds;
    debugPrint(
      '[QUIZ_FLOW] Starting quiz session -> Attempt #${state.attemptNumber}, '
      'timerMode=${state.sessionConfig.timerMode?.value}, '
      'initialSeconds=${initialSeconds}s, '
      'aiHints=${state.sessionConfig.enableAiHints}, '
      'immediateFeedback=${state.sessionConfig.isImmediateFeedback}',
    );

    emit(
      state.copyWith(
        phase: QuizSessionPhase.active,
        currentQuestionIndex: 0,
        remainingSeconds: initialSeconds,
        elapsedSeconds: 0,
        draftsByQuestionId: const {},
        hintsByQuestionId: const {},
        clearCompletedAttempt: true,
        clearError: true,
      ),
    );

    _startPeriodicTimer();
  }

  void _startPeriodicTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) {
        add(const QuizTimerTicked());
      }
    });
  }

  Future<void> _onTimerTicked(
    QuizTimerTicked event,
    Emitter<QuizSessionState> emit,
  ) async {
    if (state.phase != QuizSessionPhase.active) return;

    final currentQ = state.currentQuestion;
    if (currentQ == null) return;

    final currentDraft =
        state.draftsByQuestionId[currentQ.id] ?? const QuestionAnswerDraft();

    // In per-question timer mode, pause countdown once the user has answered
    // in immediate feedback mode so they can read the explanation calmly.
    final isPerQuestionPaused =
        state.sessionConfig.timerMode == QuizTimerMode.perQuestion &&
            state.isCurrentQuestionLocked;

    final updatedDrafts =
        Map<String, QuestionAnswerDraft>.from(state.draftsByQuestionId);
    if (!isPerQuestionPaused) {
      updatedDrafts[currentQ.id] = currentDraft.copyWith(
        timeSpentSeconds: currentDraft.timeSpentSeconds + 1,
      );
    }

    final nextElapsed = state.elapsedSeconds + 1;
    final nextRemaining =
        isPerQuestionPaused ? state.remainingSeconds : state.remainingSeconds - 1;

    if (nextRemaining > 0) {
      emit(
        state.copyWith(
          remainingSeconds: nextRemaining,
          elapsedSeconds: nextElapsed,
          draftsByQuestionId: updatedDrafts,
        ),
      );
      return;
    }

    // Timer expired (<= 0).
    if (state.sessionConfig.timerMode == QuizTimerMode.totalQuiz) {
      emit(
        state.copyWith(
          remainingSeconds: 0,
          elapsedSeconds: nextElapsed,
          draftsByQuestionId: updatedDrafts,
        ),
      );
      await _finalizeQuiz(emit);
      return;
    }

    // Per-question timer expired: lock current question if unanswered & advance.
    if (!currentDraft.hasAnswer) {
      updatedDrafts[currentQ.id] = currentDraft.copyWith(
        timedOut: true,
        isSubmitted: true,
        isCorrect: false,
      );
    }

    if (!state.isLastQuestion) {
      emit(
        state.copyWith(
          currentQuestionIndex: state.currentQuestionIndex + 1,
          remainingSeconds: state.sessionConfig.perQuestionSeconds,
          elapsedSeconds: nextElapsed,
          draftsByQuestionId: updatedDrafts,
        ),
      );
    } else {
      emit(
        state.copyWith(
          remainingSeconds: 0,
          elapsedSeconds: nextElapsed,
          draftsByQuestionId: updatedDrafts,
        ),
      );
      await _finalizeQuiz(emit);
    }
  }

  void _onSelectOptionRequested(
    SelectOptionRequested event,
    Emitter<QuizSessionState> emit,
  ) {
    if (state.phase != QuizSessionPhase.active) return;
    if (state.isCurrentQuestionLocked) return;

    final question = state.currentQuestion;
    if (question == null) return;
    if (event.optionIndex < 0 || event.optionIndex >= question.options.length) {
      return;
    }

    final selectedText = question.options[event.optionIndex];
    final isCorrect = question.correctOptionIndex != null
        ? event.optionIndex == question.correctOptionIndex
        : selectedText.trim().toLowerCase() ==
            question.correctAnswer.trim().toLowerCase();

    final existing =
        state.draftsByQuestionId[question.id] ?? const QuestionAnswerDraft();
    final updated = Map<String, QuestionAnswerDraft>.from(
      state.draftsByQuestionId,
    );
    updated[question.id] = existing.copyWith(
      selectedOptionIndex: event.optionIndex,
      selectedAnswerText: selectedText,
      isSubmitted: true,
      isCorrect: isCorrect,
    );
    debugPrint(
      '[QUIZ_FLOW] Answer selected on Q${state.currentQuestionIndex + 1} '
      '(id=${question.id}): option=${event.optionIndex} ("$selectedText"), '
      'isCorrect=$isCorrect, topic="${question.topicTag ?? state.quiz.knowledgeDomain}"',
    );

    emit(state.copyWith(draftsByQuestionId: updated, clearError: true));
  }

  void _onSubmitFillInBlankRequested(
    SubmitFillInBlankRequested event,
    Emitter<QuizSessionState> emit,
  ) {
    if (state.phase != QuizSessionPhase.active) return;
    if (state.isCurrentQuestionLocked) return;

    final question = state.currentQuestion;
    if (question == null) return;
    final trimmed = event.answerText.trim();
    if (trimmed.isEmpty) {
      emit(state.copyWith(errorMessage: 'Please enter an answer first.'));
      return;
    }

    final normalizedExpected =
        question.correctAnswer.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final normalizedInput =
        trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final isCorrect = normalizedInput == normalizedExpected;

    final existing =
        state.draftsByQuestionId[question.id] ?? const QuestionAnswerDraft();
    final updated = Map<String, QuestionAnswerDraft>.from(
      state.draftsByQuestionId,
    );
    updated[question.id] = existing.copyWith(
      selectedAnswerText: trimmed,
      isSubmitted: true,
      isCorrect: isCorrect,
    );
    debugPrint(
      '[QUIZ_FLOW] Fill-in-blank submitted on Q${state.currentQuestionIndex + 1} '
      '(id=${question.id}): "$trimmed" -> isCorrect=$isCorrect',
    );

    emit(state.copyWith(draftsByQuestionId: updated, clearError: true));
  }

  Future<void> _onRequestAiHintRequested(
    RequestAiHintRequested event,
    Emitter<QuizSessionState> emit,
  ) async {
    if (!state.sessionConfig.enableAiHints) return;
    final question = state.currentQuestion;
    if (question == null || state.isLoadingHint) return;
    if (state.hintsByQuestionId.containsKey(question.id)) return;

    emit(state.copyWith(isLoadingHint: true, clearError: true));

    try {
      final hint = await _repository.requestQuestionHint(
        question: question,
        knowledgeDomain: state.quiz.knowledgeDomain,
        quizLanguage: state.quiz.config.quizLanguage,
      );
      final updatedHints =
          Map<String, String>.from(state.hintsByQuestionId);
      updatedHints[question.id] = hint;
      emit(
        state.copyWith(
          hintsByQuestionId: updatedHints,
          isLoadingHint: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingHint: false,
          errorMessage: 'Could not load AI hint: $e',
        ),
      );
    }
  }

  Future<void> _onNextQuestionRequested(
    NextQuestionRequested event,
    Emitter<QuizSessionState> emit,
  ) async {
    if (state.phase != QuizSessionPhase.active) return;

    if (!state.isLastQuestion) {
      final nextIndex = state.currentQuestionIndex + 1;
      // When navigating to a question, always use full per-question time
      // to prevent immediate auto-advance. The question will be locked if already answered.
      final nextRemaining =
          state.sessionConfig.timerMode == QuizTimerMode.perQuestion
              ? state.sessionConfig.perQuestionSeconds
              : state.remainingSeconds;

      emit(
        state.copyWith(
          currentQuestionIndex: nextIndex,
          remainingSeconds: nextRemaining,
          clearError: true,
        ),
      );
      return;
    }

    await _finalizeQuiz(emit);
  }

  void _onPreviousQuestionRequested(
    PreviousQuestionRequested event,
    Emitter<QuizSessionState> emit,
  ) {
    if (state.phase != QuizSessionPhase.active) return;
    if (state.currentQuestionIndex <= 0) return;

    final prevIndex = state.currentQuestionIndex - 1;
    // When navigating to a previous question, always use full per-question time
    // to prevent immediate auto-advance. The question will be locked if already answered.
    final prevRemaining =
        state.sessionConfig.timerMode == QuizTimerMode.perQuestion
            ? state.sessionConfig.perQuestionSeconds
            : state.remainingSeconds;

    emit(
      state.copyWith(
        currentQuestionIndex: prevIndex,
        remainingSeconds: prevRemaining,
        clearError: true,
      ),
    );
  }

  Future<void> _onFinishQuizRequested(
    FinishQuizRequested event,
    Emitter<QuizSessionState> emit,
  ) async {
    if (state.phase != QuizSessionPhase.active) return;
    await _finalizeQuiz(emit);
  }

  Future<void> _finalizeQuiz(Emitter<QuizSessionState> emit) async {
    _timer?.cancel();
    emit(state.copyWith(phase: QuizSessionPhase.completing));

    final results = <QuestionAttemptResult>[];
    var correctCount = 0;
    var incorrectCount = 0;
    var unansweredCount = 0;
    final weakTopics = <String, int>{};

    for (final q in state.quiz.questions) {
      final draft = state.draftsByQuestionId[q.id];
      final hintText = state.hintsByQuestionId[q.id];
      final usedHint = hintText != null && hintText.isNotEmpty;
      final topic = (q.topicTag != null && q.topicTag!.trim().isNotEmpty)
          ? q.topicTag!.trim()
          : (state.quiz.knowledgeDomain.trim().isNotEmpty
              ? state.quiz.knowledgeDomain.trim()
              : 'General');

      final isUnanswered = draft == null || !draft.hasAnswer;
      final isCorrect = !isUnanswered && draft.isCorrect;

      if (isUnanswered) {
        unansweredCount++;
      } else if (isCorrect) {
        correctCount++;
      } else {
        incorrectCount++;
        weakTopics[topic] = (weakTopics[topic] ?? 0) + 1;
      }

      results.add(
        QuestionAttemptResult(
          questionId: q.id,
          questionText: q.question,
          questionType: q.type,
          options: q.options,
          selectedOptionIndex: draft?.selectedOptionIndex,
          selectedAnswerText: draft?.selectedAnswerText,
          correctOptionIndex: q.correctOptionIndex,
          correctAnswerText: q.correctAnswer,
          explanation: q.explanation,
          academicTopic: topic,
          difficulty: q.difficulty,
          isCorrect: isCorrect,
          isUnanswered: isUnanswered,
          usedHint: usedHint,
          aiHintText: hintText,
          timeSpentSeconds: draft?.timeSpentSeconds ?? 0,
        ),
      );
    }

    final totalQuestions = state.quiz.questions.length;
    final scorePercentage =
        totalQuestions > 0 ? (correctCount / totalQuestions) * 100.0 : 0.0;
    final hintsUsed = state.hintsByQuestionId.length;
    final xpEarned = _calculateXp(
      correctCount: correctCount,
      totalQuestions: totalQuestions,
      scorePercentage: scorePercentage,
      difficulty: state.activeDifficulty,
      hintsUsed: hintsUsed,
    );

    final priorAttempts =
        await _repository.getAttemptsForSeries(state.quiz.seriesId);
    final attemptNumber = priorAttempts.isEmpty
        ? state.attemptNumber
        : priorAttempts
                .map((a) => a.attemptNumber)
                .reduce((a, b) => a > b ? a : b) +
            1;

    final achievements = _evaluateAchievements(
      scorePercentage: scorePercentage,
      correctCount: correctCount,
      totalQuestions: totalQuestions,
      hintsUsed: hintsUsed,
      completionSeconds: state.elapsedSeconds,
      priorAttempts: priorAttempts,
    );

    final uid = FirebaseAuth.instance.currentUser?.uid ?? state.quiz.userId;
    final attempt = QuizAttemptModel(
      id: _uuid.v4(),
      quizId: state.quiz.id,
      seriesId: state.quiz.seriesId,
      userId: uid,
      quizTitle: state.quiz.title,
      knowledgeDomain: state.quiz.knowledgeDomain,
      difficulty: state.activeDifficulty,
      generationMode: state.sessionConfig.generationMode,
      attemptNumber: attemptNumber,
      totalQuestions: totalQuestions,
      correctCount: correctCount,
      incorrectCount: incorrectCount,
      unansweredCount: unansweredCount,
      scorePercentage: scorePercentage,
      completionTimeSeconds: state.elapsedSeconds,
      xpEarned: xpEarned,
      hintsUsedCount: hintsUsed,
      timerMode: state.sessionConfig.timerMode ?? QuizTimerMode.totalQuiz,
      timerValueSeconds: state.sessionConfig.configuredTimerValueSeconds,
      immediateFeedback: state.sessionConfig.isImmediateFeedback,
      answers: results,
      weakTopics: weakTopics,
      unlockedAchievements: achievements,
      completedAt: DateTime.now(),
    );

    try {
      await _repository.saveQuizAttempt(attempt);
    } catch (e) {
      debugPrint('[QuizSessionBloc] Failed saving attempt: $e');
    }

    debugPrint(
      '[QUIZ_FLOW] Quiz completed! score=${attempt.roundedScore}%, '
      'correct=${attempt.correctCount}/${attempt.totalQuestions}, '
      'incorrect=${attempt.incorrectCount}, unanswered=${attempt.unansweredCount}, '
      'xp=+${attempt.xpEarned}, time=${attempt.completionTimeSeconds}s, '
      'weakTopics=${attempt.weakTopics}, '
      'achievements=${attempt.unlockedAchievements.map((a) => a.title).toList()}',
    );

    final updatedHistory = [...priorAttempts, attempt];
    final revisionItems = await _repository.getRevisionList();

    emit(
      state.copyWith(
        phase: QuizSessionPhase.completed,
        completedAttempt: attempt,
        attemptNumber: attemptNumber,
        attemptHistoryForSeries: updatedHistory,
        revisionQuestionIds: revisionItems.map((e) => e.questionId).toSet(),
      ),
    );
  }

  int _calculateXp({
    required int correctCount,
    required int totalQuestions,
    required double scorePercentage,
    required QuizDifficulty difficulty,
    required int hintsUsed,
  }) {
    if (totalQuestions == 0) return 0;
    final multiplier = switch (difficulty) {
      QuizDifficulty.easy => 1.0,
      QuizDifficulty.medium => 1.25,
      QuizDifficulty.hard => 1.5,
    };
    final baseXp = (correctCount * 15 * multiplier).round();
    final accuracyBonus = scorePercentage == 100
        ? 60
        : (scorePercentage >= 80 ? 35 : (scorePercentage >= 50 ? 15 : 5));
    final hintPenalty = hintsUsed * 3;
    return (baseXp + accuracyBonus - hintPenalty).clamp(10, 5000);
  }

  List<QuizAchievementUnlock> _evaluateAchievements({
    required double scorePercentage,
    required int correctCount,
    required int totalQuestions,
    required int hintsUsed,
    required int completionSeconds,
    required List<QuizAttemptModel> priorAttempts,
  }) {
    final unlocked = <QuizAchievementUnlock>[];

    if (scorePercentage == 100 && totalQuestions > 0) {
      unlocked.add(
        const QuizAchievementUnlock(
          id: 'perfect_score',
          title: 'Perfect Mastery',
          subtitle: '100% accuracy achieved',
          badgeType: 'crown',
        ),
      );
    } else if (scorePercentage >= 80) {
      unlocked.add(
        const QuizAchievementUnlock(
          id: 'high_achiever',
          title: 'Neural Benchmark',
          subtitle: 'Scored 80%+ on session',
          badgeType: 'trophy',
        ),
      );
    }

    if (priorAttempts.isEmpty && correctCount > 0) {
      unlocked.add(
        const QuizAchievementUnlock(
          id: 'first_attempt',
          title: 'First Benchmark',
          subtitle: 'Completed initial assessment',
          badgeType: 'spark',
        ),
      );
    } else if (priorAttempts.isNotEmpty) {
      final bestPrior = priorAttempts
          .map((a) => a.scorePercentage)
          .reduce((a, b) => a > b ? a : b);
      if (scorePercentage > bestPrior) {
        unlocked.add(
          QuizAchievementUnlock(
            id: 'personal_best',
            title: 'Personal Record!',
            subtitle:
                '+${(scorePercentage - bestPrior).round()}% over previous best',
            badgeType: 'trend',
          ),
        );
      }
    }

    if (hintsUsed == 0 && scorePercentage >= 70) {
      unlocked.add(
        const QuizAchievementUnlock(
          id: 'pure_recall',
          title: 'Pure Recall',
          subtitle: 'Zero AI hints needed',
          badgeType: 'brain',
        ),
      );
    }

    final avgSecPerQ =
        totalQuestions > 0 ? completionSeconds / totalQuestions : 999;
    if (avgSecPerQ <= 15 && scorePercentage >= 70) {
      unlocked.add(
        const QuizAchievementUnlock(
          id: 'speed_scholar',
          title: 'Rapid Reflex',
          subtitle: 'Under 15s average per question',
          badgeType: 'bolt',
        ),
      );
    }

    return unlocked;
  }

  Future<void> _onToggleRevisionQuestionRequested(
    ToggleRevisionQuestionRequested event,
    Emitter<QuizSessionState> emit,
  ) async {
    final result = event.result;
    final currentSet = Set<String>.from(state.revisionQuestionIds);

    if (currentSet.contains(result.questionId)) {
      await _repository.removeFromRevisionList(result.questionId);
      currentSet.remove(result.questionId);
    } else {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? state.quiz.userId;
      final item = RevisionQuestionModel(
        id: _uuid.v4(),
        userId: uid,
        quizId: state.quiz.id,
        quizTitle: state.quiz.title,
        knowledgeDomain: state.quiz.knowledgeDomain,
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
      );
      await _repository.addToRevisionList(item);
      currentSet.add(result.questionId);
    }

    emit(state.copyWith(revisionQuestionIds: currentSet));
  }

  Future<void> _onRetryQuizRequested(
    RetryQuizRequested event,
    Emitter<QuizSessionState> emit,
  ) async {
    _timer?.cancel();
    final nextAttemptNum =
        await _repository.getNextAttemptNumber(state.quiz.seriesId);
    debugPrint(
      '[QUIZ_FLOW] Retry requested -> mode=${event.mode.value}, '
      'difficulty=${event.difficulty.value}, nextAttempt=#$nextAttemptNum',
    );

    if (event.mode == QuizGenerationMode.sameQuestions) {
      emit(
        state.copyWith(
          phase: QuizSessionPhase.setup,
          activeDifficulty: event.difficulty,
          attemptNumber: nextAttemptNum,
          sessionConfig: state.sessionConfig.copyWith(
            generationMode: QuizGenerationMode.sameQuestions,
          ),
          currentQuestionIndex: 0,
          draftsByQuestionId: const {},
          hintsByQuestionId: const {},
          clearCompletedAttempt: true,
          clearError: true,
        ),
      );
      return;
    }

    emit(state.copyWith(phase: QuizSessionPhase.regenerating, clearError: true));

    try {
      final newQuiz = await _repository.generateNewQuestionsForRetry(
        baseQuiz: state.quiz,
        targetDifficulty: event.difficulty,
        questionCount: event.questionCount,
      );

      emit(
        state.copyWith(
          phase: QuizSessionPhase.setup,
          quiz: newQuiz,
          activeDifficulty: event.difficulty,
          attemptNumber: nextAttemptNum,
          sessionConfig: state.sessionConfig.copyWith(
            generationMode: QuizGenerationMode.newQuestions,
          ),
          currentQuestionIndex: 0,
          draftsByQuestionId: const {},
          hintsByQuestionId: const {},
          clearCompletedAttempt: true,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          phase: QuizSessionPhase.completed,
          errorMessage: 'Failed to generate new questions: $e',
        ),
      );
    }
  }

  void _onClearError(
    ClearQuizSessionError event,
    Emitter<QuizSessionState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }
}
