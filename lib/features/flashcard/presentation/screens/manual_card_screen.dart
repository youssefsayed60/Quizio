import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../data/models/flashcard_deck_model.dart';
import '../../data/models/flashcard_model.dart';
import '../../domain/repositories/flashcard_repository.dart';

/// Create or edit a single flashcard manually.
/// Front (question/term) and back (answer) are required; the card is
/// assigned to an existing deck or a freshly created one.
class ManualCardScreen extends StatefulWidget {
  final String? deckId;
  final String? deckTitle;
  final FlashcardModel? card;

  const ManualCardScreen({super.key, this.deckId, this.deckTitle, this.card});

  @override
  State<ManualCardScreen> createState() => _ManualCardScreenState();
}

class _ManualCardScreenState extends State<ManualCardScreen> {
  final FlashcardRepository _repo = getIt<FlashcardRepository>();

  final _frontController = TextEditingController();
  final _backController = TextEditingController();
  final _hintController = TextEditingController();
  final _topicController = TextEditingController();

  List<FlashcardDeckModel> _decks = const [];
  String? _selectedDeckId;
  bool _saving = false;

  bool get _isEditing => widget.card != null;

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    if (card != null) {
      _frontController.text = card.front;
      _backController.text = card.back;
      _hintController.text = card.hint;
      _topicController.text = card.topicTag;
      _selectedDeckId = card.deckId;
    } else {
      _selectedDeckId = widget.deckId;
    }
    _loadDecks();
  }

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _hintController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  Future<void> _loadDecks() async {
    final decks = await _repo.getDecks();
    if (!mounted) return;
    setState(() {
      _decks = decks;
      if (_selectedDeckId == null ||
          !_decks.any((d) => d.id == _selectedDeckId)) {
        _selectedDeckId = decks.isNotEmpty ? decks.first.id : null;
      }
    });
  }

  bool get _isValid =>
      _frontController.text.trim().isNotEmpty &&
      _backController.text.trim().isNotEmpty;

  Future<void> _save() async {
    if (!_isValid) {
      _snack('flashcards.required_fields'.tr(), isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      var deckId = _selectedDeckId;
      if (deckId == null) {
        final deck = await _repo.createDeck(
          title: 'flashcards.manual_deck'.tr(),
          subject: '',
        );
        deckId = deck.id;
      }

      final card = widget.card;
      final now = DateTime.now();
      await _repo.saveManualCard(
        FlashcardModel(
          id: card?.id ?? '',
          deckId: deckId,
          front: _frontController.text.trim(),
          back: _backController.text.trim(),
          hint: _hintController.text.trim(),
          topicTag: _topicController.text.trim(),
          source: 'manual',
          // Preserve SM-2 progress when editing an existing card.
          repetitions: card?.repetitions ?? 0,
          easinessFactor: card?.easinessFactor ?? 2.5,
          intervalDays: card?.intervalDays ?? 0,
          nextReviewAt: card?.nextReviewAt,
          lastReviewedAt: card?.lastReviewedAt,
          totalReviews: card?.totalReviews ?? 0,
          successfulReviews: card?.successfulReviews ?? 0,
          createdAt: card?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      if (!mounted) return;
      _snack(
        _isEditing
            ? 'flashcards.card_updated'.tr()
            : 'flashcards.card_created'.tr(),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(e.toString(), isError: true);
    }
  }

  Future<void> _delete() async {
    final card = widget.card;
    if (card == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'flashcards.delete_card_title'.tr(),
          style: TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text('flashcards.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _repo.deleteCard(card.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.surface,
      ),
    );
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
              title: _isEditing
                  ? 'flashcards.edit_card'.tr()
                  : 'flashcards.add_card'.tr(),
              actions: [
                if (_isEditing)
                  IconButton(
                    onPressed: _delete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                      size: 22.sp,
                    ),
                  ),
              ],
            ),
            _Field(
              controller: _frontController,
              label: 'flashcards.front_label'.tr(),
              hint: 'flashcards.front_hint'.tr(),
              required: true,
              maxLines: 2,
            ),
            SizedBox(height: 16.h),
            _Field(
              controller: _backController,
              label: 'flashcards.back_label'.tr(),
              hint: 'flashcards.back_hint'.tr(),
              required: true,
              maxLines: 4,
            ),
            SizedBox(height: 16.h),
            _Field(
              controller: _hintController,
              label: 'flashcards.hint_label'.tr(),
              hint: 'flashcards.hint_hint'.tr(),
              maxLines: 1,
            ),
            SizedBox(height: 16.h),
            _Field(
              controller: _topicController,
              label: 'flashcards.topic_label'.tr(),
              hint: 'flashcards.topic_hint'.tr(),
              maxLines: 1,
            ),
            SizedBox(height: 20.h),

            // Deck selector
            Text(
              'flashcards.deck_label'.tr(),
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 10.h),
            if (_decks.isEmpty)
              Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Text(
                  'flashcards.no_decks_auto'.tr(),
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _decks
                    .map(
                      (d) => ChoiceChip(
                        label: Text(d.title),
                        selected: _selectedDeckId == d.id,
                        onSelected: (_) =>
                            setState(() => _selectedDeckId = d.id),
                        selectedColor: AppColors.primary.withValues(alpha: 0.4),
                        labelStyle: TextStyle(
                          fontSize: 12.sp,
                          color: _selectedDeckId == d.id
                              ? AppColors.primaryLight
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        backgroundColor: AppColors.surfaceElevated,
                        side: BorderSide(
                          color: _selectedDeckId == d.id
                              ? AppColors.primaryLight.withValues(alpha: 0.6)
                              : AppColors.border.withValues(alpha: 0.4),
                        ),
                      ),
                    )
                    .toList(),
              ),
            SizedBox(height: 28.h),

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
                    : Icon(_isEditing ? Icons.save_rounded : Icons.add_rounded),
                label: Text(
                  _isEditing
                      ? 'flashcards.save'.tr()
                      : 'flashcards.add_card'.tr(),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.surfaceCard,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
              ),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final bool required;
  final int maxLines;

  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.required = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
            children: [
              if (required)
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.error),
                ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14.sp,
            height: 1.5,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13.sp),
            filled: true,
            fillColor: AppColors.surfaceCard,
            contentPadding: EdgeInsets.all(14.w),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
