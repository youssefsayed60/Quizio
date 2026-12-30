import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/localization/locale_keys.dart';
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
              title: LocaleKeys.createBattleQuiz.tr(),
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
