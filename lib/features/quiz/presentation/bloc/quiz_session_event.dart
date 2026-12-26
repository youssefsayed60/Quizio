import 'package:equatable/equatable.dart';

import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/quiz_session_config.dart';

abstract class QuizSessionEvent extends Equatable {
  const QuizSessionEvent();

  @override
  List<Object?> get props => [];
}

class QuizSessionInitialized extends QuizSessionEvent {
  final QuizSessionConfig? initialConfig;
  const QuizSessionInitialized({this.initialConfig});

  @override
  List<Object?> get props => [initialConfig];
}

class TimerModeSelected extends QuizSessionEvent {
  final QuizTimerMode timerMode;
  const TimerModeSelected(this.timerMode);

  @override
  List<Object?> get props => [timerMode];
}

class TotalMinutesChanged extends QuizSessionEvent {
  final int minutes;
  const TotalMinutesChanged(this.minutes);

  @override
  List<Object?> get props => [minutes];
}

class PerQuestionSecondsChanged extends QuizSessionEvent {
  final int seconds;
  const PerQuestionSecondsChanged(this.seconds);

  @override
  List<Object?> get props => [seconds];
}

class AiHintsToggled extends QuizSessionEvent {
  final bool enabled;
  const AiHintsToggled(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class FeedbackModeChanged extends QuizSessionEvent {
  final QuizFeedbackMode mode;
  const FeedbackModeChanged(this.mode);

  @override
  List<Object?> get props => [mode];
}

class StartQuizSessionRequested extends QuizSessionEvent {
  const StartQuizSessionRequested();
}

class QuizTimerTicked extends QuizSessionEvent {
  const QuizTimerTicked();
}

class SelectOptionRequested extends QuizSessionEvent {
  final int optionIndex;
  const SelectOptionRequested(this.optionIndex);

  @override
  List<Object?> get props => [optionIndex];
}

class SubmitFillInBlankRequested extends QuizSessionEvent {
  final String answerText;
  const SubmitFillInBlankRequested(this.answerText);

  @override
  List<Object?> get props => [answerText];
}

class RequestAiHintRequested extends QuizSessionEvent {
  const RequestAiHintRequested();
}

class NextQuestionRequested extends QuizSessionEvent {
  const NextQuestionRequested();
}

class PreviousQuestionRequested extends QuizSessionEvent {
  const PreviousQuestionRequested();
}

class FinishQuizRequested extends QuizSessionEvent {
  const FinishQuizRequested();
}

class ToggleRevisionQuestionRequested extends QuizSessionEvent {
  final QuestionAttemptResult result;
  const ToggleRevisionQuestionRequested(this.result);

  @override
  List<Object?> get props => [result];
}

class RetryQuizRequested extends QuizSessionEvent {
  final QuizGenerationMode mode;
  final QuizDifficulty difficulty;
  final int? questionCount;

  const RetryQuizRequested({
    required this.mode,
    required this.difficulty,
    this.questionCount,
  });

  @override
  List<Object?> get props => [mode, difficulty, questionCount];
}

class ClearQuizSessionError extends QuizSessionEvent {
  const ClearQuizSessionError();
}
