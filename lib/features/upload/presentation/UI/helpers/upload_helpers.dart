import '../../../data/models/quiz_config_model.dart';
import '../../../domain/repositories/upload_repository.dart';

/// UI formatting and option helpers for the upload feature.
class UploadHelpers {
  UploadHelpers._();

  // ---------------------------------------------------------------------------
  // UI Option Constants
  // ---------------------------------------------------------------------------

  static final List<int> questionCountOptions =
      QuizConfigModel.presetQuestionCounts;

  static final List<QuizDifficulty> difficultyOptions = QuizDifficulty.values;

  static final List<QuizQuestionType> questionTypeOptions =
      QuizQuestionType.values;

  // ---------------------------------------------------------------------------
  // UI Formatting Helpers
  // ---------------------------------------------------------------------------

  static String formatFileSizeMb(int sizeBytes) {
    return (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
  }

  static String describeStage(UploadOperationStage? stage) {
    return switch (stage) {
      UploadOperationStage.pickingFile => 'Selecting file...',
      UploadOperationStage.validatingFile => 'Validating file...',
      UploadOperationStage.readingDocument => 'Analyzing document...',
      UploadOperationStage.runningOcr => 'Extracting text via OCR...',
      UploadOperationStage.suggestingMetadata => 'Generating AI suggestions...',
      UploadOperationStage.generatingQuestions =>
        'Generating interactive quiz...',
      UploadOperationStage.savingQuiz => 'Saving quiz...',
      null => '',
    };
  }
}
