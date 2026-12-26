import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../upload/data/models/quiz_config_model.dart';
import 'quiz_session_config.dart';

/// Recorded evaluation for a single question inside a quiz attempt.
class QuestionAttemptResult extends Equatable {
  final String questionId;
  final String questionText;
  final QuizQuestionType questionType;
  final List<String> options;
  final int? selectedOptionIndex;
  final String? selectedAnswerText;
  final int? correctOptionIndex;
  final String correctAnswerText;
  final String explanation;
  final String academicTopic;
  final QuizDifficulty difficulty;
  final bool isCorrect;
  final bool isUnanswered;
  final bool usedHint;
  final String? aiHintText;
  final int timeSpentSeconds;

  const QuestionAttemptResult({
    required this.questionId,
    required this.questionText,
    required this.questionType,
    required this.options,
    this.selectedOptionIndex,
    this.selectedAnswerText,
    this.correctOptionIndex,
    required this.correctAnswerText,
    required this.explanation,
    required this.academicTopic,
    required this.difficulty,
    required this.isCorrect,
    required this.isUnanswered,
    this.usedHint = false,
    this.aiHintText,
    this.timeSpentSeconds = 0,
  });

  bool get isIncorrect => !isUnanswered && !isCorrect;

  String get displaySelectedAnswer {
    if (isUnanswered) return 'Unanswered';
    if (selectedAnswerText != null && selectedAnswerText!.trim().isNotEmpty) {
      return selectedAnswerText!.trim();
    }
    if (selectedOptionIndex != null &&
        selectedOptionIndex! >= 0 &&
        selectedOptionIndex! < options.length) {
      return options[selectedOptionIndex!];
    }
    return 'Unanswered';
  }

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'questionText': questionText,
      'questionType': questionType.value,
      'options': options,
      'selectedOptionIndex': selectedOptionIndex,
      'selectedAnswerText': selectedAnswerText,
      'correctOptionIndex': correctOptionIndex,
      'correctAnswerText': correctAnswerText,
      'explanation': explanation,
      'academicTopic': academicTopic,
      'difficulty': difficulty.value,
      'isCorrect': isCorrect,
      'isUnanswered': isUnanswered,
      'usedHint': usedHint,
      if (aiHintText != null) 'aiHintText': aiHintText,
      'timeSpentSeconds': timeSpentSeconds,
    };
  }

  factory QuestionAttemptResult.fromMap(Map<String, dynamic> map) {
    return QuestionAttemptResult(
      questionId: map['questionId'] as String? ?? '',
      questionText: map['questionText'] as String? ?? '',
      questionType: QuizQuestionType.fromString(map['questionType'] as String?),
      options: (map['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      selectedOptionIndex: (map['selectedOptionIndex'] as num?)?.toInt(),
      selectedAnswerText: map['selectedAnswerText'] as String?,
      correctOptionIndex: (map['correctOptionIndex'] as num?)?.toInt(),
      correctAnswerText: map['correctAnswerText'] as String? ?? '',
      explanation: map['explanation'] as String? ?? '',
      academicTopic: map['academicTopic'] as String? ?? 'General',
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      isCorrect: map['isCorrect'] as bool? ?? false,
      isUnanswered: map['isUnanswered'] as bool? ?? false,
      usedHint: map['usedHint'] as bool? ?? false,
      aiHintText: map['aiHintText'] as String?,
      timeSpentSeconds: (map['timeSpentSeconds'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        questionId,
        questionText,
        questionType,
        options,
        selectedOptionIndex,
        selectedAnswerText,
        correctOptionIndex,
        correctAnswerText,
        explanation,
        academicTopic,
        difficulty,
        isCorrect,
        isUnanswered,
        usedHint,
        aiHintText,
        timeSpentSeconds,
      ];
}

/// Achievement badge unlocked upon completing a quiz attempt.
class QuizAchievementUnlock extends Equatable {
  final String id;
  final String title;
  final String subtitle;
  final String badgeType;

  const QuizAchievementUnlock({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeType,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'badgeType': badgeType,
    };
  }

  factory QuizAchievementUnlock.fromMap(Map<String, dynamic> map) {
    return QuizAchievementUnlock(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      subtitle: map['subtitle'] as String? ?? '',
      badgeType: map['badgeType'] as String? ?? 'trophy',
    );
  }

  @override
  List<Object?> get props => [id, title, subtitle, badgeType];
}

/// Persisted record of a single completed quiz attempt.
class QuizAttemptModel extends Equatable {
  final String id;
  final String quizId;
  final String seriesId;
  final String userId;
  final String quizTitle;
  final String knowledgeDomain;
  final QuizDifficulty difficulty;
  final QuizGenerationMode generationMode;
  final int attemptNumber;
  final int totalQuestions;
  final int correctCount;
  final int incorrectCount;
  final int unansweredCount;
  final double scorePercentage;
  final int completionTimeSeconds;
  final int xpEarned;
  final int hintsUsedCount;
  final QuizTimerMode timerMode;
  final int timerValueSeconds;
  final bool immediateFeedback;
  final List<QuestionAttemptResult> answers;
  final Map<String, int> weakTopics;
  final List<QuizAchievementUnlock> unlockedAchievements;
  final DateTime completedAt;

  const QuizAttemptModel({
    required this.id,
    required this.quizId,
    required this.seriesId,
    required this.userId,
    required this.quizTitle,
    required this.knowledgeDomain,
    required this.difficulty,
    required this.generationMode,
    required this.attemptNumber,
    required this.totalQuestions,
    required this.correctCount,
    required this.incorrectCount,
    required this.unansweredCount,
    required this.scorePercentage,
    required this.completionTimeSeconds,
    required this.xpEarned,
    required this.hintsUsedCount,
    required this.timerMode,
    required this.timerValueSeconds,
    required this.immediateFeedback,
    required this.answers,
    required this.weakTopics,
    required this.unlockedAchievements,
    required this.completedAt,
  });

  int get roundedScore => scorePercentage.round().clamp(0, 100);

  List<QuestionAttemptResult> get incorrectAnswers =>
      answers.where((a) => a.isIncorrect).toList();

  List<QuestionAttemptResult> get unansweredAnswers =>
      answers.where((a) => a.isUnanswered).toList();

  String get formattedCompletionTime {
    final minutes = completionTimeSeconds ~/ 60;
    final seconds = completionTimeSeconds % 60;
    if (minutes > 0) {
      return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
    }
    return '${seconds}s';
  }

  QuizAttemptModel copyWith({
    int? attemptNumber,
    List<QuizAchievementUnlock>? unlockedAchievements,
  }) {
    return QuizAttemptModel(
      id: id,
      quizId: quizId,
      seriesId: seriesId,
      userId: userId,
      quizTitle: quizTitle,
      knowledgeDomain: knowledgeDomain,
      difficulty: difficulty,
      generationMode: generationMode,
      attemptNumber: attemptNumber ?? this.attemptNumber,
      totalQuestions: totalQuestions,
      correctCount: correctCount,
      incorrectCount: incorrectCount,
      unansweredCount: unansweredCount,
      scorePercentage: scorePercentage,
      completionTimeSeconds: completionTimeSeconds,
      xpEarned: xpEarned,
      hintsUsedCount: hintsUsedCount,
      timerMode: timerMode,
      timerValueSeconds: timerValueSeconds,
      immediateFeedback: immediateFeedback,
      answers: answers,
      weakTopics: weakTopics,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
      completedAt: completedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'quizId': quizId,
      'seriesId': seriesId,
      'userId': userId,
      'quizTitle': quizTitle,
      'knowledgeDomain': knowledgeDomain,
      'difficulty': difficulty.value,
      'generationMode': generationMode.value,
      'attemptNumber': attemptNumber,
      'totalQuestions': totalQuestions,
      'correctCount': correctCount,
      'incorrectCount': incorrectCount,
      'unansweredCount': unansweredCount,
      'scorePercentage': scorePercentage,
      'completionTimeSeconds': completionTimeSeconds,
      'xpEarned': xpEarned,
      'hintsUsedCount': hintsUsedCount,
      'timerMode': timerMode.value,
      'timerValueSeconds': timerValueSeconds,
      'immediateFeedback': immediateFeedback,
      'answers': answers.map((a) => a.toMap()).toList(),
      'weakTopics': weakTopics,
      'unlockedAchievements':
          unlockedAchievements.map((a) => a.toMap()).toList(),
      'completedAt': completedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() {
    final map = toMap();
    map['completedAt'] = Timestamp.fromDate(completedAt);
    return map;
  }

  factory QuizAttemptModel.fromMap(Map<String, dynamic> map) {
    final rawCompleted = map['completedAt'];
    DateTime completedAt;
    if (rawCompleted is Timestamp) {
      completedAt = rawCompleted.toDate();
    } else if (rawCompleted is String) {
      completedAt = DateTime.tryParse(rawCompleted) ?? DateTime.now();
    } else {
      completedAt = DateTime.now();
    }

    final rawWeak = (map['weakTopics'] as Map?) ?? const {};
    final weakTopics = <String, int>{};
    rawWeak.forEach((key, value) {
      if (value is num) {
        weakTopics[key.toString()] = value.toInt();
      }
    });

    return QuizAttemptModel(
      id: map['id'] as String? ?? '',
      quizId: map['quizId'] as String? ?? '',
      seriesId: map['seriesId'] as String? ?? (map['quizId'] as String? ?? ''),
      userId: map['userId'] as String? ?? '',
      quizTitle: map['quizTitle'] as String? ?? '',
      knowledgeDomain: map['knowledgeDomain'] as String? ?? 'General',
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      generationMode:
          QuizGenerationMode.fromString(map['generationMode'] as String?),
      attemptNumber: (map['attemptNumber'] as num?)?.toInt() ?? 1,
      totalQuestions: (map['totalQuestions'] as num?)?.toInt() ?? 0,
      correctCount: (map['correctCount'] as num?)?.toInt() ?? 0,
      incorrectCount: (map['incorrectCount'] as num?)?.toInt() ?? 0,
      unansweredCount: (map['unansweredCount'] as num?)?.toInt() ?? 0,
      scorePercentage: (map['scorePercentage'] as num?)?.toDouble() ?? 0.0,
      completionTimeSeconds:
          (map['completionTimeSeconds'] as num?)?.toInt() ?? 0,
      xpEarned: (map['xpEarned'] as num?)?.toInt() ?? 0,
      hintsUsedCount: (map['hintsUsedCount'] as num?)?.toInt() ?? 0,
      timerMode: QuizTimerMode.fromString(map['timerMode'] as String?),
      timerValueSeconds: (map['timerValueSeconds'] as num?)?.toInt() ?? 0,
      immediateFeedback: map['immediateFeedback'] as bool? ?? true,
      answers: (map['answers'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => QuestionAttemptResult.fromMap(e.cast<String, dynamic>()))
          .toList(),
      weakTopics: weakTopics,
      unlockedAchievements:
          (map['unlockedAchievements'] as List<dynamic>? ?? const [])
              .whereType<Map>()
              .map(
                (e) =>
                    QuizAchievementUnlock.fromMap(e.cast<String, dynamic>()),
              )
              .toList(),
      completedAt: completedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        quizId,
        seriesId,
        userId,
        quizTitle,
        knowledgeDomain,
        difficulty,
        generationMode,
        attemptNumber,
        totalQuestions,
        correctCount,
        incorrectCount,
        unansweredCount,
        scorePercentage,
        completionTimeSeconds,
        xpEarned,
        hintsUsedCount,
        timerMode,
        timerValueSeconds,
        immediateFeedback,
        answers,
        weakTopics,
        unlockedAchievements,
        completedAt,
      ];
}
