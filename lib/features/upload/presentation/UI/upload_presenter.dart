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
import '../../../../core/widgets/app_snackbar.dart';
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
  final bool forBattle;
  final VoidCallback? onQuizGenerated;

  const UploadPresenter({
    super.key,
    this.showBackButton = true,
    this.currentNavIndex,
    this.bloc,
    this.initialLibraryMaterials,
    this.forBattle = false,
    this.onQuizGenerated,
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
        forBattle: forBattle,
        onQuizGenerated: onQuizGenerated,
      ),
    );
  }
}

class _UploadPresenterBody extends StatefulWidget {
  final bool showBackButton;
  final int? currentNavIndex;
  final bool forBattle;
  final VoidCallback? onQuizGenerated;

  const _UploadPresenterBody({
    required this.showBackButton,
    this.currentNavIndex,
    required this.forBattle,
    this.onQuizGenerated,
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

  Future<void> _pickFromLibrary(BuildContext context, UploadBloc bloc) async {
    final selected = await AppRouter.goToLibrarySelection(context);
    if (selected != null && selected.isNotEmpty && context.mounted) {
      bloc.add(
        LoadLibraryMaterialsRequested(materials: selected, append: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UploadBloc, UploadState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status || prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (state.status == UploadStatus.quizGenerated &&
            state.generatedQuiz != null) {
          AppSnackBar.showSuccess(
            context,
            LocaleKeys.uploadQuizGeneratedSuccess.tr(),
          );
          AppRouter.goToQuiz(context, quiz: state.generatedQuiz);
        }

        if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
          AppSnackBar.showError(context, state.errorMessage!);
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
                  title: state.hasDocument
                      ? LocaleKeys.uploadQuizConfigHeader.tr()
                      : LocaleKeys.uploadAdd.tr(),
                  onBackTap: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: !state.hasDocument
                      ? (state.isParsingDocument
                            ? _UploadParsingShimmerState(
                                stageLabel: UploadHelpers.describeStage(
                                  state.activeStage,
                                ),
                                progress: state.progress,
                              )
                            : SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  AppConstants.horizontalPadding.w,
                                  18.h,
                                  AppConstants.horizontalPadding.w,
                                  24.h,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Hero Section
                                    Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 20.w,
                                        vertical: 24.h,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            AppColors.primary.withValues(
                                              alpha: 0.15,
                                            ),
                                            AppColors.secondary.withValues(
                                              alpha: 0.1,
                                            ),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          24.r,
                                        ),
                                        border: Border.all(
                                          color: AppColors.primaryLight
                                              .withValues(alpha: 0.3),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Icon Badge
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12.w,
                                              vertical: 6.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColors.primaryLight
                                                    .withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.auto_awesome_rounded,
                                                  color: AppColors.primaryLight,
                                                  size: 14.sp,
                                                ),
                                                SizedBox(width: 8.w),
                                                Text(
                                                  LocaleKeys.aiPowered.tr(),
                                                  style: TextStyle(
                                                    color:
                                                        AppColors.primaryLight,
                                                    fontSize: 11.sp,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.8,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(height: 20.h),
                                          // Main Title
                                          Text(
                                            LocaleKeys.uploadTransformNotesTitle
                                                .tr(),
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 26.sp,
                                              fontWeight: FontWeight.w800,
                                              height: 1.15,
                                            ),
                                          ),
                                          SizedBox(height: 8.h),
                                          Text(
                                            LocaleKeys
                                                .uploadTransformNotesSubtitle
                                                .tr(),
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 26.sp,
                                              fontWeight: FontWeight.w800,
                                              height: 1.15,
                                            ),
                                          ),
                                          SizedBox(height: 16.h),
                                          // Description
                                          Text(
                                            LocaleKeys.uploadHeroDescription
                                                .tr(),
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 13.5.sp,
                                              height: 1.5,
                                            ),
                                          ),
                                          SizedBox(height: 20.h),
                                          // Feature Pills
                                          Wrap(
                                            spacing: 8.w,
                                            runSpacing: 8.h,
                                            children: [
                                              _FeatureChip(
                                                icon: Icons.timer_outlined,
                                                label: LocaleKeys
                                                    .uploadFeatureTimedQuizzes
                                                    .tr(),
                                              ),
                                              _FeatureChip(
                                                icon: Icons.psychology_outlined,
                                                label: LocaleKeys
                                                    .uploadFeatureSmartQuestions
                                                    .tr(),
                                              ),
                                              _FeatureChip(
                                                icon: Icons.school_outlined,
                                                label: LocaleKeys
                                                    .uploadFeatureAdaptiveDifficulty
                                                    .tr(),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 24.h),
                                    // Upload Section
                                    Center(
                                      child: DropZoneCard(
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
                                    ),
                                  ],
                                ),
                              ))
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            AppConstants.horizontalPadding.w,
                            10.h,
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
                                onPublicToggled: (isPublic) =>
                                    bloc.add(QuizPublicToggled(isPublic)),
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

class _UploadParsingShimmerState extends StatelessWidget {
  final String stageLabel;
  final double progress;

  const _UploadParsingShimmerState({
    required this.stageLabel,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.primaryLight,
                      size: 18.sp,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        stageLabel.isNotEmpty
                            ? stageLabel
                            : LocaleKeys.uploadStagePreparing.tr(),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${((progress * 100).round()).trNum(context)}%',
                      style: TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress > 0 ? progress : null,
                    minHeight: 6.h,
                    backgroundColor: AppColors.surface,
                    color: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          AppShimmer(
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(height: 58.h, borderRadius: 14),
                      SizedBox(height: 14.h),
                      ShimmerBox(width: 140.w, height: 14.h, borderRadius: 6),
                      SizedBox(height: 8.h),
                      ShimmerBox(height: 44.h, borderRadius: 12),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          ShimmerBox(
                            width: 80.w,
                            height: 28.h,
                            borderRadius: 999,
                          ),
                          SizedBox(width: 8.w),
                          ShimmerBox(
                            width: 96.w,
                            height: 28.h,
                            borderRadius: 999,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 160.w, height: 16.h, borderRadius: 6),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          Expanded(
                            child: ShimmerBox(height: 40.h, borderRadius: 10),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ShimmerBox(height: 40.h, borderRadius: 10),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ShimmerBox(height: 40.h, borderRadius: 10),
                          ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      ShimmerBox(height: 46.h, borderRadius: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadCapabilityChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _UploadCapabilityChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.sp, color: AppColors.primaryLight),
          SizedBox(width: 5.w),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.sp, color: AppColors.primaryLight),
          SizedBox(width: 6.w),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
