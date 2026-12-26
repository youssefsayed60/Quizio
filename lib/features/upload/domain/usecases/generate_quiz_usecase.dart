import '../../data/models/generated_quiz_model.dart';
import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../errors/upload_exception.dart';
import '../repositories/upload_repository.dart';

/// Validates quiz configuration, generates questions via AI across all
/// uploaded documents, and saves the quiz.
class GenerateQuizUseCase {
  final UploadRepository _repository;

  const GenerateQuizUseCase(this._repository);

  Future<GeneratedQuizModel> call({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  }) {
    if (documents.isEmpty) {
      throw const DocumentParsingException(
        'Please upload at least one study document first.',
      );
    }

    final normalizedTitle = config.subjectTitle.trim().isNotEmpty
        ? config.subjectTitle.trim()
        : documents.first.fileNameWithoutExtension;

    if (config.questionTypes.isEmpty) {
      throw const InvalidQuizConfigException(
        'Please select at least one question type.',
      );
    }

    if (config.questionCount <= 0) {
      throw const InvalidQuizConfigException(
        'Please choose a valid number of questions.',
      );
    }

    if (config.knowledgeDomain.trim().isEmpty) {
      throw const InvalidQuizConfigException(
        'Please select a knowledge domain.',
      );
    }

    final normalizedConfig = config.copyWith(subjectTitle: normalizedTitle);

    return _repository.generateAndSaveQuiz(
      documents: documents,
      config: normalizedConfig,
      onProgress: onProgress,
    );
  }
}
