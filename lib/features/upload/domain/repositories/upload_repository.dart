import 'dart:typed_data';

import '../../data/models/ai_suggestion_model.dart';
import '../../data/models/generated_quiz_model.dart';
import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';

/// Processing stage reported while parsing documents or generating quizzes.
enum UploadOperationStage {
  pickingFile,
  validatingFile,
  readingDocument,
  runningOcr,
  suggestingMetadata,
  generatingQuestions,
  savingQuiz,
}

typedef UploadProgressCallback = void Function(
  UploadOperationStage stage,
  double progress,
);

/// Abstract contract for the upload & quiz generation feature.
abstract class UploadRepository {
  /// Opens the platform file picker and parses the selected document.
  /// Returns `null` if the user cancels the picker.
  Future<UploadedDocumentModel?> pickAndParseDocument({
    UploadProgressCallback? onProgress,
  });

  /// Opens the gallery or camera via `image_picker` and parses/OCRs the image.
  /// Returns `null` if the user cancels the picker.
  Future<UploadedDocumentModel?> pickAndParseImage({
    required bool fromCamera,
    UploadProgressCallback? onProgress,
  });

  /// Validates and parses a file received via drag-and-drop or share intent.
  Future<UploadedDocumentModel> parseDroppedFile({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    UploadProgressCallback? onProgress,
  });

  /// Uses AI to suggest a subject title and knowledge domain chips.
  Future<AiDocumentSuggestionModel> suggestDocumentMetadata(
    UploadedDocumentModel document,
  );

  /// Generates a quiz from the parsed document and user configuration,
  /// and persists it for the current user.
  Future<GeneratedQuizModel> generateAndSaveQuiz({
    required UploadedDocumentModel document,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  });

  /// Loads previously generated quizzes for the authenticated user.
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20});
}
