import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/app_number_formatter.dart';
import '../../../data/models/library_material_model.dart';
import '../helpers/library_helpers.dart';
import '../helpers/material_cover_helper.dart';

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
    final isSynced =
        material.supabaseFilePath != null &&
        material.supabaseFilePath!.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: selectionMode ? onToggleSelect : onPreview,
        borderRadius: BorderRadius.circular(20.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.16)
                : AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryLight
                  : AppColors.border.withValues(alpha: 0.65),
              width: isSelected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: AppColors.isDark ? 0.18 : 0.06,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Cover Preview Banner
              _MaterialCoverBanner(
                material: material,
                badgeColor: badgeColor,
                fileExtLabel: fileExtLabel,
                isSynced: isSynced,
                selectionMode: selectionMode,
                isSelected: isSelected,
              ),

              // Bottom Details & Actions Section
              Padding(
                padding: EdgeInsets.all(14.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LibraryHelpers.displayNameWithoutExtension(
                        material.fileName.trNum(context),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 6.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MetaPill(label: fileExtLabel, color: badgeColor),
                        _MetaText(formattedSize.trNum(context)),
                        _MetaText('•'),
                        _MetaText(_formatDate(context, material.createdAt)),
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
                              label: LocaleKeys.libraryPreview.tr(),
                              color: AppColors.primaryLight,
                              isHighlighted: true,
                              onTap: onPreview,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: _CardActionPill(
                              icon: Icons.edit_outlined,
                              label: LocaleKeys.libraryRename.tr(),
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
                                  color: AppColors.error.withValues(
                                    alpha: 0.35,
                                  ),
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
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(BuildContext context, DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return LocaleKeys.libraryToday.tr();
    } else if (difference.inDays == 1) {
      return LocaleKeys.libraryYesterday.tr();
    } else if (difference.inDays < 7) {
      return LocaleKeys.libraryDaysAgo.tr(
        namedArgs: {'days': difference.inDays.trNum(context)},
      );
    } else {
      return '${date.day.trNum(context)}/${date.month.trNum(context)}/${date.year.trNum(context)}';
    }
  }
}

class _MaterialCoverBanner extends StatefulWidget {
  final LibraryMaterialModel material;
  final Color badgeColor;
  final String fileExtLabel;
  final bool isSynced;
  final bool selectionMode;
  final bool isSelected;

  const _MaterialCoverBanner({
    required this.material,
    required this.badgeColor,
    required this.fileExtLabel,
    required this.isSynced,
    required this.selectionMode,
    required this.isSelected,
  });

  @override
  State<_MaterialCoverBanner> createState() => _MaterialCoverBannerState();
}

class _MaterialCoverBannerState extends State<_MaterialCoverBanner> {
  late Future<CoverPreviewResult?> _coverFuture;

  @override
  void initState() {
    super.initState();
    _loadCover();
  }

  @override
  void didUpdateWidget(covariant _MaterialCoverBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.material.id != widget.material.id ||
        oldWidget.material.localFilePath != widget.material.localFilePath ||
        oldWidget.material.fileType != widget.material.fileType) {
      _loadCover();
    }
  }

  void _loadCover() {
    _coverFuture = MaterialCoverHelper.getCoverPreview(
      materialId: widget.material.id,
      localFilePath: widget.material.localFilePath,
      fileType: widget.material.fileType,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 146.h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(
            bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.45)),
          ),
        ),
        child: FutureBuilder<CoverPreviewResult?>(
          future: _coverFuture,
          builder: (context, snapshot) {
            final cover = snapshot.data;

            Widget content;
            if (cover?.imageFile != null) {
              content = Image.file(
                cover!.imageFile!,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => _buildFallbackCover(),
              );
            } else if (cover != null && cover.previewLines.isNotEmpty) {
              content = _buildDocumentTextCover(cover.previewLines);
            } else {
              content = _buildFallbackCover();
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                content,
                // Subtle gradient vignette for badge readability
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 52.h,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.55),
                          Colors.black.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Top-left file type badge
                Positioned(
                  top: 10.h,
                  left: 10.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: widget.badgeColor,
                      borderRadius: BorderRadius.circular(8.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Text(
                      widget.fileExtLabel,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                // Top-right selection check or cloud sync badge
                Positioned(
                  top: 10.h,
                  right: 10.w,
                  child: widget.selectionMode
                      ? Container(
                          padding: EdgeInsets.all(3.w),
                          decoration: BoxDecoration(
                            color: AppColors.background.withValues(alpha: 0.8),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            widget.isSelected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: widget.isSelected
                                ? AppColors.primaryLight
                                : AppColors.textPrimary,
                            size: 24.sp,
                          ),
                        )
                      : _SyncOverlayBadge(isSynced: widget.isSynced),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDocumentTextCover(List<String> lines) {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: EdgeInsets.fromLTRB(16.w, 40.h, 16.w, 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3.5.h,
            width: 44.w,
            decoration: BoxDecoration(
              color: widget.badgeColor,
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          SizedBox(height: 8.h),
          Expanded(
            child: Text(
              lines.join('\n').trNum(context),
              maxLines: 5,
              overflow: TextOverflow.fade,
              style: TextStyle(
                color: const Color(0xFF1E293B),
                fontSize: 10.5.sp,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackCover() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.badgeColor.withValues(alpha: 0.28),
            AppColors.surface,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          LibraryHelpers.getFileIcon(widget.material.fileType),
          size: 44.sp,
          color: widget.badgeColor,
        ),
      ),
    );
  }
}

class _SyncOverlayBadge extends StatelessWidget {
  final bool isSynced;

  const _SyncOverlayBadge({required this.isSynced});

  @override
  Widget build(BuildContext context) {
    final color = isSynced ? AppColors.success : AppColors.tertiaryLight;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.w,
            height: 6.w,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: 5.w),
          Text(
            isSynced
                ? LocaleKeys.librarySynced.tr()
                : LocaleKeys.libraryLocal.tr(),
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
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
