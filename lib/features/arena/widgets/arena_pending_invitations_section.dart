import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/arena_bloc.dart';
import '../bloc/arena_event.dart';
import '../models/battle_models.dart';

class PendingInvitationsSection extends StatelessWidget {
  final List<BattleInvitationModel> invitations;

  const PendingInvitationsSection({
    super.key,
    required this.invitations,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------------------------------------------------------------
        // Header
        // ---------------------------------------------------------------
        Row(
          children: [
            Container(
              width: 30.w,
              height: 30.w,
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(9.r),
              ),
              child: Icon(
                Icons.mark_email_unread_rounded,
                size: 15.sp,
                color: AppColors.tertiaryLight,
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              LocaleKeys.battleInvitation.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontSize: 15.sp,
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: AppColors.tertiary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99.r),
                border: Border.all(
                  color: AppColors.tertiary.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                '${invitations.length}',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.tertiaryLight,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),

        // ---------------------------------------------------------------
        // Invitation cards
        // ---------------------------------------------------------------
        ...invitations.map(
              (inv) => _InvitationCard(invitation: inv),
        ),
      ],
    );
  }
}

class _InvitationCard extends StatelessWidget {
  final BattleInvitationModel invitation;

  const _InvitationCard({required this.invitation});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final inv = invitation;

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
        border: Border.all(
          color: AppColors.tertiary.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.tertiary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Inviter row
          Row(
            children: [
              _InviterAvatar(name: inv.inviterName),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LocaleKeys.invitedYou.tr(
                        namedArgs: {'name': inv.inviterName},
                      ),
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontSize: 13.sp,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '1v1 Live Quiz Battle',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Metadata pills
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              _MetaPill(
                icon: Icons.category_rounded,
                label: inv.category,
                color: AppColors.primaryLight,
              ),
              _MetaPill(
                icon: Icons.speed_rounded,
                label: inv.difficulty.localizedLabel.toUpperCase(),
                color: AppColors.tertiaryLight,
              ),
              _MetaPill(
                icon: Icons.help_outline_rounded,
                label: LocaleKeys.questionsShort.tr(
                  namedArgs: {'count': '${inv.questionCount}'},
                ),
                color: AppColors.secondaryLight,
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Actions
          Row(
            children: [
              Expanded(
                child: _ActionPill(
                  label: LocaleKeys.rejectInvitation.tr(),
                  icon: Icons.close_rounded,
                  color: AppColors.error,
                  filled: false,
                  onTap: () => context.read<ArenaBloc>().add(
                    ArenaRespondToInvitation(
                      invitation: inv,
                      accept: false,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                flex: 2,
                child: _ActionPill(
                  label: LocaleKeys.acceptInvitation.tr(),
                  icon: Icons.check_rounded,
                  color: AppColors.success,
                  filled: true,
                  onTap: () => context.read<ArenaBloc>().add(
                    ArenaRespondToInvitation(
                      invitation: inv,
                      accept: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Local widgets
// =============================================================================

class _InviterAvatar extends StatelessWidget {
  final String name;

  const _InviterAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial =
    name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return Container(
      width: 38.w,
      height: 38.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            AppColors.tertiary.withValues(alpha: 0.85),
            AppColors.tertiaryLight.withValues(alpha: 0.55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 14.sp,
        ),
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

class _ActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const _ActionPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          child: InkWell(
            borderRadius: BorderRadius.circular(10.r),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 9.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 15.sp, color: Colors.white),
                  SizedBox(width: 5.w),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 9.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15.sp, color: color),
              SizedBox(width: 5.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}