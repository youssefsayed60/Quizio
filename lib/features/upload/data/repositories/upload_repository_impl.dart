import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../library/data/models/library_material_model.dart';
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
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  }) async {
    onProgress?.call(UploadOperationStage.pickingFile, 0.05);
    final pickedList =
        await _filePickerService.pickDocuments(allowMultiple: allowMultiple);
    if (pickedList.isEmpty) return const [];

    onProgress?.call(UploadOperationStage.validatingFile, 0.10);
    final parsed = await _parsePayloads(
      pickedList,
      onProgress: onProgress,
      startProgress: 0.10,
      endProgress: 0.65,
      enableOcr: enableOcr,
    );
    return _persistAndUploadDocuments(
      parsed,
      config: config,
      onProgress: onProgress,
      startProgress: 0.65,
      endProgress: 1.0,
    );
  }

  @override
  Future<List<UploadedDocumentModel>> pickAndParseImages({
    required bool fromCamera,
    bool allowMultiple = true,
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  }) async {
    onProgress?.call(UploadOperationStage.pickingFile, 0.05);
    final pickedList = await _filePickerService.pickImages(
      fromCamera: fromCamera,
      allowMultiple: allowMultiple,
    );
    if (pickedList.isEmpty) return const [];

    onProgress?.call(UploadOperationStage.validatingFile, 0.10);
    final parsed = await _parsePayloads(
      pickedList,
      onProgress: onProgress,
      startProgress: 0.10,
      endProgress: 0.65,
      enableOcr: enableOcr,
    );
    return _persistAndUploadDocuments(
      parsed,
      config: config,
      onProgress: onProgress,
      startProgress: 0.65,
      endProgress: 1.0,
    );
  }

  Future<List<UploadedDocumentModel>> _parsePayloads(
    List<PickedFilePayload> payloads, {
    UploadProgressCallback? onProgress,
    double startProgress = 0.10,
    double endProgress = 0.65,
    bool enableOcr = true,
  }) async {
    final parsedDocuments = <UploadedDocumentModel>[];
    final total = payloads.length;
    final span = endProgress - startProgress;

    for (var i = 0; i < total; i++) {
      final payload = payloads[i];
      final doc = await _documentParserService.parse(
        payload,
        enableOcr: enableOcr,
        onProgress: (stage, fileProgress) {
          final overallProgress =
              startProgress + (span * ((i + fileProgress) / total));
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
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
  }) async {
    onProgress?.call(UploadOperationStage.validatingFile, 0.05);
    final payload = await _filePickerService.validateAndBuildPayload(
      filePath: filePath,
      fileName: fileName,
      bytes: bytes,
    );
    final doc = await _documentParserService.parse(
      payload,
      onProgress: (stage, fileProgress) {
        final mapped = 0.10 + (0.55 * fileProgress);
        onProgress?.call(stage, mapped.clamp(0.0, 1.0));
      },
    );
    final persisted = await _persistAndUploadDocuments(
      [doc],
      config: config,
      onProgress: onProgress,
      startProgress: 0.65,
      endProgress: 1.0,
    );
    return persisted.first;
  }

  Future<List<UploadedDocumentModel>> _persistAndUploadDocuments(
    List<UploadedDocumentModel> documents, {
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
    double startProgress = 0.65,
    double endProgress = 1.0,
  }) async {
    final persisted = <UploadedDocumentModel>[];
    final newlyPersistedIds = <String>[];
    final total = documents.length;
    final span = endProgress - startProgress;

    for (var i = 0; i < total; i++) {
      final document = documents[i];
      final base = startProgress + (span * (i / total));
      final stepSpan = span / total;

      final existing =
          await _materialPersistenceService.findExistingSubmission(document);
      if (existing != null) {
        debugPrint(
          '[UPLOAD] File ${document.fileName} already uploaded '
          '(id=${existing.documentId}); skipping Supabase upload and local DB save.',
        );
        final hasLocalFile = !kIsWeb &&
            existing.localFilePath.isNotEmpty &&
            await File(existing.localFilePath).exists();
        persisted.add(
          document.copyWith(
            id: existing.documentId,
            localFilePath:
                hasLocalFile ? existing.localFilePath : document.filePath,
            supabaseFilePath: existing.supabaseFilePath,
          ),
        );
        onProgress?.call(
          UploadOperationStage.savingLocally,
          (base + stepSpan).clamp(0.0, 1.0),
        );
        continue;
      }

      onProgress?.call(
        UploadOperationStage.savingLocally,
        (base + stepSpan * 0.2).clamp(0.0, 1.0),
      );
      final localFilePath =
          await _materialPersistenceService.copyMaterialLocally(document);
      debugPrint(
        '[UPLOAD] File ${i + 1}/$total copied locally: $localFilePath',
      );

      try {
        onProgress?.call(
          UploadOperationStage.uploadingFile,
          (base + stepSpan * 0.5).clamp(0.0, 1.0),
        );
        final supabaseFilePath = await _materialStorageService.uploadMaterial(
          document: document,
          localFilePath: localFilePath,
        );
        debugPrint(
          '[UPLOAD] Uploaded ${document.fileName} to Supabase: $supabaseFilePath',
        );

        onProgress?.call(
          UploadOperationStage.savingLocally,
          (base + stepSpan * 0.85).clamp(0.0, 1.0),
        );
        await _materialPersistenceService.saveSubmission(
          document: document,
          config: config,
          localFilePath: localFilePath,
          supabaseFilePath: supabaseFilePath,
        );

        newlyPersistedIds.add(document.id);
        persisted.add(
          document.copyWith(
            localFilePath: localFilePath,
            supabaseFilePath: supabaseFilePath,
          ),
        );
      } catch (e) {
        await _deleteLocalFileIfExists(localFilePath);
        for (final savedId in newlyPersistedIds) {
          try {
            await _materialPersistenceService.deleteMaterial(savedId);
          } catch (_) {}
        }
        if (e is MaterialStorageException) {
          debugPrint('[UPLOAD] Supabase upload failed for ${document.fileName}');
        }
        rethrow;
      }

      onProgress?.call(
        UploadOperationStage.savingLocally,
        (base + stepSpan).clamp(0.0, 1.0),
      );
    }

    return persisted;
  }

  Future<void> _deleteLocalFileIfExists(String path) async {
    if (kIsWeb || path.trim().isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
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

    onProgress?.call(UploadOperationStage.generatingQuestions, 0.15);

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
    final sourceDocumentIds = documents.map((d) => d.id).toList();
    final combinedText = documents
        .where((d) => d.hasExtractedText)
        .map((d) => '--- ${d.fileName} ---\n${d.extractedText.trim()}')
        .join('\n\n');
    final sourceExcerpt = combinedText.length > 24000
        ? combinedText.substring(0, 24000)
        : (combinedText.isNotEmpty ? combinedText : null);
    final primarySourceLabel = documents.length == 1
        ? documents.first.fileName
        : '${documents.first.fileName} (+${documents.length - 1})';
    final quizId = _uuid.v4();

    final quiz = GeneratedQuizModel(
      id: quizId,
      seriesId: quizId,
      userId: _quizStorageService.currentUserId,
      title: config.subjectTitle.trim().isNotEmpty
          ? config.subjectTitle.trim()
          : documents.first.fileNameWithoutExtension,
      knowledgeDomain: config.knowledgeDomain,
      sourceFileName: primarySourceLabel,
      sourceFileNames: sourceFileNames,
      sourceDocumentIds: sourceDocumentIds,
      sourceExcerpt: sourceExcerpt,
      sourceFileSizeBytes: totalSizeBytes,
      sourceUnitCount: totalUnitCount,
      config: config,
      questions: questions,
      creditsConsumed: config.creditsRequired,
      createdAt: DateTime.now(),
      isPublic: config.isPublic,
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

  @override
  Future<List<UploadedDocumentModel>> parseLibraryMaterials({
    required List<LibraryMaterialModel> materials,
    UploadProgressCallback? onProgress,
  }) async {
    if (materials.isEmpty) return const [];

    onProgress?.call(UploadOperationStage.validatingFile, 0.1);
    final parsed = <UploadedDocumentModel>[];
    final total = materials.length;

    for (var i = 0; i < total; i++) {
      final material = materials[i];
      final fileType =
          SupportedDocumentType.tryFromExtension(material.fileType);
      if (fileType == null) {
        throw UnsupportedFileFormatException(material.fileType);
      }

      if (material.localFilePath.trim().isEmpty ||
          !await File(material.localFilePath).exists()) {
        throw DocumentParsingException(
          'Local file for "${material.fileName}" could not be found on this device.',
        );
      }

      final file = File(material.localFilePath);
      // Always read actual file size from disk to ensure accuracy
      final actualBytes = await file.length();
      debugPrint(
        '[UPLOAD] Loading library material: ${material.fileName}, '
        'DB size=${material.fileSizeBytes}, actual size=$actualBytes',
      );
      Uint8List? bytes;
      if (fileType == SupportedDocumentType.pptx ||
          fileType == SupportedDocumentType.docx ||
          fileType.isImage) {
        bytes = await file.readAsBytes();
      }

      final payload = PickedFilePayload(
        fileName: material.fileName,
        filePath: material.localFilePath,
        fileType: fileType,
        sizeBytes: actualBytes,
        bytes: bytes,
      );

      final doc = await _documentParserService.parse(
        payload,
        enableOcr: true,
        onProgress: (stage, fileProgress) {
          final overall = 0.1 + (0.9 * ((i + fileProgress) / total));
          onProgress?.call(stage, overall.clamp(0.0, 1.0));
        },
      );

      debugPrint(
        '[UPLOAD] Parsed document: ${doc.fileName}, sizeBytes=${doc.sizeBytes}',
      );

      // Update the database with the correct file size if it was previously 0
      if (material.fileSizeBytes <= 0 && actualBytes > 0) {
        try {
          await _materialPersistenceService.updateMaterialFileSize(
            material.id,
            actualBytes,
          );
          debugPrint(
            '[UPLOAD] Updated DB file size for ${material.id}: 0 -> $actualBytes',
          );
        } catch (e) {
          debugPrint('[UPLOAD] Failed to update file size in DB: $e');
        }
      }

      parsed.add(
        doc.copyWith(
          id: material.id,
          localFilePath: material.localFilePath,
          supabaseFilePath: material.supabaseFilePath,
        ),
      );
    }

    return parsed;
  }
}
