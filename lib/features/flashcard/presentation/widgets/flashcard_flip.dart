import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';

/// A flashcard with an animated 3D flip. Tap to reveal the answer.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _flip;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _flip = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    if (widget.flipped) _controller.value = 1;
  }

  @override
  void didUpdateWidget(FlashcardFlip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.flipped != oldWidget.flipped) {
      widget.flipped ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    final next = !widget.flipped;
    widget.onFlipChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: _flip,
        builder: (context, child) {
          final angle = _flip.value * 3.14159;
          final showBack = _flip.value > 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.14159),
                    child: _CardFace(
                      child: _BackContent(
                        back: widget.back,
                        topicTag: widget.topicTag,
                        textTheme: textTheme,
                      ),
                    ),
                  )
                : _CardFace(
                    child: _FrontContent(
                      front: widget.front,
                      hint: widget.hint,
                      topicTag: widget.topicTag,
                      index: widget.index,
                      textTheme: textTheme,
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  final Widget child;
  const _CardFace({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 320.h),
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF172033)],
        ),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 12),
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
            _TopicChip(label: topicTag!),
          Text(
            front,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 22.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          SizedBox(height: 20.h),
          if (hint != null && hint!.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999.r),
                border: Border.all(
                  color: AppColors.tertiaryLight.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                'Hint: $hint',
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 12.sp,
                  color: AppColors.tertiaryLight,
                ),
              ),
            ),
          SizedBox(height: 24.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 16.sp,
                color: AppColors.textMuted,
              ),
              SizedBox(width: 6.w),
              Text(
                'Tap to reveal answer',
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 12.sp,
                  color: AppColors.textMuted,
                ),
              ),
            ],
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
            _TopicChip(label: topicTag!),
          Container(
            width: 44.w,
            height: 3.h,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryLight, AppColors.secondaryLight],
              ),
              borderRadius: BorderRadius.circular(999.r),
            ),
          ),
          SizedBox(height: 18.h),
          Text(
            back,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: 17.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Answer',
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10.sp,
              letterSpacing: 1.2,
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final String label;
  const _TopicChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 10.sp,
          color: AppColors.secondaryLight,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
