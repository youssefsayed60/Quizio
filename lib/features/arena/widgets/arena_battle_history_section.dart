import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../models/battle_models.dart';
import '../screens/battle_details_screen.dart';

class BattleHistorySection extends StatelessWidget {
  final List<BattleRoomModel> history;
  final String currentUid;

  const BattleHistorySection({
    super.key,
    required this.history,
    required this.currentUid,
  });

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        child: Text(
          LocaleKeys.noBattleHistory.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13.sp),
        ),
      );
    }

    return Column(
      children: history.map((battle) {
        final isHost = battle.hostUid == currentUid;
        final oppName = isHost
            ? (battle.guestName ?? LocaleKeys.opponent.tr())
            : battle.hostName;
        final myScore = isHost ? battle.hostScore : battle.guestScore;
        final oppScore = isHost ? battle.guestScore : battle.hostScore;
        final outcome = battle.outcomeFor(currentUid);

        final (label, color) = switch (outcome) {
          BattleOutcome.win => (LocaleKeys.victory.tr(), AppColors.success),
          BattleOutcome.loss => (LocaleKeys.defeat.tr(), AppColors.error),
          BattleOutcome.draw => (LocaleKeys.draw.tr(), AppColors.tertiaryLight),
        };
        final dateStr = DateFormat.MMMd()
            .add_jm()
            .format(battle.completedAt ?? battle.createdAt);

        return Container(
          margin: EdgeInsets.only(bottom: 10.h),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BattleDetailsScreen(
                    battle: battle,
                    currentUid: currentUid,
                  ),
                ),
              ),
              borderRadius: BorderRadius.circular(14.r),
              child: Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'vs $oppName',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.sp,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            '${battle.category} • $dateStr',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppBadge(
                          label: label,
                          backgroundColor: color.withValues(alpha: 0.16),
                          textColor: color,
                          borderColor: color.withValues(alpha: 0.4),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '$myScore - $oppScore',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
