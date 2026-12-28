import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quizio/core/widgets/app_top_bar.dart';
import 'package:quizio/core/widgets/bottom_navigation_bar.dart';
import 'package:quizio/features/library/presentation/ui/library_presenter.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/bottom_navigation_bar.dart';
import '../../../features/library/presentation/ui/library_presenter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../arena/screens/arena_screen.dart';
import '../../community/presentation/bloc/community_bloc.dart';
import '../../community/presentation/bloc/community_event.dart';
import '../../community/presentation/screens/community_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../models/home_data_model.dart';
import '../models/recommended_quiz_model.dart';
import '../widgets/assistant_entry_card.dart';
import '../widgets/daily_missions_card.dart';
import '../widgets/flashcards_entry_card.dart';
import '../widgets/greeting_card.dart';
import '../widgets/quick_actions_section.dart';
import '../widgets/recent_activities_section.dart';
import '../widgets/recommended_quizzes_section.dart';
import '../widgets/streak_xp_card.dart';
import '../widgets/study_materials_section.dart';
import '../widgets/upcoming_reviews_card.dart';

class HomeScreen extends StatelessWidget {
  final HomeBloc? bloc;
  final int initialTabIndex;

  const HomeScreen({
    super.key,
    this.bloc,
    this.initialTabIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    final homeBloc = (bloc ?? getIt<HomeBloc>())..add(const HomeStarted());
    if (initialTabIndex != 0) {
      homeBloc.add(HomeTabChanged(initialTabIndex));
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider<HomeBloc>.value(value: homeBloc),
        BlocProvider<CommunityBloc>(
          create: (_) => getIt<CommunityBloc>()..add(const CommunityStarted()),
        ),
      ],
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeBloc, HomeState>(
      listenWhen: (prev, curr) =>
          prev.selectedTabIndex != curr.selectedTabIndex &&
          curr.selectedTabIndex == 3,
      listener: (context, state) {
        context.read<CommunityBloc>().add(const CommunityRefreshed());
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: _buildBody(context, state),
          ),
          bottomNavigationBar: AppBottomNavigationBar(
            currentIndex: state.selectedTabIndex,
            isSchool: state.data?.stats.isSchool,
            onTap: (index) => context.read<HomeBloc>().add(HomeTabChanged(index)),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, HomeState state) {
    switch (state.status) {
      case HomeStatus.initial:
      case HomeStatus.loading:
        return const HomeShimmerSkeleton();
      case HomeStatus.error:
        return Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 42.sp,
                  color: AppColors.error,
                ),
                SizedBox(height: 12.h),
                Text(
                  LocaleKeys.loadError.tr(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                SizedBox(height: 16.h),
                ElevatedButton(
                  onPressed: () =>
                      context.read<HomeBloc>().add(const HomeStarted()),
                  child: Text(LocaleKeys.retry.tr()),
                ),
              ],
            ),
          ),
        );
      case HomeStatus.loaded:
        final data = state.data;
        if (data == null) return const SizedBox.shrink();

        return IndexedStack(
          index: state.selectedTabIndex.clamp(0, 4),
          children: [
            _HomeDashboardContent(
              data: data,
              onToggleLanguage: () => _toggleLocale(context),
            ),
            const LibraryPresenter(),
            const ArenaScreen(),
            CommunityScreen(isSchoolHint: data.stats.isSchool),
            const ProfileScreen(),
          ],
        );
    }
  }

  void _toggleLocale(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    context.setLocale(Locale(isArabic ? 'en' : 'ar'));
  }
}

class _HomeDashboardContent extends StatelessWidget {
  final HomeDataModel data;
  final VoidCallback onToggleLanguage;

