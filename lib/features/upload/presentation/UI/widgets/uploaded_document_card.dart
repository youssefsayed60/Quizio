import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/app_number_formatter.dart';
import '../../../data/models/quiz_config_model.dart';
import '../../../data/models/uploaded_document_model.dart';
import '../../../domain/usecases/pick_and_parse_document_usecase.dart';
import '../helpers/upload_helpers.dart';
import 'upload_source_bottom_sheet.dart';

class UploadedDocumentCard extends StatelessWidget {
  final List<UploadedDocumentModel> documents;
  final QuizConfigModel config;
  final bool isSuggesting;
  final bool isAddingFiles;
  final TextEditingController titleController;
  final ValueChanged<String> onTitleChanged;
  final ValueChanged<String> onDomainSelected;
  final VoidCallback onAddCustomDomain;
  final Function(UploadPickSource) onAddMoreFilesTap;
  final Function(UploadPickSource, UploadedDocumentModel) onReplaceTap;
  final ValueChanged<UploadedDocumentModel> onRemoveTap;
  final ValueChanged<UploadedDocumentModel> onPreviewTap;

  const UploadedDocumentCard({
    super.key,
    required this.documents,
    required this.config,
    required this.isSuggesting,
    this.isAddingFiles = false,
    required this.titleController,
    required this.onTitleChanged,
    required this.onDomainSelected,
    required this.onAddCustomDomain,
    required this.onAddMoreFilesTap,
    required this.onReplaceTap,
    required this.onRemoveTap,
    required this.onPreviewTap,
  });

  int _resolveDocSize(UploadedDocumentModel doc) {
    if (doc.sizeBytes > 0) return doc.sizeBytes;
    if (doc.rawBytes != null && doc.rawBytes!.isNotEmpty) {
      return doc.rawBytes!.lengthInBytes;
    }
    if (!kIsWeb) {
      final path = (doc.localFilePath?.isNotEmpty ?? false)
          ? doc.localFilePath!
          : doc.filePath;
      if (path.isNotEmpty) {
        try {
          final file = File(path);
          if (file.existsSync()) return file.lengthSync();
        } catch (_) {}
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final totalBytes = documents.fold<int>(
      0,
      (sum, doc) => sum + _resolveDocSize(doc),
    );
    final totalSizeLabel = UploadHelpers.formatFileSize(totalBytes);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (documents.length > 1) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  LocaleKeys.uploadFilesSummary.tr(
                    namedArgs: {
                      'count': documents.length.trNum(context),
                      'size': totalSizeLabel.trNum(context),
                    },
                  ),
                  style: TextStyle(
                    color: AppColors.primaryLight,
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
          ],
          for (var i = 0; i < documents.length; i++) ...[
            _UploadedFileTile(
              document: documents[i],
              onReplaceTap: onReplaceTap,
              onRemoveTap: () => onRemoveTap(documents[i]),
              onPreviewTap: () => onPreviewTap(documents[i]),
            ),
            if (i < documents.length - 1) SizedBox(height: 10.h),
          ],
          SizedBox(height: 10.h),
          InkWell(
            onTap: isAddingFiles
                ? null
                : () => UploadSourceBottomSheet.show(
                    context,
                    onSourceSelected: onAddMoreFilesTap,
                  ),
            borderRadius: BorderRadius.circular(12.r),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.primaryLight.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isAddingFiles) ...[
                    SizedBox(
                      width: 14.w,
                      height: 14.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    SizedBox(width: 8.w),
                  ] else ...[
                    Icon(
                      Icons.add_circle_outline_rounded,
                      size: 16.sp,
                      color: AppColors.primaryLight,
                    ),
                    SizedBox(width: 6.w),
                  ],
                  Text(
                    LocaleKeys.uploadAddMoreFiles.tr(),
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            LocaleKeys.uploadDeckTitleLabel.tr(),
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6.h),
          TextField(
            controller: titleController,
            onChanged: onTitleChanged,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 12.h,
              ),
              prefixIcon: Icon(
                Icons.notes_rounded,
                size: 18.sp,
                color: AppColors.primaryLight,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: BorderSide(
                  color: AppColors.border.withValues(alpha: 0.5),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: BorderSide(
                  color: AppColors.primaryLight,
                  width: 1.5,
                ),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${LocaleKeys.uploadKnowledgeDomain.tr()} *',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  if (isSuggesting)
                    SizedBox(
                      width: 12.w,
                      height: 12.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryLight,
                      ),
                    )
                  else
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 12.sp,
                      color: AppColors.primaryLight,
                    ),
                  SizedBox(width: 4.w),
                  Text(
                    LocaleKeys.uploadAiSuggested.tr(),
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final domain in config.availableDomains)
                DomainChip(
                  label: domain,
                  isSelected: config.knowledgeDomain == domain,
                  onTap: () => onDomainSelected(domain),
                ),
              CustomDomainChip(onTap: onAddCustomDomain),
            ],
          ),
        ],
      ),
    );
  }
}

