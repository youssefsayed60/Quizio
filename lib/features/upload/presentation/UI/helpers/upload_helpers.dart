import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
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
      UploadOperationStage.pickingFile => 'Selecting files...',
      UploadOperationStage.validatingFile => 'Validating files...',
      UploadOperationStage.readingDocument => 'Analyzing documents...',
      UploadOperationStage.runningOcr => 'Extracting text via OCR...',
      UploadOperationStage.savingLocally => 'Saving file locally...',
      UploadOperationStage.uploadingFile => 'Uploading file...',
      UploadOperationStage.suggestingMetadata => 'Generating AI suggestions...',
      UploadOperationStage.generatingQuestions =>
        'Generating interactive quiz...',
      UploadOperationStage.savingQuiz => 'Saving quiz...',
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The document file is not available locally.'),
        ),
      );
      return;
    }

    final result = await OpenFilex.open(targetPath);

    if (result.type != ResultType.done && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open ${document.fileName}.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  static void showAddCustomDomainDialog(
    BuildContext context,
    UploadBloc bloc,
  ) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          LocaleKeys.uploadCustomDomainPrompt.tr(),
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
          decoration: InputDecoration(
            hintText: LocaleKeys.uploadCustomDomainHint.tr(),
            hintStyle: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.sp,
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: BorderSide(color: AppColors.border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              LocaleKeys.cancel.tr(),
              style: TextStyle(color: AppColors.textMuted, fontSize: 13.sp),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              elevation: 0,
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                bloc.add(CustomDomainAdded(text));
              }
              Navigator.of(dialogContext).pop();
            },
            child: Text(
              LocaleKeys.uploadAdd.tr(),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
