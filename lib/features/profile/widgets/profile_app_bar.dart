import 'package:flutter/material.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../models/user_profile_model.dart';

class ProfileAppBar extends StatelessWidget {
  final UserProfileModel profile;
  final VoidCallback onNotificationTap;

  const ProfileAppBar({
    super.key,
    required this.profile,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTopBar(
      hasUnreadNotifications: profile.hasUnreadNotifications,
      onNotificationTap: onNotificationTap,
    );
  }
}
