import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/errors/upload_exception.dart';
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

/// Concrete [UploadRepository] coordinating local parsing, Gemini AI, and storage.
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
  Future<List<UploadedDocumentModel>> pickAndParseDocuments({
    bool allowMultiple = true,
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.pickingFile, 0.05);
    final pickedList =
        await _filePickerService.pickDocuments(allowMultiple: allowMultiple);
    if (pickedList.isEmpty) return const [];

    onProgress?.call(UploadOperationStage.validatingFile, 0.15);
    return _parsePayloads(pickedList, onProgress: onProgress);
  }

  @override
  Future<List<UploadedDocumentModel>> pickAndParseImages({
    required bool fromCamera,
    bool allowMultiple = true,
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.pickingFile, 0.05);
    final pickedList = await _filePickerService.pickImages(
      fromCamera: fromCamera,
      allowMultiple: allowMultiple,
    );
    if (pickedList.isEmpty) return const [];

    onProgress?.call(UploadOperationStage.validatingFile, 0.15);
    return _parsePayloads(pickedList, onProgress: onProgress);
  }

  Future<List<UploadedDocumentModel>> _parsePayloads(
    List<PickedFilePayload> payloads, {
    UploadProgressCallback? onProgress,
  }) async {
    final parsedDocuments = <UploadedDocumentModel>[];
    final total = payloads.length;

    for (var i = 0; i < total; i++) {
      final payload = payloads[i];
      final doc = await _documentParserService.parse(
        payload,
        onProgress: (stage, fileProgress) {
          final overallProgress = 0.15 + (0.85 * ((i + fileProgress) / total));
          onProgress?.call(stage, overallProgress.clamp(0.0, 1.0));
        },
      );
      parsedDocuments.add(doc);
    }

    return parsedDocuments;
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
  Future<AiDocumentSuggestionModel> suggestDocumentsMetadata(
    List<UploadedDocumentModel> documents,
  ) {
    return _uploadAiService.suggestDocumentsMetadata(documents);
  }

  @override
  Future<GeneratedQuizModel> generateAndSaveQuiz({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  }) async {
    if (documents.isEmpty) {
      throw const DocumentParsingException(
        'Please upload at least one study document first.',
      );
    }

    onProgress?.call(UploadOperationStage.savingQuiz, 0.05);

    for (var i = 0; i < documents.length; i++) {
      final document = documents[i];
      final localFilePath =
          await _materialPersistenceService.copyMaterialLocally(document);
      debugPrint(
        '[UPLOAD] File ${i + 1}/${documents.length} copied locally: $localFilePath',
      );

      await _materialPersistenceService.saveSubmission(
        document: document,
        config: config,
        localFilePath: localFilePath,
        supabaseFilePath: null,
      );

      try {
        final supabaseFilePath = await _materialStorageService.uploadMaterial(
          document: document,
          localFilePath: localFilePath,
        );
        debugPrint(
          '[UPLOAD] Uploaded ${document.fileName} to Supabase: $supabaseFilePath',
        );

        await _materialPersistenceService.saveSubmission(
          document: document,
          config: config,
          localFilePath: localFilePath,
          supabaseFilePath: supabaseFilePath,
        );
      } on MaterialStorageException {
        debugPrint('[UPLOAD] Supabase upload failed for ${document.fileName}');
        rethrow;
      }

      onProgress?.call(
        UploadOperationStage.savingQuiz,
        0.05 + (0.15 * ((i + 1) / documents.length)),
      );
    }

    final questions = await _uploadAiService.generateQuizQuestions(
      documents: documents,
      config: config,
      onProgress: onProgress,
    );

    final totalSizeBytes =
        documents.fold<int>(0, (sum, doc) => sum + doc.sizeBytes);
    final totalUnitCount =
        documents.fold<int>(0, (sum, doc) => sum + doc.unitCount);
    final sourceFileNames = documents.map((d) => d.fileName).toList();
    final primarySourceLabel = documents.length == 1
        ? documents.first.fileName
        : '${documents.first.fileName} (+${documents.length - 1})';

    final quiz = GeneratedQuizModel(
      id: _uuid.v4(),
      userId: _quizStorageService.currentUserId,
      title: config.subjectTitle.trim().isNotEmpty
          ? config.subjectTitle.trim()
          : documents.first.fileNameWithoutExtension,
      knowledgeDomain: config.knowledgeDomain,
      sourceFileName: primarySourceLabel,
      sourceFileNames: sourceFileNames,
      sourceFileSizeBytes: totalSizeBytes,
      sourceUnitCount: totalUnitCount,
      config: config,
      questions: questions,
      creditsConsumed: config.creditsRequired,
      createdAt: DateTime.now(),
    );

    onProgress?.call(UploadOperationStage.savingQuiz, 0.9);
    await _quizStorageService.saveGeneratedQuiz(quiz);
    debugPrint('[UPLOAD] Quiz saved to Firestore: ${quiz.id}');
    onProgress?.call(UploadOperationStage.savingQuiz, 1.0);

    return quiz;
  }

  @override
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20}) {
    return _quizStorageService.fetchUserQuizzes(limit: limit);
  }
}
