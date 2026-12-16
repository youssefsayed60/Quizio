import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../../domain/repositories/upload_repository.dart';
import '../../domain/usecases/generate_quiz_usecase.dart';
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

  UploadBloc({
    required this._pickAndParseDocument,
    required this._processDroppedFile,
    required this._suggestDocumentMetadata,
    required this._generateQuiz,
  }) : super(const UploadState()) {
    on<PickDocumentRequested>(_onPickDocumentRequested);
    on<ReplaceDocumentRequested>(_onReplaceDocumentRequested);
    on<DropDocumentRequested>(_onDropDocumentRequested);
    on<RemoveDocumentRequested>(_onRemoveDocumentRequested);
    on<RequestAiMetadataSuggestion>(_onRequestAiMetadataSuggestion);
    on<SubjectTitleChanged>(_onSubjectTitleChanged);
    on<KnowledgeDomainSelected>(_onKnowledgeDomainSelected);
    on<CustomDomainAdded>(_onCustomDomainAdded);
    on<QuestionCountChanged>(_onQuestionCountChanged);
    on<DifficultyChanged>(_onDifficultyChanged);
    on<QuestionTypeToggled>(_onQuestionTypeToggled);
    on<QuizLanguageChanged>(_onQuizLanguageChanged);
    on<GenerateQuizRequested>(_onGenerateQuizRequested);
    on<ClearUploadError>(_onClearUploadError);
    on<ResetUploadState>(_onResetUploadState);
  }

  Future<void> _onPickDocumentRequested(
    PickDocumentRequested event,
    Emitter<UploadState> emit,
  ) async {
    await _handlePickAndParse(event.source, emit);
  }

  Future<void> _onReplaceDocumentRequested(
    ReplaceDocumentRequested event,
    Emitter<UploadState> emit,
  ) async {
    await _handlePickAndParse(event.source, emit);
  }

  Future<void> _handlePickAndParse(
    UploadPickSource source,
    Emitter<UploadState> emit,
  ) async {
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
      final document = await _pickAndParseDocument(
        source: source,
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

      if (document == null) {
        emit(
          state.copyWith(
            status: previousStatus,
            clearActiveStage: true,
            progress: 0.0,
          ),
        );
        return;
      }

      await _applyParsedDocument(document, emit);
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
      final document = await _processDroppedFile(
        filePath: event.filePath,
        fileName: event.fileName,
        bytes: event.bytes,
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

      await _applyParsedDocument(document, emit);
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

  Future<void> _applyParsedDocument(
    UploadedDocumentModel document,
    Emitter<UploadState> emit,
  ) async {
    final initialTitle = document.fileNameWithoutExtension;

    emit(
      state.copyWith(
        status: UploadStatus.ready,
        clearActiveStage: true,
        progress: 1.0,
        document: document,
        isSuggestingMetadata: true,
        clearAiSuggestion: true,
        clearError: true,
        config: state.config.copyWith(
          subjectTitle: initialTitle,
        ),
      ),
    );

    await _runMetadataSuggestion(
      document: document,
      emit: emit,
      emitErrorOnFailure: false,
    );
  }

  Future<void> _onRequestAiMetadataSuggestion(
    RequestAiMetadataSuggestion event,
    Emitter<UploadState> emit,
  ) async {
    final document = state.document;
    if (document == null) return;

    emit(
      state.copyWith(
        isSuggestingMetadata: true,
        clearError: true,
      ),
    );

    await _runMetadataSuggestion(
      document: document,
      emit: emit,
      emitErrorOnFailure: true,
    );
  }

  Future<void> _runMetadataSuggestion({
    required UploadedDocumentModel document,
    required Emitter<UploadState> emit,
    required bool emitErrorOnFailure,
  }) async {
    try {
      final suggestion = await _suggestDocumentMetadata(document);
      // Guard against document being removed/replaced while suggestion ran.
      if (state.document?.id != document.id) return;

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
      if (state.document?.id != document.id) return;

      emit(
        state.copyWith(
          status: emitErrorOnFailure ? UploadStatus.error : UploadStatus.ready,
          isSuggestingMetadata: false,
          errorMessage: emitErrorOnFailure ? e.toString() : null,
        ),
      );
    }
  }

  void _onRemoveDocumentRequested(
    RemoveDocumentRequested event,
    Emitter<UploadState> emit,
  ) {
    emit(
      state.copyWith(
        status: UploadStatus.initial,
        clearActiveStage: true,
        progress: 0.0,
        clearDocument: true,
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

  Future<void> _onGenerateQuizRequested(
    GenerateQuizRequested event,
    Emitter<UploadState> emit,
  ) async {
    final document = state.document;
    if (document == null) {
      emit(
        state.copyWith(
          status: UploadStatus.error,
          errorMessage: 'Please upload a study document first.',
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
        document: document,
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
