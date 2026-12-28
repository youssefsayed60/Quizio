import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../domain/repositories/upload_repository.dart';
import '../../../domain/usecases/pick_and_parse_document_usecase.dart';
import '../helpers/upload_helpers.dart';
import 'upload_source_bottom_sheet.dart';

class DropZoneCard extends StatelessWidget {
  final bool isBusy;
  final double progress;
  final UploadOperationStage? activeStage;
  final Function(UploadPickSource) onSourceSelected;

  const DropZoneCard({
    super.key,
    required this.isBusy,
    required this.progress,
    required this.activeStage,
    required this.onSourceSelected,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isBusy
          ? null
          : () => UploadSourceBottomSheet.show(
                context,
                onSourceSelected: onSourceSelected,
              ),
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 28.h),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.7),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: AppColors.isDark ? 0.25 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 58.w,
              height: 58.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryLight.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.cloud_upload_outlined,
                size: 28.sp,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              LocaleKeys.uploadDropTitle.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              LocaleKeys.uploadDropSubtitle.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 16.h),
            if (isBusy) ...[
              LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                backgroundColor: AppColors.surface,
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(4.r),
              ),
              SizedBox(height: 8.h),
              Text(
                UploadHelpers.describeStage(activeStage),
                style: TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ] else
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 13.sp,
                      color: AppColors.primaryLight,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      LocaleKeys.uploadEncryptedIngestion.tr(),
                      style: TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
