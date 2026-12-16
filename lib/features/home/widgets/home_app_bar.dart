import 'package:flutter/material.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../models/user_stats_model.dart';

class HomeAppBar extends StatelessWidget {
  final UserStatsModel stats;
  final VoidCallback onNotificationTap;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onLanguageToggle;

  const HomeAppBar({
    super.key,
    required this.stats,
    required this.onNotificationTap,
    this.onAvatarTap,
    this.onLanguageToggle,
  });

  @override
  Widget build(BuildContext context) {
    return AppTopBar(
      hasUnreadNotifications: stats.hasUnreadNotifications,
      onNotificationTap: onNotificationTap,
    );
  }
}
