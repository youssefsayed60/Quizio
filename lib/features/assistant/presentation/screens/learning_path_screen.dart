import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/gradient_progress_bar.dart';
import '../../data/models/assistant_models.dart';
import '../../data/services/learning_path_service.dart';
import '../widgets/learning_path_roadmap.dart';

/// Personalized learning path: academic topics organized into sections with
/// per-step progress, prioritized by weak areas and overdue revisions.
class LearningPathScreen extends StatefulWidget {
  const LearningPathScreen({super.key});

  @override
  State<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends State<LearningPathScreen> {
  final LearningPathService _service = getIt<LearningPathService>();

  LearningPath? _path;
  bool _loading = true;
  bool _failed = false;
  bool _roadmapView = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final path = await _service.build();
      if (!mounted) return;
      setState(() {
        _path = path;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _markDone(LearningPathStep step) async {
    final updated = await _service.markStepCompleted(step);
    if (!mounted) return;
    setState(() => _path = updated);
  }

  Future<void> _runActivity(LearningActivity activity) async {
    switch (activity.type) {
      case ActivityType.quiz:
        await AppRouter.goToQuiz(context, quiz: activity.quiz);
      case ActivityType.flashcards:
        await AppRouter.goToStudy(
          context,
          deckId: activity.deckId,
          deckTitle: activity.deckTitle,
        );
      case ActivityType.revision:
        await AppRouter.goToRevisionList(context);
      case ActivityType.explain:
        await AppRouter.goToAssistant(
          context,
          initialPrompt: activity.prompt ?? activity.subtitle,
        );
      case ActivityType.generateQuiz:
        await AppRouter.goToQuiz(context);
    }
    // Performance may have changed — refresh the path on return.
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              showBackButton: true,
              title: LocaleKeys.learningPathTitle.tr(),
              subtitle: LocaleKeys.learningPathSubtitle.tr(),
            ),
            if (!_loading &&
                !_failed &&
                _path != null &&
                !_path!.isEmpty)
              _ViewModeToggle(
                roadmap: _roadmapView,
                onChanged: (value) => setState(() => _roadmapView = value),
              ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: SizedBox(
          width: 34.w,
          height: 34.w,
          child: const CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primaryLight,
          ),
        ),
      );
    }
    if (_failed) {
      return _ErrorState(onRetry: _load);
    }
    final path = _path;
    if (path == null || path.isEmpty) {
      return _EmptyState(onAction: () => AppRouter.goToUpload(context));
    }

    return RefreshIndicator(
      color: AppColors.primaryLight,
      backgroundColor: AppColors.surface,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          _ProgressHeader(path: path),
          if (path.nextActivity != null) ...[
            SizedBox(height: 14.h),
            _NextActivityCard(
              activity: path.nextActivity!,
              onTap: () => _runActivity(path.nextActivity!),
            ),
          ],
          SizedBox(height: 18.h),
          if (_roadmapView)
            LearningPathRoadmap(
              path: path,
              onStepTap: _runActivity,
              onMarkDone: _markDone,
            )
          else
            ...path.sections.map(
              (section) => Padding(
                padding: EdgeInsets.only(bottom: 14.h),
                child: _SectionCard(
                  section: section,
                  onStepTap: _runActivity,
                  onMarkDone: _markDone,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Segmented List/Roadmap switch shown above the learning path content.
class _ViewModeToggle extends StatelessWidget {
  final bool roadmap;
  final ValueChanged<bool> onChanged;

  const _ViewModeToggle({required this.roadmap, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 10.h),
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            _segment(
              context,
              icon: Icons.view_list_rounded,
              label: LocaleKeys.learningPathViewList.tr(),
              selected: !roadmap,
              onTap: () => onChanged(false),
            ),
            _segment(
              context,
              icon: Icons.route_rounded,
              label: LocaleKeys.learningPathViewRoadmap.tr(),
              selected: roadmap,
              onTap: () => onChanged(true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(vertical: 9.h),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16.sp,
                color: selected
                    ? AppColors.primaryLight
                    : AppColors.textSecondary,
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.primaryLight
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  final LearningPath path;

  const _ProgressHeader({required this.path});

  @override
  Widget build(BuildContext context) {
    final percent = (path.overallProgress * 100).round();
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.route_rounded,
                size: 20.sp,
                color: AppColors.primaryLight,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  LocaleKeys.learningPathProgress.tr(
                    namedArgs: {
                      'done': '${path.completedSteps}',
                      'total': '${path.totalSteps}',
                    },
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          GradientProgressBar(progress: path.overallProgress.clamp(0.0, 1.0)),
        ],
      ),
    );
  }
}

class _NextActivityCard extends StatelessWidget {
  final LearningActivity activity;
  final VoidCallback onTap;

  const _NextActivityCard({required this.activity, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(18.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary.withValues(alpha: 0.25),
                AppColors.secondary.withValues(alpha: 0.15),
              ],
            ),
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  _iconFor(activity.type),
                  color: Colors.white,
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LocaleKeys.learningPathNextUp.tr(),
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      activity.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      activity.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.play_arrow_rounded,
                size: 26.sp,
                color: AppColors.primaryLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final LearningPathSection section;
  final ValueChanged<LearningActivity> onStepTap;
  final ValueChanged<LearningPathStep> onMarkDone;

  const _SectionCard({
    required this.section,
    required this.onStepTap,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 8.h),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '${section.doneCount}/${section.totalCount} ${LocaleKeys.learningPathStepsDone.tr()}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(section.progress * 100).round()}%',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: GradientProgressBar(progress: section.progress),
          ),
          ...section.steps.map(
            (step) => _StepTile(
              step: step,
              onTap: step.activity == null
                  ? null
                  : () => onStepTap(step.activity!),
              onMarkDone: () => onMarkDone(step),
            ),
          ),
          SizedBox(height: 6.h),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final LearningPathStep step;
  final VoidCallback? onTap;
  final VoidCallback onMarkDone;

  const _StepTile({
    required this.step,
    required this.onTap,
    required this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = step.status == PathStepStatus.done;
    final isCurrent = step.status == PathStepStatus.current;

    return InkWell(
      onTap: isDone ? null : onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        child: Row(
          children: [
            _StepIcon(step: step, isDone: isDone, isCurrent: isCurrent),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDone
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    step.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
            if (step.masteryPercent > 0)
              Padding(
                padding: EdgeInsets.only(right: 8.w),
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
    );
  }
}

class _StepIcon extends StatelessWidget {
  final LearningPathStep step;
  final bool isDone;
  final bool isCurrent;

  const _StepIcon({
    required this.step,
    required this.isDone,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (step.type) {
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

    return Container(
      width: 34.w,
      height: 34.w,
      decoration: BoxDecoration(
        color: (isDone ? AppColors.success : color).withValues(alpha: 0.15),
        shape: BoxShape.circle,
        border: Border.all(
          color: (isDone ? AppColors.success : color).withValues(alpha: 0.4),
        ),
      ),
      child: Icon(
        isDone ? Icons.check_rounded : icon,
        size: 17.sp,
        color: isDone ? AppColors.success : color,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAction;

  const _EmptyState({required this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.route_rounded, size: 52.sp, color: AppColors.textMuted),
            SizedBox(height: 14.h),
            Text(
              LocaleKeys.learningPathEmptyTitle.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              LocaleKeys.learningPathEmptySubtitle.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: 18.h),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(LocaleKeys.uploadMaterialCta.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 44.sp,
            color: AppColors.error,
          ),
          SizedBox(height: 12.h),
          Text(
            LocaleKeys.loadError.tr(),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: 14.h),
          ElevatedButton(
            onPressed: onRetry,
            child: Text(LocaleKeys.retry.tr()),
          ),
        ],
      ),
    );
  }
}

IconData _iconFor(ActivityType type) {
  return switch (type) {
    ActivityType.quiz => Icons.quiz_rounded,
    ActivityType.flashcards => Icons.style_rounded,
    ActivityType.revision => Icons.autorenew_rounded,
    ActivityType.explain => Icons.auto_awesome_rounded,
    ActivityType.generateQuiz => Icons.add_task_rounded,
  };
}
