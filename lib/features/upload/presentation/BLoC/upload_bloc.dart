import 'package:flutter/foundation.dart' show debugPrint, listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../../domain/repositories/upload_repository.dart';
import '../../domain/usecases/generate_quiz_usecase.dart';
import '../../domain/usecases/load_library_materials_usecase.dart';
import '../../domain/usecases/pick_and_parse_document_usecase.dart';
import '../../domain/usecases/process_dropped_file_usecase.dart';
import '../../domain/usecases/suggest_document_metadata_usecase.dart';
import 'upload_event.dart';
import 'upload_state.dart';

class UploadBloc extends Bloc<UploadEvent, UploadState> {
  final PickAndParseDocumentUseCase _pickAndParseDocument;
  final ProcessDroppedFileUseCase _processDroppedFile;
  final SuggestDocumentMetadataUseCase _suggestDocumentMetadata;
  final GenerateQuizUseCase _generateQuiz;
  final LoadLibraryMaterialsUseCase? _loadLibraryMaterials;

  UploadBloc({
    required this._pickAndParseDocument,
    required this._processDroppedFile,
    required this._suggestDocumentMetadata,
    required this._generateQuiz,
    this._loadLibraryMaterials,
  }) : super(const UploadState()) {
    on<PickDocumentRequested>(_onPickDocumentRequested);
    on<LoadLibraryMaterialsRequested>(_onLoadLibraryMaterialsRequested);
    on<ReplaceDocumentRequested>(_onReplaceDocumentRequested);
    on<DropDocumentRequested>(_onDropDocumentRequested);
    on<DropDocumentsRequested>(_onDropDocumentsRequested);
    on<RemoveDocumentRequested>(_onRemoveDocumentRequested);
    on<RequestAiMetadataSuggestion>(_onRequestAiMetadataSuggestion);
    on<SubjectTitleChanged>(_onSubjectTitleChanged);
    on<KnowledgeDomainSelected>(_onKnowledgeDomainSelected);
    on<CustomDomainAdded>(_onCustomDomainAdded);
    on<QuestionCountChanged>(_onQuestionCountChanged);
    on<DifficultyChanged>(_onDifficultyChanged);
    on<QuestionTypeToggled>(_onQuestionTypeToggled);
    on<QuizLanguageChanged>(_onQuizLanguageChanged);
    on<QuizPublicToggled>(_onQuizPublicToggled);
    on<GenerateQuizRequested>(_onGenerateQuizRequested);
    on<ClearUploadError>(_onClearUploadError);
    on<ResetUploadState>(_onResetUploadState);
  }

  Future<void> _onPickDocumentRequested(
    PickDocumentRequested event,
    Emitter<UploadState> emit,
  ) async {
    await _handlePickAndParse(
      source: event.source,
      append: event.append,
      enableOcr: event.enableOcr,
      suggestMetadata: event.suggestMetadata,
      emit: emit,
    );
  }

