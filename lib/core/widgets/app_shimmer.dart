import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/theme/app_colors.dart';
import '../constants/app_constants.dart';
import 'app_top_bar.dart';

class AppShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final int? itemCount;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Widget? child;
  final bool? shrinkWrap;

  const AppShimmer({
    super.key,
    this.width = double.infinity,
    this.height = 100,
    this.borderRadius = 12,
    this.itemCount,
    this.title,
    this.subtitle,
    this.icon,
    this.child,
    this.shrinkWrap,
  });

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.child != null) {
      return AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Opacity(
            opacity: _animation.value,
            child: widget.child!,
          );
        },
      );
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: _animation.value),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: _animation.value * 0.4),
            ),
          ),
          child: widget.title != null || widget.subtitle != null || widget.icon != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, color: AppColors.textMuted, size: 24),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.title != null)
                              Container(
                                width: 120,
                                height: 14,
                                color: AppColors.textMuted.withValues(alpha: 0.3),
                              ),
                            if (widget.subtitle != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: 80,
                                height: 10,
                                color: AppColors.textMuted.withValues(alpha: 0.2),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : null,
        );
      },
    );
  }
}


/// Shimmer skeleton loading screen for Home screen layout.
class HomeShimmerSkeleton extends StatelessWidget {
  const HomeShimmerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppTopBar(),
        Expanded(
          child: AppShimmer(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding.w,
                8.h,
                AppConstants.horizontalPadding.w,
                24.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Greeting Card Skeleton
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerBox(
                                width: 140.w,
                                height: 14.h,
                                borderRadius: 6,
                              ),
                              SizedBox(height: 8.h),
                              ShimmerBox(
                                width: 200.w,
                                height: 20.h,
                                borderRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        ShimmerBox(
                          width: 48.w,
                          height: 48.w,
                          borderRadius: 999,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                  // Streak & XP Card Skeleton
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ShimmerBox(height: 50.h, borderRadius: 12),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: ShimmerBox(height: 50.h, borderRadius: 12),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  // Quick Actions Skeleton
                  Row(
                    children: [
                      Expanded(
                        child: ShimmerBox(height: 72.h, borderRadius: 16),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: ShimmerBox(height: 72.h, borderRadius: 16),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: ShimmerBox(height: 72.h, borderRadius: 16),
                      ),
                    ],
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  // Daily Missions Skeleton
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(
                          width: 160.w,
                          height: 18.h,
                          borderRadius: 6,
                        ),
                        SizedBox(height: 14.h),
                        ShimmerBox(
                          width: double.infinity,
                          height: 44.h,
                          borderRadius: 12,
                        ),
                        SizedBox(height: 8.h),
                        ShimmerBox(
                          width: double.infinity,
                          height: 44.h,
                          borderRadius: 12,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  // Quizzes / Activity Section Skeleton
                  ShimmerBox(width: 150.w, height: 18.h, borderRadius: 6),
                  SizedBox(height: 12.h),
                  ShimmerBox(
                    width: double.infinity,
                    height: 80.h,
                    borderRadius: 16,
                  ),
                  SizedBox(height: 10.h),
                  ShimmerBox(
                    width: double.infinity,
                    height: 80.h,
                    borderRadius: 16,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}


class LibraryShimmerList extends StatelessWidget {
  final int? itemCount;
  final bool? shrinkWrap;
  const LibraryShimmerList({super.key, this.itemCount, this.shrinkWrap});

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: shrinkWrap ?? false,
      physics: shrinkWrap == true ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(16),
      children: List.generate(
        itemCount ?? 3,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: AppShimmer(width: double.infinity, height: 90, borderRadius: 12),
        ),
      ),
    );
  }
}

class QuizCardShimmerList extends StatelessWidget {
  final int? itemCount;
  final bool? shrinkWrap;
  const QuizCardShimmerList({super.key, this.itemCount, this.shrinkWrap});

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: shrinkWrap ?? false,
      physics: shrinkWrap == true ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(16),
      children: List.generate(
        itemCount ?? 3,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: AppShimmer(width: double.infinity, height: 100, borderRadius: 16),
        ),
      ),
    );
  }
}

class QuizPhaseShimmerView extends StatelessWidget {
  final String? appBarTitle;
  final String? title;
  final String? subtitle;
  final IconData? icon;

  const QuizPhaseShimmerView({
    super.key,
    this.appBarTitle,
    this.title,
    this.subtitle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        children: [
          AppShimmer(width: double.infinity, height: 180, borderRadius: 24),
          SizedBox(height: 24),
          AppShimmer(width: double.infinity, height: 60, borderRadius: 16),
          SizedBox(height: 16),
          AppShimmer(width: double.infinity, height: 60, borderRadius: 16),
        ],
      ),
    );
  }
}

class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;
  final Widget? child;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.borderRadius = 12,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      width: width,
      height: height,
      borderRadius: borderRadius,
      child: child,
    );
  }
}
