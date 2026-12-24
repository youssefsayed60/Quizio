import 'dart:typed_data';

import '../../../library/data/models/library_material_model.dart';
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
  savingLocally,
  uploadingFile,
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
  /// Opens the platform file picker allowing one or multiple documents,
  /// parses them, saves them to local DB, and uploads them to Supabase.
  /// Returns an empty list if the user cancels the picker.
  Future<List<UploadedDocumentModel>> pickAndParseDocuments({
    bool allowMultiple = true,
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  });

  /// Opens the gallery (multi-select supported) or camera, parses/OCRs images,
  /// saves them to local DB, and uploads them to Supabase.
  /// Returns an empty list if the user cancels the picker.
  Future<List<UploadedDocumentModel>> pickAndParseImages({
    required bool fromCamera,
    bool allowMultiple = true,
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  });

  /// Validates and parses a single file received via drag-and-drop or share intent,
  /// saves it to local DB, and uploads it to Supabase.
  Future<UploadedDocumentModel> parseDroppedFile({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
  });

  /// Uses AI to suggest a subject title and knowledge domain chips
  /// across one or more uploaded documents.
  Future<AiDocumentSuggestionModel> suggestDocumentsMetadata(
    List<UploadedDocumentModel> documents,
  );

  /// Generates a quiz from one or more already-uploaded documents and user
  /// configuration, and saves the generated quiz.
  Future<GeneratedQuizModel> generateAndSaveQuiz({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  });

  /// Loads previously generated quizzes for the authenticated user.
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20});

  /// Parses already-stored [LibraryMaterialModel] items with OCR enabled so they
  /// can be configured for quiz generation without re-uploading.
  Future<List<UploadedDocumentModel>> parseLibraryMaterials({
    required List<LibraryMaterialModel> materials,
    UploadProgressCallback? onProgress,
  });
}
