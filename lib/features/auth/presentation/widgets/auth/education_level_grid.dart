import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

class EducationLevelGrid extends StatelessWidget {
  final String selectedLevel;
  final ValueChanged<String> onSelected;

  const EducationLevelGrid({
    super.key,
    required this.selectedLevel,
    required this.onSelected,
  });

  static const List<Map<String, String>> educationLevels = [
    {'title': 'High School', 'subtitle': 'AP, IB, SAT / ACT'},
    {'title': 'University / College', 'subtitle': 'Undergrad & Major prep'},
    {'title': 'Postgrad / Medical', 'subtitle': 'MCAT, USMLE, Masters'},
    {'title': 'Self-Learner', 'subtitle': 'Tech, Skills, General'},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Row(
              children: [
                Icon(Icons.school_outlined, color: AppColors.primaryLight, size: 18),
                SizedBox(width: 8),
                Text('Educational Level', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            Text('Tutors match your level', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.1,
          ),
          itemCount: educationLevels.length,
          itemBuilder: (context, index) {
            final item = educationLevels[index];
            final isSelected = selectedLevel == item['title'];
            return GestureDetector(
              onTap: () => onSelected(item['title']!),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryLight : AppColors.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item['title']!,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Icon(
                          isSelected ? Icons.check_circle : Icons.circle_outlined,
                          color: isSelected ? AppColors.primaryLight : AppColors.textSecondary,
                          size: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['subtitle']!,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
