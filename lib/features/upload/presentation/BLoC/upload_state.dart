import 'package:equatable/equatable.dart';

import '../../data/models/ai_suggestion_model.dart';
import '../../data/models/generated_quiz_model.dart';
import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../../domain/repositories/upload_repository.dart';

/// High-level lifecycle states for the Upload & Quiz Generation screen.
enum UploadStatus {
  initial,
  pickingAndParsing,
  ready,
  generatingQuiz,
  quizGenerated,
  error,
}

/// Immutable state consumed by the Upload UI via [UploadBloc].
class UploadState extends Equatable {
  final UploadStatus status;
  final UploadOperationStage? activeStage;
  final double progress;
  final UploadedDocumentModel? document;
  final QuizConfigModel config;
  final AiDocumentSuggestionModel? aiSuggestion;
  final GeneratedQuizModel? generatedQuiz;
  final bool isSuggestingMetadata;
  final String? errorMessage;

  const UploadState({
    this.status = UploadStatus.initial,
    this.activeStage,
    this.progress = 0.0,
    this.document,
    this.config = const QuizConfigModel(),
    this.aiSuggestion,
    this.generatedQuiz,
    this.isSuggestingMetadata = false,
    this.errorMessage,
  });

  bool get hasDocument => document != null;

  bool get isParsingDocument => status == UploadStatus.pickingAndParsing;

  bool get isGeneratingQuiz => status == UploadStatus.generatingQuiz;

  bool get isBusy => isParsingDocument || isGeneratingQuiz;

  bool get canGenerateQuiz => hasDocument && config.isValid && !isBusy;

  int get estimatedMinutes => config.estimatedMinutes;

  int get creditsRequired => config.creditsRequired;

  UploadState copyWith({
    UploadStatus? status,
    UploadOperationStage? activeStage,
    bool clearActiveStage = false,
    double? progress,
    UploadedDocumentModel? document,
    bool clearDocument = false,
    QuizConfigModel? config,
    AiDocumentSuggestionModel? aiSuggestion,
    bool clearAiSuggestion = false,
    GeneratedQuizModel? generatedQuiz,
    bool clearGeneratedQuiz = false,
    bool? isSuggestingMetadata,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UploadState(
      status: status ?? this.status,
      activeStage:
          clearActiveStage ? null : (activeStage ?? this.activeStage),
      progress: progress ?? this.progress,
      document: clearDocument ? null : (document ?? this.document),
      config: config ?? this.config,
      aiSuggestion:
          clearAiSuggestion ? null : (aiSuggestion ?? this.aiSuggestion),
      generatedQuiz:
          clearGeneratedQuiz ? null : (generatedQuiz ?? this.generatedQuiz),
      isSuggestingMetadata:
          isSuggestingMetadata ?? this.isSuggestingMetadata,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        activeStage,
        progress,
        document,
        config,
        aiSuggestion,
        generatedQuiz,
        isSuggestingMetadata,
        errorMessage,
      ];
}
