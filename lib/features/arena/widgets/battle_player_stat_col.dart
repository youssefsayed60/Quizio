import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';

class BattlePlayerStatCol extends StatelessWidget {
  final String name;
  final int score;
  final int correct;
  final int total;

  const BattlePlayerStatCol({
    super.key,
    required this.name,
    required this.score,
    required this.correct,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          name,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          LocaleKeys.pointsShort.tr(namedArgs: {'score': '$score'}),
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryLight,
          ),
        ),
        Text(
          LocaleKeys.correctOverTotal.tr(
            namedArgs: {'correct': '$correct', 'total': '$total'},
          ),
          style: TextStyle(
            fontSize: 11.sp,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
