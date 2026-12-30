
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/battle_session_bloc.dart';
import '../bloc/battle_session_event.dart';
import '../models/battle_models.dart';
import 'player_avatar.dart';

class WaitingLobbyView extends StatelessWidget {
  final BattleRoomModel room;
  final List<ArenaPlayerModel> friends;

  const WaitingLobbyView({
    super.key,
    required this.room,
    required this.friends,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = AppConstants.cardRadius.r;
    final innerRadius = AppConstants.innerCardRadius.r;

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---------------------------------------------------------------
          // Hero status card
          // ---------------------------------------------------------------
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                _PulsingWaitingBadge(),
                SizedBox(height: 14.h),
                Text(
                  LocaleKeys.waitingForPlayer.tr(),
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontSize: 16.sp,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    _MetaPill(
                      icon: Icons.category_rounded,
                      label: room.category,
                      color: AppColors.primaryLight,
                    ),
                    _MetaPill(
                      icon: Icons.speed_rounded,
                      label: room.difficulty.localizedLabel.toUpperCase(),
                      color: AppColors.tertiary,
                    ),
                    _MetaPill(
                      icon: Icons.help_outline_rounded,
                      label: LocaleKeys.questionsShort.tr(
                        namedArgs: {'count': '${room.questionCount}'},
                      ),
                      color: AppColors.secondaryLight,
                    ),
                    _MetaPill(
                      icon: room.scoringMode == BattleScoringMode.steal
                          ? Icons.swap_horiz_rounded
                          : Icons.people_alt_rounded,
                      label: room.scoringMode.label,
                      color: room.scoringMode == BattleScoringMode.steal
                          ? AppColors.tertiary
                          : AppColors.primaryLight,
                    ),
                  ],
                ),
                SizedBox(height: 20.h),

                // Room code block
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(innerRadius),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.key_rounded,
                            size: 13.sp,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            LocaleKeys.roomCode.tr(),
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.sp,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      SelectableText(
                        room.roomCode,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          color: AppColors.primaryLight,
                          fontSize: 26.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.copy_rounded,
                        label: LocaleKeys.copyCode.tr(),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: room.roomCode));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(LocaleKeys.roomCodeCopied.tr()),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                          );
                        },
                        outlined: true,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.share_rounded,
                        label: LocaleKeys.shareCode.tr(),
                        onTap: () async {
                          final text = LocaleKeys.shareBattleText.tr(
                            namedArgs: {
                              'code': room.roomCode,
                              'link': room.inviteLink,
                            },
                          );
                          await SharePlus.instance.share(
                            ShareParams(
                              text: text,
                              subject: LocaleKeys.shareBattleSubject.tr(),
                            ),
                          );
                        },
                        outlined: false,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ---------------------------------------------------------------
          // Invite friends
          // ---------------------------------------------------------------
          if (friends.isNotEmpty) ...[
            SizedBox(height: 24.h),
            Row(
              children: [
                Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 16.sp,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 6.w),
                Text(
                  LocaleKeys.inviteFriend.tr(),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99.r),
                  ),
                  child: Text(
                    '${friends.length}',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            ...friends.map(
                  (friend) => Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 10.h,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(innerRadius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    PlayerAvatar(
                      name: friend.displayName,
                      photoUrl: friend.photoUrl,
                      radius: 20.r,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friend.displayName,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontSize: 13.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2.h),
                          Row(
                            children: [
                              Text(
                                '@${friend.username}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 11.sp,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(width: 6.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 1.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tertiary
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(99.r),
                                ),
                                child: Text(
                                  LocaleKeys.levelShort.tr(
                                    namedArgs: {'level': '${friend.level}'},
                                  ),
                                  style: TextStyle(
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.tertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    _InviteButton(
                      onTap: () => context
                          .read<BattleSessionBloc>()
                          .add(BattleInviteFriendPressed(friend)),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // ---------------------------------------------------------------
          // Cancel
          // ---------------------------------------------------------------
          SizedBox(height: 20.h),
          Center(
            child: TextButton.icon(
              onPressed: () {
                context
                    .read<BattleSessionBloc>()
                    .add(const BattleCancelPressed());
                Navigator.of(context).pop();
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 10.h,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(99.r),
                ),
              ),
              icon: Icon(Icons.close_rounded, size: 16.sp),
              label: Text(
                LocaleKeys.cancelBattle.tr(),
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Local widgets
// =============================================================================

/// A subtle pulsing dot + label that replaces the bare spinner.
class _PulsingWaitingBadge extends StatefulWidget {
  @override
  State<_PulsingWaitingBadge> createState() => _PulsingWaitingBadgeState();
}

class _PulsingWaitingBadgeState extends State<_PulsingWaitingBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final t = _controller.value;
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(99.r),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8.w,
                height: 8.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryLight.withValues(alpha: 0.5 + t * 0.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryLight.withValues(alpha: 0.4 * t),
                      blurRadius: 8 * t,
                      spreadRadius: 2 * t,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                LocaleKeys.waitingForPlayer.tr(),
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
        );
      },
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
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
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
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool outlined;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16.sp),
        label: Text(
          label,
          style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: BorderSide(color: AppColors.border, width: 1.2),
          padding: EdgeInsets.symmetric(vertical: 12.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
      );
    }
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16.sp),
      label: Text(
        label,
        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(vertical: 12.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }
}

class _InviteButton extends StatelessWidget {
  final VoidCallback onTap;
  const _InviteButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 14.sp,
                color: AppColors.primaryLight,
              ),
              SizedBox(width: 4.w),
              Text(
                LocaleKeys.invite.tr(),
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Shared player widgets live in player_avatar.dart / player_versus_tile.dart
// =============================================================================