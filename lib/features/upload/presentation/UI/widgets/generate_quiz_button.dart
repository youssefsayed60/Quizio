import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../domain/repositories/upload_repository.dart';
import '../helpers/upload_helpers.dart';

class GenerateQuizButton extends StatelessWidget {
  final bool isEnabled;
  final bool isGenerating;
  final UploadOperationStage? activeStage;
  final double progress;
  final VoidCallback onPressed;

  const GenerateQuizButton({
    super.key,
    required this.isEnabled,
    required this.isGenerating,
    required this.activeStage,
    required this.progress,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isVisuallyActive = isEnabled || isGenerating;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: (isEnabled && !isGenerating) ? onPressed : null,
          borderRadius: BorderRadius.circular(24.r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 14.h),
            decoration: BoxDecoration(
              gradient: isVisuallyActive
                  ? const LinearGradient(
                      colors: [
                        Color(0xFF6366F1),
                        Color(0xFF8B5CF6),
                        Color(0xFFD946EF),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : LinearGradient(
                      colors: [AppColors.surfaceCard, AppColors.surface],
                    ),
              borderRadius: BorderRadius.circular(24.r),
              boxShadow: isVisuallyActive
                  ? [
                      BoxShadow(
                        color: const Color(0xFF8B5CF6).withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : [],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isGenerating) ...[
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18.sp,
                        color: Colors.amberAccent,
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        UploadHelpers.describeStage(activeStage),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ] else ...[
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18.sp,
                        color: Colors.amberAccent,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        LocaleKeys.uploadGenerateQuizButton.tr(),
                        style: TextStyle(
                          color: isVisuallyActive
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 18.sp,
                        color: isVisuallyActive
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ],
                  ],
                ),
                if (isGenerating) ...[
                  SizedBox(height: 10.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress > 0 ? progress : null,
                        minHeight: 4.h,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bolt_rounded, size: 14.sp, color: Colors.amberAccent),
            SizedBox(width: 4.w),
            Text(
              LocaleKeys.uploadCreditGuarantee.tr(),
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
