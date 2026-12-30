import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/battle_models.dart';
import 'player_avatar.dart';

class PublicRoomCard extends StatelessWidget {
  final BattleRoomModel room;
  final bool isJoining;
  final bool isBusy;
  final VoidCallback onJoin;

  const PublicRoomCard({
    super.key,
    required this.room,
    required this.isJoining,
    required this.isBusy,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = AppConstants.innerCardRadius.r;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          PlayerAvatar(
            name: room.hostName,
            photoUrl: room.hostPhotoUrl,
            radius: 24.r,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${room.hostName} ${LocaleKeys.hostTag.tr()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontSize: 13.5.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    AppBadge(
                      label: LocaleKeys.levelShort.tr(
                        namedArgs: {'level': '${room.hostLevel}'},
                      ),
                      backgroundColor:
                          AppColors.tertiary.withValues(alpha: 0.16),
                      textColor: AppColors.tertiary,
                      borderColor: AppColors.tertiary.withValues(alpha: 0.4),
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  '${room.category} • ${room.difficulty.localizedLabel.toUpperCase()} • '
                  '${LocaleKeys.questionsShort.tr(namedArgs: {'count': '${room.questionCount}'})} • '
                  '${LocaleKeys.secondsPerQ.tr(namedArgs: {'seconds': '${room.questionTimeLimitSeconds}'})}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11.5.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 4.h,
                  children: [
                    AppBadge(
                      label: room.scoringMode.label,
                      backgroundColor: AppColors.primary
                          .withValues(alpha: 0.14),
                      textColor: AppColors.primaryLight,
                      borderColor:
                          AppColors.primaryLight.withValues(alpha: 0.35),
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          isJoining
              ? SizedBox(
                  width: 22.w,
                  height: 22.w,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryLight,
                  ),
                )
              : ElevatedButton(
                  onPressed: isBusy ? null : onJoin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.4),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 9.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(radius),
                    ),
                  ),
                  child: Text(
                    LocaleKeys.joinBattle.tr(),
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
