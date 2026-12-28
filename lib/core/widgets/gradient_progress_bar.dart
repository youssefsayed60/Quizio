import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GradientProgressBar extends StatelessWidget {
  final double progress;
  final double height;
  final List<Color>? colors;
  final Color? trackColor;
  final BorderRadiusGeometry? borderRadius;

  const GradientProgressBar({
    super.key,
    required this.progress,
    this.height = 6,
    this.colors,
    this.trackColor,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final radius = borderRadius ?? BorderRadius.circular(height);
    final resolvedColors =
        colors ?? const [AppColors.primary, AppColors.secondary];
    final resolvedTrackColor = trackColor ?? AppColors.background;

    return ClipRRect(
      borderRadius: radius,
      child: Container(
        height: height,
        width: double.infinity,
        color: resolvedTrackColor,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: clamped,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(colors: resolvedColors),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
