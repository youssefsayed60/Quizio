import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../data/models/flashcard_deck_model.dart';
import '../../data/models/flashcard_model.dart';
import '../../domain/repositories/flashcard_repository.dart';

/// Deck overview: stats, study entry, and the full card list with
/// per-card SM-2 status, plus add/edit/delete and deck management.
class DeckDetailScreen extends StatefulWidget {
  final String deckId;
  final String? deckTitle;

  const DeckDetailScreen({super.key, required this.deckId, this.deckTitle});

  @override
  State<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends State<DeckDetailScreen> {
  final FlashcardRepository _repo = getIt<FlashcardRepository>();

  FlashcardDeckModel? _deck;
  List<FlashcardModel> _cards = const [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_loading) _load(silent: true);
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final deck = await _repo.getDeckById(widget.deckId);
      final cards = await _repo.getCardsForDeck(widget.deckId);
      if (!mounted) return;
      setState(() {
        _deck = deck;
        _cards = cards;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<FlashcardModel> get _filtered {
    if (_query.trim().isEmpty) return _cards;
    final q = _query.toLowerCase();
    return _cards
        .where(
          (c) =>
              c.front.toLowerCase().contains(q) ||
              c.back.toLowerCase().contains(q) ||
              c.topicTag.toLowerCase().contains(q),
        )
        .toList();
  }

  int get _dueCount => _cards.where((c) => c.isDue).length;
  int get _masteredCount => _cards.where((c) => c.isMastered).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryLight),
              )
            : _deck == null
            ? _MissingDeck()
            : _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final deck = _deck!;
    return Column(
      children: [
        // Header
        Padding(
          padding: EdgeInsets.fromLTRB(8.w, 8.h, 12.w, 0),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textPrimary,
                  size: 20.sp,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      deck.subject.isEmpty
                          ? 'flashcards.general'.tr()
                          : deck.subject,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textSecondary,
                ),
                color: AppColors.surface,
                onSelected: (v) => _onMenu(v),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text('flashcards.rename_deck'.tr()),
                  ),
                  PopupMenuItem(
                    value: 'generate',
                    child: Text('flashcards.generate_more'.tr()),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'flashcards.delete_deck'.tr(),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Stats + actions
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
          child: Column(
            children: [
              Row(
                children: [
                  _MiniStat(
                    label: 'flashcards.stat_cards'.tr(),
                    value: '${_cards.length}',
                    color: AppColors.primaryLight,
                  ),
                  SizedBox(width: 8.w),
                  _MiniStat(
                    label: 'flashcards.stat_due'.tr(),
                    value: '$_dueCount',
                    color: AppColors.tertiaryLight,
                  ),
                  SizedBox(width: 8.w),
                  _MiniStat(
                    label: 'flashcards.stat_mastered'.tr(),
                    value: '$_masteredCount',
                    color: AppColors.success,
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _cards.isEmpty ? null : _study,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        _dueCount > 0
                            ? 'flashcards.study_due'.tr(
                                namedArgs: {'count': '$_dueCount'},
                              )
                            : 'flashcards.study_all'.tr(),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  IconButton.filled(
                    onPressed: () => AppRouter.goToManualCard(
                      context,
                      deckId: deck.id,
                      deckTitle: deck.title,
                    ).then((_) => _load(silent: true)),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceCard,
                      foregroundColor: AppColors.primaryLight,
                    ),
                    icon: Icon(Icons.add_rounded, size: 24.sp),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Search
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
            decoration: InputDecoration(
              hintText: 'flashcards.search_cards'.tr(),
              hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13.sp),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.textMuted,
                size: 20.sp,
              ),
              filled: true,
              fillColor: AppColors.surfaceCard,
              contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SizedBox(height: 12.h),

        // Cards list
        Expanded(
          child: _filtered.isEmpty
              ? Center(
                  child: Text(
                    'flashcards.no_cards_match'.tr(),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                  itemCount: _filtered.length,
                  separatorBuilder: (_, _) => SizedBox(height: 10.h),
                  itemBuilder: (context, i) => _CardTile(
                    card: _filtered[i],
                    onTap: () => _editCard(_filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }

  void _study() {
    AppRouter.goToStudy(
      context,
      deckId: widget.deckId,
      deckTitle: _deck?.title,
    ).then((_) => _load(silent: true));
  }

  Future<void> _editCard(FlashcardModel card) async {
    await AppRouter.goToManualCard(
      context,
      deckId: widget.deckId,
      deckTitle: _deck?.title,
      card: card,
    );
    _load(silent: true);
  }

  void _onMenu(String action) {
    switch (action) {
      case 'rename':
        _renameDeck();
      case 'generate':
        AppRouter.goToGenerateFlashcards(
          context,
          initialDeckId: widget.deckId,
        ).then((_) => _load(silent: true));
      case 'delete':
        _deleteDeck();
    }
  }

  Future<void> _renameDeck() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => _RenameDeckDialog(
        initialTitle: _deck?.title ?? '',
        initialSubject: _deck?.subject ?? '',
        onSave: (title, subject) =>
            _repo.renameDeck(widget.deckId, title, subject: subject),
      ),
    );
    if (saved == true) _load(silent: true);
  }

  Future<void> _deleteDeck() async {
    final confirmed = await AppDialogs.showConfirm(
      context,
      title: 'flashcards.delete_deck_title'.tr(),
      message: 'flashcards.delete_deck_message'.tr(
        namedArgs: {'name': _deck?.title ?? ''},
      ),
      confirmLabel: 'flashcards.delete'.tr(),
      cancelLabel: 'common.cancel'.tr(),
      icon: Icons.delete_outline_rounded,
      isDestructive: true,
    );
    if (confirmed) {
      await _repo.deleteDeck(widget.deckId);
      if (mounted) Navigator.of(context).pop();
    }
  }
}

class _MissingDeck extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'flashcards.deck_not_found'.tr(),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 10.sp, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  final FlashcardModel card;
  final VoidCallback onTap;
  const _CardTile({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      card.front,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  _StatusChip(card: card),
                ],
              ),
              SizedBox(height: 6.h),
              Text(
                card.back,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  Icon(
                    Icons.event_repeat_rounded,
                    size: 13.sp,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    card.isNew
                        ? 'flashcards.status_new'.tr()
                        : card.isMastered
                        ? 'flashcards.status_mastered'.tr()
                        : 'flashcards.status_learning'.tr(),
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  if (card.intervalDays > 0)
                    Text(
                      'flashcards.interval_days'.tr(
                        namedArgs: {'days': '${card.intervalDays}'},
                      ),
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final FlashcardModel card;
  const _StatusChip({required this.card});

  @override
  Widget build(BuildContext context) {
    final (label, color) = card.isNew
        ? ('flashcards.status_new'.tr(), AppColors.primaryLight)
        : card.isMastered
        ? ('flashcards.status_mastered'.tr(), AppColors.success)
        : card.isDue
        ? ('flashcards.status_due'.tr(), AppColors.tertiaryLight)
        : ('flashcards.status_scheduled'.tr(), AppColors.textSecondary);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5.sp,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _RenameDeckDialog extends StatefulWidget {
  final String initialTitle;
  final String initialSubject;
  final Future<void> Function(String title, String subject) onSave;

  const _RenameDeckDialog({
    required this.initialTitle,
    required this.initialSubject,
    required this.onSave,
  });

  @override
  State<_RenameDeckDialog> createState() => _RenameDeckDialogState();
}

class _RenameDeckDialogState extends State<_RenameDeckDialog> {
  late final _titleController = TextEditingController(
    text: widget.initialTitle,
  );
  late final _subjectController = TextEditingController(
    text: widget.initialSubject,
  );

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        'flashcards.rename_deck'.tr(),
        style: TextStyle(color: AppColors.textPrimary),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              autofocus: true,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'flashcards.deck_name'.tr(),
                labelStyle: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _subjectController,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'flashcards.subject'.tr(),
                labelStyle: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('common.cancel'.tr()),
        ),
        ElevatedButton(
          onPressed: () async {
            await widget.onSave(_titleController.text, _subjectController.text);
            if (context.mounted) Navigator.pop(context, true);
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text('flashcards.save'.tr()),
        ),
      ],
    );
  }
}
