import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../domain/repositories/upload_repository.dart';
import '../models/ai_suggestion_model.dart';
import '../models/generated_quiz_model.dart';
import '../models/quiz_config_model.dart';
import '../models/uploaded_document_model.dart';
import '../services/document_parser_service.dart';
import '../services/file_picker_service.dart';
import '../services/material_storage_service.dart';
import '../services/quiz_material_persistence_service.dart';
import '../services/quiz_storage_service.dart';
import '../services/upload_ai_service.dart';

/// Concrete [UploadRepository] coordinating local parsing, Gemini AI, and Firestore.
class UploadRepositoryImpl implements UploadRepository {
  final FilePickerService _filePickerService;
  final DocumentParserService _documentParserService;
  final UploadAiService _uploadAiService;
  final QuizStorageService _quizStorageService;
  final QuizMaterialPersistenceService _materialPersistenceService;
  final MaterialStorageService _materialStorageService;
  final Uuid _uuid;

  UploadRepositoryImpl({
    required this._filePickerService,
    required this._documentParserService,
    required this._uploadAiService,
    required this._quizStorageService,
    required this._materialPersistenceService,
    required this._materialStorageService,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  @override
  Future<UploadedDocumentModel?> pickAndParseDocument({
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.pickingFile, 0.05);
    final picked = await _filePickerService.pickDocument();
    if (picked == null) return null;

    onProgress?.call(UploadOperationStage.validatingFile, 0.15);
    return _documentParserService.parse(picked, onProgress: onProgress);
  }

  @override
  Future<UploadedDocumentModel?> pickAndParseImage({
    required bool fromCamera,
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.pickingFile, 0.05);
    final picked = await _filePickerService.pickImage(fromCamera: fromCamera);
    if (picked == null) return null;

    onProgress?.call(UploadOperationStage.validatingFile, 0.15);
    return _documentParserService.parse(picked, onProgress: onProgress);
  }

  @override
  Future<UploadedDocumentModel> parseDroppedFile({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.validatingFile, 0.1);
    final payload = await _filePickerService.validateAndBuildPayload(
      filePath: filePath,
      fileName: fileName,
      bytes: bytes,
    );
    return _documentParserService.parse(payload, onProgress: onProgress);
  }

  @override
  Future<AiDocumentSuggestionModel> suggestDocumentMetadata(
    UploadedDocumentModel document,
  ) {
    return _uploadAiService.suggestDocumentMetadata(document);
  }

  @override
  Future<GeneratedQuizModel> generateAndSaveQuiz({
    required UploadedDocumentModel document,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.savingQuiz, 0.05);

    final localFilePath = await _materialPersistenceService.copyMaterialLocally(document);

    await _materialPersistenceService.saveSubmission(
      document: document,
      config: config,
      localFilePath: localFilePath,
      supabaseFilePath: null,
    );

    String? supabaseFilePath;
    try {
      supabaseFilePath = await _materialStorageService.uploadMaterial(
        document: document,
        localFilePath: localFilePath,
      );

      await _materialPersistenceService.saveSubmission(
        document: document,
        config: config,
        localFilePath: localFilePath,
        supabaseFilePath: supabaseFilePath,
      );
    } on MaterialStorageException {
      rethrow;
    }

    onProgress?.call(UploadOperationStage.savingQuiz, 0.15);

    final questions = await _uploadAiService.generateQuizQuestions(
      document: document,
      config: config,
      onProgress: onProgress,
    );

    final quiz = GeneratedQuizModel(
      id: _uuid.v4(),
      userId: _quizStorageService.currentUserId,
      title: config.subjectTitle.trim().isNotEmpty
          ? config.subjectTitle.trim()
          : document.fileNameWithoutExtension,
      knowledgeDomain: config.knowledgeDomain,
      sourceFileName: document.fileName,
      sourceFileSizeBytes: document.sizeBytes,
      sourceUnitCount: document.unitCount,
      config: config,
      questions: questions,
      creditsConsumed: config.creditsRequired,
      createdAt: DateTime.now(),
    );

    onProgress?.call(UploadOperationStage.savingQuiz, 0.9);
    await _quizStorageService.saveGeneratedQuiz(quiz);
    onProgress?.call(UploadOperationStage.savingQuiz, 1.0);

    return quiz;
  }

  @override
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20}) {
    return _quizStorageService.fetchUserQuizzes(limit: limit);
  }
}