  Future<void> _onLoadLibraryMaterialsRequested(
    LoadLibraryMaterialsRequested event,
    Emitter<UploadState> emit,
  ) async {
    if (event.materials.isEmpty || _loadLibraryMaterials == null) return;

    emit(
      state.copyWith(
        status: UploadStatus.pickingAndParsing,
        activeStage: UploadOperationStage.readingDocument,
        progress: 0.1,
        clearError: true,
        clearGeneratedQuiz: true,
      ),
    );

    try {
      final parsedDocuments = await _loadLibraryMaterials(
        materials: event.materials,
        onProgress: (stage, progress) {
          emit(
            state.copyWith(
              status: UploadStatus.pickingAndParsing,
              activeStage: stage,
              progress: progress,
            ),
          );
        },
      );

      if (parsedDocuments.isEmpty) {
        emit(
          state.copyWith(
            status: state.hasDocument ? UploadStatus.ready : UploadStatus.initial,
            clearActiveStage: true,
            progress: 0.0,
          ),
        );
        return;
      }

      final updatedDocuments = _mergeDocuments(
        existing: state.documents,
        incoming: parsedDocuments,
        append: event.append,
      );

      await _applyParsedDocuments(
        updatedDocuments,
        emit,
        suggestMetadata: true,
      );
    } catch (e) {
      debugPrint('[UploadBloc] load library materials error: $e');
      emit(
        state.copyWith(
          status: UploadStatus.error,
          clearActiveStage: true,
          progress: 0.0,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onReplaceDocumentRequested(
    ReplaceDocumentRequested event,
    Emitter<UploadState> emit,
  ) async {
    await _handlePickAndParse(
      source: event.source,
      append: false,
      replaceDocumentId: event.documentId,
      emit: emit,
    );
  }

  Future<void> _handlePickAndParse({
    required UploadPickSource source,
    required bool append,
    required Emitter<UploadState> emit,
    String? replaceDocumentId,
    bool enableOcr = true,
    bool suggestMetadata = true,
  }) async {
    final previousStatus =
        state.hasDocument ? UploadStatus.ready : UploadStatus.initial;

    emit(
      state.copyWith(
        status: UploadStatus.pickingAndParsing,
        activeStage: UploadOperationStage.pickingFile,
        progress: 0.05,
        clearError: true,
        clearGeneratedQuiz: true,
      ),
    );

    try {
      final pickedDocuments = await _pickAndParseDocument(
        source: source,
        allowMultiple: replaceDocumentId == null,
        config: state.config,
        enableOcr: enableOcr,
        onProgress: (stage, progress) {
          emit(
            state.copyWith(
              status: UploadStatus.pickingAndParsing,
              activeStage: stage,
              progress: progress,
            ),
          );
        },
      );

      if (pickedDocuments.isEmpty) {
        emit(
          state.copyWith(
            status: previousStatus,
            clearActiveStage: true,
            progress: 0.0,
          ),
        );
        return;
      }

      final updatedDocuments = _mergeDocuments(
        existing: state.documents,
        incoming: pickedDocuments,
        append: append,
        replaceDocumentId: replaceDocumentId,
      );

      await _applyParsedDocuments(
        updatedDocuments,
        emit,
        suggestMetadata: suggestMetadata,
      );
    } catch (e) {
      debugPrint('[UploadBloc] pick/parse error: $e');
      emit(
        state.copyWith(
          status: UploadStatus.error,
          clearActiveStage: true,
          progress: 0.0,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onDropDocumentRequested(
    DropDocumentRequested event,
    Emitter<UploadState> emit,
  ) async {
    await _handleDroppedBatch(
      files: [
        DroppedFilePayload(
          filePath: event.filePath,
          fileName: event.fileName,
          bytes: event.bytes,
        ),
      ],
      append: event.append,
      emit: emit,
    );
  }

  Future<void> _onDropDocumentsRequested(
    DropDocumentsRequested event,
    Emitter<UploadState> emit,
  ) async {
    if (event.files.isEmpty) return;
    await _handleDroppedBatch(
      files: event.files,
      append: event.append,
      emit: emit,
    );
  }

  Future<void> _handleDroppedBatch({
    required List<DroppedFilePayload> files,
    required bool append,
    required Emitter<UploadState> emit,
  }) async {
    emit(
      state.copyWith(
        status: UploadStatus.pickingAndParsing,
        activeStage: UploadOperationStage.validatingFile,
        progress: 0.1,
        clearError: true,
        clearGeneratedQuiz: true,
      ),
    );

    try {
      final parsedDocuments = <UploadedDocumentModel>[];
      for (var i = 0; i < files.length; i++) {
        final file = files[i];
        final doc = await _processDroppedFile(
          filePath: file.filePath,
          fileName: file.fileName,
          bytes: file.bytes,
          config: state.config,
          onProgress: (stage, fileProgress) {
            final overall = 0.1 + (0.9 * ((i + fileProgress) / files.length));
            emit(
              state.copyWith(
                status: UploadStatus.pickingAndParsing,
                activeStage: stage,
                progress: overall.clamp(0.0, 1.0),
              ),
            );
          },
        );
        parsedDocuments.add(doc);
      }

      final updatedDocuments = _mergeDocuments(
        existing: state.documents,
        incoming: parsedDocuments,
        append: append,
      );

      await _applyParsedDocuments(updatedDocuments, emit);
    } catch (e) {
      debugPrint('[UploadBloc] drop/parse error: $e');
      emit(
        state.copyWith(
          status: UploadStatus.error,
          clearActiveStage: true,
          progress: 0.0,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  List<UploadedDocumentModel> _mergeDocuments({
    required List<UploadedDocumentModel> existing,
    required List<UploadedDocumentModel> incoming,
    required bool append,
    String? replaceDocumentId,
  }) {
    if (replaceDocumentId != null) {
      final replaceIndex =
          existing.indexWhere((doc) => doc.id == replaceDocumentId);
      if (replaceIndex >= 0) {
        final updated = List<UploadedDocumentModel>.from(existing);
        updated.replaceRange(replaceIndex, replaceIndex + 1, incoming);
        return updated;
      }
    }

    if (!append) {
      return List<UploadedDocumentModel>.from(incoming);
    }

    final merged = List<UploadedDocumentModel>.from(existing);
    for (final doc in incoming) {
      final isDuplicate = merged.any(
        (existingDoc) =>
            existingDoc.id == doc.id ||
            (existingDoc.fileName == doc.fileName &&
                existingDoc.sizeBytes == doc.sizeBytes &&
                existingDoc.fileType == doc.fileType),
      );
      if (!isDuplicate) {
        merged.add(doc);
      }
    }
    return merged;
  }

  Future<void> _applyParsedDocuments(
    List<UploadedDocumentModel> documents,
    Emitter<UploadState> emit, {
    bool suggestMetadata = true,
  }) async {
    final initialTitle = state.config.subjectTitle.trim().isNotEmpty &&
            state.hasDocument
        ? state.config.subjectTitle
        : documents.first.fileNameWithoutExtension;

    emit(
      state.copyWith(
        status: UploadStatus.ready,
        clearActiveStage: true,
        progress: 1.0,
        documents: documents,
        isSuggestingMetadata: suggestMetadata,
        clearAiSuggestion: true,
        clearError: true,
        config: state.config.copyWith(
          subjectTitle: initialTitle,
        ),
      ),
    );

    if (!suggestMetadata) return;

    await _runMetadataSuggestion(
      documents: documents,
      emit: emit,
      emitErrorOnFailure: false,
    );
  }

  Future<void> _onRequestAiMetadataSuggestion(
    RequestAiMetadataSuggestion event,
    Emitter<UploadState> emit,
  ) async {
    if (!state.hasDocument) return;

    emit(
      state.copyWith(
        isSuggestingMetadata: true,
        clearError: true,
      ),
    );

    await _runMetadataSuggestion(
      documents: state.documents,
      emit: emit,
      emitErrorOnFailure: true,
    );
  }

  Future<void> _runMetadataSuggestion({
    required List<UploadedDocumentModel> documents,
    required Emitter<UploadState> emit,
    required bool emitErrorOnFailure,
  }) async {
    final targetIds = documents.map((d) => d.id).toList();
    try {
      final suggestion = await _suggestDocumentMetadata(documents);
      final currentIds = state.documents.map((d) => d.id).toList();
      if (!listEquals(targetIds, currentIds)) return;

      final mergedDomains = _mergeDomains(
        existing: state.config.availableDomains,
        suggested: suggestion.suggestedDomains,
      );

      final selectedDomain = suggestion.primaryDomain.isNotEmpty
          ? suggestion.primaryDomain
          : (mergedDomains.isNotEmpty ? mergedDomains.first : '');

      final updatedTitle = suggestion.suggestedTitle.isNotEmpty
          ? suggestion.suggestedTitle
          : state.config.subjectTitle;

      emit(
        state.copyWith(
          status: UploadStatus.ready,
          isSuggestingMetadata: false,
          aiSuggestion: suggestion,
          config: state.config.copyWith(
            subjectTitle: updatedTitle,
            knowledgeDomain: selectedDomain,
            availableDomains: mergedDomains,
            quizLanguage: suggestion.detectedLanguage,
          ),
        ),
      );
    } catch (e) {
      debugPrint('[UploadBloc] AI suggestion failed: $e');
      final currentIds = state.documents.map((d) => d.id).toList();
      if (!listEquals(targetIds, currentIds)) return;

      emit(
        state.copyWith(
          status: emitErrorOnFailure ? UploadStatus.error : UploadStatus.ready,
          isSuggestingMetadata: false,
          errorMessage: emitErrorOnFailure ? e.toString() : null,
        ),
      );
    }
  }

  Future<void> _onRemoveDocumentRequested(
    RemoveDocumentRequested event,
    Emitter<UploadState> emit,
  ) async {
    final targetId = event.documentId;
    if (targetId == null) {
      _emitEmptyDocumentsState(emit);
      return;
    }

    final remaining =
        state.documents.where((doc) => doc.id != targetId).toList();

    if (remaining.isEmpty) {
      _emitEmptyDocumentsState(emit);
      return;
    }

    emit(
      state.copyWith(
        status: UploadStatus.ready,
        documents: remaining,
        clearGeneratedQuiz: true,
        clearError: true,
      ),
    );
  }

  void _emitEmptyDocumentsState(Emitter<UploadState> emit) {
    emit(
      state.copyWith(
        status: UploadStatus.initial,
        clearActiveStage: true,
        progress: 0.0,
        documents: const [],
        clearAiSuggestion: true,
        clearGeneratedQuiz: true,
        isSuggestingMetadata: false,
        clearError: true,
        config: state.config.copyWith(
          subjectTitle: '',
          knowledgeDomain: '',
        ),
      ),
    );
  }

  void _onSubjectTitleChanged(
    SubjectTitleChanged event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        config: state.config.copyWith(subjectTitle: event.title),
        clearError: true,
      ),
    );
  }

  void _onKnowledgeDomainSelected(
    KnowledgeDomainSelected event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        config: state.config.copyWith(knowledgeDomain: event.domain),
        clearError: true,
      ),
    );
  }

  void _onCustomDomainAdded(
    CustomDomainAdded event,
    Emitter<UploadState> emit,
  ) {
    final trimmed = event.domain.trim();
    if (trimmed.isEmpty) return;

    final updatedDomains = _mergeDomains(
      existing: state.config.availableDomains,
      suggested: [trimmed],
    );

    emit(
      state.copyWith(
        config: state.config.copyWith(
          availableDomains: updatedDomains,
          knowledgeDomain: trimmed,
        ),
        clearError: true,
      ),
    );
  }

  void _onQuestionCountChanged(
    QuestionCountChanged event,
    Emitter<UploadState> emit,
  ) {
    if (event.count <= 0) return;
    emit(
      state.copyWith(
        config: state.config.copyWith(questionCount: event.count),
        clearError: true,
      ),
    );
  }

  void _onDifficultyChanged(
    DifficultyChanged event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        config: state.config.copyWith(difficulty: event.difficulty),
        clearError: true,
      ),
    );
  }

  void _onQuestionTypeToggled(
    QuestionTypeToggled event,
    Emitter<UploadState> emit,
  ) {
    final updated = Set<QuizQuestionType>.from(state.config.questionTypes);
    if (updated.contains(event.type)) {
      updated.remove(event.type);
    } else {
      updated.add(event.type);
    }

    emit(
      state.copyWith(
        config: state.config.copyWith(questionTypes: updated),
        clearError: true,
      ),
    );
  }

  void _onQuizLanguageChanged(
    QuizLanguageChanged event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        config: state.config.copyWith(quizLanguage: event.languageCode),
        clearError: true,
      ),
    );
  }

  void _onQuizPublicToggled(
    QuizPublicToggled event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        config: state.config.copyWith(isPublic: event.isPublic),
        clearError: true,
      ),
    );
  }

  Future<void> _onGenerateQuizRequested(
    GenerateQuizRequested event,
    Emitter<UploadState> emit,
  ) async {
    if (!state.hasDocument) {
      emit(
        state.copyWith(
          status: UploadStatus.error,
          errorMessage: 'Please upload at least one study document first.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: UploadStatus.generatingQuiz,
        activeStage: UploadOperationStage.generatingQuestions,
        progress: 0.15,
        clearError: true,
        clearGeneratedQuiz: true,
      ),
    );

    try {
      final quiz = await _generateQuiz(
        documents: state.documents,
        config: state.config,
        onProgress: (stage, progress) {
          emit(
            state.copyWith(
              status: UploadStatus.generatingQuiz,
              activeStage: stage,
              progress: progress,
            ),
          );
        },
      );

      emit(
        state.copyWith(
          status: UploadStatus.quizGenerated,
          clearActiveStage: true,
          progress: 1.0,
          generatedQuiz: quiz,
        ),
      );
    } catch (e) {
      debugPrint('[UploadBloc] quiz generation error: $e');
      emit(
        state.copyWith(
          status: UploadStatus.error,
          clearActiveStage: true,
          progress: 0.0,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  void _onClearUploadError(
    ClearUploadError event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        status: state.hasDocument ? UploadStatus.ready : UploadStatus.initial,
        clearError: true,
      ),
    );
  }

  void _onResetUploadState(
    ResetUploadState event,
    Emitter<UploadState> emit,
  ) {
    emit(const UploadState());
  }

  List<String> _mergeDomains({
    required List<String> existing,
    required List<String> suggested,
  }) {
    final result = <String>[];
    for (final item in [...suggested, ...existing]) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty &&
          !result.any((e) => e.toLowerCase() == trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }
    return result;
  }
}
