import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';

class OnboardingStepIndicator extends StatelessWidget {
  final int currentPage;

  const OnboardingStepIndicator({super.key, required this.currentPage});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            currentPage == 0
                ? 'STEP 1 of 3'
                : currentPage == 1
                ? 'STEP 02 OF 3'
                : 'STEP 03 OF 3',
            style: const TextStyle(
              color: AppColors.primaryLight,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
          if (currentPage == 2)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryLight),
              ),
              child: Row(
                children: [
                  Icon(Icons.bolt, color: AppColors.tertiary, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Final Step',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: List.generate(
                3,
                (index) => Container(
                  margin: const EdgeInsets.only(left: 4),
                  width: index == currentPage ? 20 : 8,
                  height: 6,
                  decoration: BoxDecoration(
                    color: index == currentPage
                        ? AppColors.primaryLight
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
