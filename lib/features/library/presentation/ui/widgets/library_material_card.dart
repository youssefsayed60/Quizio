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
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback? onToggleSelect;

  const LibraryMaterialCard({
    super.key,
    required this.material,
    required this.onPreview,
    required this.onRename,
    required this.onDelete,
    this.selectionMode = false,
    this.isSelected = false,
    this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context) {
    final formattedSize = LibraryHelpers.formatFileSize(material.fileSizeBytes);
    final badgeColor = LibraryHelpers.getFileBadgeColor(material.fileType);
    final fileExtLabel = material.fileType.trim().isEmpty
        ? 'FILE'
        : material.fileType.trim().toUpperCase();
    final isSynced = material.supabaseFilePath != null &&
        material.supabaseFilePath!.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: selectionMode ? onToggleSelect : onPreview,
        borderRadius: BorderRadius.circular(18.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.16)
                : AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryLight
                  : AppColors.border.withValues(alpha: 0.65),
              width: isSelected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Icon(
                      LibraryHelpers.getFileIcon(material.fileType),
                      size: 24.sp,
                      color: badgeColor,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LibraryHelpers.displayNameWithoutExtension(
                            material.fileName,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _MetaPill(
                              label: fileExtLabel,
                              color: badgeColor,
                            ),
                            _MetaText(formattedSize),
                            _MetaText('•'),
                            _MetaText(_formatDate(material.createdAt)),
                            _SyncBadge(isSynced: isSynced),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (selectionMode) ...[
                    SizedBox(width: 8.w),
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isSelected
                          ? AppColors.primaryLight
                          : AppColors.textMuted,
                      size: 24.sp,
                    ),
                  ],
                ],
              ),
              if (!selectionMode) ...[
                SizedBox(height: 12.h),
                Divider(
                  height: 1,
                  color: AppColors.border.withValues(alpha: 0.35),
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Expanded(
                      child: _CardActionPill(
                        icon: Icons.visibility_outlined,
                        label: 'Preview',
                        color: AppColors.primaryLight,
                        isHighlighted: true,
                        onTap: onPreview,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: _CardActionPill(
                        icon: Icons.edit_outlined,
                        label: 'Rename',
                        color: AppColors.textPrimary,
                        onTap: onRename,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 11.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 18.sp,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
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
      return LocaleKeys.libraryDaysAgo
          .tr(namedArgs: {'days': '${difference.inDays}'});
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  final String text;
  const _MetaText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.textSecondary,
        fontSize: 11.5.sp,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  final bool isSynced;

  const _SyncBadge({required this.isSynced});

  @override
  Widget build(BuildContext context) {
    final color = isSynced ? AppColors.success : AppColors.tertiaryLight;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6.w,
          height: 6.w,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 4.w),
        Text(
          isSynced ? 'Synced' : 'Local',
          style: TextStyle(
            color: color,
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CardActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _CardActionPill({
    required this.icon,
    required this.label,
    required this.color,
    this.isHighlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isHighlighted
              ? color.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isHighlighted
                ? color.withValues(alpha: 0.4)
                : AppColors.border.withValues(alpha: 0.55),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15.sp, color: color),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
