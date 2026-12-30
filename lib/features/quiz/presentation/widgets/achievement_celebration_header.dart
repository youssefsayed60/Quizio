import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';

/// Animated trophy / achievement celebration header inspired by the results design.
class AchievementCelebrationHeader extends StatefulWidget {
  final double scorePercentage;
  final String userName;
  final String badgeLabel;

  const AchievementCelebrationHeader({
    super.key,
    required this.scorePercentage,
    required this.userName,
    required this.badgeLabel,
  });

  @override
  State<AchievementCelebrationHeader> createState() =>
      _AchievementCelebrationHeaderState();
}

class _AchievementCelebrationHeaderState
    extends State<AchievementCelebrationHeader> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _confettiController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  bool get _isHighPerformance => widget.scorePercentage >= 70;

  String get _headline {
    if (widget.scorePercentage == 100) return LocaleKeys.quizPerfectScoreTitle.tr();
    if (widget.scorePercentage >= 50) return LocaleKeys.quizQuizCompletedTitle.tr();
    return LocaleKeys.quizSessionCompleteTitle.tr();
  }

  String get _subtitle {
    final name = widget.userName.isNotEmpty
        ? widget.userName
        : LocaleKeys.quizScholarFallback.tr();
    if (widget.scorePercentage >= 85) {
      return LocaleKeys.quizCelebrationSub100.tr(namedArgs: {'name': name});
    }
    if (widget.scorePercentage >= 60) {
      return LocaleKeys.quizCelebrationSub60.tr(namedArgs: {'name': name});
    }
    return LocaleKeys.quizCelebrationSubLow.tr(namedArgs: {'name': name});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 22.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.16),
            AppColors.surfaceCard,
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_isHighPerformance)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _confettiController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _SparkleConfettiPainter(
                      progress: _confettiController.value,
                    ),
                  );
                },
              ),
            ),
          Column(
            children: [
              SizedBox(
                height: 92.w,
                width: 120.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final scale = 1.0 + (_pulseController.value * 0.08);
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Container(
                        width: 74.w,
                        height: 74.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface,
                          border: Border.all(
                            color: AppColors.tertiaryLight.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (_isHighPerformance
                                      ? AppColors.tertiaryLight
                                      : AppColors.primaryLight)
                                  .withValues(alpha: 0.25),
                              blurRadius: 22,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isHighPerformance
                              ? Icons.emoji_events_rounded
                              : Icons.school_rounded,
                          color: _isHighPerformance
                              ? AppColors.tertiaryLight
                              : AppColors.primaryLight,
                          size: 36.sp,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6.h,
                      right: 12.w,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.primaryContainer,
                        size: 18.sp,
                      ),
                    ),
                    Positioned(
                      bottom: 8.h,
                      left: 14.w,
                      child: Icon(
                        Icons.bolt_rounded,
                        color: AppColors.tertiaryLight,
                        size: 18.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.secondaryLight.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.psychology_alt_rounded,
                      size: 13.sp,
                      color: AppColors.secondaryContainer,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      widget.badgeLabel,
                      style: TextStyle(
                        color: AppColors.secondaryContainer,
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                _headline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                _subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.sp,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SparkleConfettiPainter extends CustomPainter {
  final double progress;

  _SparkleConfettiPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final colors = [
      AppColors.primaryLight.withValues(alpha: opacity),
      AppColors.tertiaryLight.withValues(alpha: opacity),
      AppColors.secondaryLight.withValues(alpha: opacity),
      AppColors.success.withValues(alpha: opacity),
    ];

    final center = Offset(size.width / 2, size.height * 0.35);
    for (var i = 0; i < 18; i++) {
      final angle = (i / 18) * math.pi * 2;
      final radius = 20 + (progress * 95) + ((i % 3) * 14);
      final dx = center.dx + math.cos(angle) * radius;
      final dy = center.dy + math.sin(angle) * radius * 0.7;
      final paint = Paint()..color = colors[i % colors.length];
      canvas.drawCircle(Offset(dx, dy), i.isEven ? 3.2 : 2.2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
