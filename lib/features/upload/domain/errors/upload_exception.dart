/// Typed exceptions thrown within the upload & quiz generation pipeline.
sealed class UploadException implements Exception {
  final String message;
  final Object? cause;

  const UploadException(this.message, {this.cause});

  @override
  String toString() => message;
}

/// Thrown when the selected or dropped file extension is not supported.
final class UnsupportedFileFormatException extends UploadException {
  final String extension;

  const UnsupportedFileFormatException(this.extension)
      : super(
          'Unsupported file format ".$extension". '
          'Supported formats: PDF, PPTX, DOCX, PNG, JPG.',
        );
}

/// Thrown when the selected or dropped file exceeds the 50 MB size limit.
final class FileTooLargeException extends UploadException {
  final int sizeBytes;
  final int maxBytes;

  const FileTooLargeException({
    required this.sizeBytes,
    required this.maxBytes,
  }) : super('File exceeds the maximum allowed size of 50 MB.');
}

/// Thrown when a document cannot be read or contains no usable content.
final class DocumentParsingException extends UploadException {
  const DocumentParsingException(super.message, {super.cause});
}

/// Thrown when quiz configuration validation fails before generation.
final class InvalidQuizConfigException extends UploadException {
  const InvalidQuizConfigException(super.message);
}

/// Thrown when Gemini fails to generate or parse a valid quiz.
final class QuizGenerationException extends UploadException {
  const QuizGenerationException(super.message, {super.cause});
}

/// Thrown when saving or fetching quizzes from Firestore fails.
final class QuizPersistenceException extends UploadException {
  const QuizPersistenceException(super.message, {super.cause});
}
