import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/flashcard_deck_model.dart';
import '../../data/models/flashcard_session_model.dart';
import '../../domain/repositories/flashcard_repository.dart';

/// Flashcards hub: learning stats, daily revision entry, deck list with
/// subject filtering, and entry points for AI generation & summaries.
class FlashcardsHomeScreen extends StatefulWidget {
  const FlashcardsHomeScreen({super.key});

  @override
  State<FlashcardsHomeScreen> createState() => _FlashcardsHomeScreenState();
}

class _FlashcardsHomeScreenState extends State<FlashcardsHomeScreen>
    with SingleTickerProviderStateMixin {
  final FlashcardRepository _repo = getIt<FlashcardRepository>();

  List<FlashcardDeckModel> _decks = const [];
  List<String> _subjects = const [];
  FlashcardStatsModel _stats = const FlashcardStatsModel();
  bool _hasDailySession = false;
  String? _selectedSubject;
  bool _loading = true;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);
    _load();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh when returning from child screens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_loading) _load(silent: true);
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final decks = await _repo.getDecks(subject: _selectedSubject);
      final subjects = await _repo.getSubjects();
      final stats = await _repo.getStats();
      final dailySession = await _repo.getActiveSession();
      if (!mounted) return;
      setState(() {
        _decks = decks;
        _subjects = subjects;
        _stats = stats;
        _hasDailySession = dailySession?.isDailyRevision ?? false;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryLight),
              )
            : RefreshIndicator(
                color: AppColors.primaryLight,
                backgroundColor: AppColors.surface,
                onRefresh: _load,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader(context)),
                    SliverToBoxAdapter(child: _buildStatsRow(context)),
                    SliverToBoxAdapter(child: _buildDailyCard(context)),
                    SliverToBoxAdapter(child: _buildSectionHeader(context)),
                    if (_subjects.isNotEmpty)
                      SliverToBoxAdapter(child: _buildSubjectChips(context)),
                    if (_decks.isEmpty)
                      SliverToBoxAdapter(child: _buildEmptyState(context))
                    else
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12.h,
                                crossAxisSpacing: 12.w,
                                childAspectRatio: 1.05,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _AnimatedDeckCard(
                              index: i,
                              child: _DeckCard(
                                deck: _decks[i],
                                onTap: () => _openDeck(_decks[i]),
                              ),
                            ),
                            childCount: _decks.length,
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(child: SizedBox(height: 24.h)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 8.h),
      child: Row(
        children: [
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
              ),
              borderRadius: BorderRadius.circular(13.r),
            ),
            child: Icon(Icons.style_rounded, color: Colors.white, size: 22.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'flashcards.title'.tr(),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'flashcards.subtitle'.tr(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'flashcards.summaries'.tr(),
            onPressed: () =>
                AppRouter.goToSummaries(context)
                    .then((_) => _load(silent: true)),
            icon: Icon(
              Icons.summarize_outlined,
              color: AppColors.textSecondary,
              size: 24.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
      child: Row(
        children: [
          Expanded(
            child: _StatTile(
              icon: Icons.menu_book_rounded,
              label: 'flashcards.stat_decks'.tr(),
              value: '${_stats.totalDecks}',
              color: AppColors.primaryLight,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: _StatTile(
              icon: Icons.style_rounded,
              label: 'flashcards.stat_cards'.tr(),
              value: '${_stats.totalCards}',
              color: AppColors.secondaryLight,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: _StatTile(
              icon: Icons.bolt_rounded,
              label: 'flashcards.stat_due'.tr(),
              value: '${_stats.dueToday}',
              color: _stats.dueToday > 0
                  ? AppColors.tertiaryLight
                  : AppColors.success,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: _StatTile(
              icon: Icons.emoji_events_rounded,
              label: 'flashcards.stat_mastered'.tr(),
              value: '${_stats.mastered}',
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyCard(BuildContext context) {
    final due = _stats.dueToday;
    final cardContent = Material(
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: due == 0 ? null : _startDaily,
        child: Container(
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: due > 0
                  ? [
                      AppColors.secondary.withValues(alpha: 0.5),
                      AppColors.primary.withValues(alpha: 0.35),
                    ]
                  : [AppColors.surfaceCard, AppColors.surfaceCard],
            ),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: due > 0
                  ? AppColors.secondaryLight.withValues(alpha: 0.5)
                  : AppColors.border.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52.w,
                height: 52.w,
                decoration: BoxDecoration(
                  color: due > 0
                      ? AppColors.tertiary.withValues(alpha: 0.25)
                      : AppColors.success.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  due > 0 ? Icons.bolt_rounded : Icons.check_circle_rounded,
                  color: due > 0 ? AppColors.tertiaryLight : AppColors.success,
                  size: 26.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due > 0
                          ? 'flashcards.daily_due_title'.tr(
                              namedArgs: {'count': '$due'},
                            )
                          : 'flashcards.daily_caught_up'.tr(),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _hasDailySession
                          ? 'flashcards.resume_session'.tr()
                          : (due > 0
                                ? 'flashcards.daily_due_subtitle'.tr()
                                : 'flashcards.daily_caught_up_subtitle'.tr()),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.play_circle_fill_rounded,
                color: due > 0 ? AppColors.tertiaryLight : AppColors.textMuted,
                size: 34.sp,
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
      child: due > 0
          ? _AnimatedDailyCard(animation: _pulseAnimation, child: cardContent)
          : cardContent,
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 10.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'flashcards.my_decks'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _createDeck,
            icon: Icon(Icons.add_rounded, size: 18.sp),
            label: Text('flashcards.new_deck'.tr()),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryLight,
            ),
          ),
          TextButton.icon(
            onPressed: () =>
                AppRouter.goToGenerateFlashcards(context)
                    .then((_) => _load(silent: true)),
            icon: Icon(Icons.auto_awesome_rounded, size: 18.sp),
            label: Text('flashcards.generate'.tr()),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.secondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectChips(BuildContext context) {
    return SizedBox(
      height: 40.h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        children: [
          _SubjectChip(
            label: 'flashcards.all_subjects'.tr(),
            selected: _selectedSubject == null,
            onTap: () {
              setState(() => _selectedSubject = null);
              _load(silent: true);
            },
          ),
          ..._subjects.map(
            (s) => Padding(
              padding: EdgeInsets.only(left: 8.w),
              child: _SubjectChip(
                label: s,
                selected: _selectedSubject == s,
                onTap: () {
                  setState(() => _selectedSubject = s);
                  _load(silent: true);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 30.h),
      child: Column(
        children: [
          Container(
            width: 88.w,
            height: 88.w,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.style_outlined,
              size: 42.sp,
              color: AppColors.primaryLight,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'flashcards.empty_decks_title'.tr(),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'flashcards.empty_decks_subtitle'.tr(),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: 18.h),
          ElevatedButton.icon(
            onPressed: () =>
                AppRouter.goToGenerateFlashcards(context)
                    .then((_) => _load(silent: true)),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text('flashcards.generate_first'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startDaily() async {
    await AppRouter.goToDailyRevision(context);
    _load(silent: true);
  }

  void _openDeck(FlashcardDeckModel deck) {
    AppRouter.goToDeckDetail(
      context,
      deckId: deck.id,
      deckTitle: deck.title,
    ).then((_) => _load(silent: true));
  }

  Future<void> _createDeck() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => _CreateDeckDialog(
        onCreate: (title, subject) =>
            _repo.createDeck(title: title, subject: subject),
      ),
    );
    if (created == true) _load(silent: true);
  }
}

class _CreateDeckDialog extends StatefulWidget {
  final Future<void> Function(String title, String subject) onCreate;

  const _CreateDeckDialog({required this.onCreate});

  @override
  State<_CreateDeckDialog> createState() => _CreateDeckDialogState();
}

class _CreateDeckDialogState extends State<_CreateDeckDialog> {
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();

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
        'flashcards.create_deck_title'.tr(),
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
                hintText: 'flashcards.subject_hint'.tr(),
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
            if (_titleController.text.trim().isEmpty) return;
            await widget.onCreate(
              _titleController.text,
              _subjectController.text,
            );
            if (context.mounted) Navigator.pop(context, true);
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text('flashcards.create'.tr()),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 6.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20.sp),
          SizedBox(height: 6.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5.sp, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubjectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.3)
              : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(999.r),
          border: Border.all(
            color: selected
                ? AppColors.primaryLight.withValues(alpha: 0.7)
                : AppColors.border.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primaryLight : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DeckCard extends StatelessWidget {
  final FlashcardDeckModel deck;
  final VoidCallback onTap;

  const _DeckCard({required this.deck, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surfaceCard, AppColors.surfaceElevated],
            ),
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.style_rounded,
                      color: AppColors.primaryLight,
                      size: 19.sp,
                    ),
                  ),
                  const Spacer(),
                  if (deck.dueCount > 0)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tertiary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999.r),
                      ),
                      child: Text(
                        '${deck.dueCount} due',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.tertiaryLight,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                deck.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontSize: 14.sp,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                deck.subject.isEmpty ? 'flashcards.general'.tr() : deck.subject,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.sp, color: AppColors.textMuted),
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  Icon(
                    Icons.style_outlined,
                    size: 13.sp,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    '${deck.cardCount}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AppColors.textSecondary,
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

class _AnimatedDeckCard extends StatefulWidget {
  final int index;
  final Widget child;

  const _AnimatedDeckCard({required this.index, required this.child});

  @override
  State<_AnimatedDeckCard> createState() => _AnimatedDeckCardState();
}

class _AnimatedDeckCardState extends State<_AnimatedDeckCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnimation = Tween<double>(
      begin: 0.8,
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
    return FutureBuilder(
      future: Future.delayed(Duration(milliseconds: widget.index * 50)),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return ScaleTransition(scale: _scaleAnimation, child: widget.child);
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _AnimatedDailyCard extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const _AnimatedDailyCard({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.scale(scale: animation.value, child: child);
      },
      child: child,
    );
  }
}
