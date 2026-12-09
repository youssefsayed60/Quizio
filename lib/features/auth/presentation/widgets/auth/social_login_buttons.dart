import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class SocialLoginButtons extends StatelessWidget {
  final ValueChanged<String> onSocialLogin;

  const SocialLoginButtons({super.key, required this.onSocialLogin});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: AppColors.surface,
                ),
                onPressed: () => onSocialLogin('Google'),
                icon: const Icon(Icons.g_mobiledata, color: AppColors.textPrimary, size: 24),
                label: const Text('Google', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            // Expanded(
            //   child: OutlinedButton.icon(
            //     style: OutlinedButton.styleFrom(
            //       padding: const EdgeInsets.symmetric(vertical: 12),
            //       backgroundColor: AppColors.surface,
            //     ),
            //     onPressed: () => onSocialLogin('Apple'),
            //     icon: const Icon(Icons.apple, color: AppColors.textPrimary, size: 20),
            //     label: const Text('Apple', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            //   ),
            // ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: const [
            Expanded(child: Divider(color: AppColors.border)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('OR CONTINUE WITH EMAIL', style: TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
            Expanded(child: Divider(color: AppColors.border)),
          ],
        ),
      ],
    );
  }
}
