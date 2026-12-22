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
  /// Opens the platform file picker allowing one or multiple documents.
  /// Returns an empty list if the user cancels the picker.
  Future<List<UploadedDocumentModel>> pickAndParseDocuments({
    bool allowMultiple = true,
    UploadProgressCallback? onProgress,
  });

  /// Opens the gallery (multi-select supported) or camera and parses/OCRs images.
  /// Returns an empty list if the user cancels the picker.
  Future<List<UploadedDocumentModel>> pickAndParseImages({
    required bool fromCamera,
    bool allowMultiple = true,
    UploadProgressCallback? onProgress,
  });

  /// Validates and parses a single file received via drag-and-drop or share intent.
  Future<UploadedDocumentModel> parseDroppedFile({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    UploadProgressCallback? onProgress,
  });

  /// Uses AI to suggest a subject title and knowledge domain chips
  /// across one or more uploaded documents.
  Future<AiDocumentSuggestionModel> suggestDocumentsMetadata(
    List<UploadedDocumentModel> documents,
  );

  /// Generates a quiz from one or more parsed documents and user configuration,
  /// and persists both the source materials and generated quiz.
  Future<GeneratedQuizModel> generateAndSaveQuiz({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  });

  /// Loads previously generated quizzes for the authenticated user.
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20});
}