  const _HomeDashboardContent({
    required this.data,
    required this.onToggleLanguage,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<HomeBloc>();

    return Column(
      children: [
        const AppTopBar(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primaryLight,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              bloc.add(const HomeRefreshed());
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding.w,
                8.h,
                AppConstants.horizontalPadding.w,
                24.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GreetingCard(
                    stats: data.stats,
                    allDailyGoalsCompleted: data.allDailyGoalsCompleted,
                  ),
                  SizedBox(height: 14.h),
                  StreakXpCard(stats: data.stats),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  QuickActionsSection(
                    onActionTap: (action) => _handleQuickAction(
                      context,
                      bloc,
                      action,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  const FlashcardsEntryCard(),
                  SizedBox(height: 12.h),
                  const AssistantEntryCard(),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  DailyMissionsCard(
                    data: data,
                    onMissionActionTap: (missionId) =>
                        _handleMissionAction(context, bloc, missionId),
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  UpcomingReviewsCard(
                    reviews: data.upcomingReviews,
                    onPracticeTap: () async {
                      await AppRouter.goToRevisionList(context);
                    },
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  RecentActivitiesSection(
                    activities: data.recentActivities,
                    onViewAllTap: () async {
                      await AppRouter.goToQuizHistory(context);
                    },
                    onActivityTap: (attempt) async {
                      if (attempt.answers.isNotEmpty) {
                        await AppRouter.goToQuizReview(
                          context,
                          attempt: attempt,
                        );
                      } else {
                        await AppRouter.goToQuizHistory(context);
                      }
                    },
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  StudyMaterialsSection(
                    data: data,
                    onViewAllTap: () => bloc.add(const HomeTabChanged(1)),
                    onUploadTap: () => _handleQuickAction(
                      context,
                      bloc,
                      QuickActionType.upload,
                    ),
                    onMaterialTap: (material) {
                      final title = material.titleKey != null
                          ? material.titleKey!.tr()
                          : material.title;
                      _showSnackBar(context, title);
                    },
                  ),
                  SizedBox(height: AppConstants.sectionSpacing.h),
                  RecommendedQuizzesSection(
                    quizzes: data.recommendedQuizzes,
                    onGenerateQuizTap: () => _openQuizScreen(context, bloc),
                    onStartQuizTap: (rec) =>
                        _openRecommendedQuiz(context, bloc, rec),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleMissionAction(
    BuildContext context,
    HomeBloc bloc,
    String missionId,
  ) async {
    if (missionId == 'goal_revision_today') {
      await AppRouter.goToRevisionList(context);
      return;
    }
    await _openQuizScreen(context, bloc);
  }

  Future<void> _handleQuickAction(
    BuildContext context,
    HomeBloc bloc,
    QuickActionType action,
  ) async {
    switch (action) {
      case QuickActionType.upload:
        await AppRouter.goToUpload(context, showBackButton: true);
      case QuickActionType.generateQuiz:
        await _openQuizScreen(context, bloc);
      case QuickActionType.arena:
        bloc.add(const HomeTabChanged(2));
    }
  }

  Future<void> _openRecommendedQuiz(
    BuildContext context,
    HomeBloc bloc,
    RecommendedQuizModel recommended,
  ) async {
    await AppRouter.goToQuiz(context, quiz: recommended.quiz);
  }

  Future<void> _openQuizScreen(BuildContext context, HomeBloc bloc) async {
    await AppRouter.goToQuiz(context);
    bloc.add(const HomeRefreshed());
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.surface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

class _PlaceholderTabView extends StatelessWidget {
  final int tabIndex;
  final VoidCallback onToggleLanguage;

  const _PlaceholderTabView({
    required this.tabIndex,
    required this.onToggleLanguage,
  });

  @override
  Widget build(BuildContext context) {
    final (title, icon) = switch (tabIndex) {
      1 => (LocaleKeys.navLibrary.tr(), Icons.menu_book_rounded),
      2 => (LocaleKeys.navArena.tr(), Icons.sports_esports_rounded),
      3 => (LocaleKeys.navCommunity.tr(), Icons.groups_outlined),
      _ => (LocaleKeys.navProfile.tr(), Icons.person_outline_rounded),
    };

    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryLight.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(
                icon,
                size: 34.sp,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 8.h),
            Text(
              LocaleKeys.comingSoon.tr(namedArgs: {'feature': title}),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (tabIndex == 4) ...[
              SizedBox(height: 20.h),
              OutlinedButton.icon(
                onPressed: onToggleLanguage,
                icon: const Icon(Icons.language_rounded),
                label: Text(LocaleKeys.changeLanguage.tr()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
