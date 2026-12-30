import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/user_profile_model.dart';
import 'profile_avatar_image.dart';

class ProfileHeaderCard extends StatelessWidget {
  final UserProfileModel profile;
  final VoidCallback onEditTap;

  const ProfileHeaderCard({
    super.key,
    required this.profile,
    required this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final trackText = profile.academicTrackKey != null
        ? profile.academicTrackKey!.tr()
        : profile.academicTrack;
    final eduRows = _educationRows(context, profile.education);
    final trackParts = trackText
        .split('•')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface,
            AppColors.surfaceCard,
            AppColors.primary.withValues(alpha: 0.16),
          ],
        ),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAvatar(textTheme),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(
                              fontSize: 19.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (profile.isVerified) ...[
                          SizedBox(width: 6.w),
                          Icon(
                            Icons.verified_rounded,
                            size: 16.sp,
                            color: AppColors.primaryLight,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      profile.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12.5.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              InkWell(
                onTap: onEditTap,
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 18.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (eduRows.isNotEmpty || trackParts.isNotEmpty) ...[
            SizedBox(height: 14.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(
                  AppConstants.innerCardRadius.r,
                ),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.45),
                ),
              ),
              child: eduRows.isNotEmpty
                  ? Column(
                      children: [
                        for (var i = 0; i < eduRows.length; i++) ...[
                          if (i > 0) SizedBox(height: 7.h),
                          _educationRow(textTheme, eduRows[i]),
                        ],
                      ],
                    )
                  : Wrap(
                      spacing: 8.w,
                      runSpacing: 6.h,
                      children: [
                        for (final part in trackParts)
                          AppBadge(
                            label: part,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.14,
                            ),
                            textColor: AppColors.primaryLight,
                            borderColor: AppColors.primaryLight.withValues(
                              alpha: 0.3,
                            ),
                            leading: Icon(
                              Icons.school_outlined,
                              size: 12.sp,
                              color: AppColors.primaryLight,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 9.w,
                              vertical: 4.h,
                            ),
                            fontSize: 10.5.sp,
                          ),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }

  List<({IconData icon, String label, String value})> _educationRows(
    BuildContext context,
    ProfileEducation edu,
  ) {
    if (edu.isEmpty) return const [];

    String t(String key) => key.tr();
    final rows = <({IconData icon, String label, String value})>[];

    void add(IconData icon, String label, String value) {
      if (value.trim().isNotEmpty) {
        rows.add((icon: icon, label: label, value: value.trim()));
      }
    }

    switch (edu.status) {
      case 'school_student':
        add(Icons.school_outlined, t(LocaleKeys.eduSchoolLabel), edu.school);
        if (edu.schoolDomain.isNotEmpty) {
          add(
            Icons.hub_outlined,
            t(LocaleKeys.eduSchoolDomainLabel),
            edu.schoolDomain,
          );
        }
        add(Icons.class_outlined, t(LocaleKeys.eduGradeLabel), edu.grade);
      case 'university_student':
        add(
          Icons.account_balance_outlined,
          t(LocaleKeys.eduUniversityLabel),
          edu.university,
        );
        add(Icons.domain_outlined, t(LocaleKeys.eduFacultyLabel), edu.faculty);
        add(
          Icons.menu_book_outlined,
          t(LocaleKeys.eduDepartmentLabel),
          edu.department,
        );
        add(
          Icons.event_outlined,
          t(LocaleKeys.eduAcademicYearLabel),
          edu.year,
        );
      case 'graduated':
        add(
          Icons.account_balance_outlined,
          t(LocaleKeys.eduUniversityLabel),
          edu.university,
        );
        add(Icons.domain_outlined, t(LocaleKeys.eduFacultyLabel), edu.faculty);
        add(
          Icons.menu_book_outlined,
          t(LocaleKeys.eduDepartmentLabel),
          edu.department,
        );
        if (edu.graduationYear != null) {
          add(
            Icons.workspace_premium_outlined,
            t(LocaleKeys.eduGraduationYearLabel),
            '${edu.graduationYear}',
          );
        }
      default:
        add(
          Icons.account_balance_outlined,
          t(LocaleKeys.eduUniversityLabel),
          edu.university,
        );
        add(Icons.domain_outlined, t(LocaleKeys.eduFacultyLabel), edu.faculty);
        add(
          Icons.menu_book_outlined,
          t(LocaleKeys.eduDepartmentLabel),
          edu.department,
        );
        add(
          Icons.event_outlined,
          t(LocaleKeys.eduAcademicYearLabel),
          edu.year,
        );
        if (edu.graduationYear != null) {
          add(
            Icons.workspace_premium_outlined,
            t(LocaleKeys.eduGraduationYearLabel),
            '${edu.graduationYear}',
          );
        }
    }

    return rows;
  }

  Widget _educationRow(
    TextTheme textTheme,
    ({IconData icon, String label, String value}) row,
  ) {
    return Row(
      children: [
        Icon(row.icon, size: 14.sp, color: AppColors.primaryLight),
        SizedBox(width: 8.w),
        Text(
          row.label,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            row.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(TextTheme textTheme) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 68.w,
          height: 68.w,
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppColors.primaryLight, AppColors.secondary],
            ),
          ),
          child: ClipOval(
            child: ProfileAvatarImage(
              photoUrl: profile.photoUrl,
              fallback: _initialsFallback(textTheme),
            ),
          ),
        ),
        Positioned(
          bottom: -2.h,
          right: -2.w,
          child: Container(
            width: 24.w,
            height: 24.w,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.background, width: 2),
            ),
            child: Icon(
              Icons.psychology_rounded,
              size: 13.sp,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _initialsFallback(TextTheme textTheme) {
    final firstLetter = profile.displayName.isNotEmpty
        ? profile.displayName[0].toUpperCase()
        : 'Q';
    return Container(
      color: AppColors.surface,
      alignment: Alignment.center,
      child: Text(
        firstLetter,
        style: textTheme.headlineSmall?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
