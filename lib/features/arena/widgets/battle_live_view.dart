import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/gradient_progress_bar.dart';
import '../bloc/battle_session_bloc.dart';
import '../bloc/battle_session_event.dart';
import '../bloc/battle_session_state.dart';
import '../models/battle_models.dart';
import 'player_avatar.dart';

class LiveBattleView extends StatelessWidget {
  final BattleSessionState state;
  final BattleRoomModel room;

  const LiveBattleView({
    super.key,
    required this.state,
    required this.room,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final qIndex = room.currentQuestionIndex;
    if (qIndex < 0 || qIndex >= room.questions.length) {
      return const Center(child: CircularProgressIndicator());
    }
    final question = room.questions[qIndex];
    final myAnswers = state.isHost ? room.hostAnswers : room.guestAnswers;
    final myAnswer = myAnswers[qIndex];
    final isLocked = state.hasAnsweredCurrent || state.questionSecondsLeft <= 0;

    final timerProgress = room.questionTimeLimitSeconds == 0
        ? 0.0
        : (state.questionSecondsLeft / room.questionTimeLimitSeconds)
            .clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ScoreBadge(
                    name: room.hostName,
                    photoUrl: room.hostPhotoUrl,
                    score: room.hostScore,
                    isMe: state.isHost,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  child: Text(
                    'VS',
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.tertiaryLight,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: ScoreBadge(
                    name: room.guestName ?? LocaleKeys.opponent.tr(),
                    photoUrl: room.guestPhotoUrl ?? '',
                    score: room.guestScore,
                    isMe: !state.isHost,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          // Question Number & Synchronized Timer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  LocaleKeys.questionProgress.tr(
                    namedArgs: {
                      'current': '${qIndex + 1}',
                      'total': '${room.questions.length}',
                    },
                  ),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              AppBadge(
                label: room.scoringMode.label,
                backgroundColor: (room.scoringMode == BattleScoringMode.steal
                        ? AppColors.tertiary
                        : AppColors.primaryLight)
                    .withValues(alpha: 0.16),
                textColor: room.scoringMode == BattleScoringMode.steal
                    ? AppColors.tertiary
                    : AppColors.primaryLight,
                borderColor: (room.scoringMode == BattleScoringMode.steal
                        ? AppColors.tertiary
                        : AppColors.primaryLight)
                    .withValues(alpha: 0.4),
              ),
              SizedBox(width: 8.w),
              AppBadge(
                label: state.questionSecondsLeft > 0
                    ? LocaleKeys.questionTimer.tr(
                        namedArgs: {'seconds': '${state.questionSecondsLeft}'},
                      )
                    : LocaleKeys.timeUp.tr(),
                backgroundColor: (state.questionSecondsLeft <= 5
                        ? AppColors.error
                        : AppColors.primary)
                    .withValues(alpha: 0.18),
                textColor: state.questionSecondsLeft <= 5
                    ? AppColors.error
                    : AppColors.primaryLight,
                borderColor: (state.questionSecondsLeft <= 5
                        ? AppColors.error
                        : AppColors.primaryLight)
                    .withValues(alpha: 0.4),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          GradientProgressBar(
            progress: timerProgress,
            height: 6.h,
            colors: state.questionSecondsLeft <= 5
                ? const [AppColors.error, AppColors.tertiaryLight]
                : const [AppColors.primaryLight, AppColors.secondaryLight],
          ),
          SizedBox(height: 16.h),
          // Question Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius.r),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            ),
            child: Text(
              question.question,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          SizedBox(height: 14.h),
          // Options
          ...question.options.asMap().entries.map((entry) {
            final idx = entry.key;
            final optionText = entry.value;
            final isSelected = myAnswer?.selectedOptionIndex == idx;
            final isCorrectOption = question.correctOptionIndex == idx;

            Color borderColor = AppColors.border.withValues(alpha: 0.7);
            Color bgColor = AppColors.surfaceCard;
            if (isLocked) {
              if (isSelected && isCorrectOption) {
                borderColor = AppColors.success;
                bgColor = AppColors.success.withValues(alpha: 0.16);
              } else if (isSelected && !isCorrectOption) {
                borderColor = AppColors.error;
                bgColor = AppColors.error.withValues(alpha: 0.16);
              } else if (isCorrectOption) {
                borderColor = AppColors.success.withValues(alpha: 0.5);
              }
            }

            return Container(
              margin: EdgeInsets.only(bottom: 10.h),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isLocked
                      ? null
                      : () => context
                          .read<BattleSessionBloc>()
                          .add(BattleOptionSelected(idx)),
                  borderRadius: BorderRadius.circular(14.r),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 14.h,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: borderColor, width: 1.3),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            optionText,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (isLocked && isSelected)
                          Icon(
                            isCorrectOption
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: isCorrectOption
                                ? AppColors.success
                                : AppColors.error,
                            size: 20.sp,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          SizedBox(height: 8.h),
          Center(
            child: Text(
              state.hasOpponentAnsweredCurrent
                  ? LocaleKeys.opponentAnswered.tr()
                  : (state.hasAnsweredCurrent
                      ? LocaleKeys.waitingForOpponent.tr()
                      : LocaleKeys.yourTurn.tr()),
              style: textTheme.labelMedium?.copyWith(
                color: state.hasOpponentAnsweredCurrent
                    ? AppColors.secondaryLight
                    : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScoreBadge extends StatelessWidget {
  final String name;
  final String photoUrl;
  final int score;
  final bool isMe;
  final bool alignEnd;

  const ScoreBadge({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.score,
    required this.isMe,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = PlayerAvatar(name: name, photoUrl: photoUrl, radius: 18.r);
    final info = Expanded(
      child: Column(
        crossAxisAlignment:
            alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            isMe ? '$name (${LocaleKeys.you.tr()})' : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            LocaleKeys.pointsShort.tr(namedArgs: {'score': '$score'}),
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryLight,
            ),
          ),
        ],
      ),
    );

    return Row(
      children: alignEnd
          ? [info, SizedBox(width: 8.w), avatar]
          : [avatar, SizedBox(width: 8.w), info],
    );
  }
}
