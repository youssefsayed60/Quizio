import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:uuid/uuid.dart';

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
import '../../data/models/revision_question_model.dart';
import '../../domain/repositories/quiz_repository.dart';

class RevisionListScreen extends StatefulWidget {
  const RevisionListScreen({super.key});

  @override
  State<RevisionListScreen> createState() => _RevisionListScreenState();
}

class _RevisionListScreenState extends State<RevisionListScreen> {
  final QuizRepository _repository = getIt<QuizRepository>();
  List<RevisionQuestionModel> _items = const [];
  String _selectedTopic = 'All';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final items = await _repository.getRevisionList();
    if (mounted) {
      setState(() {
        _items = items;
        _isLoading = false;
      });
    }
  }

  List<String> get _topics {
    final set = <String>{'All'};
    for (final item in _items) {
      if (item.academicTopic.isNotEmpty) set.add(item.academicTopic);
    }
    return set.toList();
  }

  List<RevisionQuestionModel> get _filteredItems {
    if (_selectedTopic == 'All') return _items;
    return _items.where((i) => i.academicTopic == _selectedTopic).toList();
  }

  void _practiceRevisionQuiz() {
    final source = _filteredItems;
    if (source.isEmpty) return;

    final questions = source
        .map(
          (item) => QuizQuestionModel(
            id: item.questionId,
            type: item.questionType,
            question: item.question,
            options: item.options,
            correctOptionIndex: item.correctOptionIndex,
            correctAnswer: item.correctAnswer,
            explanation: item.explanation,
            topicTag: item.academicTopic,
            difficulty: item.difficulty,
          ),
        )
        .toList();

    final quizId = const Uuid().v4();
    final quiz = GeneratedQuizModel(
      id: quizId,
      seriesId: quizId,
      userId: source.first.userId,
      title: _selectedTopic == 'All'
          ? LocaleKeys.quizRevisionDrill.tr()
          : LocaleKeys.quizRevisionTopic.tr(
              namedArgs: {'topic': _selectedTopic},
            ),
      knowledgeDomain: _selectedTopic == 'All'
          ? source.first.knowledgeDomain
          : _selectedTopic,
      sourceFileName: 'Revision List (${questions.length.trNum(context)} Qs)',
      sourceFileSizeBytes: 0,
      sourceUnitCount: 1,
      config: QuizConfigModel(
        subjectTitle: LocaleKeys.quizRevisionDrill.tr(),
        knowledgeDomain: source.first.knowledgeDomain,
        questionCount: questions.length,
        difficulty: source.first.difficulty,
      ),
      questions: questions,
      creditsConsumed: 0,
      createdAt: DateTime.now(),
    );

    AppRouter.goToQuiz(context, quiz: quiz);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.quizRevisionList.tr(),
              showBackButton: true,
              onBackTap: Navigator.of(context).maybePop,
              actions: [
                if (filtered.isNotEmpty)
                  TextButton.icon(
                    onPressed: _practiceRevisionQuiz,
                    icon: Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.primaryLight,
                      size: 18.sp,
                    ),
                    label: Text(
                      LocaleKeys.quizPractice.tr(),
                      style: TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: _isLoading
                  ? const QuizCardShimmerList(itemCount: 5)
                  : _items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bookmark_border_rounded,
                              size: 48.sp,
                              color: AppColors.textMuted,
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              LocaleKeys.quizNoRevisionQuestions.tr(),
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15.5.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              LocaleKeys.quizNoRevisionQuestionsDesc.tr(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(
                            horizontal: AppConstants.horizontalPadding.w,
                            vertical: 8.h,
                          ),
                          child: Row(
                            children: _topics.map((topic) {
                              final selected = _selectedTopic == topic;
                              return Padding(
                                padding: EdgeInsets.only(right: 8.w),
                                child: ChoiceChip(
                                  label: Text(topic.trNum(context)),
                                  selected: selected,
                                  onSelected: (_) =>
                                      setState(() => _selectedTopic = topic),
                                  backgroundColor: AppColors.surfaceCard,
                                  selectedColor: AppColors.primary.withValues(
                                    alpha: 0.25,
                                  ),
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? AppColors.primaryLight
                                        : AppColors.textSecondary,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: selected
                                        ? AppColors.primaryLight
                                        : AppColors.border,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                              AppConstants.horizontalPadding.w,
                              6.h,
                              AppConstants.horizontalPadding.w,
                              24.h,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return Padding(
                                padding: EdgeInsets.only(bottom: 12.h),
                                child: Container(
                                  padding: EdgeInsets.all(15.w),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceCard,
                                    borderRadius: BorderRadius.circular(18.r),
                                    border: Border.all(
                                      color: AppColors.border.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10.w,
                                              vertical: 4.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              item.academicTopic.trNum(context),
                                              style: TextStyle(
                                                color: AppColors.primaryLight,
                                                fontSize: 10.5.sp,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            icon: Icon(
                                              Icons.delete_outline_rounded,
                                              color: AppColors.textMuted,
                                              size: 20.sp,
                                            ),
                                            onPressed: () async {
                                              await _repository
                                                  .removeFromRevisionList(
                                                    item.questionId,
                                                  );
                                              _load();
                                            },
                                          ),
                                        ],
                                      ),
                                      Text(
                                        item.question.trNum(context),
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 14.5.sp,
                                          fontWeight: FontWeight.w700,
                                          height: 1.35,
                                        ),
                                      ),
                                      SizedBox(height: 10.h),
                                      Container(
                                        width: double.infinity,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12.w,
                                          vertical: 8.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10.r,
                                          ),
                                          border: Border.all(
                                            color: AppColors.success.withValues(
                                              alpha: 0.35,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          LocaleKeys.quizCorrectAnswerLabel.tr(
                                            namedArgs: {
                                              'answer': item.correctAnswer
                                                  .trNum(context),
                                            },
                                          ),
                                          style: TextStyle(
                                            color: AppColors.success,
                                            fontSize: 12.5.sp,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (item.explanation.isNotEmpty) ...[
                                        SizedBox(height: 8.h),
                                        Text(
                                          item.explanation.trNum(context),
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12.sp,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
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
