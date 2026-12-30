import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/widgets/app_badge.dart';
import '../../quiz/data/models/revision_question_model.dart';

class UpcomingReviewsCard extends StatelessWidget {
  final List<RevisionQuestionModel> reviews;
  final VoidCallback onPracticeTap;

  const UpcomingReviewsCard({
    super.key,
    required this.reviews,
    required this.onPracticeTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final topics = reviews
        .map((r) => r.academicTopic.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .take(3)
        .toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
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
              Icon(
                Icons.style_outlined,
                size: 18.sp,
                color: AppColors.tertiaryLight,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  LocaleKeys.upcomingReviews.tr(),
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              AppBadge(
                label: LocaleKeys.reviewsDueCount.tr(
                  namedArgs: {'count': reviews.length.trNum(context)},
                ),
                backgroundColor:
                    (reviews.isEmpty ? AppColors.success : AppColors.tertiary)
                        .withValues(alpha: 0.16),
                textColor: reviews.isEmpty
                    ? AppColors.success
                    : AppColors.tertiaryLight,
                borderColor:
                    (reviews.isEmpty ? AppColors.success : AppColors.tertiary)
                        .withValues(alpha: 0.35),
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w700,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          if (reviews.isEmpty)
            Text(
              LocaleKeys.noUpcomingReviews.tr(),
              style: textTheme.bodySmall?.copyWith(
                fontSize: 12.5.sp,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            )
          else ...[
            if (topics.isNotEmpty)
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                children: topics
                    .map(
                      (topic) => AppBadge(
                        label: topic,
                        backgroundColor: AppColors.background.withValues(
                          alpha: 0.65,
                        ),
                        textColor: AppColors.textSecondary,
                        borderColor: AppColors.border.withValues(alpha: 0.6),
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        fontSize: 11.sp,
                      ),
                    )
                    .toList(),
              ),
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onPracticeTap,
                icon: Icon(Icons.play_arrow_rounded, size: 18.sp),
                label: Text(LocaleKeys.startReviewSession.tr()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 11.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
