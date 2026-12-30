import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../data/models/quiz_session_config.dart';
import '../domain/repositories/quiz_repository.dart';
import '../presentation/bloc/quiz_session_bloc.dart';
import '../presentation/bloc/quiz_session_event.dart';
import '../presentation/bloc/quiz_session_state.dart';
import '../presentation/screens/all_generated_quizzes_screen.dart';
import '../presentation/widgets/quiz_active_view.dart';
import '../presentation/widgets/quiz_results_view.dart';
import '../presentation/widgets/quiz_setup_view.dart';

class QuizScreen extends StatelessWidget {
  final GeneratedQuizModel? quiz;
  final QuizSessionConfig? initialConfig;
  final int attemptNumber;

  const QuizScreen({
    super.key,
    this.quiz,
    this.initialConfig,
    this.attemptNumber = 1,
  });

  @override
  Widget build(BuildContext context) {
    if (quiz == null) {
      return const _QuizHubScreen();
    }

    return BlocProvider<QuizSessionBloc>(
      create: (_) => QuizSessionBloc(
        repository: getIt<QuizRepository>(),
        quiz: quiz!,
        initialConfig: initialConfig,
        attemptNumber: attemptNumber,
      )..add(QuizSessionInitialized(initialConfig: initialConfig)),
      child: const _QuizFlowView(),
    );
  }
}

class _QuizFlowView extends StatelessWidget {
  const _QuizFlowView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<QuizSessionBloc, QuizSessionState>(
      listenWhen: (prev, curr) => prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
          AppSnackBar.showError(context, state.errorMessage!);
          context.read<QuizSessionBloc>().add(const ClearQuizSessionError());
        }
      },
      builder: (context, state) {
        switch (state.phase) {
          case QuizSessionPhase.setup:
            return QuizSetupView(state: state);
          case QuizSessionPhase.active:
            return QuizActiveView(state: state);
          case QuizSessionPhase.completing:
          case QuizSessionPhase.completed:
            return QuizResultsView(
              state: state,
              isCalculating: state.phase == QuizSessionPhase.completing,
            );
          case QuizSessionPhase.regenerating:
            return QuizPhaseShimmerView(
              appBarTitle: LocaleKeys.quizGeneratingRetry.tr(),
              title: LocaleKeys.quizCraftingFreshQuestions.tr(),
              subtitle: LocaleKeys.quizGeneratingNewQuestionsDesc.tr(),
              icon: Icons.auto_awesome_rounded,
            );
        }
      },
    );
  }
}

class _QuizHubScreen extends StatefulWidget {
  const _QuizHubScreen();

  @override
  State<_QuizHubScreen> createState() => _QuizHubScreenState();
}

class _QuizHubScreenState extends State<_QuizHubScreen> {
  static const int _maxPreviewQuizzes = 5;

