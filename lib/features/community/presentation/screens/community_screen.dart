import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../profile/widgets/profile_avatar_image.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../data/models/community_models.dart';
import '../bloc/community_bloc.dart';
import '../bloc/community_event.dart';
import '../bloc/community_state.dart';

class CommunityScreen extends StatelessWidget {
  final CommunityBloc? bloc;
  final bool? isSchoolHint;

  const CommunityScreen({super.key, this.bloc, this.isSchoolHint});

  @override
  Widget build(BuildContext context) {
    CommunityBloc? ancestorBloc;
    try {
      ancestorBloc = BlocProvider.of<CommunityBloc>(context, listen: false);
    } catch (_) {
      ancestorBloc = null;
    }

    if (ancestorBloc != null) {
      return _CommunityView(isSchoolHint: isSchoolHint);
    }

    return BlocProvider<CommunityBloc>(
      create: (_) =>
          (bloc ?? getIt<CommunityBloc>())..add(const CommunityStarted()),
      child: _CommunityView(isSchoolHint: isSchoolHint),
    );
  }
}

class _CommunityView extends StatefulWidget {
  final bool? isSchoolHint;

  const _CommunityView({this.isSchoolHint});

  @override
  State<_CommunityView> createState() => _CommunityViewState();
}

class _CommunityViewState extends State<_CommunityView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CommunityBloc, CommunityState>(
      builder: (context, state) {
        final bloc = context.read<CommunityBloc>();
        final isSchool =
            state.profile?.isSchool ?? widget.isSchoolHint ?? false;
        final title = isSchool
            ? LocaleKeys.communitySchoolCommunity.tr()
            : LocaleKeys.communityUniversityCommunity.tr();

        return Column(
          children: [
            AppTopBar(title: title),
            Expanded(
              child: switch (state.status) {
                CommunityStatus.initial || CommunityStatus.loading =>
                  const QuizCardShimmerList(itemCount: 5),
                CommunityStatus.error => _CommunityErrorView(
                    message: state.errorMessage ??
                        LocaleKeys.communityLoadError.tr(),
                    onRetry: () => bloc.add(const CommunityRefreshed()),
                  ),
                CommunityStatus.loaded => _buildLoadedBody(
                    context,
                    bloc,
                    state,
                    isSchool,
                  ),
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoadedBody(
    BuildContext context,
    CommunityBloc bloc,
    CommunityState state,
    bool isSchool,
  ) {
    final isArabic = context.locale.languageCode == 'ar';
    final profile = state.profile;
    final scopeLabel =
        profile?.localizedScopeLabel(isArabic: isArabic) ?? '';
    final filtered = state.filteredQuizzes;

    return RefreshIndicator(
      color: AppColors.primaryLight,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        bloc.add(const CommunityRefreshed());
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppConstants.horizontalPadding.w,
              10.h,
              AppConstants.horizontalPadding.w,
              12.h,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CommunityBannerCard(
                    isSchool: isSchool,
                    scopeLabel: scopeLabel,
                    quizzesCount: state.quizzes.length,
                    creatorsCount: state.uniqueCreatorsCount,
                  ),
                  if (!state.isProfileIncomplete && state.quizzes.isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    _SearchBar(
                      controller: _searchController,
                      query: state.searchQuery,
                      onChanged: (v) => bloc.add(CommunitySearchChanged(v)),
                      onClear: () {
                        _searchController.clear();
                        bloc.add(const CommunitySearchChanged(''));
                      },
                    ),
                    SizedBox(height: 10.h),
                    _DifficultyFilterRow(
                      totalCount: state.quizzes.length,
                      selected: state.selectedDifficulty,
                      onSelected: (diff) =>
                          bloc.add(CommunityDifficultyFilterChanged(diff)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (state.isProfileIncomplete)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyCommunityState(
                icon: Icons.account_balance_outlined,
                title: LocaleKeys.communityIncompleteProfileTitle.tr(),
                subtitle: LocaleKeys.communityIncompleteProfileSubtitle.tr(),
              ),
            )
          else if (state.quizzes.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyCommunityState(
                icon: isSchool
                    ? Icons.school_outlined
                    : Icons.account_balance_rounded,
                title: LocaleKeys.communityEmptyTitle.tr(),
                subtitle: LocaleKeys.communityEmptySubtitle.tr(),
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyCommunityState(
                icon: Icons.search_off_rounded,
                title: LocaleKeys.communityNoMatches.tr(),
                subtitle: '',
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding.w,
                4.h,
                AppConstants.horizontalPadding.w,
                24.h,
              ),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => SizedBox(height: 12.h),
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  return _CommunityQuizCard(
                    item: item,
                    onStartTap: () async {
                      await AppRouter.goToQuiz(context, quiz: item.quiz);
                      if (context.mounted) {
                        bloc.add(const CommunityRefreshed());
                      }
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _CommunityBannerCard extends StatelessWidget {
  final bool isSchool;
  final String scopeLabel;
  final int quizzesCount;
  final int creatorsCount;

  const _CommunityBannerCard({
    required this.isSchool,
    required this.scopeLabel,
    required this.quizzesCount,
    required this.creatorsCount,
  });

  @override
  Widget build(BuildContext context) {
    final title = isSchool
        ? LocaleKeys.communitySchoolCommunity.tr()
        : LocaleKeys.communityUniversityCommunity.tr();
    final subtitle = isSchool
        ? LocaleKeys.communitySubtitleSchool.tr()
        : LocaleKeys.communitySubtitleUniversity.tr();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.secondary],
        ),
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: AppColors.isDark ? 0.32 : 0.14,
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  isSchool ? Icons.school_rounded : Icons.account_balance_rounded,
                  color: Colors.white,
                  size: 21.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (scopeLabel.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_outlined,
                    color: Colors.white,
                    size: 14.sp,
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      scopeLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              _BannerStatPill(
                icon: Icons.quiz_outlined,
                label: LocaleKeys.communityQuizzesCount.tr(
                  namedArgs: {'count': quizzesCount.trNum(context)},
                ),
              ),
              _BannerStatPill(
                icon: Icons.groups_outlined,
                label: LocaleKeys.communityCreatorsCount.tr(
                  namedArgs: {'count': creatorsCount.trNum(context)},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerStatPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _BannerStatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13.sp),
          SizedBox(width: 5.w),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(color: AppColors.textPrimary, fontSize: 13.5.sp),
        decoration: InputDecoration(
          filled: false,
          hintText: LocaleKeys.communitySearchHint.tr(),
          hintStyle: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.sp,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.textSecondary,
            size: 20.sp,
          ),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear_rounded,
                    color: AppColors.textSecondary,
                    size: 18.sp,
                  ),
                  onPressed: onClear,
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}

class _DifficultyFilterRow extends StatelessWidget {
  final int totalCount;
  final QuizDifficulty? selected;
  final ValueChanged<QuizDifficulty?> onSelected;

  const _DifficultyFilterRow({
    required this.totalCount,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: LocaleKeys.quizFilterAllCount.tr(
              namedArgs: {'count': totalCount.trNum(context)},
            ),
            isSelected: selected == null,
            color: AppColors.primaryLight,
            onTap: () => onSelected(null),
          ),
          SizedBox(width: 8.w),
          _FilterChip(
            label: LocaleKeys.quizDiffEasy.tr(),
            isSelected: selected == QuizDifficulty.easy,
            color: AppColors.success,
            onTap: () => onSelected(QuizDifficulty.easy),
          ),
          SizedBox(width: 8.w),
          _FilterChip(
            label: LocaleKeys.quizDiffMedium.tr(),
            isSelected: selected == QuizDifficulty.medium,
            color: AppColors.tertiaryLight,
            onTap: () => onSelected(QuizDifficulty.medium),
          ),
          SizedBox(width: 8.w),
          _FilterChip(
            label: LocaleKeys.quizDiffHard.tr(),
            isSelected: selected == QuizDifficulty.hard,
            color: AppColors.error,
            onTap: () => onSelected(QuizDifficulty.hard),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected
                ? color
                : AppColors.border.withValues(alpha: 0.55),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : AppColors.textSecondary,
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _CommunityQuizCard extends StatelessWidget {
  final CommunityQuizItem item;
  final VoidCallback onStartTap;

  const _CommunityQuizCard({
    required this.item,
    required this.onStartTap,
  });

  @override
  Widget build(BuildContext context) {
    final quiz = item.quiz;
    final (diffLabel, diffColor) = switch (quiz.config.difficulty) {
      QuizDifficulty.easy => (
          LocaleKeys.quizDiffEasy.tr().toUpperCase(),
          AppColors.success,
        ),
      QuizDifficulty.medium => (
          LocaleKeys.quizDiffMedium.tr().toUpperCase(),
          AppColors.tertiaryLight,
        ),
      QuizDifficulty.hard => (
          LocaleKeys.quizDiffHard.tr().toUpperCase(),
          AppColors.error,
        ),
    };

    final initials = item.ownerName.trim().isNotEmpty
        ? item.ownerName.trim()[0].toUpperCase()
        : 'S';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onStartTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Owner header: photo, name, XP points & date
              Row(
                children: [
                  Container(
                    width: 38.w,
                    height: 38.w,
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryLight, AppColors.secondary],
                      ),
                    ),
                    child: ClipOval(
                      child: ProfileAvatarImage(
                        photoUrl: item.ownerPhotoUrl,
                        fallback: Container(
                          color: AppColors.surface,
                          alignment: Alignment.center,
                          child: Text(
                            initials,
                            style: TextStyle(
                              color: AppColors.primaryLight,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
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
                                item.ownerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (item.isOwnedByCurrentUser) ...[
                              SizedBox(width: 6.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7.w,
                                  vertical: 2.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  LocaleKeys.communityYouBadge.tr(),
                                  style: TextStyle(
                                    color: AppColors.primaryLight,
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          _formatRelativeDate(context, quiz.createdAt),
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tertiary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.tertiaryLight.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          color: AppColors.tertiaryLight,
                          size: 13.sp,
                        ),
                        SizedBox(width: 2.w),
                        Text(
                          LocaleKeys.communityOwnerXp.tr(
                            namedArgs: {'xp': item.ownerXp.trNum(context)},
                          ),
                          style: TextStyle(
                            color: AppColors.tertiaryLight,
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 12.h),
              Divider(
                height: 1,
                color: AppColors.border.withValues(alpha: 0.45),
              ),
              SizedBox(height: 12.h),

              // Quiz domain & difficulty badges
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: [
                  if (quiz.knowledgeDomain.trim().isNotEmpty)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        quiz.knowledgeDomain.trim().toUpperCase().trNum(
                              context,
                            ),
                        style: TextStyle(
                          color: AppColors.primaryLight,
                          fontSize: 9.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: diffColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      diffLabel,
                      style: TextStyle(
                        color: diffColor,
                        fontSize: 9.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),

              // Quiz title
              Text(
                quiz.title.trNum(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),

              if (quiz.sourceFileName.trim().isNotEmpty) ...[
                SizedBox(height: 5.h),
                Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 13.sp,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 5.w),
                    Expanded(
                      child: Text(
                        quiz.sourceFileName.trim().trNum(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              SizedBox(height: 12.h),

              // Quiz metrics + Start Session button
              Row(
                children: [
                  Expanded(
                    child: Text(
                      LocaleKeys.quizQuestionsMinsSubtitle.tr(
                        namedArgs: {
                          'count': quiz.questionCount.trNum(context),
                          'mins': quiz.estimatedMinutes.trNum(context),
                        },
                      ),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.secondary],
                      ),
                      borderRadius: BorderRadius.circular(
                        AppConstants.pillRadius,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onStartTap,
                        borderRadius: BorderRadius.circular(
                          AppConstants.pillRadius,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 8.h,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                LocaleKeys.communityStartSession.tr(),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 17.sp,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatRelativeDate(BuildContext context, DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays <= 0) return LocaleKeys.communityToday.tr();
    if (diffDays == 1) return LocaleKeys.communityYesterday.tr();
    if (diffDays < 30) {
      return LocaleKeys.communityDaysAgo.tr(
        namedArgs: {'days': diffDays.trNum(context)},
      );
    }
    return DateFormat.yMMMd(context.locale.languageCode).format(date);
  }
}

class _EmptyCommunityState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCommunityState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryLight.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(
                icon,
                size: 32.sp,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5.sp,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CommunityErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _CommunityErrorView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 40.sp,
              color: AppColors.error,
            ),
            SizedBox(height: 12.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.sp,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: onRetry,
              child: Text(LocaleKeys.retry.tr()),
            ),
          ],
        ),
      ),
    );
  }
}
