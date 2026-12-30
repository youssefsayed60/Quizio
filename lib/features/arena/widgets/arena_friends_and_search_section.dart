import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../bloc/arena_bloc.dart';
import '../bloc/arena_event.dart';
import '../bloc/arene_state.dart';
import '../models/battle_models.dart';
import 'arena_player_tile.dart';

class FriendsAndSearchSection extends StatelessWidget {
  final ArenaState state;
  final TextEditingController searchController;
  final ValueChanged<ArenaPlayerModel> onChallengeFriend;

  const FriendsAndSearchSection({
    super.key,
    required this.state,
    required this.searchController,
    required this.onChallengeFriend,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = AppConstants.innerCardRadius.r;

    final incoming = state.friendRequests
        .where((r) => r.direction == FriendRequestDirection.incoming)
        .toList();
    final outgoing = state.friendRequests
        .where((r) => r.direction == FriendRequestDirection.outgoing)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------------------------------------------------------------
        // Search bar
        // ---------------------------------------------------------------
        TextField(
          controller: searchController,
          onChanged: (q) =>
              context.read<ArenaBloc>().add(ArenaSearchPlayersChanged(q)),
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontSize: 14.sp,
          ),
          decoration: InputDecoration(
            hintText: LocaleKeys.searchPlayers.tr(),
            hintStyle: textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
              fontSize: 13.sp,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 20.sp,
              color: AppColors.textSecondary,
            ),
            suffixIcon: state.searchQuery.isNotEmpty
                ? IconButton(
              icon: Icon(
                Icons.close_rounded,
                size: 18.sp,
                color: AppColors.textMuted,
              ),
              onPressed: () {
                searchController.clear();
                context
                    .read<ArenaBloc>()
                    .add(const ArenaSearchPlayersChanged(''));
              },
            )
                : null,
            filled: true,
            fillColor: AppColors.surfaceCard,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 12.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: const BorderSide(
                color: AppColors.primaryLight,
                width: 1.4,
              ),
            ),
          ),
        ),

        // ---------------------------------------------------------------
        // Search results
        // ---------------------------------------------------------------
        if (state.isSearching)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 24.h),
            child: Center(
              child: SizedBox(
                width: 24.w,
                height: 24.w,
                child: const CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          )
        else if (state.searchQuery.isNotEmpty) ...[
          SizedBox(height: 14.h),
          if (state.searchResults.isEmpty)
            _EmptyHint(
              icon: Icons.search_off_rounded,
              message: LocaleKeys.noPlayersFound.tr(),
            )
          else ...[
            _SectionHeader(
              icon: Icons.people_alt_rounded,
              title: LocaleKeys.searchResults.tr(),
              count: state.searchResults.length,
            ),
            SizedBox(height: 8.h),
            ...state.searchResults.map((player) {
              final isFriend = state.friends.any((f) => f.uid == player.uid);
              final isPending =
              state.friendRequests.any((r) => r.otherUid == player.uid);
              return PlayerTile(
                player: player,
                trailing: isFriend
                    ? AppBadge(
                  label: LocaleKeys.friendBadge.tr(),
                  backgroundColor: AppColors.surface,
                  textColor: AppColors.success,
                  borderColor: AppColors.success,
                )
                    : (isPending
                    ? Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tertiary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99.r),
                    border: Border.all(
                      color: AppColors.tertiary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 13.sp,
                        color: AppColors.tertiary,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        LocaleKeys.friendRequestSent.tr(),
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.tertiary,
                          fontWeight: FontWeight.w600,
                          fontSize: 10.sp,
                        ),
                      ),
                    ],
                  ),
                )
                    : ElevatedButton(
                  onPressed: () => context
                      .read<ArenaBloc>()
                      .add(ArenaSendFriendRequest(player)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 8.h,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                  child: Text(
                    LocaleKeys.sendRequest.tr(),
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )),
              );
            }),
          ],
        ],

        // ---------------------------------------------------------------
        // Pending requests
        // ---------------------------------------------------------------
        if (incoming.isNotEmpty || outgoing.isNotEmpty) ...[
          SizedBox(height: 20.h),
          _SectionHeader(
            icon: Icons.pending_actions_rounded,
            title: LocaleKeys.pendingRequests.tr(),
            count: incoming.length + outgoing.length,
            accent: AppColors.tertiary,
          ),
          SizedBox(height: 8.h),
          ...incoming.map(
                (req) => _RequestCard(
              child: Row(
                children: [
                  _InitialAvatar(
                    name: req.otherName,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req.otherName,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontSize: 13.sp,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          '@${req.otherUsername}',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11.sp,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _PillButton(
                    label: LocaleKeys.acceptRequest.tr(),
                    icon: Icons.check_rounded,
                    color: AppColors.success,
                    onTap: () => context
                        .read<ArenaBloc>()
                        .add(ArenaAcceptFriendRequest(req)),
                  ),
                  SizedBox(width: 6.w),
                  _IconPillButton(
                    icon: Icons.close_rounded,
                    color: AppColors.error,
                    tooltip: LocaleKeys.rejectRequest.tr(),
                    onTap: () => context
                        .read<ArenaBloc>()
                        .add(ArenaRejectOrCancelRequest(req.otherUid)),
                  ),
                ],
              ),
            ),
          ),
          ...outgoing.map(
                (req) => _RequestCard(
              child: Row(
                children: [
                  _InitialAvatar(
                    name: req.otherName,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.sentTo.tr(
                            namedArgs: {'name': req.otherName},
                          ),
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontSize: 13.sp,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          LocaleKeys.pendingRequests.tr(),
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  TextButton(
                    onPressed: () => context
                        .read<ArenaBloc>()
                        .add(ArenaRejectOrCancelRequest(req.otherUid)),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      LocaleKeys.cancelRequest.tr(),
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // ---------------------------------------------------------------
        // My friends
        // ---------------------------------------------------------------
        SizedBox(height: 20.h),
        _SectionHeader(
          icon: Icons.people_rounded,
          title: LocaleKeys.myFriends.tr(),
          count: state.friends.length,
          accent: AppColors.primaryLight,
        ),
        SizedBox(height: 8.h),
        if (state.friends.isEmpty)
          _EmptyHint(
            icon: Icons.person_add_alt_1_rounded,
            message: LocaleKeys.noFriends.tr(),
          )
        else
          ...state.friends.map(
                (friend) => PlayerTile(
              player: friend,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _IconPillButton(
                    icon: Icons.sports_esports_rounded,
                    color: AppColors.primaryLight,
                    tooltip: LocaleKeys.inviteFriend.tr(),
                    onTap: () => onChallengeFriend(friend),
                  ),
                  SizedBox(width: 6.w),
                  _IconPillButton(
                    icon: Icons.person_remove_outlined,
                    color: AppColors.error,
                    tooltip: LocaleKeys.removeFriend.tr(),
                    onTap: () => context
                        .read<ArenaBloc>()
                        .add(ArenaRemoveFriend(friend.uid)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// =============================================================================
// Local widgets
// =============================================================================

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int? count;
  final Color? accent;

  const _SectionHeader({
    required this.icon,
    required this.title,
    this.count,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = accent ?? AppColors.textSecondary;
    return Row(
      children: [
        Icon(icon, size: 16.sp, color: color),
        SizedBox(width: 6.w),
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            fontSize: 14.sp,
          ),
        ),
        if (count != null && count! > 0) ...[
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99.r),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Widget child;
  const _RequestCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  final String name;
  final Color color;

  const _InitialAvatar({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty
        ? name.trim().substring(0, 1).toUpperCase()
        : '?';
    return Container(
      width: 36.w,
      height: 36.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.85),
            color.withValues(alpha: 0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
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

class _PillButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _PillButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14.sp, color: color),
              SizedBox(width: 4.w),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconPillButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _IconPillButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(10.r),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(7.w),
            child: Icon(icon, size: 16.sp, color: color),
          ),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyHint({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 20.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppConstants.innerCardRadius.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24.sp, color: AppColors.textMuted),
          SizedBox(height: 6.h),
          Text(
            message,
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