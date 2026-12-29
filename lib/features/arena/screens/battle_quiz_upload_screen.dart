import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../upload/presentation/UI/upload_presenter.dart';

class BattleQuizUploadScreen extends StatelessWidget {
  const BattleQuizUploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: 'Create Battle Quiz',
              showBackButton: true,
              onBackTap: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: UploadPresenter(
                showBackButton: false,
                currentNavIndex: null,
                forBattle: true,
                onQuizGenerated: () {
                  // Quiz will be returned via Navigator.pop
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
