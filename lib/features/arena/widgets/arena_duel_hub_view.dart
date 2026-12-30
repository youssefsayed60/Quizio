import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../home/widgets/crossed_swords_icon.dart';
import '../bloc/arene_state.dart';
import '../models/battle_models.dart';
import 'arena_fighter_card.dart';

class DuelHubView extends StatelessWidget {
  final ArenaState state;
  final bool isQuickMatching;
  final VoidCallback onCreateBattle;
  final VoidCallback onJoinBattle;
  final VoidCallback onQuickMatch;
  final VoidCallback onViewPublicRooms;
  final VoidCallback onViewHistory;
  final VoidCallback onRematch;

  const DuelHubView({
    super.key,
    required this.state,
    required this.isQuickMatching,
    required this.onCreateBattle,
    required this.onJoinBattle,
    required this.onQuickMatch,
    required this.onViewPublicRooms,
    required this.onViewHistory,
    required this.onRematch,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final me = state.currentPlayer;
    final recentTwo = state.battleHistory.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(14.w),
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
                  AppBadge(
                    label: LocaleKeys.roomBadge.tr(),
                    leading: Icon(
                      Icons.vpn_key_outlined,
                      size: 13.sp,
                      color: AppColors.primaryLight,
                    ),
                    backgroundColor: AppColors.background.withValues(alpha: 0.7),
                    textColor: AppColors.textPrimary,
                    borderColor: AppColors.border,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: onJoinBattle,
                    icon: Icon(Icons.login_rounded, size: 15.sp),
                    label: Text(LocaleKeys.joinBattle.tr()),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.science_outlined,
                      color: AppColors.primaryLight,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.createCustomRoom.tr(),
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          LocaleKeys.createCustomRoomDesc.tr(),
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 11.5.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        // DUEL ARENA Card
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surfaceCard,
                AppColors.primary.withValues(alpha: 0.16),
              ],
            ),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.sports_esports_outlined,
                    size: 16.sp,
                    color: AppColors.primaryLight,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    LocaleKeys.duelArena.tr().toUpperCase(),
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  AppBadge(
                    label: LocaleKeys.syncingLive.tr(),
                    backgroundColor:
                        AppColors.tertiary.withValues(alpha: 0.18),
                    textColor: AppColors.tertiaryLight,
                    borderColor: AppColors.tertiary.withValues(alpha: 0.4),
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: ArenaFighterCard(
                      name:
                          '${me?.displayName ?? LocaleKeys.you.tr()} (${LocaleKeys.you.tr()})',
                      levelText: LocaleKeys.levelLong.tr(
                        namedArgs: {'level': '${me?.level ?? 1}'},
                      ),
                      photoUrl: me?.photoUrl ?? '',
                      statLabel: '${me?.totalXp ?? 0}',
                      statUnit: 'XP',
                      progress: ((me?.battlesWon ?? 0) /
                              ((me?.battlesPlayed ?? 0) == 0
                                  ? 1
                                  : me!.battlesPlayed))
                          .clamp(0.15, 1.0),
                      statusText: LocaleKeys.readyStatus.tr(),
                      statusColor: AppColors.primaryLight,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Column(
                      children: [
                        Container(
                          width: 36.w,
                          height: 36.w,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryLight
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'VS',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12.sp,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Icon(
                          Icons.bolt_rounded,
                          size: 16.sp,
                          color: AppColors.tertiaryLight,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onViewPublicRooms,
                        borderRadius: BorderRadius.circular(14.r),
                        child: ArenaFighterCard(
                          name: LocaleKeys.publicRooms.tr(),
                          levelText: LocaleKeys.browseAndJoin.tr(),
                          photoUrl: '',
                          statLabel: LocaleKeys.openStat.tr(),
                          statUnit: LocaleKeys.battlesStat.tr(),
                          progress: 0.5,
                          statusText: LocaleKeys.tapToView.tr(),
                          statusColor: AppColors.primaryLight,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 16.sp,
                      color: AppColors.tertiaryLight,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        state.pendingInvitations.isNotEmpty
                            ? LocaleKeys.pendingInvitesWaiting.tr(
                                namedArgs: {
                                  'count':
                                      '${state.pendingInvitations.length}',
                                },
                              )
                            : LocaleKeys.tapToBegin.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11.5.sp,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    AppBadge(
                      label: LocaleKeys.timerPerQuestion.tr(
                        namedArgs: {'seconds': '20'},
                      ),
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.2),
                      textColor: AppColors.primaryLight,
                      borderColor:
                          AppColors.primaryLight.withValues(alpha: 0.4),
                      fontSize: 10.sp,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        // Quick Match / Random Rival Card
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isQuickMatching ? null : onQuickMatch,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
                border:
                    Border.all(color: AppColors.border.withValues(alpha: 0.7)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42.w,
                    height: 42.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: isQuickMatching
                        ? Padding(
                            padding: EdgeInsets.all(10.w),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryLight,
                            ),
                          )
                        : Icon(
                            Icons.shuffle_rounded,
                            color: AppColors.primaryLight,
                            size: 20.sp,
                          ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${LocaleKeys.quickMatch.tr()} / ${LocaleKeys.randomRival.tr()}',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          LocaleKeys.quickMatchDesc.tr(),
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 11.5.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                    size: 22.sp,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 18.h),
        // Recent Rivals Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 17.sp,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: 6.w),
                Text(
                  LocaleKeys.recentRivals.tr(),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: onViewHistory,
              child: Text(
                LocaleKeys.homeViewAll.tr(),
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.primaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        if (recentTwo.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
            ),
            child: Text(
              LocaleKeys.noBattleHistory.tr(),
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          ...recentTwo.map((battle) {
            final uid = me?.uid ?? '';
            final isHost = battle.hostUid == uid;
            final oppName = isHost
                ? (battle.guestName ?? LocaleKeys.opponent.tr())
                : battle.hostName;
            final oppPhoto =
                isHost ? (battle.guestPhotoUrl ?? '') : battle.hostPhotoUrl;
            final myScore = isHost ? battle.hostScore : battle.guestScore;
            final oppScore = isHost ? battle.guestScore : battle.hostScore;
            final outcome = battle.outcomeFor(uid);
            final (tag, tagColor) = switch (outcome) {
              BattleOutcome.win => (LocaleKeys.tagWon.tr(), AppColors.success),
              BattleOutcome.loss =>
                (LocaleKeys.tagLost.tr(), AppColors.error),
              BattleOutcome.draw =>
                (LocaleKeys.tagDraw.tr(), AppColors.tertiaryLight),
            };
            return Container(
              margin: EdgeInsets.only(bottom: 10.h),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18.r,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    backgroundImage: oppPhoto.isNotEmpty
                        ? CachedNetworkImageProvider(oppPhoto)
                        : null,
                    child: oppPhoto.isEmpty
                        ? Text(
                            oppName.isNotEmpty ? oppName[0].toUpperCase() : '?',
                            style: const TextStyle(color: AppColors.primaryLight),
                          )
                        : null,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                oppName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                            AppBadge(
                              label: tag,
                              backgroundColor:
                                  tagColor.withValues(alpha: 0.16),
                              textColor: tagColor,
                              borderColor: tagColor.withValues(alpha: 0.4),
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          '$myScore - $oppScore • ${battle.category}',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onRematch,
                    icon: Icon(Icons.refresh_rounded, size: 15.sp),
                    label: Text(LocaleKeys.rematch.tr()),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            );
          }),
        SizedBox(height: 14.h),
        // Primary Gradient CTA Button
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.pillRadius),
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.secondary],
            ),
          ),
          child: ElevatedButton.icon(
            onPressed: onCreateBattle,
            icon: CrossedSwordsIcon(size: 18.sp, color: Colors.white),
            label: Text(
              LocaleKeys.startBattleNow.tr(),
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.symmetric(vertical: 15.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.pillRadius),
              ),
            ),
          ),
        ),
        SizedBox(height: 8.h),

      ],
    );
  }
}
