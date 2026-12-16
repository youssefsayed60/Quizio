import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/uploaded_document_model.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/bottom_navigation_bar.dart';
import '../../../quiz/screens/quiz_screen.dart';
import '../../domain/usecases/pick_and_parse_document_usecase.dart';
import '../BLoC/upload_bloc.dart';
import '../BLoC/upload_event.dart';
import '../BLoC/upload_state.dart';
import 'widgets/drop_zone_card.dart';
import 'widgets/generate_quiz_button.dart';
import 'widgets/quiz_config_card.dart';
import 'widgets/uploaded_document_card.dart';

class UploadPresenter extends StatelessWidget {
  final bool showBackButton;
  final int? currentNavIndex;
  final UploadBloc? bloc;

  const UploadPresenter({
    super.key,
    this.showBackButton = true,
    this.currentNavIndex,
    this.bloc,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<UploadBloc>(
      create: (_) => bloc ?? getIt<UploadBloc>(),
      child: _UploadPresenterBody(
        showBackButton: showBackButton,
        currentNavIndex: currentNavIndex,
      ),
    );
  }
}

class _UploadPresenterBody extends StatefulWidget {
  final bool showBackButton;
  final int? currentNavIndex;

  const _UploadPresenterBody({
    required this.showBackButton,
    this.currentNavIndex,
  });

  @override
  State<_UploadPresenterBody> createState() => _UploadPresenterBodyState();
}

class _UploadPresenterBodyState extends State<_UploadPresenterBody> {
  final TextEditingController _titleController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UploadBloc, UploadState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status || prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (state.status == UploadStatus.quizGenerated &&
            state.generatedQuiz != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Quiz Generated Successfully!'),
              backgroundColor: AppColors.primaryLight,
            ),
          );
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const QuizScreen()),
          );
        }

        if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        final bloc = context.read<UploadBloc>();

        if (state.hasDocument &&
            _titleController.text != state.config.subjectTitle) {
          _titleController.text = state.config.subjectTitle;
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                AppTopBar(
                  showBackButton: widget.showBackButton,
                  onBackTap: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: !state.hasDocument
                      ? Center(
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.symmetric(
                              horizontal: AppConstants.horizontalPadding.w,
                              vertical: 16.h,
                            ),
                            child: DropZoneCard(
                              isBusy: state.isBusy,
                              progress: state.progress,
                              activeStage: state.activeStage,
                              onTap: () => bloc.add(
                                const PickDocumentRequested(
                                  source: UploadPickSource.filePicker,
                                ),
                              ),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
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
                              UploadedDocumentCard(
                                document: state.document!,
                                config: state.config,
                                isSuggesting: state.isSuggestingMetadata,
                                titleController: _titleController,
                                onTitleChanged: (val) =>
                                    bloc.add(SubjectTitleChanged(val)),
                                onDomainSelected: (domain) =>
                                    bloc.add(KnowledgeDomainSelected(domain)),
                                onAddCustomDomain: () =>
                                    _showAddCustomDomainDialog(context, bloc),
                                onReplaceTap: () => bloc.add(
                                  const ReplaceDocumentRequested(
                                    source: UploadPickSource.filePicker,
                                  ),
                                ),
                                onRemoveTap: () =>
                                    bloc.add(const RemoveDocumentRequested()),
                                onPreviewTap: () =>
                                    _openDocument(context, state.document!),
                              ),
                              SizedBox(height: 16.h),
                              QuizConfigCard(
                                config: state.config,
                                estimatedMinutes: state.estimatedMinutes,
                                onQuestionCountChanged: (count) =>
                                    bloc.add(QuestionCountChanged(count)),
                                onDifficultyChanged: (diff) =>
                                    bloc.add(DifficultyChanged(diff)),
                                onQuestionTypeToggled: (type) =>
                                    bloc.add(QuestionTypeToggled(type)),
                              ),
                              SizedBox(height: 24.h),
                              GenerateQuizButton(
                                isEnabled: state.canGenerateQuiz,
                                isGenerating: state.isGeneratingQuiz,
                                activeStage: state.activeStage,
                                progress: state.progress,
                                onPressed: () =>
                                    bloc.add(const GenerateQuizRequested()),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: AppBottomNavigationBar(
            currentIndex: widget.currentNavIndex,
            onTap: (index) {
              Navigator.of(context).maybePop();
            },
          ),
        );
      },
    );
  }

  void _showAddCustomDomainDialog(BuildContext context, UploadBloc bloc) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          LocaleKeys.uploadCustomDomainPrompt.tr(),
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
          decoration: InputDecoration(
            hintText: LocaleKeys.uploadCustomDomainHint.tr(),
            hintStyle: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.sp,
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: BorderSide(color: AppColors.border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              LocaleKeys.cancel.tr(),
              style: TextStyle(color: AppColors.textMuted, fontSize: 13.sp),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              elevation: 0,
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                bloc.add(CustomDomainAdded(text));
              }
              Navigator.of(dialogContext).pop();
            },
            child: Text(
              LocaleKeys.uploadAdd.tr(),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDocument(
    BuildContext context,
    UploadedDocumentModel document,
  ) async {
    if (document.filePath.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The document file is not available locally.')),
      );
      return;
    }

    final uri = Uri.file(document.filePath);
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open ${document.fileName}.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}
