import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/flashcard_model.dart';
import '../../data/models/flashcard_session_model.dart';
import '../../domain/repositories/flashcard_repository.dart';
import '../widgets/flashcard_flip.dart';

/// Full-screen flashcard study session with premium animations:
/// - Elastic card entry with scale + rotation
/// - Smooth fade + slide transitions between cards
/// - Rating buttons pop and glow when enabled
/// - Particle-like shimmer on background
/// - Elastic trophy completion celebration
class StudyScreen extends StatefulWidget {
  final String? deckId;
  final String? deckTitle;

  const StudyScreen({super.key, this.deckId, this.deckTitle});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen>
    with TickerProviderStateMixin {
  final FlashcardRepository _repo = getIt<FlashcardRepository>();

  FlashcardSessionModel? _session;
  List<FlashcardModel> _cards = const [];
  int _index = 0;
  bool _flipped = false;
  bool _loading = true;
  bool _finished = false;
  String? _error;

  late AnimationController _cardEntryController;
  late Animation<double> _cardEntryScale;
  late Animation<double> _cardEntryRotation;

  bool get _isDaily => widget.deckId == null;

  @override
  void initState() {
    super.initState();
    _cardEntryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _cardEntryScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _cardEntryController, curve: Curves.elasticOut),
    );
    _cardEntryRotation = Tween<double>(begin: 0.1, end: 0).animate(
      CurvedAnimation(parent: _cardEntryController, curve: Curves.easeOut),
    );
    _loadSession();
  }

  @override
  void dispose() {
    _cardEntryController.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    try {
      final session = _isDaily
          ? await _repo.startDailySession()
          : await _repo.startDeckSession(widget.deckId!);
      final cards = await _repo.getCardsByIds(session.cardIds);
      if (!mounted) return;
      setState(() {
        _session = session;
        _cards = cards;
        _index = cards.isEmpty
            ? 0
            : session.currentIndex.clamp(0, cards.length - 1);
        _loading = false;
      });
      _cardEntryController.forward();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _goTo(int newIndex) async {
    final session = _session;
    if (session == null || _cards.isEmpty) return;
    final clamped = newIndex.clamp(0, _cards.length - 1);
    if (clamped == _index) return;
    _cardEntryController.reset();
    await _cardEntryController.forward();
    setState(() {
      _index = clamped;
      _flipped = false;
    });
    await _repo.saveSessionProgress(session.copyWith(currentIndex: clamped));
  }

  Future<void> _submit(ReviewQuality quality) async {
    final session = _session;
    if (session == null || _index >= _cards.length) return;
    final card = _cards[_index];

    await _repo.submitReview(session: session, card: card, quality: quality);

    final isKnown = quality.sm2Quality >= 3;
    final updated = session.copyWith(
      currentIndex: _index + 1,
      knownCount: session.knownCount + (isKnown ? 1 : 0),
      unknownCount: session.unknownCount + (isKnown ? 0 : 1),
    );
    _session = updated;

    if (_index + 1 >= _cards.length) {
      await _repo.completeSession(updated);
      if (mounted) setState(() => _finished = true);
    } else {
      await _goTo(_index + 1);
    }
  }

  Future<void> _persistProgress() async {
    final session = _session;
    if (session != null && !_finished) {
      await _repo.saveSessionProgress(session);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        await _persistProgress();
        if (!mounted) return;
        navigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: _loading
              ? _LoadingView()
              : _error != null
              ? _ErrorView(error: _error!)
              : _cards.isEmpty
              ? _EmptyView(isDaily: _isDaily)
              : _finished
              ? _CompletionView(session: _session!)
              : _buildStudy(context),
        ),
      ),
    );
  }

  Widget _buildStudy(BuildContext context) {
    final session = _session!;
    final card = _cards[_index];
    final total = _cards.length;

    return Stack(
      children: [
        // Animated background shimmer
        _BackgroundShimmer(),

        Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      await _persistProgress();
                      if (!mounted) return;
                      navigator.pop();
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                      size: 24.sp,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          _isDaily
                              ? 'flashcards.daily_revision'.tr()
                              : (widget.deckTitle ?? 'flashcards.study'.tr()),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'flashcards.card_counter'.tr(
                            namedArgs: {
                              'current': '${_index + 1}',
                              'total': '$total',
                            },
                          ),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.textMuted,
                                fontSize: 11.sp,
                              ),
                        ),
                      ],
                    ),
                  ),
                  _MiniStat(
                    icon: Icons.check_circle_outline_rounded,
                    value: '${session.knownCount}',
                    color: AppColors.success,
                  ),
                  SizedBox(width: 8.w),
                  _MiniStat(
                    icon: Icons.cancel_outlined,
                    value: '${session.unknownCount}',
                    color: AppColors.error,
                  ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999.r),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: session.progress),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 8.h,
                    backgroundColor: AppColors.border.withValues(alpha: 0.4),
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.primaryLight,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // Card + navigation
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onHorizontalDragEnd: (details) {
                          if (details.primaryVelocity == null) return;
                          if (details.primaryVelocity! < 0) {
                            _goTo(_index + 1);
                          } else if (details.primaryVelocity! > 0) {
                            _goTo(_index - 1);
                          }
                        },
                        child: AnimatedBuilder(
                          animation: _cardEntryController,
                          builder: (_, child) => Transform.scale(
                            scale: _cardEntryScale.value,
                            child: Transform.rotate(
                              angle: _cardEntryRotation.value,
                              child: child,
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(0.08, 0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: anim,
                                        curve: Curves.easeOutCubic,
                                      ),
                                    ),
                                child: child,
                              ),
                            ),
                            child: FlashcardFlip(
                              key: ValueKey(card.id),
                              front: card.front,
                              back: card.back,
                              hint: card.hint.isEmpty ? null : card.hint,
                              topicTag: card.topicTag.isEmpty
                                  ? null
                                  : card.topicTag,
                              index: _index,
                              flipped: _flipped,
                              onFlipChanged: (v) =>
                                  setState(() => _flipped = v),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),

                    // Rating buttons (enabled once the answer is revealed)
                    _AnimatedRatingBar(
                      flipped: _flipped,
                      onPrev: _index > 0 ? () => _goTo(_index - 1) : null,
                      onNext: _index < total - 1
                          ? () => _goTo(_index + 1)
                          : null,
                      onRating: (q) => _submit(q),
                    ),
                    SizedBox(height: 12.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BackgroundShimmer extends StatefulWidget {
  @override
  State<_BackgroundShimmer> createState() => _BackgroundShimmerState();
}

class _BackgroundShimmerState extends State<_BackgroundShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _opacity = Tween<double>(
      begin: 0.3,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (_, child) => Opacity(opacity: _opacity.value, child: child),
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.5, 0.3),
            radius: 1.2,
            colors: [
              AppColors.primary.withValues(alpha: 0.15),
              AppColors.secondary.withValues(alpha: 0.08),
              AppColors.background,
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedRatingBar extends StatefulWidget {
  final bool flipped;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final ValueChanged<ReviewQuality> onRating;

  const _AnimatedRatingBar({
    required this.flipped,
    required this.onPrev,
    required this.onNext,
    required this.onRating,
  });

  @override
  State<_AnimatedRatingBar> createState() => _AnimatedRatingBarState();
}

class _AnimatedRatingBarState extends State<_AnimatedRatingBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _bounce = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
  }

  @override
  void didUpdateWidget(_AnimatedRatingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.flipped && !oldWidget.flipped) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bounce,
      builder: (_, child) =>
          Transform.scale(scale: _bounce.value, child: child),
      child: Row(
        children: [
          _NavButton(icon: Icons.chevron_left_rounded, onTap: widget.onPrev),
          SizedBox(width: 8.w),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                for (final q in ReviewQuality.values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3.w),
                      child: _RatingButton(
                        quality: q,
                        enabled: widget.flipped,
                        onTap: () => widget.onRating(q),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          _NavButton(icon: Icons.chevron_right_rounded, onTap: widget.onNext),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;
  const _MiniStat({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _NavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceCard,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(10.w),
          child: Icon(
            icon,
            size: 22.sp,
            color: onTap != null ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _RatingButton extends StatefulWidget {
  final ReviewQuality quality;
  final bool enabled;
  final VoidCallback onTap;

  const _RatingButton({
    required this.quality,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_RatingButton> createState() => _RatingButtonState();
}

class _RatingButtonState extends State<_RatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _glow = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    if (widget.enabled) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_RatingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) {
      _controller.repeat(reverse: true);
    } else if (!widget.enabled && oldWidget.enabled) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _color => switch (widget.quality) {
    ReviewQuality.again => AppColors.error,
    ReviewQuality.hard => AppColors.tertiaryLight,
    ReviewQuality.good => AppColors.primaryLight,
    ReviewQuality.easy => AppColors.success,
  };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, child) => Container(
        decoration: BoxDecoration(
          boxShadow: widget.enabled
              ? [
                  BoxShadow(
                    color: _color.withValues(alpha: _glow.value * 0.5),
                    blurRadius: 12,
                    spreadRadius: 4,
                  ),
                ]
              : null,
        ),
        child: child,
      ),
      child: Material(
        color: _color.withValues(alpha: widget.enabled ? 0.18 : 0.08),
        borderRadius: BorderRadius.circular(12.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(12.r),
          onTap: widget.enabled ? widget.onTap : null,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: _color.withValues(alpha: widget.enabled ? 0.6 : 0.2),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, size: 16.sp, color: _color),
                SizedBox(height: 2.h),
                Text(
                  widget.quality.label,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                    color: widget.enabled ? _color : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 48.w,
            height: 48.w,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.primaryLight,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'flashcards.loading_session'.tr(),
            style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CompletionView extends StatelessWidget {
  final FlashcardSessionModel session;
  const _CompletionView({required this.session});

  @override
  Widget build(BuildContext context) {
    final total = session.knownCount + session.unknownCount;
    final accuracy = total == 0 ? 0.0 : session.knownCount / total;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, value, child) =>
                  Transform.scale(scale: value, child: child),
              child: Container(
                width: 96.w,
                height: 96.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: 48.sp,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              session.isDailyRevision
                  ? 'flashcards.daily_done_title'.tr()
                  : 'flashcards.session_done_title'.tr(),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              session.isDailyRevision
                  ? 'flashcards.daily_done_subtitle'.tr()
                  : 'flashcards.session_done_subtitle'.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: 24.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _CompletionChip(
                  label: 'flashcards.known'.tr(),
                  value: '${session.knownCount}',
                  color: AppColors.success,
                ),
                SizedBox(width: 12.w),
                _CompletionChip(
                  label: 'flashcards.unknown'.tr(),
                  value: '${session.unknownCount}',
                  color: AppColors.error,
                ),
                SizedBox(width: 12.w),
                _CompletionChip(
                  label: 'flashcards.accuracy'.tr(),
                  value: '${(accuracy * 100).round()}%',
                  color: AppColors.primaryLight,
                ),
              ],
            ),
            SizedBox(height: 28.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text('flashcards.done'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletionChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _CompletionChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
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
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool isDaily;
  const _EmptyView({required this.isDaily});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isDaily
                  ? Icons.check_circle_outline_rounded
                  : Icons.style_outlined,
              size: 56.sp,
              color: AppColors.success,
            ),
            SizedBox(height: 16.h),
            Text(
              isDaily
                  ? 'flashcards.no_due_title'.tr()
                  : 'flashcards.deck_empty_title'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              isDaily
                  ? 'flashcards.no_due_subtitle'.tr()
                  : 'flashcards.deck_empty_subtitle'.tr(),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  const _ErrorView({required this.error});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56.sp,
              color: AppColors.error,
            ),
            SizedBox(height: 16.h),
            Text(
              'flashcards.session_error_title'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: 16.h),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
              label: Text('common.close'.tr()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.surfaceCard,
                foregroundColor: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
