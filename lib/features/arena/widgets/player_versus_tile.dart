import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import 'player_avatar.dart';

class PlayerVersusTile extends StatelessWidget {
  final String name;
  final String photoUrl;
  final int level;

  const PlayerVersusTile({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(3.w),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: PlayerAvatar(
            name: name,
            photoUrl: photoUrl,
            radius: 30.r,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.sp,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 2.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: AppColors.tertiary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(99.r),
          ),
          child: Text(
            LocaleKeys.levelShort.tr(
              namedArgs: {'level': '$level'},
            ),
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.tertiary,
            ),
          ),
        ),
      ],
    );
  }
}
