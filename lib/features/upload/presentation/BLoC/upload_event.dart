import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../library/data/models/library_material_model.dart';
import '../../data/models/quiz_config_model.dart';
import '../../domain/usecases/pick_and_parse_document_usecase.dart';

sealed class UploadEvent extends Equatable {
  const UploadEvent();

  @override
  List<Object?> get props => [];
}

/// Payload descriptor for a single dropped file.
class DroppedFilePayload extends Equatable {
  final String filePath;
  final String? fileName;
  final Uint8List? bytes;

  const DroppedFilePayload({
    required this.filePath,
    this.fileName,
    this.bytes,
  });

  @override
  List<Object?> get props => [filePath, fileName, bytes];
}

/// Opens the platform picker (or gallery/camera) to select and parse one or more files.
final class PickDocumentRequested extends UploadEvent {
  final UploadPickSource source;
  final bool append;
  final bool enableOcr;
  final bool suggestMetadata;

  const PickDocumentRequested({
    this.source = UploadPickSource.filePicker,
    this.append = true,
    this.enableOcr = true,
    this.suggestMetadata = true,
  });

  @override
  List<Object?> get props => [source, append, enableOcr, suggestMetadata];
}

/// Processes one or more files selected from the user's Library for quiz generation.
final class LoadLibraryMaterialsRequested extends UploadEvent {
  final List<LibraryMaterialModel> materials;
  final bool append;

  const LoadLibraryMaterialsRequested({
    required this.materials,
    this.append = true,
  });

  @override
  List<Object?> get props => [materials, append];
}

/// Processes a single file dropped onto the upload zone or shared into the app.
final class DropDocumentRequested extends UploadEvent {
  final String filePath;
  final String? fileName;
  final Uint8List? bytes;
  final bool append;

  const DropDocumentRequested({
    required this.filePath,
    this.fileName,
    this.bytes,
    this.append = true,
  });

  @override
  List<Object?> get props => [filePath, fileName, bytes, append];
}

/// Processes multiple dropped files in a single batch.
final class DropDocumentsRequested extends UploadEvent {
  final List<DroppedFilePayload> files;
  final bool append;

  const DropDocumentsRequested({
    required this.files,
    this.append = true,
  });

  @override
  List<Object?> get props => [files, append];
}

/// Replaces a specific document (when [documentId] is provided) or all documents.
final class ReplaceDocumentRequested extends UploadEvent {
  final String? documentId;
  final UploadPickSource source;

  const ReplaceDocumentRequested({
    this.documentId,
    this.source = UploadPickSource.filePicker,
  });

  @override
  List<Object?> get props => [documentId, source];
}

/// Removes a specific document (when [documentId] is provided) or all documents.
final class RemoveDocumentRequested extends UploadEvent {
  final String? documentId;

  const RemoveDocumentRequested({this.documentId});

  @override
  List<Object?> get props => [documentId];
}

/// Explicitly requests AI title & knowledge-domain suggestions for all loaded files.
final class RequestAiMetadataSuggestion extends UploadEvent {
  const RequestAiMetadataSuggestion();
}

/// Updates the editable subject/course title.
final class SubjectTitleChanged extends UploadEvent {
  final String title;

  const SubjectTitleChanged(this.title);

  @override
  List<Object?> get props => [title];
}

/// Selects one of the knowledge domain chips.
final class KnowledgeDomainSelected extends UploadEvent {
  final String domain;

  const KnowledgeDomainSelected(this.domain);

  @override
  List<Object?> get props => [domain];
}

/// Adds and selects a custom knowledge domain chip ("+ Custom").
final class CustomDomainAdded extends UploadEvent {
  final String domain;

  const CustomDomainAdded(this.domain);

  @override
  List<Object?> get props => [domain];
}

/// Updates the target number of questions (5, 10, 15, 25).
final class QuestionCountChanged extends UploadEvent {
  final int count;

  const QuestionCountChanged(this.count);

  @override
  List<Object?> get props => [count];
}

/// Updates the quiz difficulty level (easy, medium, hard).
final class DifficultyChanged extends UploadEvent {
  final QuizDifficulty difficulty;

  const DifficultyChanged(this.difficulty);

  @override
  List<Object?> get props => [difficulty];
}

/// Toggles inclusion of a question type (MCQ, True/False, Fill in the Blank).
final class QuestionTypeToggled extends UploadEvent {
  final QuizQuestionType type;

  const QuestionTypeToggled(this.type);

  @override
  List<Object?> get props => [type];
}

/// Optionally overrides the output language for generated questions.
final class QuizLanguageChanged extends UploadEvent {
  final String? languageCode;

  const QuizLanguageChanged(this.languageCode);

  @override
  List<Object?> get props => [languageCode];
}

/// Toggles whether the generated quiz is shared publicly with the user's community.
final class QuizPublicToggled extends UploadEvent {
  final bool isPublic;

  const QuizPublicToggled(this.isPublic);

  @override
  List<Object?> get props => [isPublic];
}

/// Triggers AI quiz generation and persistence for all uploaded documents.
final class GenerateQuizRequested extends UploadEvent {
  const GenerateQuizRequested();
}

/// Dismisses the current error message while keeping loaded documents & settings.
final class ClearUploadError extends UploadEvent {
  const ClearUploadError();
}

/// Resets the upload feature back to its clean initial state.
final class ResetUploadState extends UploadEvent {
  const ResetUploadState();
}
