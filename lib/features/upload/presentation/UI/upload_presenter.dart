import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/bottom_navigation_bar.dart';
import '../../../library/data/models/library_material_model.dart';
import '../BLoC/upload_bloc.dart';
import '../BLoC/upload_event.dart';
import '../BLoC/upload_state.dart';
import 'helpers/upload_helpers.dart';
import 'widgets/drop_zone_card.dart';
import 'widgets/generate_quiz_button.dart';
import 'widgets/quiz_config_card.dart';
import 'widgets/uploaded_document_card.dart';

class UploadPresenter extends StatelessWidget {
  final bool showBackButton;
  final int? currentNavIndex;
  final UploadBloc? bloc;
  final List<LibraryMaterialModel>? initialLibraryMaterials;

  const UploadPresenter({
    super.key,
    this.showBackButton = true,
    this.currentNavIndex,
    this.bloc,
    this.initialLibraryMaterials,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<UploadBloc>(
      create: (_) {
        final created = bloc ?? getIt<UploadBloc>();
        if (initialLibraryMaterials != null &&
            initialLibraryMaterials!.isNotEmpty) {
          created.add(
            LoadLibraryMaterialsRequested(
              materials: initialLibraryMaterials!,
              append: false,
            ),
          );
        }
        return created;
      },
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
            const SnackBar(
              content: Text('Quiz Generated Successfully!'),
              backgroundColor: AppColors.primaryLight,
            ),
          );
          AppRouter.goToQuiz(
            context,
            quiz: state.generatedQuiz,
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
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropZoneCard(
                                  isBusy: state.isBusy,
                                  progress: state.progress,
                                  activeStage: state.activeStage,
                                  onSourceSelected: (source) => bloc.add(
                                    PickDocumentRequested(
                                      source: source,
                                      append: true,
                                    ),
                                  ),
                                ),
                              ],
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
                                documents: state.documents,
                                config: state.config,
                                isSuggesting: state.isSuggestingMetadata,
                                isAddingFiles: state.isParsingDocument,
                                titleController: _titleController,
                                onTitleChanged: (val) =>
                                    bloc.add(SubjectTitleChanged(val)),
                                onDomainSelected: (domain) =>
                                    bloc.add(KnowledgeDomainSelected(domain)),
                                onAddCustomDomain: () =>
                                    UploadHelpers.showAddCustomDomainDialog(
                                  context,
                                  bloc,
                                ),
                                onAddMoreFilesTap: (source) => bloc.add(
                                  PickDocumentRequested(
                                    source: source,
                                    append: true,
                                  ),
                                ),
                                onReplaceTap: (source, doc) => bloc.add(
                                  ReplaceDocumentRequested(
                                    documentId: doc.id,
                                    source: source,
                                  ),
                                ),
                                onRemoveTap: (doc) => bloc.add(
                                  RemoveDocumentRequested(documentId: doc.id),
                                ),
                                onPreviewTap: (doc) =>
                                    UploadHelpers.openDocument(context, doc),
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
              AppRouter.goHome(context, initialTabIndex: index);
            },
          ),
        );
      },
    );
  }
}
