import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../home/widgets/crossed_swords_icon.dart';
import '../models/recent_battle_model.dart';

class RecentBattlesSection extends StatelessWidget {
  final List<RecentBattleModel> battles;

  const RecentBattlesSection({super.key, required this.battles});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LocaleKeys.recentBattles.tr(),
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              LocaleKeys.matchLogs.tr(),
              style: textTheme.labelSmall?.copyWith(
                fontSize: 11.5.sp,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: battles.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              thickness: 1,
              color: AppColors.border.withValues(alpha: 0.45),
            ),
            itemBuilder: (context, index) {
              return _BattleRow(battle: battles[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _BattleRow extends StatelessWidget {
  final RecentBattleModel battle;

  const _BattleRow({required this.battle});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final timeText = battle.timeAgoKey != null
        ? battle.timeAgoKey!.tr()
        : battle.timeAgo;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 19.w,
                backgroundColor: AppColors.surface,
                backgroundImage:
                    battle.opponentAvatarUrl != null &&
                        battle.opponentAvatarUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(battle.opponentAvatarUrl!)
                    : null,
                child:
                    battle.opponentAvatarUrl == null ||
                        battle.opponentAvatarUrl!.isEmpty
                    ? Text(
                        battle.opponentName.isNotEmpty
                            ? battle.opponentName[0].toUpperCase()
                            : '?',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 14.sp,
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: -2.h,
                right: -2.w,
                child: Container(
                  width: 16.w,
                  height: 16.w,
                  decoration: BoxDecoration(
                    color: battle.isWin ? AppColors.primary : AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.surfaceCard,
                      width: 1.4,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    battle.isWin
                        ? LocaleKeys.battleWinShort.tr()
                        : LocaleKeys.battleLossShort.tr(),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 8.5.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ],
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
                        LocaleKeys.battleVs.tr(
                          namedArgs: {'name': battle.opponentName},
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    AppBadge(
                      label: battle.topicTag,
                      backgroundColor: AppColors.surface,
                      textColor: AppColors.textSecondary,
                      borderColor: AppColors.border.withValues(alpha: 0.7),
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      fontSize: 9.5.sp,
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  LocaleKeys.battleScoreLine.tr(
                    namedArgs: {
                      'myScore': '${battle.myScore}',
                      'opponentScore': '${battle.opponentScore}',
                      'time': timeText,
                    },
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11.5.sp,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                LocaleKeys.xpShort.tr(namedArgs: {'xp': '${battle.xpEarned}'}),
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryLight,
                ),
              ),
              SizedBox(height: 3.h),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CrossedSwordsIcon(
                    size: 11.sp,
                    color: AppColors.tertiaryLight,
                  ),
                  SizedBox(width: 3.w),
                  Text(
                    LocaleKeys.eloDelta.tr(
                      namedArgs: {'elo': '${battle.eloDelta}'},
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.tertiaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
