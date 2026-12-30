import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/battle_models.dart';

class JoinFindButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onTap;

  const JoinFindButton({super.key, required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50.h,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.secondary.withValues(alpha: 0.5),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 18.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
          ),
        ),
        child: isLoading
            ? SizedBox(
          width: 18.w,
          height: 18.w,
          child: const CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
            : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_rounded, size: 16.sp),
            SizedBox(width: 5.w),
            Text(
              LocaleKeys.find.tr(),
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class JoinRoomPreviewCard extends StatelessWidget {
  final BattleRoomModel room;
  final double cardRadius;

  const JoinRoomPreviewCard({
    super.key,
    required this.room,
    required this.cardRadius,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final playersLabel = LocaleKeys.playersInRoom.tr(
      namedArgs: {
        'current': room.hasGuest ? '2' : '1',
        'total': '2',
      },
    );
    final isFull = room.hasGuest;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.sports_esports_rounded,
                  size: 18.sp,
                  color: AppColors.primaryLight,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.category,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontSize: 15.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      LocaleKeys.hostInfo.tr(
                        namedArgs: {
                          'name': room.hostName,
                          'level': '${room.hostLevel}',
                        },
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              AppBadge(
                label: room.difficulty.localizedLabel.toUpperCase(),
                backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                textColor: AppColors.primaryLight,
                borderColor: AppColors.primaryLight.withValues(alpha: 0.4),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              _MetaPill(
                icon: Icons.help_outline_rounded,
                label: LocaleKeys.questionsCount.tr(
                  namedArgs: {'count': '${room.questionCount}'},
                ),
                color: AppColors.secondaryLight,
              ),
              _MetaPill(
                icon: Icons.timer_outlined,
                label: LocaleKeys.secondsEach.tr(
                  namedArgs: {'seconds': '${room.questionTimeLimitSeconds}'},
                ),
                color: AppColors.tertiary,
              ),
              _MetaPill(
                icon: isFull
                    ? Icons.groups_rounded
                    : Icons.person_add_alt_1_rounded,
                label: playersLabel,
                color: isFull ? AppColors.error : AppColors.success,
              ),
            ],
          ),
          if (isFull) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14.sp,
                    color: AppColors.error,
                  ),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      LocaleKeys.roomIsFull.tr(),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
