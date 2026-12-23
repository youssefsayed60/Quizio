import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../../upload/data/models/quiz_config_model.dart';
import '../../../core/theme/app_colors.dart';

class QuizScreen extends StatelessWidget {
  final GeneratedQuizModel? quiz;

  const QuizScreen({
    super.key,
    this.quiz,
  });

  @override
  Widget build(BuildContext context) {
    if (quiz == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Quiz'),
          backgroundColor: AppColors.surfaceCard,
        ),
        body: const Center(
          child: Text('No quiz data available'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(quiz!.title),
        backgroundColor: AppColors.surfaceCard,
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(16.w),
        itemCount: quiz!.questions.length,
        itemBuilder: (context, index) {
          final question = quiz!.questions[index];
          return _QuestionCard(
            question: question,
            index: index + 1,
          );
        },
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final QuizQuestionModel question;
  final int index;

  const _QuestionCard({
    required this.question,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 16.h),
      color: AppColors.surfaceCard,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question $index',
              style: TextStyle(
                fontSize: 12.sp,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              question.question,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 12.h),
            if (question.options.isNotEmpty) ...[
              ...question.options.asMap().entries.map((entry) {
                final optionIndex = entry.key;
                final option = entry.value;
                final isCorrect = optionIndex == question.correctOptionIndex;
                return Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: isCorrect
                        ? AppColors.primary.withValues(alpha: 0.2)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: isCorrect
                          ? AppColors.primaryLight
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24.w,
                        height: 24.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCorrect
                              ? AppColors.primaryLight
                              : AppColors.textSecondary.withValues(alpha: 0.3),
                        ),
                        child: Center(
                          child: Text(
                            String.fromCharCode(65 + optionIndex),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          option,
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isCorrect)
                        Icon(
                          Icons.check_circle,
                          color: AppColors.primaryLight,
                          size: 20.sp,
                        ),
                    ],
                  ),
                );
              }),
            ] else if (question.type == QuizQuestionType.fillInBlank) ...[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.primaryLight),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.edit,
                      color: AppColors.primaryLight,
                      size: 20.sp,
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      'Answer: ${question.correctAnswer}',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (question.explanation.isNotEmpty) ...[
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: AppColors.primaryLight,
                      size: 18.sp,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        question.explanation,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
