import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../assistant/data/services/performance_analytics_service.dart';

/// Dashboard entry point for the AI study assistant and the personalized
/// learning path. Shows the weak-topic count so the student sees at a
/// glance whether the assistant has work to do.
class AssistantEntryCard extends StatefulWidget {
  const AssistantEntryCard({super.key});

  @override
  State<AssistantEntryCard> createState() => _AssistantEntryCardState();
}

class _AssistantEntryCardState extends State<AssistantEntryCard> {
  int _weakTopicCount = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final report = await getIt<PerformanceAnalyticsService>().analyze();
      if (!mounted) return;
      setState(() {
        _weakTopicCount = report.weakTopics.length;
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = !_loaded
        ? LocaleKeys.assistantEntryLoading.tr()
        : _weakTopicCount > 0
            ? LocaleKeys.assistantEntryWeakTopics.tr(
                namedArgs: {'count': '$_weakTopicCount'},
              )
            : LocaleKeys.assistantEntrySubtitle.tr();

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.secondary.withValues(alpha: 0.22),
            AppColors.primary.withValues(alpha: 0.16),
          ],
        ),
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
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, AppColors.primary],
                  ),
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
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
                      LocaleKeys.assistantEntryTitle.tr(),
                      style:
                          Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11.5.sp,
                              ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: _EntryButton(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: LocaleKeys.assistantEntryAsk.tr(),
                  onTap: () =>
                      AppRouter.goToAssistant(context).then((_) => _load()),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _EntryButton(
                  icon: Icons.route_rounded,
                  label: LocaleKeys.assistantEntryPath.tr(),
                  onTap: () =>
                      AppRouter.goToLearningPath(context).then((_) => _load()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EntryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _EntryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 9.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16.sp, color: AppColors.primaryLight),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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
