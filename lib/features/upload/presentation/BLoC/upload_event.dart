import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../data/models/quiz_config_model.dart';
import '../../domain/usecases/pick_and_parse_document_usecase.dart';

sealed class UploadEvent extends Equatable {
  const UploadEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the platform picker (or gallery/camera) to select and parse a file.
final class PickDocumentRequested extends UploadEvent {
  final UploadPickSource source;

  const PickDocumentRequested({
    this.source = UploadPickSource.filePicker,
  });

  @override
  List<Object?> get props => [source];
}

/// Processes a file dropped onto the upload zone or shared into the app.
final class DropDocumentRequested extends UploadEvent {
  final String filePath;
  final String? fileName;
  final Uint8List? bytes;

  const DropDocumentRequested({
    required this.filePath,
    this.fileName,
    this.bytes,
  });

  @override
  List<Object?> get props => [filePath, fileName, bytes];
}

/// Replaces the currently loaded file with a newly picked one.
final class ReplaceDocumentRequested extends UploadEvent {
  final UploadPickSource source;

  const ReplaceDocumentRequested({
    this.source = UploadPickSource.filePicker,
  });

  @override
  List<Object?> get props => [source];
}

/// Removes the currently loaded document and clears document-bound suggestions.
final class RemoveDocumentRequested extends UploadEvent {
  const RemoveDocumentRequested();
}

/// Explicitly requests AI title & knowledge-domain suggestions for the loaded file.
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

/// Triggers AI quiz generation and Firestore persistence.
final class GenerateQuizRequested extends UploadEvent {
  const GenerateQuizRequested();
}

/// Dismisses the current error message while keeping loaded document & settings.
final class ClearUploadError extends UploadEvent {
  const ClearUploadError();
}

/// Resets the upload feature back to its clean initial state.
final class ResetUploadState extends UploadEvent {
  const ResetUploadState();
}
