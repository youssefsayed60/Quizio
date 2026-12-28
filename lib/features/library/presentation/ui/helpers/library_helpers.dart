import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/widgets/app_dialogs.dart';
import '../../../../../core/widgets/app_snackbar.dart';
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
      AppSnackBar.showError(
        context,
        LocaleKeys.libraryDocNotAvailable.tr(),
      );
      return;
    }

    final result = await OpenFilex.open(material.localFilePath);

    if (result.type != ResultType.done && context.mounted) {
      AppSnackBar.showError(
        context,
        LocaleKeys.libraryCouldNotOpen.tr(
          namedArgs: {'file': material.fileName},
        ),
      );
    }
  }

  static Future<void> showRenameDialog(
    BuildContext context,
    LibraryMaterialModel material,
    Function(String) onConfirm,
  ) async {
    final result = await AppDialogs.showInput(
      context,
      title: LocaleKeys.libraryRenameTitle.tr(),
      subtitle: LocaleKeys.libraryRenameSubtitle.tr(),
      hintText: LocaleKeys.libraryRenameHint.tr(),
      initialValue: displayNameWithoutExtension(material.fileName),
      confirmLabel: LocaleKeys.libraryRenameConfirm.tr(),
      cancelLabel: LocaleKeys.cancel.tr(),
      icon: Icons.drive_file_rename_outline_rounded,
      fieldPrefixIcon: Icons.insert_drive_file_outlined,
    );
    if (result != null && result.isNotEmpty) {
      onConfirm(result);
    }
  }

  static Future<bool> showDeleteConfirmDialog(
    BuildContext context,
    LibraryMaterialModel material,
  ) {
    return AppDialogs.showConfirm(
      context,
      title: LocaleKeys.libraryDeleteTitle.tr(),
      message: LocaleKeys.libraryDeleteMessage.tr(
        namedArgs: {'name': displayNameWithoutExtension(material.fileName)},
      ),
      confirmLabel: LocaleKeys.libraryDeleteConfirm.tr(),
      cancelLabel: LocaleKeys.cancel.tr(),
      icon: Icons.delete_forever_rounded,
      isDestructive: true,
    );
  }
}
