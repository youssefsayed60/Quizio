import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/assistant_models.dart';

/// Roadmap-style rendering of the learning path: every step is a node on a
/// continuous dashed route, connected visually to the step that follows it.
class LearningPathRoadmap extends StatelessWidget {
  final LearningPath path;
  final ValueChanged<LearningActivity> onStepTap;
  final ValueChanged<LearningPathStep> onMarkDone;

  const LearningPathRoadmap({
    super.key,
    required this.path,
    required this.onStepTap,
    required this.onMarkDone,
  });

  /// Horizontal center of the node rail inside the roadmap stack.
  static const double _railWidth = 46;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == ui.TextDirection.rtl;

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _RoadmapLinePainter(isRtl: isRtl),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final section in path.sections) ...[
              _RoadmapSectionHeader(section: section),
              for (final step in section.steps)
                _RoadmapNode(
                  step: step,
                  onTap: step.activity == null
                      ? null
                      : () => onStepTap(step.activity!),
                  onMarkDone: () => onMarkDone(step),
                ),
            ],
            SizedBox(height: 8.h),
          ],
        ),
      ],
    );
  }
}

/// Draws the dashed connector line running behind the node circles.
class _RoadmapLinePainter extends CustomPainter {
  final bool isRtl;

  _RoadmapLinePainter({required this.isRtl});

  @override
  void paint(Canvas canvas, Size size) {
    final railCenter = LearningPathRoadmap._railWidth.w / 2;
    final x = isRtl ? size.width - railCenter : railCenter;

    final paint = Paint()
      ..color = AppColors.primaryLight.withValues(alpha: 0.28)
      ..strokeWidth = 2.w
      ..strokeCap = StrokeCap.round;

    final dash = 5.h;
    final gap = 5.h;
    var y = 0.0;
    while (y < size.height) {
      final end = y + dash > size.height ? size.height : y + dash;
      canvas.drawLine(Offset(x, y), Offset(x, end), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_RoadmapLinePainter oldDelegate) =>
      oldDelegate.isRtl != isRtl;
}

class _RoadmapSectionHeader extends StatelessWidget {
  final LearningPathSection section;

  const _RoadmapSectionHeader({required this.section});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: (LearningPathRoadmap._railWidth + 12).w,
        bottom: 10.h,
        top: 6.h,
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.primaryLight.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.flag_rounded,
              size: 15.sp,
              color: AppColors.primaryLight,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                section.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              '${section.doneCount}/${section.totalCount} • ${(section.progress * 100).round()}%',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryLight,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadmapNode extends StatelessWidget {
  final LearningPathStep step;
  final VoidCallback? onTap;
  final VoidCallback onMarkDone;

  const _RoadmapNode({
    required this.step,
    required this.onTap,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = step.status == PathStepStatus.done;
    final isCurrent = step.status == PathStepStatus.current;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: LearningPathRoadmap._railWidth.w,
          child: Padding(
            // Align the node circle with the card's leading icon.
            padding: EdgeInsets.only(top: 12.h),
            child: Center(child: _NodeCircle(step: step)),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 14.h),
            child: _StepCard(
              step: step,
              isDone: isDone,
              isCurrent: isCurrent,
              onTap: onTap,
              onMarkDone: onMarkDone,
            ),
          ),
        ),
      ],
    );
  }
}

class _NodeCircle extends StatelessWidget {
  final LearningPathStep step;

  const _NodeCircle({required this.step});

  @override
  Widget build(BuildContext context) {
    final isDone = step.status == PathStepStatus.done;
    final isCurrent = step.status == PathStepStatus.current;
    final (_, accent) = _stepStyle(step.type);

    final IconData icon;
    final Color bg;
    final Color fg;
    final List<BoxShadow>? shadow;

    if (isDone) {
      icon = Icons.check_rounded;
      bg = AppColors.success;
      fg = Colors.white;
      shadow = null;
    } else if (isCurrent) {
      icon = _stepIcon(step.type);
      bg = AppColors.primary;
      fg = Colors.white;
      shadow = [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.55),
          blurRadius: 14,
          spreadRadius: 1,
        ),
      ];
    } else {
      icon = _stepIcon(step.type);
      bg = AppColors.surface;
      fg = accent;
      shadow = null;
    }

    return Container(
      width: 38.w,
      height: 38.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isCurrent && !isDone
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isDone || isCurrent ? null : bg,
        border: Border.all(
          color: isDone
              ? AppColors.success
              : isCurrent
              ? Colors.transparent
              : accent.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: shadow,
      ),
      child: Icon(icon, size: 19.sp, color: fg),
    );
  }
}

class _StepCard extends StatelessWidget {
  final LearningPathStep step;
  final bool isDone;
  final bool isCurrent;
  final VoidCallback? onTap;
  final VoidCallback onMarkDone;

  const _StepCard({
    required this.step,
    required this.isDone,
    required this.isCurrent,
    required this.onTap,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (icon, accent) = _stepStyle(step.type);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: isDone ? null : onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isCurrent
                  ? AppColors.primaryLight.withValues(alpha: 0.55)
                  : AppColors.border.withValues(alpha: 0.5),
              width: isCurrent ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: (isDone ? AppColors.success : accent).withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Icon(
                  isDone ? Icons.check_rounded : icon,
                  size: 18.sp,
                  color: isDone ? AppColors.success : accent,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                        color: isDone
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                        decoration: isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      step.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              if (step.masteryPercent > 0)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w),
                  child: Text(
                    '${step.masteryPercent.round()}%',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: step.masteryPercent >= 70
                          ? AppColors.success
                          : AppColors.tertiaryLight,
                    ),
                  ),
                ),
              if (isDone)
                Icon(
                  Icons.check_circle_rounded,
                  size: 20.sp,
                  color: AppColors.success,
                )
              else
                IconButton(
                  icon: Icon(
                    Icons.check_circle_outline_rounded,
                    size: 20.sp,
                    color: AppColors.textMuted,
                  ),
                  tooltip: LocaleKeys.learningPathMarkDone.tr(),
                  visualDensity: VisualDensity.compact,
                  onPressed: onMarkDone,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

(IconData, Color) _stepStyle(PathStepType type) {
  return switch (type) {
    PathStepType.explain => (
      Icons.auto_awesome_rounded,
      AppColors.secondaryLight,
    ),
    PathStepType.flashcards => (Icons.style_rounded, AppColors.primaryLight),
    PathStepType.quiz => (Icons.quiz_rounded, AppColors.tertiaryLight),
    PathStepType.revision => (Icons.autorenew_rounded, AppColors.success),
    PathStepType.generateQuiz => (
      Icons.add_task_rounded,
      AppColors.primaryLight,
    ),
    PathStepType.reviewMaterial => (
      Icons.description_rounded,
      AppColors.primaryLight,
    ),
  };
}

IconData _stepIcon(PathStepType type) => _stepStyle(type).$1;
