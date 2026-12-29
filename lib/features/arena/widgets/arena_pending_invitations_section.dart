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
        Text(
          LocaleKeys.battleInvitation.tr(),
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.tertiaryLight,
          ),
        ),
        SizedBox(height: 8.h),
        ...invitations.map(
          (inv) => Container(
            margin: EdgeInsets.only(bottom: 8.h),
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(
                color: AppColors.tertiary.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${inv.inviterName} invited you!',
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '${inv.category} • ${inv.difficulty.value.toUpperCase()} • ${inv.questionCount} Qs',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<ArenaBloc>().add(
                        ArenaRespondToInvitation(
                          invitation: inv,
                          accept: false,
                        ),
                      ),
                  child: Text(
                    LocaleKeys.rejectInvitation.tr(),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => context.read<ArenaBloc>().add(
                        ArenaRespondToInvitation(
                          invitation: inv,
                          accept: true,
                        ),
                      ),
                  child: Text(LocaleKeys.acceptInvitation.tr()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