class _UploadedFileTile extends StatelessWidget {
  final UploadedDocumentModel document;
  final Function(UploadPickSource, UploadedDocumentModel) onReplaceTap;
  final VoidCallback onRemoveTap;
  final VoidCallback onPreviewTap;

  const _UploadedFileTile({
    required this.document,
    required this.onReplaceTap,
    required this.onRemoveTap,
    required this.onPreviewTap,
  });

  int _resolveDocSize() {
    if (document.sizeBytes > 0) return document.sizeBytes;
    if (document.rawBytes != null && document.rawBytes!.isNotEmpty) {
      return document.rawBytes!.lengthInBytes;
    }
    if (!kIsWeb) {
      final path = (document.localFilePath?.isNotEmpty ?? false)
          ? document.localFilePath!
          : document.filePath;
      if (path.isNotEmpty) {
        try {
          final file = File(path);
          if (file.existsSync()) return file.lengthSync();
        } catch (_) {}
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final sizeLabel = UploadHelpers.formatFileSize(_resolveDocSize());
    final unitLabel = document.isSlideBased
        ? LocaleKeys.uploadSlides.tr()
        : LocaleKeys.uploadPages.tr();

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: UploadHelpers.getFileBadgeColor(document.fileType),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              UploadHelpers.getFileIcon(document.fileType),
              size: 20.sp,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: InkWell(
              onTap: onPreviewTap,
              borderRadius: BorderRadius.circular(8.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.fileName.trNum(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    LocaleKeys.uploadFileInfoParsed.tr(
                      namedArgs: {
                        'size': sizeLabel.trNum(context),
                        'count': document.unitCount.trNum(context),
                        'unit': unitLabel,
                      },
                    ),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _DocumentActionButton(
            icon: Icons.autorenew_rounded,
            onTap: () => UploadSourceBottomSheet.show(
              context,
              onSourceSelected: (source) => onReplaceTap(source, document),
            ),
          ),
          SizedBox(width: 8.w),
          _DocumentActionButton(icon: Icons.close_rounded, onTap: onRemoveTap),
          SizedBox(width: 8.w),
          _DocumentActionButton(
            icon: Icons.remove_red_eye_rounded,
            onTap: onPreviewTap,
          ),
        ],
      ),
    );
  }
}

class _DocumentActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _DocumentActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(7.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        child: Icon(icon, size: 16.sp, color: AppColors.textSecondary),
      ),
    );
  }
}

class DomainChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const DomainChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryLight
                : AppColors.border.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(Icons.check_rounded, size: 14.sp, color: Colors.white),
              SizedBox(width: 4.w),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontSize: 11.5.sp,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomDomainChip extends StatelessWidget {
  final VoidCallback onTap;

  const CustomDomainChip({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.primaryLight.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 14.sp, color: AppColors.primaryLight),
            SizedBox(width: 4.w),
            Text(
              LocaleKeys.uploadAddCustomDomain.tr(),
              style: TextStyle(
                color: AppColors.primaryLight,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
