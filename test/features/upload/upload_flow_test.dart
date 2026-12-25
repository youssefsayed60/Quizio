import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:quizio/features/library/data/models/library_material_model.dart';
import 'package:quizio/features/upload/data/models/ai_suggestion_model.dart';
import 'package:quizio/features/upload/data/models/generated_quiz_model.dart';
import 'package:quizio/features/upload/data/models/quiz_config_model.dart';
import 'package:quizio/features/upload/data/models/uploaded_document_model.dart';
import 'package:quizio/features/upload/data/repositories/upload_repository_impl.dart';
import 'package:quizio/features/upload/data/services/document_parser_service.dart';
import 'package:quizio/features/upload/data/services/file_picker_service.dart';
import 'package:quizio/features/upload/data/services/material_storage_service.dart';
import 'package:quizio/features/upload/data/services/quiz_material_persistence_service.dart';
import 'package:quizio/features/upload/data/services/quiz_storage_service.dart';
import 'package:quizio/features/upload/data/services/upload_ai_service.dart';
import 'package:quizio/features/upload/domain/repositories/upload_repository.dart';
import 'package:quizio/features/upload/domain/usecases/generate_quiz_usecase.dart';
import 'package:quizio/features/upload/domain/usecases/pick_and_parse_document_usecase.dart';
import 'package:quizio/features/upload/domain/usecases/process_dropped_file_usecase.dart';
import 'package:quizio/features/upload/domain/usecases/suggest_document_metadata_usecase.dart';
import 'package:quizio/features/upload/presentation/BLoC/upload_bloc.dart';
import 'package:quizio/features/upload/presentation/BLoC/upload_event.dart';
import 'package:quizio/features/upload/presentation/BLoC/upload_state.dart';
import 'package:sqflite/sqflite.dart';

class _FakeFilePickerService implements FilePickerService {
  List<PickedFilePayload> documentsToReturn = const [];
  List<PickedFilePayload> imagesToReturn = const [];

  @override
  Future<List<PickedFilePayload>> pickDocuments({
    bool allowMultiple = true,
  }) async =>
      documentsToReturn;

  @override
  Future<List<PickedFilePayload>> pickImages({
    required bool fromCamera,
    bool allowMultiple = true,
  }) async =>
      imagesToReturn;

  @override
  Future<PickedFilePayload> validateAndBuildPayload({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    XFile? xFile,
  }) async {
    return PickedFilePayload(
      fileName: fileName ?? 'dropped.pdf',
      filePath: filePath,
      fileType: SupportedDocumentType.pdf,
      sizeBytes: bytes?.length ?? 1024,
      bytes: bytes,
    );
  }
}

class _FakeDocumentParserService implements DocumentParserService {
  int parseCalls = 0;

  @override
  Future<UploadedDocumentModel> parse(
    PickedFilePayload payload, {
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  }) async {
    parseCalls++;
    onProgress?.call(UploadOperationStage.readingDocument, 1.0);
    return UploadedDocumentModel(
      id: 'doc-$parseCalls',
      fileName: payload.fileName,
      filePath: payload.filePath,
      fileType: payload.fileType,
      sizeBytes: payload.sizeBytes,
      unitCount: 5,
      extractedText: 'Sample study notes content for ${payload.fileName}',
      isOcrUsed: false,
      requiresMultimodalFallback: false,
      rawBytes: payload.bytes,
      uploadedAt: DateTime(2026, 1, 1),
    );
  }
}

class _FakeUploadAiService implements UploadAiService {
  int suggestCalls = 0;
  int generateCalls = 0;

  @override
  Future<AiDocumentSuggestionModel> suggestDocumentsMetadata(
    List<UploadedDocumentModel> documents,
  ) async {
    suggestCalls++;
    return const AiDocumentSuggestionModel(
      suggestedTitle: 'Neuroanatomy Basics',
      primaryDomain: 'Neuroscience',
      suggestedDomains: ['Neuroscience', 'Medicine'],
      detectedLanguage: 'en',
    );
  }

  @override
  Future<List<QuizQuestionModel>> generateQuizQuestions({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  }) async {
    generateCalls++;
    onProgress?.call(UploadOperationStage.generatingQuestions, 0.8);
    return [
      const QuizQuestionModel(
        id: 'q-1',
        type: QuizQuestionType.multipleChoice,
        question: 'What is the basic unit of the nervous system?',
        options: ['Neuron', 'Nephron', 'Alveolus', 'Osteocyte'],
        correctOptionIndex: 0,
        correctAnswer: 'Neuron',
        explanation: 'Neurons are the primary signaling cells.',
        difficulty: QuizDifficulty.medium,
      ),
    ];
  }
}

