import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../domain/usecases/pick_and_parse_document_usecase.dart';

typedef OnSourceSelected = void Function(UploadPickSource);

class UploadSourceBottomSheet extends StatelessWidget {
  final OnSourceSelected onSourceSelected;

  const UploadSourceBottomSheet({
    super.key,
    required this.onSourceSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required OnSourceSelected onSourceSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => UploadSourceBottomSheet(
        onSourceSelected: onSourceSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            LocaleKeys.uploadSourceTitle.tr(),
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 20.h),
          _buildSourceOption(
            context,
            icon: Icons.camera_alt_outlined,
            title: LocaleKeys.uploadSourceCamera.tr(),
            subtitle: LocaleKeys.uploadSourceCameraDesc.tr(),
            source: UploadPickSource.cameraImage,
          ),
          SizedBox(height: 12.h),
          _buildSourceOption(
            context,
            icon: Icons.folder_open_outlined,
            title: LocaleKeys.uploadSourceFiles.tr(),
            subtitle: LocaleKeys.uploadSourceFilesDesc.tr(),
            source: UploadPickSource.filePicker,
          ),
          SizedBox(height: 12.h),
          _buildSourceOption(
            context,
            icon: Icons.photo_library_outlined,
            title: LocaleKeys.uploadSourceGallery.tr(),
            subtitle: LocaleKeys.uploadSourceGalleryDesc.tr(),
            source: UploadPickSource.galleryImage,
          ),
          SizedBox(height: 16.h),
        ],
      ),
    );
  }

  Widget _buildSourceOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required UploadPickSource source,
  }) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        onSourceSelected(source);
      },
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                size: 22.sp,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 20.sp,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
