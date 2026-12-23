import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'quiz_config_model.dart';

/// A single generated quiz question returned by Gemini and stored in Firestore.
class QuizQuestionModel extends Equatable {
  final String id;
  final QuizQuestionType type;
  final String question;
  final List<String> options;
  final int? correctOptionIndex;
  final String correctAnswer;
  final String explanation;
  final String? topicTag;
  final QuizDifficulty difficulty;

  const QuizQuestionModel({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    this.correctOptionIndex,
    this.topicTag,
  });

  factory QuizQuestionModel.fromMap(
    Map<String, dynamic> map, {
    String? fallbackId,
    QuizDifficulty? fallbackDifficulty,
  }) {
    final type = QuizQuestionType.fromString(map['type'] as String?);
    final options = (map['options'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    int? correctIndex = (map['correctOptionIndex'] as num?)?.toInt();
    var correctAnswer = (map['correctAnswer'] as String? ?? '').trim();

    if (type != QuizQuestionType.fillInBlank && options.isNotEmpty) {
      if (correctIndex == null ||
          correctIndex < 0 ||
          correctIndex >= options.length) {
        final matchIndex = options.indexWhere(
          (opt) => opt.toLowerCase() == correctAnswer.toLowerCase(),
        );
        correctIndex = matchIndex >= 0 ? matchIndex : 0;
      }
      if (correctAnswer.isEmpty) {
        correctAnswer = options[correctIndex];
      }
    } else if (type == QuizQuestionType.fillInBlank) {
      correctIndex = null;
    }

    return QuizQuestionModel(
      id: (map['id'] as String?)?.trim().isNotEmpty == true
          ? (map['id'] as String).trim()
          : (fallbackId ?? ''),
      type: type,
      question: (map['question'] as String? ?? '').trim(),
      options: options,
      correctOptionIndex: correctIndex,
      correctAnswer: correctAnswer,
      explanation: (map['explanation'] as String? ?? '').trim(),
      topicTag: (map['topicTag'] as String?)?.trim(),
      difficulty: map['difficulty'] != null
          ? QuizDifficulty.fromString(map['difficulty'] as String?)
          : (fallbackDifficulty ?? QuizDifficulty.medium),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.value,
      'question': question,
      'options': options,
      'correctOptionIndex': correctOptionIndex,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'topicTag': topicTag,
      'difficulty': difficulty.value,
    };
  }

  @override
  List<Object?> get props => [
        id,
        type,
        question,
        options,
        correctOptionIndex,
        correctAnswer,
        explanation,
        topicTag,
        difficulty,
      ];
}

/// Complete quiz generated from one or more uploaded documents.
class GeneratedQuizModel extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String knowledgeDomain;
  final String sourceFileName;
  final List<String> sourceFileNames;
  final int sourceFileSizeBytes;
  final int sourceUnitCount;
  final QuizConfigModel config;
  final List<QuizQuestionModel> questions;
  final int creditsConsumed;
  final DateTime createdAt;

  const GeneratedQuizModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.knowledgeDomain,
    required this.sourceFileName,
    this.sourceFileNames = const [],
    required this.sourceFileSizeBytes,
    required this.sourceUnitCount,
    required this.config,
    required this.questions,
    required this.creditsConsumed,
    required this.createdAt,
  });

  int get questionCount => questions.length;

  int get estimatedMinutes => config.estimatedMinutes;

  Map<String, dynamic> toMap() {
    final resolvedNames = sourceFileNames.isNotEmpty
        ? sourceFileNames
        : (sourceFileName.isNotEmpty ? [sourceFileName] : const <String>[]);
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'knowledgeDomain': knowledgeDomain,
      'sourceFileName': sourceFileName,
      'sourceFileNames': resolvedNames,
      'sourceFileSizeBytes': sourceFileSizeBytes,
      'sourceUnitCount': sourceUnitCount,
      'config': config.toMap(),
      'questions': questions.map((q) => q.toMap()).toList(),
      'creditsConsumed': creditsConsumed,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory GeneratedQuizModel.fromMap(Map<String, dynamic> map) {
    final configMap = (map['config'] as Map?)?.cast<String, dynamic>() ?? {};
    final config = QuizConfigModel.fromMap(configMap);

    final rawQuestions = map['questions'] as List<dynamic>? ?? const [];
    final questions = <QuizQuestionModel>[];
    for (var i = 0; i < rawQuestions.length; i++) {
      final item = (rawQuestions[i] as Map).cast<String, dynamic>();
      questions.add(
        QuizQuestionModel.fromMap(
          item,
          fallbackId: 'q_${i + 1}',
          fallbackDifficulty: config.difficulty,
        ),
      );
    }

    final rawCreatedAt = map['createdAt'];
    DateTime createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    final sourceFileName = map['sourceFileName'] as String? ?? '';
    final parsedFileNames = (map['sourceFileNames'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        (sourceFileName.isNotEmpty ? [sourceFileName] : const <String>[]);

    return GeneratedQuizModel(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? config.subjectTitle,
      knowledgeDomain:
          map['knowledgeDomain'] as String? ?? config.knowledgeDomain,
      sourceFileName: sourceFileName,
      sourceFileNames: parsedFileNames,
      sourceFileSizeBytes: (map['sourceFileSizeBytes'] as num?)?.toInt() ?? 0,
      sourceUnitCount: (map['sourceUnitCount'] as num?)?.toInt() ?? 0,
      config: config,
      questions: questions,
      creditsConsumed: (map['creditsConsumed'] as num?)?.toInt() ?? 1,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        knowledgeDomain,
        sourceFileName,
        sourceFileNames,
        sourceFileSizeBytes,
        sourceUnitCount,
        config,
        questions,
        creditsConsumed,
        createdAt,
      ];
}
