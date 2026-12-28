import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';

/// A high-end, breathtaking 3D flip flashcard widget with "flying" card entrance & floating neon aesthetics.
class FlashcardFlip extends StatefulWidget {
  final String front;
  final String back;
  final String? hint;
  final String? topicTag;
  final int index;
  final bool flipped;
  final ValueChanged<bool>? onFlipChanged;

  const FlashcardFlip({
    super.key,
    required this.front,
    required this.back,
    this.hint,
    this.topicTag,
    required this.index,
    required this.flipped,
    this.onFlipChanged,
  });

  @override
  State<FlashcardFlip> createState() => _FlashcardFlipState();
}

class _FlashcardFlipState extends State<FlashcardFlip>
    with TickerProviderStateMixin {
  late final AnimationController _flipController;
  late final AnimationController _flyController;
  late final AnimationController _floatController;

  late final Animation<double> _flipAnimation;
  late final Animation<Offset> _flyOffset;
  late final Animation<double> _flyRotation;
  late final Animation<double> _flyScale;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();

    // 3D Flip Controller
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),
    );

    // Flying Card Entrance Transition Controller (runs every time card index changes)
    _flyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _flyOffset = Tween<Offset>(begin: const Offset(1.2, 0.0), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _flyController, curve: Curves.easeOutBack),
        );
    _flyRotation = Tween<double>(begin: 0.08, end: 0.0).animate(
      CurvedAnimation(parent: _flyController, curve: Curves.easeOutCubic),
    );
    _flyScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(parent: _flyController, curve: Curves.easeOutBack),
    );

    // Continuous Gentle Floating Controller
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    if (widget.flipped) _flipController.value = 1;
    _flyController.forward();
  }

  @override
  void didUpdateWidget(FlashcardFlip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.flipped != oldWidget.flipped) {
      widget.flipped ? _flipController.forward() : _flipController.reverse();
    }
    if (widget.index != oldWidget.index) {
      _flyController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    _flyController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _toggle() {
    final next = !widget.flipped;
    widget.onFlipChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _flyOffset,
        _flyRotation,
        _flyScale,
        _floatAnimation,
      ]),
      builder: (context, child) {
        return FractionalTranslation(
          translation: _flyOffset.value,
          child: Transform.rotate(
            angle: _flyRotation.value,
            alignment: Alignment.center,
            child: Transform.scale(
              scale: _flyScale.value,
              alignment: Alignment.center,
              child: Transform.translate(
                offset: Offset(0, _floatAnimation.value),
                child: GestureDetector(
                  onTap: _toggle,
                  child: AnimatedBuilder(
                    animation: _flipAnimation,
                    builder: (context, child) {
                      final angle = _flipAnimation.value * 3.14159;
                      final showBack = _flipAnimation.value > 0.5;
                      final shineOpacity = _flipAnimation.value < 0.3
                          ? 0.0
                          : _flipAnimation.value < 0.5
                          ? (_flipAnimation.value - 0.3) / 0.2
                          : _flipAnimation.value < 0.7
                          ? (0.7 - _flipAnimation.value) / 0.2
                          : 0.0;

                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY(angle),
                        child: Stack(
                          children: [
                            showBack
                                ? Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..rotateY(3.14159),
                                    child: _CardFace(
                                      isFlipped: true,
                                      child: _BackContent(
                                        back: widget.back,
                                        topicTag: widget.topicTag,
                                        textTheme: textTheme,
                                      ),
                                    ),
                                  )
                                : _CardFace(
                                    isFlipped: false,
                                    child: _FrontContent(
                                      front: widget.front,
                                      hint: widget.hint,
                                      topicTag: widget.topicTag,
                                      index: widget.index,
                                      textTheme: textTheme,
                                    ),
                                  ),
                            if (shineOpacity > 0)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28.r),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withValues(
                                            alpha: shineOpacity * 0.6,
                                          ),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.5, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CardFace extends StatelessWidget {
  final Widget child;
  final bool isFlipped;

  const _CardFace({required this.child, required this.isFlipped});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 340.h),
      padding: EdgeInsets.symmetric(horizontal: 26.w, vertical: 30.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isFlipped
              ? [const Color(0xFF1E1B4B), const Color(0xFF0F172A)]
              : [const Color(0xFF1E293B), const Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(
          color: isFlipped
              ? AppColors.secondaryLight.withValues(alpha: 0.6)
              : AppColors.primaryLight.withValues(alpha: 0.5),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: (isFlipped ? AppColors.secondary : AppColors.primary)
                .withValues(alpha: 0.3),
            blurRadius: 35,
            spreadRadius: 2,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _FrontContent extends StatelessWidget {
  final String front;
  final String? hint;
  final String? topicTag;
  final int index;
  final TextTheme textTheme;

  const _FrontContent({
    required this.front,
    required this.hint,
    required this.topicTag,
    required this.index,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (topicTag != null && topicTag!.isNotEmpty)
            _TopicChip(label: topicTag!, isBack: false),
          SizedBox(height: 10.h),
          Text(
            front,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          SizedBox(height: 24.h),
          if (hint != null && hint!.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(999.r),
                border: Border.all(
                  color: AppColors.tertiaryLight.withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    size: 14.sp,
                    color: AppColors.tertiaryLight,
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      'Hint: $hint',
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12.sp,
                        color: AppColors.tertiaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: 28.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999.r),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.touch_app_rounded,
                  size: 16.sp,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: 8.w),
                Text(
                  'Tap to reveal answer',
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 12.sp,
                    color: AppColors.primaryLight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BackContent extends StatelessWidget {
  final String back;
  final String? topicTag;
  final TextTheme textTheme;

  const _BackContent({
    required this.back,
    required this.topicTag,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          if (topicTag != null && topicTag!.isNotEmpty)
            _TopicChip(label: topicTag!, isBack: true),
          Container(
            width: 50.w,
            height: 4.h,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.secondaryLight, AppColors.primaryLight],
              ),
              borderRadius: BorderRadius.circular(999.r),
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            back,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),
          SizedBox(height: 20.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999.r),
            ),
            child: Text(
              'CORRECT ANSWER',
              style: textTheme.labelSmall?.copyWith(
                fontSize: 10.sp,
                letterSpacing: 1.5,
                color: AppColors.success,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final String label;
  final bool isBack;
  const _TopicChip({required this.label, required this.isBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: (isBack ? AppColors.secondary : AppColors.primary).withValues(
          alpha: 0.25,
        ),
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(
          color: (isBack ? AppColors.secondaryLight : AppColors.primaryLight)
              .withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 11.sp,
          color: isBack ? AppColors.secondaryLight : AppColors.primaryLight,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
