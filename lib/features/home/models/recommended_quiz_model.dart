import 'package:equatable/equatable.dart';
import '../../upload/data/models/generated_quiz_model.dart';

enum QuizDifficulty { easy, medium, hard }

enum QuizIconType { neuro, bio }

class RecommendedQuizModel extends Equatable {
  final String id;
  final String? categoryKey;
  final String category;
  final QuizDifficulty difficulty;
  final String? titleKey;
  final String title;
  final String? descriptionKey;
  final String description;
  final int durationMinutes;
  final int questionCount;
  final int xpReward;
  final bool isPrimaryCta;
  final QuizIconType iconType;
  final GeneratedQuizModel? quiz;

  const RecommendedQuizModel({
    required this.id,
    this.categoryKey,
    required this.category,
    required this.difficulty,
    this.titleKey,
    required this.title,
    this.descriptionKey,
    required this.description,
    required this.durationMinutes,
    required this.questionCount,
    required this.xpReward,
    required this.isPrimaryCta,
    required this.iconType,
    this.quiz,
  });

  @override
  List<Object?> get props => [
        id,
        categoryKey,
        category,
        difficulty,
        titleKey,
        title,
        descriptionKey,
        description,
        durationMinutes,
        questionCount,
        xpReward,
        isPrimaryCta,
        iconType,
        quiz,
      ];
}
