import 'package:equatable/equatable.dart';

import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/quiz_session_config.dart';

enum QuizSessionPhase {
  setup,
  active,
  completing,
  completed,
  regenerating,
}

/// Captures in-progress answer state for a single question during an active quiz.
class QuestionAnswerDraft extends Equatable {
  final int? selectedOptionIndex;
  final String? selectedAnswerText;
  final bool isSubmitted;
  final bool isCorrect;
  final bool timedOut;
  final int timeSpentSeconds;

  const QuestionAnswerDraft({
    this.selectedOptionIndex,
    this.selectedAnswerText,
    this.isSubmitted = false,
    this.isCorrect = false,
    this.timedOut = false,
    this.timeSpentSeconds = 0,
  });

  bool get hasAnswer =>
      selectedOptionIndex != null ||
      (selectedAnswerText != null && selectedAnswerText!.trim().isNotEmpty);

  QuestionAnswerDraft copyWith({
    int? selectedOptionIndex,
    String? selectedAnswerText,
    bool? isSubmitted,
    bool? isCorrect,
    bool? timedOut,
    int? timeSpentSeconds,
  }) {
    return QuestionAnswerDraft(
      selectedOptionIndex: selectedOptionIndex ?? this.selectedOptionIndex,
      selectedAnswerText: selectedAnswerText ?? this.selectedAnswerText,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      isCorrect: isCorrect ?? this.isCorrect,
      timedOut: timedOut ?? this.timedOut,
      timeSpentSeconds: timeSpentSeconds ?? this.timeSpentSeconds,
    );
  }

  @override
  List<Object?> get props => [
        selectedOptionIndex,
        selectedAnswerText,
        isSubmitted,
        isCorrect,
        timedOut,
        timeSpentSeconds,
      ];
}

class QuizSessionState extends Equatable {
  final QuizSessionPhase phase;
  final GeneratedQuizModel quiz;
  final QuizDifficulty activeDifficulty;
  final QuizSessionConfig sessionConfig;
  final int attemptNumber;
  final int currentQuestionIndex;
  final int remainingSeconds;
  final int elapsedSeconds;
  final Map<String, QuestionAnswerDraft> draftsByQuestionId;
  final Map<String, String> hintsByQuestionId;
  final bool isLoadingHint;
  final QuizAttemptModel? completedAttempt;
  final List<QuizAttemptModel> attemptHistoryForSeries;
  final Set<String> revisionQuestionIds;
  final int currentStreakDays;
  final String userName;
  final bool isOwner;
  final String? errorMessage;

  const QuizSessionState({
    required this.phase,
    required this.quiz,
    required this.activeDifficulty,
    required this.sessionConfig,
    this.attemptNumber = 1,
    this.currentQuestionIndex = 0,
    this.remainingSeconds = 0,
    this.elapsedSeconds = 0,
    this.draftsByQuestionId = const {},
    this.hintsByQuestionId = const {},
    this.isLoadingHint = false,
    this.completedAttempt,
    this.attemptHistoryForSeries = const [],
    this.revisionQuestionIds = const {},
    this.currentStreakDays = 1,
    this.userName = 'Student',
    this.isOwner = true,
    this.errorMessage,
  });

  QuizQuestionModel? get currentQuestion {
    if (quiz.questions.isEmpty ||
        currentQuestionIndex < 0 ||
        currentQuestionIndex >= quiz.questions.length) {
      return null;
    }
    return quiz.questions[currentQuestionIndex];
  }

  QuestionAnswerDraft? get currentDraft {
    final q = currentQuestion;
    if (q == null) return null;
    return draftsByQuestionId[q.id];
  }

  String? get currentHint {
    final q = currentQuestion;
    if (q == null) return null;
    return hintsByQuestionId[q.id];
  }

  bool get isLastQuestion =>
      quiz.questions.isNotEmpty &&
      currentQuestionIndex >= quiz.questions.length - 1;

  bool get isCurrentQuestionLocked {
    final draft = currentDraft;
    if (draft == null) return false;
    if (draft.timedOut) return true;
    return sessionConfig.isImmediateFeedback && draft.isSubmitted;
  }

  int get answeredCount =>
      draftsByQuestionId.values.where((d) => d.hasAnswer).length;

  QuizSessionState copyWith({
    QuizSessionPhase? phase,
    GeneratedQuizModel? quiz,
    QuizDifficulty? activeDifficulty,
    QuizSessionConfig? sessionConfig,
    int? attemptNumber,
    int? currentQuestionIndex,
    int? remainingSeconds,
    int? elapsedSeconds,
    Map<String, QuestionAnswerDraft>? draftsByQuestionId,
    Map<String, String>? hintsByQuestionId,
    bool? isLoadingHint,
    QuizAttemptModel? completedAttempt,
    bool clearCompletedAttempt = false,
    List<QuizAttemptModel>? attemptHistoryForSeries,
    Set<String>? revisionQuestionIds,
    int? currentStreakDays,
    String? userName,
    bool? isOwner,
    String? errorMessage,
    bool clearError = false,
  }) {
    return QuizSessionState(
      phase: phase ?? this.phase,
      quiz: quiz ?? this.quiz,
      activeDifficulty: activeDifficulty ?? this.activeDifficulty,
      sessionConfig: sessionConfig ?? this.sessionConfig,
      attemptNumber: attemptNumber ?? this.attemptNumber,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      draftsByQuestionId: draftsByQuestionId ?? this.draftsByQuestionId,
      hintsByQuestionId: hintsByQuestionId ?? this.hintsByQuestionId,
      isLoadingHint: isLoadingHint ?? this.isLoadingHint,
      completedAttempt: clearCompletedAttempt
          ? null
          : (completedAttempt ?? this.completedAttempt),
      attemptHistoryForSeries:
          attemptHistoryForSeries ?? this.attemptHistoryForSeries,
      revisionQuestionIds: revisionQuestionIds ?? this.revisionQuestionIds,
      currentStreakDays: currentStreakDays ?? this.currentStreakDays,
      userName: userName ?? this.userName,
      isOwner: isOwner ?? this.isOwner,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        phase,
        quiz,
        activeDifficulty,
        sessionConfig,
        attemptNumber,
        currentQuestionIndex,
        remainingSeconds,
        elapsedSeconds,
        draftsByQuestionId,
        hintsByQuestionId,
        isLoadingHint,
        completedAttempt,
        attemptHistoryForSeries,
        revisionQuestionIds,
        currentStreakDays,
        userName,
        isOwner,
        errorMessage,
      ];
}
