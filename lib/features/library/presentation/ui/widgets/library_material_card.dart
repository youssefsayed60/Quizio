import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../data/models/library_material_model.dart';
import '../helpers/library_helpers.dart';

class LibraryMaterialCard extends StatelessWidget {
  final LibraryMaterialModel material;
  final VoidCallback onPreview;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const LibraryMaterialCard({
    super.key,
    required this.material,
    required this.onPreview,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final sizeMb = LibraryHelpers.formatFileSizeMb(material.fileSizeBytes);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: LibraryHelpers.getFileBadgeColor(material.fileType),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              LibraryHelpers.getFileIcon(material.fileType),
              size: 24.sp,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: InkWell(
              onTap: onPreview,
              borderRadius: BorderRadius.circular(8.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    material.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Text(
                        '$sizeMb MB',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5.sp,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        width: 3.w,
                        height: 3.w,
                        decoration: BoxDecoration(
                          color: AppColors.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        _formatDate(material.createdAt),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5.sp,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _ActionButton(
            icon: Icons.remove_red_eye_rounded,
            onTap: onPreview,
          ),
          SizedBox(width: 8.w),
          _ActionButton(
            icon: Icons.edit_rounded,
            onTap: onRename,
          ),
          SizedBox(width: 8.w),
          _ActionButton(
            icon: Icons.delete_rounded,
            onTap: onDelete,
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return LocaleKeys.libraryToday.tr();
    } else if (difference.inDays == 1) {
      return LocaleKeys.libraryYesterday.tr();
    } else if (difference.inDays < 7) {
      return LocaleKeys.libraryDaysAgo.tr(namedArgs: {'days': '${difference.inDays}'});
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;

  const _ActionButton({
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          shape: BoxShape.circle,
          border: Border.all(
            color: isDestructive
                ? AppColors.error.withValues(alpha: 0.5)
                : AppColors.border.withValues(alpha: 0.6),
          ),
        ),
        child: Icon(
          icon,
          size: 18.sp,
          color: isDestructive ? AppColors.error : AppColors.textSecondary,
        ),
      ),
    );
  }
}
