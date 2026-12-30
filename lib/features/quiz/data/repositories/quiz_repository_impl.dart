import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../../upload/data/services/quiz_storage_service.dart';
import '../../data/models/quiz_attempt_model.dart';
import '../../data/models/revision_question_model.dart';
import '../../data/models/topic_performance_model.dart';
import '../../data/services/quiz_ai_service.dart';
import '../../data/services/quiz_history_remote_service.dart';
import '../../data/services/quiz_local_database.dart';
import '../../domain/repositories/quiz_repository.dart';

class QuizRepositoryImpl implements QuizRepository {
  final QuizLocalDatabase _localDb;
  final QuizHistoryRemoteService _remoteService;
  final QuizAiService _aiService;
  final QuizStorageService? _quizStorageService;

  QuizRepositoryImpl({
    required this._localDb,
    required this._remoteService,
    required this._aiService,
    this._quizStorageService,
  });

  @override
  Future<void> saveQuizLocally(GeneratedQuizModel quiz) {
    return _localDb.saveQuiz(quiz);
  }

  @override
  Future<List<GeneratedQuizModel>> getSavedQuizzes({int limit = 50}) {
    return _localDb.getSavedQuizzes(limit: limit);
  }

  @override
  Future<GeneratedQuizModel?> getQuizById(String quizId) {
    return _localDb.getQuizById(quizId);
  }

  @override
  Future<QuizAttemptModel> saveQuizAttempt(QuizAttemptModel attempt) async {
    await _localDb.saveAttempt(attempt);
    await _remoteService.saveAttemptAndUpdateUserStats(attempt);
    return attempt;
  }

  @override
  Future<List<QuizAttemptModel>> getLearningHistory({int limit = 100}) async {
    final local = await _localDb.getAllAttempts(limit: limit);
    if (local.isNotEmpty) return local;
    return _remoteService.fetchRemoteAttempts(limit: limit);
  }

  @override
  Future<List<QuizAttemptModel>> getAttemptsForSeries(String seriesId) {
    return _localDb.getAttemptsForSeries(seriesId);
  }

  @override
  Future<int> getNextAttemptNumber(String seriesId) {
    return _localDb.getNextAttemptNumber(seriesId);
  }

  @override
  Future<void> addToRevisionList(RevisionQuestionModel item) async {
    await _localDb.addRevisionQuestion(item);
    await _remoteService.saveRevisionQuestion(item);
  }

  @override
  Future<void> removeFromRevisionList(String idOrQuestionId) async {
    await _localDb.removeRevisionQuestion(idOrQuestionId);
    await _remoteService.removeRevisionQuestion(idOrQuestionId);
  }

  @override
  Future<List<RevisionQuestionModel>> getRevisionList() {
    return _localDb.getRevisionList();
  }

  @override
  Future<List<TopicPerformanceModel>> getWeakTopics({int limit = 10}) {
    return _localDb.getWeakTopics(limit: limit);
  }

  @override
  Future<String> requestQuestionHint({
    required QuizQuestionModel question,
    required String knowledgeDomain,
    String? quizLanguage,
  }) {
    return _aiService.generateQuestionHint(
      question: question,
      knowledgeDomain: knowledgeDomain,
      quizLanguage: quizLanguage,
    );
  }

  @override
  Future<GeneratedQuizModel> generateNewQuestionsForRetry({
    required GeneratedQuizModel baseQuiz,
    required QuizDifficulty targetDifficulty,
    int? questionCount,
  }) async {
    final generated = await _aiService.generateNewQuestionsFromSource(
      baseQuiz: baseQuiz,
      targetDifficulty: targetDifficulty,
      questionCount: questionCount,
    );
    await _localDb.saveQuiz(generated);
    return generated;
  }

  @override
  Future<GeneratedQuizModel> updateQuizVisibility({
    required GeneratedQuizModel quiz,
    required bool isPublic,
  }) async {
    final storage = _quizStorageService;
    final updated = storage != null
        ? await storage.updateQuizPublicStatus(quiz: quiz, isPublic: isPublic)
        : quiz.copyWith(
            isPublic: isPublic,
            config: quiz.config.copyWith(isPublic: isPublic),
          );
    await _localDb.saveQuiz(updated);
    return updated;
  }
}
