import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../../data/models/document_summary_model.dart';
import '../../data/services/flashcard_ai_service.dart';
import '../../domain/repositories/flashcard_repository.dart';
import '../widgets/document_source_picker.dart';

/// Generate an AI summary from uploaded academic content, review it,
/// then save it into the personal summaries library.
class GenerateSummaryScreen extends StatefulWidget {
  const GenerateSummaryScreen({super.key});

  @override
  State<GenerateSummaryScreen> createState() => _GenerateSummaryScreenState();
}

class _GenerateSummaryScreenState extends State<GenerateSummaryScreen>
    with SingleTickerProviderStateMixin {
  final FlashcardRepository _repo = getIt<FlashcardRepository>();
  final FlashcardAiService _ai = getIt<FlashcardAiService>();

  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  List<UploadedDocumentModel> _documents = const [];
  DocumentSummaryModel? _summary;
  bool _loading = false;
  bool _saving = false;
  bool _sourceExpanded = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_fadeController);
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _onDocumentsLoaded(List<UploadedDocumentModel> docs) {
    final combined = docs
        .map((d) => d.extractedText.trim())
        .where((t) => t.isNotEmpty)
        .join('\n\n');
    setState(() {
      _documents = docs;
      _summary = null;
      _sourceExpanded = true;
      _contentController.text = combined.length > 20000
          ? combined.substring(0, 20000)
          : combined;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = docs.first.fileNameWithoutExtension;
      }
    });
  }

  bool get _canGenerate =>
      _documents.isNotEmpty &&
      _contentController.text.trim().isNotEmpty &&
      !_loading;

  Future<void> _generate() async {
    setState(() => _loading = true);
    try {
      final summary = await _ai.generateSummary(
        documents: _documents,
        sourceTextOverride: _contentController.text,
        titleHint: _titleController.text.trim().isEmpty
            ? null
            : _titleController.text,
      );
      if (!mounted) return;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = summary.title;
      }
      setState(() {
        _summary = summary;
        _loading = false;
      });
      _fadeController.forward();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack(e.toString(), isError: true);
    }
  }

  Future<void> _save() async {
    final summary = _summary;
    if (summary == null) return;
    setState(() => _saving = true);
    try {
      await _repo.saveSummary(
        DocumentSummaryModel(
          id: summary.id,
          title: _titleController.text.trim().isEmpty
              ? summary.title
              : _titleController.text.trim(),
          sourceFileName: summary.sourceFileName,
          sections: summary.sections,
          createdAt: DateTime.now(),
        ),
      );
      if (!mounted) return;
      _snack('flashcards.summary_saved'.tr());
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(e.toString(), isError: true);
    }
  }

  void _snack(String message, {bool isError = false}) {
    if (isError) {
      AppSnackBar.showError(context, message);
    } else {
      AppSnackBar.showSuccess(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            AppTopBar(
              title: 'flashcards.summary_title'.tr(),
              onBackTap: () => Navigator.of(context).maybePop(),
            ),
            DocumentSourcePicker(
              buttonLabel: _documents.isEmpty
                  ? 'flashcards.pick_content'.tr()
                  : 'flashcards.change_content'.tr(),
              onLoaded: _onDocumentsLoaded,
            ),
            if (_documents.isNotEmpty) ...[
              SizedBox(height: 12.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _documents
                    .map(
                      (d) => Chip(
                        avatar: Icon(
                          Icons.description_outlined,
                          size: 14.sp,
                          color: AppColors.primaryLight,
                        ),
                        label: Text(
                          d.fileName,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        backgroundColor: AppColors.surfaceCard,
                        side: BorderSide(
                          color: AppColors.border.withValues(alpha: 0.5),
                        ),
                      ),
                    )
                    .toList(),
              ),
              SizedBox(height: 10.h),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _sourceExpanded = !_sourceExpanded),
                      borderRadius: BorderRadius.circular(16.r),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 10.h,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_note_rounded,
                              size: 18.sp,
                              color: AppColors.primaryLight,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                'flashcards.edit_source'.tr(),
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              _sourceExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_sourceExpanded)
                      Padding(
                        padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
                        child: TextField(
                          controller: _contentController,
                          maxLines: 8,
                          minLines: 5,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.textPrimary,
                            height: 1.5,
                          ),
                          decoration: InputDecoration(
                            hintText: 'flashcards.source_hint'.tr(),
                            hintStyle: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.sp,
                            ),
                            filled: true,
                            fillColor: AppColors.surfaceElevated,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12.r),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 20.h),

            TextField(
              controller: _titleController,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
              decoration: InputDecoration(
                labelText: 'flashcards.summary_name'.tr(),
                labelStyle: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.sp,
                ),
                filled: true,
                fillColor: AppColors.surfaceCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 16.h),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _canGenerate ? _generate : null,
                icon: _loading
                    ? SizedBox(
                        width: 18.sp,
                        height: 18.sp,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.summarize_rounded),
                label: Text(
                  _loading
                      ? 'flashcards.generating_summary'.tr()
                      : 'flashcards.generate_summary'.tr(),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.surfaceCard,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
              ),
            ),
            SizedBox(height: 24.h),

            if (_summary != null) ...[
              FadeTransition(
                opacity: _fadeAnimation,
                child: _SummaryPreview(summary: _summary!),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? SizedBox(
                          width: 18.sp,
                          height: 18.sp,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.bookmark_add_rounded),
                  label: Text('flashcards.save_to_library'.tr()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(height: 30.h),
          ],
        ),
      ),
    );
  }
}

class _SummaryPreview extends StatelessWidget {
  final DocumentSummaryModel summary;
  const _SummaryPreview({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: AppColors.secondaryLight.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_stories_rounded,
                color: AppColors.secondaryLight,
                size: 20.sp,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  summary.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (summary.sourceFileName.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 4.h, left: 28.w),
              child: Text(
                summary.sourceFileName,
                style: TextStyle(fontSize: 11.sp, color: AppColors.textMuted),
              ),
            ),
          SizedBox(height: 14.h),
          ...summary.sections.map(
            (s) => Padding(
              padding: EdgeInsets.only(bottom: 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.heading,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    s.body,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textPrimary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
