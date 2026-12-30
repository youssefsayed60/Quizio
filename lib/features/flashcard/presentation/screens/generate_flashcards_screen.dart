import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../../data/models/flashcard_deck_model.dart';
import '../../data/models/flashcard_draft_model.dart';
import '../../data/services/flashcard_ai_service.dart';
import '../../domain/repositories/flashcard_repository.dart';
import '../widgets/document_source_picker.dart';

/// AI flashcard generation flow:
///   1. Pick study content (upload or library, whole doc or selected text)
///   2. Configure deck title / subject / card count
///   3. Review generated drafts (select / edit / delete)
///   4. Save into a new or existing deck
class GenerateFlashcardsScreen extends StatefulWidget {
  /// When provided, generated cards are saved into this deck by default.
  final String? initialDeckId;

  const GenerateFlashcardsScreen({super.key, this.initialDeckId});

  @override
  State<GenerateFlashcardsScreen> createState() =>
      _GenerateFlashcardsScreenState();
}

class _GenerateFlashcardsScreenState extends State<GenerateFlashcardsScreen>
    with SingleTickerProviderStateMixin {
  final FlashcardRepository _repo = getIt<FlashcardRepository>();
  final FlashcardAiService _ai = getIt<FlashcardAiService>();

  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _contentController = TextEditingController();

  List<UploadedDocumentModel> _documents = const [];
  List<FlashcardDeckModel> _decks = const [];
  List<FlashcardDraft> _drafts = const [];
  int _count = 15;
  String? _targetDeckId;
  bool _generating = false;
  bool _saving = false;
  bool _sourceExpanded = false;
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _shimmerAnimation = Tween<double>(
      begin: -1.0,
      end: 1.0,
    ).animate(_shimmerController);
    _shimmerController.repeat();
    _targetDeckId = widget.initialDeckId;
    _loadDecks();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _titleController.dispose();
    _subjectController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadDecks() async {
    final decks = await _repo.getDecks();
    if (!mounted) return;
    setState(() {
      _decks = decks;
      if (_targetDeckId == null && decks.isNotEmpty) {
        _targetDeckId = decks.first.id;
      }
    });
  }

  void _onDocumentsLoaded(List<UploadedDocumentModel> docs) {
    final combined = docs
        .map((d) => d.extractedText.trim())
        .where((t) => t.isNotEmpty)
        .join('\n\n');
    setState(() {
      _documents = docs;
      _sourceExpanded = true;
      // Pre-fill editable source: full text (capped) so the user can trim
      // it down to selected sections before generating.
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
      !_generating;

  Future<void> _generate() async {
    setState(() => _generating = true);
    try {
      final existingFronts = await _existingFronts();
      final drafts = await _ai.generateFlashcards(
        documents: _documents,
        sourceTextOverride: _contentController.text,
        count: _count,
        deckTitle: _titleController.text,
        subject: _subjectController.text,
        existingFronts: existingFronts,
      );
      if (!mounted) return;
      setState(() {
        _drafts = drafts;
        _generating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      _snack(e.toString(), isError: true);
    }
  }

  Future<List<String>> _existingFronts() async {
    if (_targetDeckId == null) return const [];
    final cards = await _repo.getCardsForDeck(_targetDeckId!);
    return cards.map((c) => c.front).toList();
  }

  Future<void> _save() async {
    final selected = _drafts.where((d) => d.selected).toList();
    if (selected.isEmpty) {
      _snack('flashcards.select_at_least_one'.tr(), isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      var deckId = _targetDeckId;
      if (deckId == null ||
          deckId == 'new' ||
          !_decks.any((d) => d.id == deckId)) {
        final deck = await _repo.createDeck(
          title: _titleController.text.trim().isEmpty
              ? 'flashcards.ai_deck_fallback'.tr()
              : _titleController.text,
          subject: _subjectController.text,
          source: DeckSource.ai,
        );
        deckId = deck.id;
      }
      final saved = await _repo.saveDrafts(deckId: deckId, drafts: selected);
      if (!mounted) return;
      _snack('flashcards.saved_count'.tr(namedArgs: {'count': '$saved'}));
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
              title: 'flashcards.generate_title'.tr(),
              onBackTap: () => Navigator.of(context).maybePop(),
            ),
            // Step 1: source
            _StepLabel(step: 1, label: 'flashcards.step_source'.tr()),
            DocumentSourcePicker(
              buttonLabel: _documents.isEmpty
                  ? 'flashcards.pick_content'.tr()
                  : 'flashcards.change_content'.tr(),
              onLoaded: _onDocumentsLoaded,
            ),
            if (_documents.isNotEmpty) ...[
              SizedBox(height: 12.h),
              _DocumentChips(documents: _documents),
              SizedBox(height: 10.h),
              _SourceTextEditor(
                controller: _contentController,
                expanded: _sourceExpanded,
                onToggle: () =>
                    setState(() => _sourceExpanded = !_sourceExpanded),
              ),
            ],
            SizedBox(height: 20.h),

            // Step 2: config
            _StepLabel(step: 2, label: 'flashcards.step_config'.tr()),
            _ConfigCard(
              titleController: _titleController,
              subjectController: _subjectController,
              count: _count,
              onCountChanged: (v) => setState(() => _count = v),
            ),
            SizedBox(height: 20.h),

            // Step 3: generate
            _StepLabel(step: 3, label: 'flashcards.step_generate'.tr()),
            SizedBox(
              width: double.infinity,
              child: _ShimmerButton(
                shimmerAnimation: _shimmerAnimation,
                isShimmering: _generating,
                child: ElevatedButton.icon(
                  onPressed: _canGenerate ? _generate : null,
                  icon: _generating
                      ? SizedBox(
                          width: 18.sp,
                          height: 18.sp,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    _generating
                        ? 'flashcards.generating'.tr()
                        : 'flashcards.generate_cards'.tr(
                            namedArgs: {'count': '$_count'},
                          ),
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
            ),
            SizedBox(height: 24.h),

            // Step 4: review & save
            if (_drafts.isNotEmpty) ...[
              _StepLabel(step: 4, label: 'flashcards.step_review'.tr()),
              _DeckTargetSelector(
                decks: _decks,
                targetDeckId: _targetDeckId,
                isNewDeck:
                    _targetDeckId == null ||
                    !_decks.any((d) => d.id == _targetDeckId),
                onChanged: (id) => setState(() => _targetDeckId = id),
                onNewDeck: () => setState(() => _targetDeckId = 'new'),
              ),
              SizedBox(height: 12.h),
              _AnimatedDraftsList(
                child: _DraftsReviewList(
                  drafts: _drafts,
                  onChanged: (d) => setState(() {
                    final i = _drafts.indexWhere((x) => x.id == d.id);
                    if (i >= 0) _drafts[i] = d;
                  }),
                  onDeleted: (id) =>
                      setState(() => _drafts.removeWhere((d) => d.id == id)),
                ),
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
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    'flashcards.save_selected'.tr(
                      namedArgs: {
                        'count': '${_drafts.where((d) => d.selected).length}',
                      },
                    ),
                  ),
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

class _StepLabel extends StatelessWidget {
  final int step;
  final String label;
  const _StepLabel({required this.step, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        children: [
          Container(
            width: 24.w,
            height: 24.w,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$step',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryLight,
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentChips extends StatelessWidget {
  final List<UploadedDocumentModel> documents;
  const _DocumentChips({required this.documents});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: documents
          .map(
            (d) => Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(999.r),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 14.sp,
                    color: AppColors.primaryLight,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    d.fileName,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _SourceTextEditor extends StatelessWidget {
  final TextEditingController controller;
  final bool expanded;
  final VoidCallback onToggle;

  const _SourceTextEditor({
    required this.controller,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(16.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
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
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
              child: TextField(
                controller: controller,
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
    );
  }
}

class _ConfigCard extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController subjectController;
  final int count;
  final ValueChanged<int> onCountChanged;

  const _ConfigCard({
    required this.titleController,
    required this.subjectController,
    required this.count,
    required this.onCountChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          TextField(
            controller: titleController,
            style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
            decoration: InputDecoration(
              labelText: 'flashcards.deck_name'.tr(),
              labelStyle: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.sp,
              ),
              filled: true,
              fillColor: AppColors.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: subjectController,
            style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
            decoration: InputDecoration(
              labelText: 'flashcards.subject'.tr(),
              hintText: 'flashcards.subject_hint'.tr(),
              labelStyle: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.sp,
              ),
              filled: true,
              fillColor: AppColors.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Text(
                'flashcards.card_count'.tr(),
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              ...[10, 15, 20, 25].map(
                (n) => Padding(
                  padding: EdgeInsets.only(left: 8.w),
                  child: ChoiceChip(
                    label: Text('$n'),
                    selected: count == n,
                    onSelected: (_) => onCountChanged(n),
                    selectedColor: AppColors.primary.withValues(alpha: 0.4),
                    labelStyle: TextStyle(
                      fontSize: 12.sp,
                      color: count == n
                          ? AppColors.primaryLight
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: AppColors.surfaceElevated,
                    side: BorderSide(
                      color: count == n
                          ? AppColors.primaryLight.withValues(alpha: 0.6)
                          : AppColors.border.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeckTargetSelector extends StatelessWidget {
  final List<FlashcardDeckModel> decks;
  final String? targetDeckId;
  final bool isNewDeck;
  final ValueChanged<String?> onChanged;
  final VoidCallback onNewDeck;

  const _DeckTargetSelector({
    required this.decks,
    required this.targetDeckId,
    required this.isNewDeck,
    required this.onChanged,
    required this.onNewDeck,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'flashcards.save_to_deck'.tr(),
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              ChoiceChip(
                label: Text('flashcards.new_deck_option'.tr()),
                selected: isNewDeck,
                onSelected: (_) => onNewDeck(),
                selectedColor: AppColors.secondary.withValues(alpha: 0.35),
                labelStyle: TextStyle(
                  fontSize: 12.sp,
                  color: isNewDeck
                      ? AppColors.secondaryLight
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: AppColors.surfaceElevated,
                side: BorderSide(
                  color: isNewDeck
                      ? AppColors.secondaryLight.withValues(alpha: 0.6)
                      : AppColors.border.withValues(alpha: 0.4),
                ),
              ),
              ...decks.map(
                (d) => ChoiceChip(
                  label: Text(d.title, overflow: TextOverflow.ellipsis),
                  selected: !isNewDeck && targetDeckId == d.id,
                  onSelected: (_) => onChanged(d.id),
                  selectedColor: AppColors.primary.withValues(alpha: 0.4),
                  labelStyle: TextStyle(
                    fontSize: 12.sp,
                    color: !isNewDeck && targetDeckId == d.id
                        ? AppColors.primaryLight
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(
                    color: !isNewDeck && targetDeckId == d.id
                        ? AppColors.primaryLight.withValues(alpha: 0.6)
                        : AppColors.border.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DraftsReviewList extends StatelessWidget {
  final List<FlashcardDraft> drafts;
  final ValueChanged<FlashcardDraft> onChanged;
  final ValueChanged<String> onDeleted;

  const _DraftsReviewList({
    required this.drafts,
    required this.onChanged,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              'flashcards.review_hint'.tr(),
              style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                final allSelected = drafts.every((d) => d.selected);
                for (final d in drafts) {
                  onChanged(d.copyWith(selected: !allSelected));
                }
              },
              child: Text(
                drafts.every((d) => d.selected)
                    ? 'flashcards.deselect_all'.tr()
                    : 'flashcards.select_all'.tr(),
                style: TextStyle(
                  fontSize: 12.sp,
                  color: AppColors.primaryLight,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        ...drafts.map(
          (d) =>
              _DraftTile(draft: d, onChanged: onChanged, onDeleted: onDeleted),
        ),
      ],
    );
  }
}

class _DraftTile extends StatelessWidget {
  final FlashcardDraft draft;
  final ValueChanged<FlashcardDraft> onChanged;
  final ValueChanged<String> onDeleted;

  const _DraftTile({
    required this.draft,
    required this.onChanged,
    required this.onDeleted,
  });

  Future<void> _edit(BuildContext context) async {
    final frontController = TextEditingController(text: draft.front);
    final backController = TextEditingController(text: draft.back);
    final hintController = TextEditingController(text: draft.hint);
    final topicController = TextEditingController(text: draft.topicTag);

    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'flashcards.edit_card'.tr(),
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(frontController, 'flashcards.front_label'.tr()),
              _dialogField(
                backController,
                'flashcards.back_label'.tr(),
                maxLines: 3,
              ),
              _dialogField(hintController, 'flashcards.hint_label'.tr()),
              _dialogField(topicController, 'flashcards.topic_label'.tr()),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              if (frontController.text.trim().isEmpty ||
                  backController.text.trim().isEmpty) {
                return;
              }
              onChanged(
                draft.copyWith(
                  front: frontController.text.trim(),
                  back: backController.text.trim(),
                  hint: hintController.text.trim(),
                  topicTag: topicController.text.trim(),
                ),
              );
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text('flashcards.save'.tr()),
          ),
        ],
      ),
    );
    frontController.dispose();
    backController.dispose();
    hintController.dispose();
    topicController.dispose();
  }

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: TextStyle(color: AppColors.textPrimary, fontSize: 13.sp),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.sp,
          ),
          filled: true,
          fillColor: AppColors.surfaceElevated,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: draft.selected ? 1 : 0.45,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: draft.selected
                ? AppColors.primaryLight.withValues(alpha: 0.4)
                : AppColors.border.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: draft.selected,
              onChanged: (v) => onChanged(draft.copyWith(selected: v ?? false)),
              activeColor: AppColors.primary,
              checkColor: Colors.white,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.front,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    draft.back,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (draft.topicTag.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 6.h),
                      child: Text(
                        draft.topicTag,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: AppColors.secondaryLight,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  onPressed: () => _edit(context),
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18.sp,
                    color: AppColors.textSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: () => onDeleted(draft.id),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18.sp,
                    color: AppColors.error,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShimmerButton extends StatelessWidget {
  final Animation<double> shimmerAnimation;
  final bool isShimmering;
  final Widget child;

  const _ShimmerButton({
    required this.shimmerAnimation,
    required this.isShimmering,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shimmerAnimation,
      builder: (context, child) {
        if (!isShimmering) return child!;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final dx = bounds.width * (shimmerAnimation.value - 0.5) * 2;
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: 0.4),
                Colors.white.withValues(alpha: 0.0),
              ],
              stops: [0.0, 0.5 - (dx / bounds.width).clamp(-0.5, 0.5), 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: child,
    );
  }
}

class _AnimatedDraftsList extends StatefulWidget {
  final Widget child;

  const _AnimatedDraftsList({required this.child});

  @override
  State<_AnimatedDraftsList> createState() => _AnimatedDraftsListState();
}

class _AnimatedDraftsListState extends State<_AnimatedDraftsList>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scaleAnimation, child: widget.child);
  }
}
