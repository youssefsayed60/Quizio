import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class AuthTopBar extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onSkip;

  const AuthTopBar({
    super.key,
    required this.onBack,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.secondary]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            const Text(
              'Quizio',
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        Row(
          children: [
            TextButton(
              onPressed: onSkip,
              child: const Text('Skip', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 4),
            Container(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.primaryLight, width: 1.5)),
              child: const CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.person, color: AppColors.textPrimary, size: 18),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
