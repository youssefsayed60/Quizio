import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Renders a profile photo stored either as a base64 data URL or a remote URL.
class ProfileAvatarImage extends StatelessWidget {
  final String? photoUrl;
  final Widget fallback;
  final BoxFit fit;

  const ProfileAvatarImage({
    super.key,
    required this.photoUrl,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final photo = photoUrl?.trim() ?? '';
    if (photo.isEmpty) return fallback;

    if (photo.startsWith('data:image')) {
      final commaIndex = photo.indexOf(',');
      if (commaIndex > 0) {
        try {
          final bytes = base64Decode(photo.substring(commaIndex + 1));
          return Image.memory(
            bytes,
            fit: fit,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => fallback,
          );
        } catch (_) {
          return fallback;
        }
      }
      return fallback;
    }

    return CachedNetworkImage(
      imageUrl: photo,
      fit: fit,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}
