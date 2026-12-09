import 'package:flutter/material.dart';
import '../../../core/utils/Gemini/gemini_service.dart';
import '../../../core/theme/app_colors.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quizio'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Search',
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 24),
            // Color Palette Cards
            Row(
              children: [
                Expanded(
                  child: _ColorCard(
                    title: 'Primary',
                    hex: '#4F46E5',
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ColorCard(
                    title: 'Secondary',
                    hex: '#7C3AED',
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ColorCard(
                    title: 'Tertiary',
                    hex: '#F59E0B',
                    color: AppColors.tertiary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ColorCard(
                    title: 'Neutral',
                    hex: '#0F172A',
                    color: AppColors.background,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Buttons section
            Text(
              'Buttons',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton(
                  onPressed: () async {
                    final ai = GeminiService();
                    final result = await ai.testGemini();
                    debugPrint(result);
                  },
                  child: const Text('Test Gemini'),
                ),
                ElevatedButton(
                  onPressed: () {},
                  child: const Text('Primary'),
                ),
                OutlinedButton(
                  onPressed: () {},
                  child: const Text('Outlined'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                  ),
                  onPressed: () {},
                  child: const Text('Secondary'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorCard extends StatelessWidget {
  final String title;
  final String hex;
  final Color color;

  const _ColorCard({
    required this.title,
    required this.hex,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hex,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
