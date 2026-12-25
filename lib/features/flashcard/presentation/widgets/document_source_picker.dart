import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../library/data/models/library_material_model.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../../../upload/data/services/document_parser_service.dart';
import '../../../upload/data/services/file_picker_service.dart';
import '../../domain/repositories/flashcard_repository.dart';

/// Button + bottom sheet that lets the user pick study content either by
/// uploading device files or by selecting items from their library.
/// Parsed [UploadedDocumentModel]s are delivered through [onLoaded].
class DocumentSourcePicker extends StatefulWidget {
  final ValueChanged<List<UploadedDocumentModel>> onLoaded;
  final String buttonLabel;

  const DocumentSourcePicker({
    super.key,
    required this.onLoaded,
    required this.buttonLabel,
  });

  @override
  State<DocumentSourcePicker> createState() => _DocumentSourcePickerState();
}

class _DocumentSourcePickerState extends State<DocumentSourcePicker> {
  bool _busy = false;

  Future<void> _pickFromDevice() async {
    setState(() => _busy = true);
    try {
      final picker = getIt<FilePickerService>();
      final parser = getIt<DocumentParserService>();
      final payloads = await picker.pickDocuments(allowMultiple: true);
      if (payloads.isEmpty) return;

      final docs = <UploadedDocumentModel>[];
      for (final payload in payloads) {
        docs.add(await parser.parse(payload));
      }
      if (mounted) widget.onLoaded(docs);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFromLibrary() async {
    final repo = getIt<FlashcardRepository>();
    List<LibraryMaterialModel> materials;
    try {
      materials = await repo.getLibraryMaterials();
    } catch (e) {
      _showError(e);
      return;
    }
    if (!mounted) return;
    if (materials.isEmpty) {
      _showError('library.empty_subtitle');
      return;
    }

    final selected = await showModalBottomSheet<Set<String>>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _LibraryPickerSheet(materials: materials),
    );
    if (selected == null || selected.isEmpty || !mounted) return;

    setState(() => _busy = true);
    try {
      final docs = <UploadedDocumentModel>[];
      for (final m in materials.where((m) => selected.contains(m.id))) {
        docs.add(await repo.loadMaterialAsDocument(m));
      }
      if (mounted) widget.onLoaded(docs);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    final message = error is String ? error.tr() : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _openSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'flashcards.choose_source'.tr(),
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
              ),
              SizedBox(height: 16.h),
              _SourceOption(
                icon: Icons.upload_file_rounded,
                title: 'flashcards.source_upload'.tr(),
                subtitle: 'flashcards.source_upload_desc'.tr(),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromDevice();
                },
              ),
              SizedBox(height: 10.h),
              _SourceOption(
                icon: Icons.library_books_rounded,
                title: 'flashcards.source_library'.tr(),
                subtitle: 'flashcards.source_library_desc'.tr(),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromLibrary();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _busy ? null : _openSheet,
        icon: _busy
            ? SizedBox(
                width: 18.sp,
                height: 18.sp,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.auto_awesome_rounded),
        label: Text(_busy ? 'flashcards.loading_doc'.tr() : widget.buttonLabel),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 14.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primaryLight, size: 22.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _LibraryPickerSheet extends StatefulWidget {
  final List<LibraryMaterialModel> materials;
  const _LibraryPickerSheet({required this.materials});

  @override
  State<_LibraryPickerSheet> createState() => _LibraryPickerSheetState();
}

class _LibraryPickerSheetState extends State<_LibraryPickerSheet> {
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'flashcards.pick_library'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
            ),
            SizedBox(height: 12.h),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.materials.length,
                separatorBuilder: (_, _) => SizedBox(height: 8.h),
                itemBuilder: (context, i) {
                  final m = widget.materials[i];
                  final selected = _selected.contains(m.id);
                  return InkWell(
                    onTap: () => setState(() {
                      selected ? _selected.remove(m.id) : _selected.add(m.id);
                    }),
                    borderRadius: BorderRadius.circular(14.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryLight
                              : AppColors.border.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.description_outlined,
                            color: AppColors.primaryLight,
                            size: 20.sp,
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              m.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.textPrimary),
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primaryLight,
                              size: 20.sp,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, _selected),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 13.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text(
                  'flashcards.use_selected'
                      .tr(namedArgs: {'count': '${_selected.length}'}),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
