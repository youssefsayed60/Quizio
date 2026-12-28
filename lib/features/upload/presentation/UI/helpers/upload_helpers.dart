import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/widgets/app_dialogs.dart';
import '../../../../../core/widgets/app_snackbar.dart';
import '../../../data/models/quiz_config_model.dart';
import '../../../data/models/uploaded_document_model.dart';
import '../../../domain/repositories/upload_repository.dart';
import '../../BLoC/upload_bloc.dart';
import '../../BLoC/upload_event.dart';

/// UI formatting, styling, dialog, and navigation helpers for the upload feature.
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
  // UI Formatting & Styling Helpers
  // ---------------------------------------------------------------------------

  static String formatFileSizeMb(int sizeBytes) {
    return (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
  }

  /// Human-readable file size (`B`, `KB`, or `MB`) so small files never show `0.0 MB`.
  static String formatFileSize(int sizeBytes) {
    if (sizeBytes <= 0) return 'Unknown size';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      final kb = sizeBytes / 1024;
      return kb < 10 ? '${kb.toStringAsFixed(1)} KB' : '${kb.round()} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static Color getFileBadgeColor(SupportedDocumentType type) => switch (type) {
        SupportedDocumentType.pdf => const Color(0xFFB71C1C),
        SupportedDocumentType.pptx => const Color(0xFFD84315),
        SupportedDocumentType.docx => const Color(0xFF1565C0),
        _ => const Color(0xFF2E7D32),
      };

  static IconData getFileIcon(SupportedDocumentType type) => switch (type) {
        SupportedDocumentType.pdf => Icons.picture_as_pdf_rounded,
        SupportedDocumentType.pptx => Icons.slideshow_rounded,
        SupportedDocumentType.docx => Icons.description_rounded,
        _ => Icons.image_rounded,
      };

  static String describeStage(UploadOperationStage? stage) {
    return switch (stage) {
      UploadOperationStage.pickingFile => LocaleKeys.uploadStageSelecting.tr(),
      UploadOperationStage.validatingFile => LocaleKeys.uploadStageValidating.tr(),
      UploadOperationStage.readingDocument => LocaleKeys.uploadStageAnalyzing.tr(),
      UploadOperationStage.runningOcr => LocaleKeys.uploadStageOcr.tr(),
      UploadOperationStage.savingLocally => LocaleKeys.uploadStageSavingLocal.tr(),
      UploadOperationStage.uploadingFile => LocaleKeys.uploadStageUploading.tr(),
      UploadOperationStage.suggestingMetadata => LocaleKeys.uploadStageSuggesting.tr(),
      UploadOperationStage.generatingQuestions =>
        LocaleKeys.uploadStageGenerating.tr(),
      UploadOperationStage.savingQuiz => LocaleKeys.uploadStageSavingQuiz.tr(),
      null => '',
    };
  }

  // ---------------------------------------------------------------------------
  // UI Actions & Dialogs
  // ---------------------------------------------------------------------------

  static Future<void> openDocument(
    BuildContext context,
    UploadedDocumentModel document,
  ) async {
    final targetPath = (document.localFilePath?.trim().isNotEmpty ?? false)
        ? document.localFilePath!
        : document.filePath;
    if (targetPath.trim().isEmpty) {
      AppSnackBar.showError(
        context,
        LocaleKeys.uploadDocNotAvailable.tr(),
      );
      return;
    }

    final result = await OpenFilex.open(targetPath);

    if (result.type != ResultType.done && context.mounted) {
      AppSnackBar.showError(
        context,
        LocaleKeys.uploadCouldNotOpen.tr(namedArgs: {'file': document.fileName}),
      );
    }
  }

  static Future<void> showAddCustomDomainDialog(
    BuildContext context,
    UploadBloc bloc,
  ) async {
    final result = await AppDialogs.showInput(
      context,
      title: LocaleKeys.uploadCustomDomainPrompt.tr(),
      subtitle: LocaleKeys.uploadCustomDomainSubtitle.tr(),
      hintText: LocaleKeys.uploadCustomDomainHint.tr(),
      confirmLabel: LocaleKeys.uploadAdd.tr(),
      cancelLabel: LocaleKeys.cancel.tr(),
      icon: Icons.category_outlined,
      fieldPrefixIcon: Icons.auto_awesome_outlined,
    );
    if (result != null && result.isNotEmpty) {
      bloc.add(CustomDomainAdded(result));
    }
  }
}
