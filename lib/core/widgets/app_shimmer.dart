import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import 'app_top_bar.dart';

/// Smooth animated shimmer gradient sweep for skeleton loading cards.
class AppShimmer extends StatefulWidget {
  final Widget child;

  const AppShimmer({
    super.key,
    required this.child,
  });

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = (_controller.value * 2.4) - 1.2;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, -0.25),
              end: Alignment(1.0 + slide, 0.25),
              colors: const [
                Color(0xFF1E293B),
                Color(0xFF334155),
                Color(0xFF475569),
                Color(0xFF334155),
                Color(0xFF1E293B),
              ],
              stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Basic rounded rectangle placeholder block used inside shimmer skeletons.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(borderRadius.r),
      ),
    );
  }
}

/// Shimmer skeleton matching the top-cover LibraryMaterialCard layout.
class LibraryShimmerList extends StatelessWidget {
  final int itemCount;

  const LibraryShimmerList({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(height: 14.h),
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.45),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(
                  width: double.infinity,
                  height: 146.h,
                  borderRadius: 0,
                ),
                Padding(
                  padding: EdgeInsets.all(14.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 210.w, height: 16.h, borderRadius: 6),
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          ShimmerBox(width: 44.w, height: 18.h, borderRadius: 6),
                          SizedBox(width: 8.w),
                          ShimmerBox(width: 58.w, height: 14.h, borderRadius: 6),
                          SizedBox(width: 8.w),
                          ShimmerBox(width: 66.w, height: 14.h, borderRadius: 6),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          Expanded(
                            child: ShimmerBox(height: 34.h, borderRadius: 10),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ShimmerBox(height: 34.h, borderRadius: 10),
                          ),
                          SizedBox(width: 8.w),
                          ShimmerBox(
                            width: 42.w,
                            height: 34.h,
                            borderRadius: 10,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Shimmer skeleton list for Generated Quizzes, History, and Revision cards.
class QuizCardShimmerList extends StatelessWidget {
  final int itemCount;
  final bool shrinkWrap;

  const QuizCardShimmerList({
    super.key,
    this.itemCount = 4,
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        shrinkWrap: shrinkWrap,
        physics: const NeverScrollableScrollPhysics(),
        padding: shrinkWrap
            ? EdgeInsets.zero
            : EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(height: 12.h),
        itemBuilder: (context, index) {
          return Container(
            padding: EdgeInsets.all(15.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ShimmerBox(width: 86.w, height: 20.h, borderRadius: 999),
                    const Spacer(),
                    ShimmerBox(width: 48.w, height: 20.h, borderRadius: 8),
                  ],
                ),
                SizedBox(height: 10.h),
                ShimmerBox(width: 230.w, height: 16.h, borderRadius: 6),
                SizedBox(height: 8.h),
                ShimmerBox(width: 170.w, height: 12.h, borderRadius: 6),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Shimmer loading view for multi-step quiz transitions (evaluating / regenerating / parsing).
class QuizPhaseShimmerView extends StatelessWidget {
  final String appBarTitle;
  final String title;
  final String subtitle;
  final IconData icon;

  const QuizPhaseShimmerView({
    super.key,
    this.appBarTitle = 'Quiz',
    required this.title,
    required this.subtitle,
    this.icon = Icons.auto_awesome_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: buildQuizioAppBar(
        context,
        title: appBarTitle,
        showBackButton: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(18.w),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56.w,
                      height: 56.w,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        color: AppColors.primaryLight,
                        size: 28.sp,
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              const QuizCardShimmerList(itemCount: 3, shrinkWrap: true),
            ],
          ),
        ),
      ),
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
