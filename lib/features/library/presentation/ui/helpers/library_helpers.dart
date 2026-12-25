import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../data/models/library_material_model.dart';

class LibraryHelpers {
  LibraryHelpers._();

  static String formatFileSizeMb(int sizeBytes) {
    return (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
  }

  /// Human-readable file size (`B`, `KB`, or `MB`) so small files never show `0.0 MB`.
  static String formatFileSize(int sizeBytes) {
    if (sizeBytes <= 0) return 'Unknown size';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      final kb = sizeBytes / 1024;
      return kb < 10
          ? '${kb.toStringAsFixed(1)} KB'
          : '${kb.round()} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Strips the trailing file extension so the UI displays only the file name.
  static String displayNameWithoutExtension(String fileName) {
    final trimmed = fileName.trim();
    final dotIndex = trimmed.lastIndexOf('.');
    if (dotIndex <= 0) return trimmed;
    return trimmed.substring(0, dotIndex);
  }

  static Color getFileBadgeColor(String fileType) {
    final ext = fileType.toLowerCase();
    return switch (ext) {
      'pdf' => const Color(0xFFB71C1C),
      'pptx' => const Color(0xFFD84315),
      'docx' => const Color(0xFF1565C0),
      'png' => const Color(0xFF2E7D32),
      'jpg' => const Color(0xFF2E7D32),
      'jpeg' => const Color(0xFF2E7D32),
      _ => const Color(0xFF616161),
    };
  }

  static IconData getFileIcon(String fileType) {
    final ext = fileType.toLowerCase();
    return switch (ext) {
      'pdf' => Icons.picture_as_pdf_rounded,
      'pptx' => Icons.slideshow_rounded,
      'docx' => Icons.description_rounded,
      'png' => Icons.image_rounded,
      'jpg' => Icons.image_rounded,
      'jpeg' => Icons.image_rounded,
      _ => Icons.insert_drive_file_rounded,
    };
  }

  static Future<void> openDocument(
    BuildContext context,
    LibraryMaterialModel material,
  ) async {
    if (material.localFilePath.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The document file is not available locally.'),
        ),
      );
      return;
    }

    final result = await OpenFilex.open(material.localFilePath);

    if (result.type != ResultType.done && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open ${material.fileName}.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  static Future<void> showRenameDialog(
    BuildContext context,
    LibraryMaterialModel material,
    Function(String) onConfirm,
  ) async {
    final controller = TextEditingController(
      text: displayNameWithoutExtension(material.fileName),
    );
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          LocaleKeys.libraryRenameTitle.tr(),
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
            hintText: LocaleKeys.libraryRenameHint.tr(),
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
                onConfirm(text);
              }
              Navigator.of(dialogContext).pop();
            },
            child: Text(
              LocaleKeys.libraryRenameConfirm.tr(),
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

  static Future<bool> showDeleteConfirmDialog(
    BuildContext context,
    LibraryMaterialModel material,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppColors.surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
            title: Text(
              LocaleKeys.libraryDeleteTitle.tr(),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              LocaleKeys.libraryDeleteMessage.tr(
                namedArgs: {
                  'name': displayNameWithoutExtension(material.fileName),
                },
              ),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14.sp,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  LocaleKeys.cancel.tr(),
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13.sp),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  elevation: 0,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  LocaleKeys.libraryDeleteConfirm.tr(),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }
}
