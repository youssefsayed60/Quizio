import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../models/battle_models.dart';
import 'player_versus_tile.dart';

class CountdownView extends StatelessWidget {
  final BattleRoomModel room;
  final int secondsLeft;

  const CountdownView({
    super.key,
    required this.room,
    required this.secondsLeft,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                PlayerVersusTile(
                  name: room.hostName,
                  photoUrl: room.hostPhotoUrl,
                  level: room.hostLevel,
                ),
                Text(
                  'VS',
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.tertiaryLight,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                PlayerVersusTile(
                  name: room.guestName ?? LocaleKeys.opponent.tr(),
                  photoUrl: room.guestPhotoUrl ?? '',
                  level: room.guestLevel ?? 1,
                ),
              ],
            ),
            SizedBox(height: 36.h),
            Text(
              LocaleKeys.battleStarting.tr(),
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              '${secondsLeft > 0 ? secondsLeft : 1}',
              style: textTheme.displayLarge?.copyWith(
                fontSize: 64.sp,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
