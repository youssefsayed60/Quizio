import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/revision_question_model.dart';
import '../../data/models/topic_performance_model.dart';

/// Contract for quiz persistence, history, revision list, AI hints, and retry generation.
abstract class QuizRepository {
  Future<void> saveQuizLocally(GeneratedQuizModel quiz);

  Future<List<GeneratedQuizModel>> getSavedQuizzes({int limit = 50});

  Future<GeneratedQuizModel?> getQuizById(String quizId);

  Future<QuizAttemptModel> saveQuizAttempt(QuizAttemptModel attempt);

  Future<List<QuizAttemptModel>> getLearningHistory({int limit = 100});

  Future<List<QuizAttemptModel>> getAttemptsForSeries(String seriesId);

  Future<int> getNextAttemptNumber(String seriesId);

  Future<void> addToRevisionList(RevisionQuestionModel item);

  Future<void> removeFromRevisionList(String idOrQuestionId);

  Future<List<RevisionQuestionModel>> getRevisionList();

  Future<List<TopicPerformanceModel>> getWeakTopics({int limit = 10});

  Future<String> requestQuestionHint({
    required QuizQuestionModel question,
    required String knowledgeDomain,
    String? quizLanguage,
  });

  Future<GeneratedQuizModel> generateNewQuestionsForRetry({
    required GeneratedQuizModel baseQuiz,
    required QuizDifficulty targetDifficulty,
    int? questionCount,
  });

  Future<GeneratedQuizModel> updateQuizVisibility({
    required GeneratedQuizModel quiz,
    required bool isPublic,
  });
}
