import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/gradient_progress_bar.dart';
import '../models/home_data_model.dart';
import '../models/study_material_model.dart';

class StudyMaterialsSection extends StatelessWidget {
  final HomeDataModel data;
  final VoidCallback onViewAllTap;
  final VoidCallback? onUploadTap;
  final ValueChanged<StudyMaterialModel> onMaterialTap;

  const StudyMaterialsSection({
    super.key,
    required this.data,
    required this.onViewAllTap,
    this.onUploadTap,
    required this.onMaterialTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.folder_open_rounded,
              size: 18.sp,
              color: AppColors.primaryLight,
            ),
            SizedBox(width: 8.w),
            Text(
              LocaleKeys.studyMaterials.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            InkWell(
              onTap: onViewAllTap,
              borderRadius: BorderRadius.circular(8.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                child: Text(
                  LocaleKeys.viewAllCount.tr(
                    namedArgs: {
                      'count': data.totalMaterialsCount.trNum(context),
                    },
                  ),
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        if (data.materials.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              children: [
                Text(
                  LocaleKeys.noStudyMaterials.tr(),
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5.sp,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                if (onUploadTap != null) ...[
                  SizedBox(height: 12.h),
                  OutlinedButton.icon(
                    onPressed: onUploadTap,
                    icon: Icon(Icons.upload_file_rounded, size: 17.sp),
                    label: Text(LocaleKeys.uploadMaterialCta.tr()),
                  ),
                ],
              ],
            ),
          )
        else
          SizedBox(
            height: 174.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: data.materials.length,
              separatorBuilder: (_, _) => SizedBox(width: 12.w),
              itemBuilder: (context, index) {
                final material = data.materials[index];
                return _StudyMaterialCard(
                  material: material,
                  onTap: () => onMaterialTap(material),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _StudyMaterialCard extends StatelessWidget {
  final StudyMaterialModel material;
  final VoidCallback onTap;

  const _StudyMaterialCard({required this.material, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleText = material.titleKey != null
        ? material.titleKey!.tr()
        : material.title;
    final subtitleText = material.subtitleKey != null
        ? material.subtitleKey!.tr()
        : material.subtitle;

    final isPdf = material.fileType == StudyMaterialType.pdf;
    final tagLabel = isPdf
        ? LocaleKeys.materialPagesTag.tr(
            namedArgs: {
              'type': 'PDF',
              'count': material.pageOrSlideCount.trNum(context),
            },
          )
        : LocaleKeys.materialSlidesTag.tr(
            namedArgs: {
              'type': 'PPTX',
              'count': material.pageOrSlideCount.trNum(context),
            },
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        child: Container(
          width: 256.w,
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: AppBadge(
                      label: tagLabel,
                      backgroundColor:
                          (isPdf ? AppColors.primary : AppColors.secondary)
                              .withValues(alpha: 0.22),
                      textColor: isPdf
                          ? AppColors.primaryContainer
                          : AppColors.secondaryContainer,
                      borderColor:
                          (isPdf
                                  ? AppColors.primaryLight
                                  : AppColors.secondaryLight)
                              .withValues(alpha: 0.3),
                      padding: EdgeInsets.symmetric(
                        horizontal: 9.w,
                        vertical: 4.h,
                      ),
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 14.sp,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    '${material.masteryPercent.trNum(context)}%',
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Text(
                titleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                subtitleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 12.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      LocaleKeys.masteryScore.tr(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 11.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      LocaleKeys.quizzesReadyCount.tr(
                        namedArgs: {
                          'count': material.quizzesReady.trNum(context),
                        },
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              GradientProgressBar(
                progress: material.masteryProgress,
                height: 5.h,
                colors: isPdf
                    ? const [AppColors.primary, AppColors.primaryLight]
                    : const [AppColors.secondary, AppColors.secondaryLight],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
