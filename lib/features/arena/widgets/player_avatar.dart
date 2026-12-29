import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class PlayerAvatar extends StatelessWidget {
  final String name;
  final String photoUrl;
  final double radius;

  const PlayerAvatar({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: photoUrl.isEmpty
            ? LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.85),
            AppColors.secondary.withValues(alpha: 0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )
            : null,
        border: Border.all(
          color: AppColors.surface,
          width: 2,
        ),
      ),
      child: ClipOval(
        child: photoUrl.isNotEmpty
            ? CachedNetworkImage(
          imageUrl: photoUrl,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(
            color: AppColors.surfaceElevated,
            child: Icon(
              Icons.person_rounded,
              size: radius * 1.1,
              color: AppColors.textMuted,
            ),
          ),
          errorWidget: (_, _, _) => _InitialFallback(
            name: name,
            radius: radius,
          ),
        )
            : _InitialFallback(name: name, radius: radius),
      ),
    );
  }
}

class _InitialFallback extends StatelessWidget {
  final String name;
  final double radius;

  const _InitialFallback({required this.name, required this.radius});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.85,
          color: Colors.white,
        ),
      ),
    );
  }
}
