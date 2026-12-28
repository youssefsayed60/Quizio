import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../domain/repositories/quiz_repository.dart';

class AllGeneratedQuizzesScreen extends StatefulWidget {
  const AllGeneratedQuizzesScreen({super.key});

  @override
  State<AllGeneratedQuizzesScreen> createState() =>
      _AllGeneratedQuizzesScreenState();
}

class _AllGeneratedQuizzesScreenState extends State<AllGeneratedQuizzesScreen> {
  final QuizRepository _repository = getIt<QuizRepository>();
  final TextEditingController _searchController = TextEditingController();

  List<GeneratedQuizModel> _quizzes = const [];
  String _searchQuery = '';
  QuizDifficulty? _selectedDifficulty;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadQuizzes() async {
    setState(() => _isLoading = true);
    final quizzes = await _repository.getSavedQuizzes(limit: 200);
    if (mounted) {
      setState(() {
        _quizzes = quizzes;
        _isLoading = false;
      });
    }
  }

  List<GeneratedQuizModel> get _filteredQuizzes {
    final q = _searchQuery.trim().toLowerCase();
    return _quizzes.where((quiz) {
      final matchesQuery =
          q.isEmpty ||
          quiz.title.toLowerCase().contains(q) ||
          quiz.knowledgeDomain.toLowerCase().contains(q);
      final matchesDifficulty =
          _selectedDifficulty == null ||
          quiz.config.difficulty == _selectedDifficulty;
      return matchesQuery && matchesDifficulty;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredQuizzes;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.quizAllGeneratedQuizzes.tr(),
              showBackButton: true,
              onBackTap: Navigator.of(context).maybePop,
            ),
            Expanded(
              child: _isLoading
                  ? const QuizCardShimmerList(itemCount: 6)
                  : Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppConstants.horizontalPadding.w,
                            12.h,
                            AppConstants.horizontalPadding.w,
                            8.h,
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 2.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceCard,
                                  borderRadius: BorderRadius.circular(16.r),
                                  border: Border.all(
                                    color: AppColors.border.withValues(
                                      alpha: 0.6,
                                    ),
                                  ),
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (v) =>
                                      setState(() => _searchQuery = v),
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 14.sp,
                                  ),
                                  decoration: InputDecoration(
                                    filled: false,
                                    hintText: LocaleKeys.quizSearchQuizzesHint
                                        .tr(),
                                    hintStyle: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13.5.sp,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      color: AppColors.textSecondary,
                                      size: 20.sp,
                                    ),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: Icon(
                                              Icons.clear_rounded,
                                              color: AppColors.textSecondary,
                                              size: 19.sp,
                                            ),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() => _searchQuery = '');
                                            },
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                ),
                              ),
                              SizedBox(height: 10.h),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _DifficultyChip(
                                      label: LocaleKeys.quizFilterAllCount.tr(
                                        namedArgs: {
                                          'count': _quizzes.length.trNum(
                                            context,
                                          ),
                                        },
                                      ),
                                      isSelected: _selectedDifficulty == null,
                                      color: AppColors.primaryLight,
                                      onTap: () => setState(
                                        () => _selectedDifficulty = null,
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    _DifficultyChip(
                                      label: LocaleKeys.quizDiffEasy.tr(),
                                      isSelected:
                                          _selectedDifficulty ==
                                          QuizDifficulty.easy,
                                      color: AppColors.success,
                                      onTap: () => setState(
                                        () => _selectedDifficulty =
                                            QuizDifficulty.easy,
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    _DifficultyChip(
                                      label: LocaleKeys.quizDiffMedium.tr(),
                                      isSelected:
                                          _selectedDifficulty ==
                                          QuizDifficulty.medium,
                                      color: AppColors.tertiaryLight,
                                      onTap: () => setState(
                                        () => _selectedDifficulty =
                                            QuizDifficulty.medium,
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    _DifficultyChip(
                                      label: LocaleKeys.quizDiffHard.tr(),
                                      isSelected:
                                          _selectedDifficulty ==
                                          QuizDifficulty.hard,
                                      color: AppColors.error,
                                      onTap: () => setState(
                                        () => _selectedDifficulty =
                                            QuizDifficulty.hard,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: filtered.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24.w),
                                    child: Text(
                                      LocaleKeys.quizNoQuizzesMatchFilter.tr(),
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13.5.sp,
                                      ),
                                    ),
                                  ),
                                )
                              : RefreshIndicator(
                                  onRefresh: _loadQuizzes,
                                  color: AppColors.primaryLight,
                                  backgroundColor: AppColors.surface,
                                  child: ListView.builder(
                                    padding: EdgeInsets.fromLTRB(
                                      AppConstants.horizontalPadding.w,
                                      6.h,
                                      AppConstants.horizontalPadding.w,
                                      24.h,
                                    ),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) {
                                      final quiz = filtered[index];
                                      return Padding(
                                        padding: EdgeInsets.only(bottom: 12.h),
                                        child: GeneratedQuizListCard(
                                          quiz: quiz,
                                          onTap: () => AppRouter.goToQuiz(
                                            context,
                                            quiz: quiz,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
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

/// Reusable modern card for displaying a generated quiz item.
class GeneratedQuizListCard extends StatelessWidget {
  final GeneratedQuizModel quiz;
  final VoidCallback onTap;

  const GeneratedQuizListCard({
    super.key,
    required this.quiz,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Container(
          padding: EdgeInsets.all(15.w),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
          ),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13.r),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.psychology_alt_rounded,
                  color: AppColors.primaryLight,
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (quiz.knowledgeDomain.isNotEmpty)
                          Flexible(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 2.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                quiz.knowledgeDomain.toUpperCase().trNum(
                                  context,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.primaryLight,
                                  fontSize: 9.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        if (quiz.knowledgeDomain.isNotEmpty)
                          SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.5.h,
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
                    SizedBox(height: 6.h),
                    Text(
                      quiz.title.trNum(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      LocaleKeys.quizQuestionsMinsSubtitle.tr(
                        namedArgs: {
                          'count': quiz.questionCount.trNum(context),
                          'mins': quiz.estimatedMinutes.trNum(context),
                        },
                      ),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 20.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _DifficultyChip({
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
