import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../models/battle_models.dart';

class ArenaNotificationsSheet extends StatelessWidget {
  final List<ArenaNotificationModel> notifications;

  const ArenaNotificationsSheet({super.key, required this.notifications});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visible = notifications.take(8).toList();

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99.r),
                    ),
                  ),
                ),
                SizedBox(height: 18.h),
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
                        Icons.notifications_active_rounded,
                        size: 18.sp,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        LocaleKeys.notificationsTitle.tr(),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                if (visible.isEmpty)
                  const _NotificationsEmpty()
                else
                  ...visible.map((n) => _NotificationRow(notification: n)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final ArenaNotificationModel notification;
  const _NotificationRow({required this.notification});

  String _localizedTitle(ArenaNotificationModel n) {
    return switch (n.type) {
      'battle_invite' => LocaleKeys.notifInviteTitle.tr(),
      'battle_invite_expired' => LocaleKeys.notifExpiredTitle.tr(),
      'battle_accepted' => LocaleKeys.notifAcceptedTitle.tr(),
      'battle_rejected' => LocaleKeys.notifDeclinedTitle.tr(),
      _ => n.title,
    };
  }

  String _localizedBody(ArenaNotificationModel n) {
    switch (n.type) {
      case 'battle_invite':
        return LocaleKeys.notifInviteBody.tr(
          namedArgs: {
            'name': n.inviterName ?? '',
            'username': n.inviterUsername ?? '',
            'category': n.category ?? '',
            'difficulty': n.difficulty ?? '',
            'roomCode': n.roomCode ?? '',
          },
        );
      case 'battle_invite_expired':
        return LocaleKeys.notifExpiredBody.tr(
          namedArgs: {
            'name': n.inviterName ?? '',
            'category': n.category ?? '',
          },
        );
      case 'battle_accepted':
        return LocaleKeys.notifAcceptedBody.tr(
          namedArgs: {
            'name': n.actorName ?? '',
            'category': n.category ?? '',
          },
        );
      case 'battle_rejected':
        return LocaleKeys.notifDeclinedBody.tr(
          namedArgs: {
            'name': n.actorName ?? '',
            'category': n.category ?? '',
          },
        );
      default:
        return n.body;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              Icons.sports_esports_rounded,
              size: 16.sp,
              color: AppColors.primaryLight,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localizedTitle(notification),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontSize: 13.sp,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 3.h),
                Text(
                  _localizedBody(notification),
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11.5.sp,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationsEmpty extends StatelessWidget {
  const _NotificationsEmpty();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 24.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 26.sp,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 8.h),
          Text(
            LocaleKeys.notifEmpty.tr(),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 12.sp,
            ),
          ),
        ],
      ),
    );
  }
}