  final QuizRepository _repository = getIt<QuizRepository>();
  List<GeneratedQuizModel> _savedQuizzes = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _isLoading = true);
    final quizzes = await _repository.getSavedQuizzes(limit: 100);
    if (mounted) {
      setState(() {
        _savedQuizzes = quizzes;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMoreThanFive = _savedQuizzes.length > _maxPreviewQuizzes;
    final previewQuizzes = _savedQuizzes
        .take(_maxPreviewQuizzes)
        .toList(growable: false);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.quizQuizzesAndPractice.tr(),
              onBackTap: Navigator.of(context).maybePop,
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadSaved,
                color: AppColors.primaryLight,
                backgroundColor: AppColors.surface,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Quick Upload / Library & Generate CTA
                      Container(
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
                                alpha: AppColors.isDark ? 0.35 : 0.15,
                              ),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Colors.amberAccent,
                                    size: 13.sp,
                                  ),
                                  SizedBox(width: 5.w),
                                  Text(
                                    LocaleKeys.quizAiQuizEngine.tr(),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              LocaleKeys.quizGenerateNewQuizTitle.tr(),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              LocaleKeys.quizGenerateNewQuizSubtitle.tr(),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12.5.sp,
                                height: 1.35,
                              ),
                            ),
                            SizedBox(height: 16.h),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      await AppRouter.goToUpload(
                                        context,
                                        showBackButton: true,
                                      );
                                      _loadSaved();
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: AppColors.primary,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 12.h,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.upload_file_rounded,
                                      size: 18.sp,
                                    ),
                                    label: Text(
                                      LocaleKeys.quizUploadNew.tr(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final selected =
                                          await AppRouter.goToLibrarySelection(
                                            context,
                                          );
                                      if (selected != null &&
                                          selected.isNotEmpty &&
                                          context.mounted) {
                                        await AppRouter.goToUpload(
                                          context,
                                          showBackButton: true,
                                          initialLibraryMaterials: selected,
                                        );
                                        _loadSaved();
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.14,
                                      ),
                                      foregroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 12.h,
                                      ),
                                      side: BorderSide(
                                        color: Colors.white.withValues(
                                          alpha: 0.55,
                                        ),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.folder_copy_outlined,
                                      size: 18.sp,
                                    ),
                                    label: Text(
                                      LocaleKeys.quizFromLibrary.tr(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),

                      Row(
                        children: [
                          Expanded(
                            child: _HubQuickTile(
                              icon: Icons.history_rounded,
                              color: AppColors.primaryLight,
                              title: LocaleKeys.quizLearningHistory.tr(),
                              subtitle: LocaleKeys.quizCompareAttempts.tr(),
                              onTap: () => AppRouter.goToQuizHistory(context),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: _HubQuickTile(
                              icon: Icons.bookmark_added_outlined,
                              color: AppColors.tertiaryLight,
                              title: LocaleKeys.quizRevisionList.tr(),
                              subtitle: LocaleKeys.quizDrillMistakes.tr(),
                              onTap: () => AppRouter.goToRevisionList(context),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 22.h),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              LocaleKeys.quizYourGeneratedQuizzes.tr(),
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!_isLoading && hasMoreThanFive)
                            TextButton.icon(
                              onPressed: () async {
                                await AppRouter.goToAllGeneratedQuizzes(
                                  context,
                                );
                                _loadSaved();
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                              ),
                              icon: Text(
                                LocaleKeys.quizSeeAllCount.tr(
                                  namedArgs: {
                                    'count': _savedQuizzes.length.trNum(
                                      context,
                                    ),
                                  },
                                ),
                                style: TextStyle(
                                  color: AppColors.primaryLight,
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              label: Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: AppColors.primaryLight,
                                size: 13.sp,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 10.h),

                      if (_isLoading)
                        const QuizCardShimmerList(
                          itemCount: 4,
                          shrinkWrap: true,
                        )
                      else if (_savedQuizzes.isEmpty)
                        Container(
                          padding: EdgeInsets.all(22.w),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceCard,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.quiz_outlined,
                                color: AppColors.textMuted,
                                size: 36.sp,
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                LocaleKeys.quizNoQuizzesYet.tr(),
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                LocaleKeys.quizNoQuizzesSubtitle.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5.sp,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        ...previewQuizzes.map(
                          (q) => Padding(
                            padding: EdgeInsets.only(bottom: 10.h),
                            child: GeneratedQuizListCard(
                              quiz: q,
                              onTap: () => AppRouter.goToQuiz(context, quiz: q),
                            ),
                          ),
                        ),
                        if (hasMoreThanFive) ...[
                          SizedBox(height: 4.h),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await AppRouter.goToAllGeneratedQuizzes(context);
                              _loadSaved();
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surfaceCard,
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              side: BorderSide(
                                color: AppColors.primaryLight.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            icon: Icon(
                              Icons.grid_view_rounded,
                              color: AppColors.primaryLight,
                              size: 18.sp,
                            ),
                            label: Text(
                              LocaleKeys.quizSeeAllGenerated.tr(
                                namedArgs: {
                                  'count': _savedQuizzes.length.trNum(context),
                                },
                              ),
                              style: TextStyle(
                                color: AppColors.primaryLight,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubQuickTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HubQuickTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(icon, color: color, size: 19.sp),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