class _FakeQuizStorageService implements QuizStorageService {
  final List<GeneratedQuizModel> savedQuizzes = [];

  @override
  String get currentUserId => 'user-123';

  @override
  Future<void> saveGeneratedQuiz(GeneratedQuizModel quiz) async {
    savedQuizzes.add(quiz);
  }

  @override
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20}) async =>
      savedQuizzes;
}

class _FakeQuizMaterialPersistenceService
    implements QuizMaterialPersistenceService {
  final List<String> events;
  final Directory tempDir;
  final List<Map<String, dynamic>> savedSubmissions = [];
  final List<String> deletedIds = [];

  _FakeQuizMaterialPersistenceService({
    required this.events,
    required this.tempDir,
  });

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<ExistingMaterialSubmission?> findExistingSubmission(
    UploadedDocumentModel document,
  ) async {
    events.add('findExistingSubmission:${document.fileName}');
    for (final item in savedSubmissions.reversed) {
      final supabasePath = item['supabaseFilePath'] as String?;
      if (item['fileName'] == document.fileName &&
          item['sizeBytes'] == document.sizeBytes &&
          item['fileType'] == document.fileType.extension &&
          supabasePath != null &&
          supabasePath.isNotEmpty) {
        return ExistingMaterialSubmission(
          id: item['id'] as String,
          documentId: item['documentId'] as String,
          localFilePath: item['localFilePath'] as String,
          supabaseFilePath: supabasePath,
        );
      }
    }
    return null;
  }

  @override
  Future<String> copyMaterialLocally(UploadedDocumentModel document) async {
    events.add('copyMaterialLocally:${document.id}');
    final file = File('${tempDir.path}/${document.id}_${document.fileName}');
    await file.writeAsBytes(document.rawBytes ?? [1, 2, 3]);
    return file.path;
  }

  @override
  Future<void> saveSubmission({
    required UploadedDocumentModel document,
    required QuizConfigModel config,
    required String localFilePath,
    required String? supabaseFilePath,
  }) async {
    events.add('saveSubmission:${document.id}');
    savedSubmissions.add({
      'id': document.id,
      'documentId': document.id,
      'fileName': document.fileName,
      'sizeBytes': document.sizeBytes,
      'fileType': document.fileType.extension,
      'localFilePath': localFilePath,
      'supabaseFilePath': supabaseFilePath,
      'config': config,
    });
  }

  @override
  Future<void> deleteMaterial(String id) async {
    deletedIds.add(id);
    savedSubmissions.removeWhere((item) => item['id'] == id);
  }

  @override
  Future<List<LibraryMaterialModel>> getAllMaterials() async => const [];

  @override
  Future<List<String>> getSupabaseFilePathsForUser(String userId) async =>
      const [];

  @override
  Future<void> deleteAllUserData(String userId) async {}

  @override
  Future<LibraryMaterialModel?> getMaterialById(String id) async => null;

  @override
  Future<void> renameMaterial(String id, String newFileName) async {}

  @override
  Future<void> replaceMaterial(
    String id,
    UploadedDocumentModel newDocument,
  ) async {}

  @override
  Future<void> replaceMaterialWithPath(
    String id,
    String newFilePath,
    String newFileName,
    int fileSizeBytes,
    String fileType,
  ) async {}
}

class _FakeMaterialStorageService implements MaterialStorageService {
  final List<String> events;
  bool shouldThrow = false;
  int uploadCalls = 0;

  _FakeMaterialStorageService({required this.events});

  @override
  Future<String> uploadMaterial({
    required UploadedDocumentModel document,
    required String localFilePath,
  }) async {
    uploadCalls++;
    events.add('uploadMaterial:${document.id}');
    if (shouldThrow) {
      throw const MaterialStorageException('Supabase upload failed');
    }
    return 'user-123/${document.id}/${document.fileName}';
  }

  @override
  Future<void> deleteMaterial(String storagePath) async {}

  @override
  Future<void> deleteUserFiles(String userId) async {}
}

