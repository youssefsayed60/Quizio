import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../data/models/quiz_session_config.dart';
import '../domain/repositories/quiz_repository.dart';
import '../presentation/bloc/quiz_session_bloc.dart';
import '../presentation/bloc/quiz_session_event.dart';
import '../presentation/bloc/quiz_session_state.dart';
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
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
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
            return const _LoadingPhaseScreen(
              message: 'Evaluating answers & saving your learning history...',
            );
          case QuizSessionPhase.completed:
            return QuizResultsView(state: state);
          case QuizSessionPhase.regenerating:
            return const _LoadingPhaseScreen(
              message: 'Generating new questions from your source material...',
            );
        }
      },
    );
  }
}

class _LoadingPhaseScreen extends StatelessWidget {
  final String message;

  const _LoadingPhaseScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(28.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primaryLight),
              SizedBox(height: 18.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizHubScreen extends StatefulWidget {
  const _QuizHubScreen();

  @override
  State<_QuizHubScreen> createState() => _QuizHubScreenState();
}

class _QuizHubScreenState extends State<_QuizHubScreen> {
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
    final quizzes = await _repository.getSavedQuizzes();
    if (mounted) {
      setState(() {
        _savedQuizzes = quizzes;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: buildQuizioAppBar(
        context,
        title: 'Quizzes & Practice',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Quick Upload & Generate CTA
              Container(
                padding: EdgeInsets.all(18.w),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generate a New AI Quiz',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      'Upload PDF, PPTX, DOCX, or images to create an interactive timed quiz.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12.5.sp,
                      ),
                    ),
                    SizedBox(height: 14.h),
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
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: Icon(Icons.upload_file_rounded, size: 18.sp),
                            label: Text(
                              'Upload New',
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
                                  await AppRouter.goToLibrarySelection(context);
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
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.14),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 12.h,
                              ),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: Icon(Icons.folder_copy_outlined, size: 18.sp),
                            label: Text(
                              'From Library',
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
                      title: 'Learning History',
                      subtitle: 'Compare attempts',
                      onTap: () => AppRouter.goToQuizHistory(context),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _HubQuickTile(
                      icon: Icons.bookmark_added_outlined,
                      color: AppColors.tertiaryLight,
                      title: 'Revision List',
                      subtitle: 'Drill mistakes',
                      onTap: () => AppRouter.goToRevisionList(context),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),

              Text(
                'Your Generated Quizzes',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 10.h),
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      color: AppColors.primaryLight,
                    ),
                  ),
                )
              else if (_savedQuizzes.isEmpty)
                Container(
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    'No quizzes generated yet. Tap "Upload Study Material" above to create your first quiz.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.sp,
                    ),
                  ),
                )
              else
                ..._savedQuizzes.map(
                  (q) => Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: InkWell(
                      onTap: () => AppRouter.goToQuiz(context, quiz: q),
                      borderRadius: BorderRadius.circular(16.r),
                      child: Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    q.title,
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    '${q.questionCount} Questions • ${q.config.difficulty.value.toUpperCase()} • ${q.knowledgeDomain}',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11.5.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppColors.primaryLight,
                              size: 30.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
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
