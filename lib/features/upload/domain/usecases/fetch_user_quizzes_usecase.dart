import '../../data/models/generated_quiz_model.dart';
import '../repositories/upload_repository.dart';

/// Fetches previously generated quizzes for the signed-in user.
class FetchUserQuizzesUseCase {
  final UploadRepository _repository;

  const FetchUserQuizzesUseCase(this._repository);

  Future<List<GeneratedQuizModel>> call({int limit = 20}) {
    return _repository.fetchUserQuizzes(limit: limit);
  }
}