void main() {
  late Directory tempDir;
  late List<String> events;
  late _FakeFilePickerService filePicker;
  late _FakeDocumentParserService parser;
  late _FakeUploadAiService aiService;
  late _FakeQuizStorageService quizStorage;
  late _FakeQuizMaterialPersistenceService persistence;
  late _FakeMaterialStorageService materialStorage;
  late UploadRepositoryImpl repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('quizio_upload_test_');
    events = [];
    filePicker = _FakeFilePickerService();
    parser = _FakeDocumentParserService();
    aiService = _FakeUploadAiService();
    quizStorage = _FakeQuizStorageService();
    persistence = _FakeQuizMaterialPersistenceService(
      events: events,
      tempDir: tempDir,
    );
    materialStorage = _FakeMaterialStorageService(events: events);
    repository = UploadRepositoryImpl(
      filePickerService: filePicker,
      documentParserService: parser,
      uploadAiService: aiService,
      quizStorageService: quizStorage,
      materialPersistenceService: persistence,
      materialStorageService: materialStorage,
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('UploadRepositoryImpl upload-before-config flow', () {
    test(
      'pickAndParseDocuments copies locally, uploads to Supabase, and saves to local DB before returning',
      () async {
        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'lecture1.pdf',
            filePath: '/tmp/lecture1.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3, 4]),
          ),
        ];

        final docs = await repository.pickAndParseDocuments();

        expect(docs, hasLength(1));
        expect(docs.first.localFilePath, isNotNull);
        expect(
          docs.first.supabaseFilePath,
          'user-123/doc-1/lecture1.pdf',
        );
        expect(events, [
          'findExistingSubmission:lecture1.pdf',
          'copyMaterialLocally:doc-1',
          'uploadMaterial:doc-1',
          'saveSubmission:doc-1',
        ]);
        expect(persistence.savedSubmissions, hasLength(1));
        expect(
          persistence.savedSubmissions.first['supabaseFilePath'],
          'user-123/doc-1/lecture1.pdf',
        );
      },
    );

    test(
      'parseDroppedFile also uploads to Supabase and saves to local DB before returning',
      () async {
        final doc = await repository.parseDroppedFile(
          filePath: '/tmp/notes.pdf',
          fileName: 'notes.pdf',
          bytes: Uint8List.fromList([5, 6, 7]),
        );

        expect(doc.localFilePath, isNotNull);
        expect(doc.supabaseFilePath, 'user-123/doc-1/notes.pdf');
        expect(events, [
          'findExistingSubmission:notes.pdf',
          'copyMaterialLocally:doc-1',
          'uploadMaterial:doc-1',
          'saveSubmission:doc-1',
        ]);
      },
    );

    test(
      'cleans up local file and does not save DB row when Supabase upload fails',
      () async {
        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'lecture2.pdf',
            filePath: '/tmp/lecture2.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 2048,
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ];
        materialStorage.shouldThrow = true;

        await expectLater(
          repository.pickAndParseDocuments(),
          throwsA(isA<MaterialStorageException>()),
        );

        expect(persistence.savedSubmissions, isEmpty);
        expect(tempDir.listSync(), isEmpty);
      },
    );

    test(
      'generateAndSaveQuiz only generates and saves the quiz without uploading or saving files',
      () async {
        final doc = UploadedDocumentModel(
          id: 'doc-ready',
          fileName: 'lecture1.pdf',
          filePath: '/tmp/lecture1.pdf',
          localFilePath: '${tempDir.path}/doc-ready_lecture1.pdf',
          supabaseFilePath: 'user-123/doc-ready/lecture1.pdf',
          fileType: SupportedDocumentType.pdf,
          sizeBytes: 1024,
          unitCount: 5,
          extractedText: 'Sample text',
          isOcrUsed: false,
          requiresMultimodalFallback: false,
          uploadedAt: DateTime(2026, 1, 1),
        );

        const config = QuizConfigModel(
          subjectTitle: 'Neuroscience',
          knowledgeDomain: 'Neuroscience',
          questionCount: 1,
        );

        final quiz = await repository.generateAndSaveQuiz(
          documents: [doc],
          config: config,
        );

        expect(quiz.questions, hasLength(1));
        expect(quizStorage.savedQuizzes, hasLength(1));
        expect(events, isEmpty);
        expect(materialStorage.uploadCalls, 0);
        expect(persistence.savedSubmissions, isEmpty);
      },
    );

    test(
      'skips Supabase upload and local DB save when file already exists in local DB',
      () async {
        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'lecture1.pdf',
            filePath: '/tmp/cache1/lecture1.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3, 4]),
          ),
        ];

        final firstDocs = await repository.pickAndParseDocuments();
        expect(firstDocs, hasLength(1));
        expect(materialStorage.uploadCalls, 1);
        expect(persistence.savedSubmissions, hasLength(1));

        events.clear();
        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'lecture1.pdf',
            filePath: '/tmp/cache2/lecture1.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3, 4]),
          ),
        ];

        final secondDocs = await repository.pickAndParseDocuments();
        expect(secondDocs, hasLength(1));
        expect(secondDocs.first.id, firstDocs.first.id);
        expect(secondDocs.first.localFilePath, firstDocs.first.localFilePath);
        expect(
          secondDocs.first.supabaseFilePath,
          firstDocs.first.supabaseFilePath,
        );
        expect(events, ['findExistingSubmission:lecture1.pdf']);
        expect(materialStorage.uploadCalls, 1);
        expect(persistence.savedSubmissions, hasLength(1));
      },
    );
  });

  group('UploadBloc flow', () {
    test(
      'keeps metadata and quiz config hidden until Supabase and local DB upload finish',
      () async {
        final uploadCompleter = Completer<String>();
        final controlledStorage = _CompleterMaterialStorageService(
          uploadCompleter,
        );
        final controlledRepo = UploadRepositoryImpl(
          filePickerService: filePicker,
          documentParserService: parser,
          uploadAiService: aiService,
          quizStorageService: quizStorage,
          materialPersistenceService: persistence,
          materialStorageService: controlledStorage,
        );

        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'anatomy.pdf',
            filePath: '/tmp/anatomy.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ];

        final bloc = UploadBloc(
          pickAndParseDocument: PickAndParseDocumentUseCase(controlledRepo),
          processDroppedFile: ProcessDroppedFileUseCase(controlledRepo),
          suggestDocumentMetadata:
              SuggestDocumentMetadataUseCase(controlledRepo),
          generateQuiz: GenerateQuizUseCase(controlledRepo),
        );
        addTearDown(bloc.close);

        bloc.add(const PickDocumentRequested());

        await Future<void>.delayed(const Duration(milliseconds: 50));

        // While Supabase upload is still in progress, documents must still be empty
        // so metadata and quiz config cards do not display yet.
        expect(bloc.state.status, UploadStatus.pickingAndParsing);
        expect(bloc.state.activeStage, UploadOperationStage.uploadingFile);
        expect(bloc.state.hasDocument, isFalse);
        expect(persistence.savedSubmissions, isEmpty);

        uploadCompleter.complete('user-123/doc-1/anatomy.pdf');
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(bloc.state.status, UploadStatus.ready);
        expect(bloc.state.hasDocument, isTrue);
        expect(persistence.savedSubmissions, hasLength(1));

        // Now generate quiz and verify no file upload/save happens again.
        events.clear();
        bloc.add(const QuestionCountChanged(1));
        bloc.add(const GenerateQuizRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(bloc.state.status, UploadStatus.quizGenerated);
        expect(events, isEmpty);
        expect(quizStorage.savedQuizzes, hasLength(1));
      },
    );

    test(
      'does not display metadata or quiz config cards if Supabase upload fails',
      () async {
        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'anatomy.pdf',
            filePath: '/tmp/anatomy.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ];
        materialStorage.shouldThrow = true;

        final bloc = UploadBloc(
          pickAndParseDocument: PickAndParseDocumentUseCase(repository),
          processDroppedFile: ProcessDroppedFileUseCase(repository),
          suggestDocumentMetadata: SuggestDocumentMetadataUseCase(repository),
          generateQuiz: GenerateQuizUseCase(repository),
        );
        addTearDown(bloc.close);

        bloc.add(const PickDocumentRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(bloc.state.status, UploadStatus.error);
        expect(bloc.state.hasDocument, isFalse);
        expect(bloc.state.errorMessage, contains('Supabase upload failed'));
        expect(persistence.savedSubmissions, isEmpty);
      },
    );

    test(
      'does not duplicate document or re-upload when re-selecting an already uploaded file',
      () async {
        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'anatomy.pdf',
            filePath: '/tmp/cache1/anatomy.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ];

        final bloc = UploadBloc(
          pickAndParseDocument: PickAndParseDocumentUseCase(repository),
          processDroppedFile: ProcessDroppedFileUseCase(repository),
          suggestDocumentMetadata: SuggestDocumentMetadataUseCase(repository),
          generateQuiz: GenerateQuizUseCase(repository),
        );
        addTearDown(bloc.close);

        bloc.add(const PickDocumentRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(bloc.state.documents, hasLength(1));
        expect(materialStorage.uploadCalls, 1);
        expect(persistence.savedSubmissions, hasLength(1));

        filePicker.documentsToReturn = [
          PickedFilePayload(
            fileName: 'anatomy.pdf',
            filePath: '/tmp/cache2/anatomy.pdf',
            fileType: SupportedDocumentType.pdf,
            sizeBytes: 1024,
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ];

        bloc.add(const PickDocumentRequested(append: true));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(bloc.state.documents, hasLength(1));
        expect(materialStorage.uploadCalls, 1);
        expect(persistence.savedSubmissions, hasLength(1));
      },
    );
  });
}

class _CompleterMaterialStorageService implements MaterialStorageService {
  final Completer<String> completer;

  _CompleterMaterialStorageService(this.completer);

  @override
  Future<String> uploadMaterial({
    required UploadedDocumentModel document,
    required String localFilePath,
  }) =>
      completer.future;

  @override
  Future<void> deleteMaterial(String storagePath) async {}

  @override
  Future<void> deleteUserFiles(String userId) async {}
}
