import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_db.dart';
import '../../../upload/data/models/quiz_config_model.dart';

/// A question saved by the user to their personal Revision List for focused review.
class RevisionQuestionModel extends Equatable {
  final String id;
  final String userId;
  final String quizId;
  final String quizTitle;
  final String knowledgeDomain;
  final String academicTopic;
  final String questionId;
  final QuizQuestionType questionType;
  final String question;
  final List<String> options;
  final String userSelectedAnswer;
  final int? correctOptionIndex;
  final String correctAnswer;
  final String explanation;
  final QuizDifficulty difficulty;
  final DateTime addedAt;

  const RevisionQuestionModel({
    required this.id,
    required this.userId,
    required this.quizId,
    required this.quizTitle,
    required this.knowledgeDomain,
    required this.academicTopic,
    required this.questionId,
    required this.questionType,
    required this.question,
    required this.options,
    required this.userSelectedAnswer,
    this.correctOptionIndex,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    required this.addedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'quizId': quizId,
      'quizTitle': quizTitle,
      'knowledgeDomain': knowledgeDomain,
      'academicTopic': academicTopic,
      'questionId': questionId,
      'questionType': questionType.value,
      'question': question,
      'options': options,
      'userSelectedAnswer': userSelectedAnswer,
      'correctOptionIndex': correctOptionIndex,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'difficulty': difficulty.value,
      'addedAt': addedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestoreMap() => toMap();

  factory RevisionQuestionModel.fromMap(Map<String, dynamic> map) {
    final addedAt = SupabaseDb.parseDateTime(map['addedAt']) ?? DateTime.now();

    return RevisionQuestionModel(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      quizId: map['quizId'] as String? ?? '',
      quizTitle: map['quizTitle'] as String? ?? '',
      knowledgeDomain: map['knowledgeDomain'] as String? ?? 'General',
      academicTopic: map['academicTopic'] as String? ?? 'General',
      questionId: map['questionId'] as String? ?? '',
      questionType: QuizQuestionType.fromString(map['questionType'] as String?),
      question: map['question'] as String? ?? '',
      options: (map['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      userSelectedAnswer: map['userSelectedAnswer'] as String? ?? '',
      correctOptionIndex: (map['correctOptionIndex'] as num?)?.toInt(),
      correctAnswer: map['correctAnswer'] as String? ?? '',
      explanation: map['explanation'] as String? ?? '',
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      addedAt: addedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        quizId,
        quizTitle,
        knowledgeDomain,
        academicTopic,
        questionId,
        questionType,
        question,
        options,
        userSelectedAnswer,
        correctOptionIndex,
        correctAnswer,
        explanation,
        difficulty,
        addedAt,
      ];
}
