import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/user_profile_model.dart';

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
    final bioText = profile.bioKey != null ? profile.bioKey!.tr() : profile.bio;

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
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.75),
        ),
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
                            profile.displayName,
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
                      '@${profile.username}',
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12.5.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    AppBadge(
                      label: trackText,
                      backgroundColor:
                          AppColors.background.withValues(alpha: 0.55),
                      textColor: AppColors.textSecondary,
                      borderColor: AppColors.border.withValues(alpha: 0.6),
                      leading: Icon(
                        Icons.school_outlined,
                        size: 13.sp,
                        color: AppColors.primaryLight,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      fontSize: 11.sp,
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
          SizedBox(height: 14.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16.sp,
                  color: AppColors.tertiaryLight,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    bioText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12.sp,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(TextTheme textTheme) {
    final hasPhoto =
        profile.photoUrl != null && profile.photoUrl!.trim().isNotEmpty;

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
            child: hasPhoto
                ? CachedNetworkImage(
                    imageUrl: profile.photoUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => _initialsFallback(textTheme),
                    errorWidget: (_, _, _) => _initialsFallback(textTheme),
                  )
                : _initialsFallback(textTheme),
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
              border: Border.all(
                color: AppColors.background,
                width: 2,
              ),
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
