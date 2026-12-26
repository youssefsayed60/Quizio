import 'package:equatable/equatable.dart';

/// Mandatory timer mode selected before starting a quiz session.
enum QuizTimerMode {
  totalQuiz('total_quiz'),
  perQuestion('per_question');

  final String value;
  const QuizTimerMode(this.value);

  static QuizTimerMode fromString(String? raw) {
    for (final mode in values) {
      if (mode.value == raw) return mode;
    }
    return QuizTimerMode.totalQuiz;
  }
}

/// Controls when answer correctness and explanations are revealed.
enum QuizFeedbackMode {
  immediate('immediate'),
  endOfQuiz('end_of_quiz');

  final String value;
  const QuizFeedbackMode(this.value);

  static QuizFeedbackMode fromString(String? raw) {
    for (final mode in values) {
      if (mode.value == raw) return mode;
    }
    return QuizFeedbackMode.immediate;
  }
}

/// Identifies whether an attempt uses the original questions or newly generated ones.
enum QuizGenerationMode {
  initial('initial'),
  sameQuestions('same_questions'),
  newQuestions('new_questions');

  final String value;
  const QuizGenerationMode(this.value);

  static QuizGenerationMode fromString(String? raw) {
    for (final mode in values) {
      if (mode.value == raw) return mode;
    }
    return QuizGenerationMode.initial;
  }
}

/// Session-level configuration chosen on the Quiz Setup screen before starting.
class QuizSessionConfig extends Equatable {
  static const List<int> totalMinutesPresets = [3, 5, 10, 15, 20];
  static const List<int> perQuestionSecondsPresets = [15, 30, 45, 60, 90];

  final QuizTimerMode? timerMode;
  final int totalTimeMinutes;
  final int perQuestionSeconds;
  final bool enableAiHints;
  final QuizFeedbackMode feedbackMode;
  final QuizGenerationMode generationMode;

  const QuizSessionConfig({
    this.timerMode,
    this.totalTimeMinutes = 5,
    this.perQuestionSeconds = 30,
    this.enableAiHints = true,
    this.feedbackMode = QuizFeedbackMode.immediate,
    this.generationMode = QuizGenerationMode.initial,
  });

  bool get isImmediateFeedback => feedbackMode == QuizFeedbackMode.immediate;

  /// Mandatory timer configuration check: user must have selected a timer mode
  /// with a positive duration.
  bool get isValid {
    if (timerMode == null) return false;
    return switch (timerMode!) {
      QuizTimerMode.totalQuiz => totalTimeMinutes > 0,
      QuizTimerMode.perQuestion => perQuestionSeconds > 0,
    };
  }

  int get initialTimerSeconds => switch (timerMode ?? QuizTimerMode.totalQuiz) {
        QuizTimerMode.totalQuiz => totalTimeMinutes * 60,
        QuizTimerMode.perQuestion => perQuestionSeconds,
      };

  int get configuredTimerValueSeconds => initialTimerSeconds;

  QuizSessionConfig copyWith({
    QuizTimerMode? timerMode,
    int? totalTimeMinutes,
    int? perQuestionSeconds,
    bool? enableAiHints,
    QuizFeedbackMode? feedbackMode,
    QuizGenerationMode? generationMode,
  }) {
    return QuizSessionConfig(
      timerMode: timerMode ?? this.timerMode,
      totalTimeMinutes: totalTimeMinutes ?? this.totalTimeMinutes,
      perQuestionSeconds: perQuestionSeconds ?? this.perQuestionSeconds,
      enableAiHints: enableAiHints ?? this.enableAiHints,
      feedbackMode: feedbackMode ?? this.feedbackMode,
      generationMode: generationMode ?? this.generationMode,
    );
  }

  @override
  List<Object?> get props => [
        timerMode,
        totalTimeMinutes,
        perQuestionSeconds,
        enableAiHints,
        feedbackMode,
        generationMode,
      ];
}
