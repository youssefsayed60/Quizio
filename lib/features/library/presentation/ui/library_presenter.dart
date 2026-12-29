import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/widgets/app_shimmer.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../upload/presentation/BLoC/upload_bloc.dart';
import '../../../upload/presentation/BLoC/upload_event.dart';
import '../../../upload/presentation/BLoC/upload_state.dart';
import '../../../upload/presentation/UI/widgets/drop_zone_card.dart';
import '../../data/models/library_material_model.dart';
import '../bloc/library_bloc.dart';
import '../bloc/library_event.dart';
import '../bloc/library_state.dart';
import 'helpers/library_helpers.dart';
import 'widgets/library_material_card.dart';

class LibraryPresenter extends StatelessWidget {
  final bool selectionMode;

  const LibraryPresenter({super.key, this.selectionMode = false});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LibraryBloc>(
      create: (_) => getIt<LibraryBloc>()..add(const LoadMaterialsRequested()),
      child: _LibraryPresenterBody(selectionMode: selectionMode),
    );
  }
}

class _LibraryPresenterBody extends StatefulWidget {
  final bool selectionMode;

  const _LibraryPresenterBody({required this.selectionMode});

  @override
  State<_LibraryPresenterBody> createState() => _LibraryPresenterBodyState();
}

class _LibraryPresenterBodyState extends State<_LibraryPresenterBody> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              showBackButton: widget.selectionMode,
              title: widget.selectionMode
                  ? LocaleKeys.librarySelectMaterials.tr()
                  : LocaleKeys.navLibrary.tr(),
              subtitle: widget.selectionMode
                  ? LocaleKeys.librarySelectedForQuiz.tr(
                      namedArgs: {'count': _selectedIds.length.trNum(context)},
                    )
                  : null,
              onBackTap: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: BlocConsumer<LibraryBloc, LibraryState>(
                listener: (context, state) {
                  if (state.errorMessage != null &&
                      state.errorMessage!.isNotEmpty) {
                    AppSnackBar.showError(context, state.errorMessage!);
                  } else if (state.successMessage != null &&
                      state.successMessage!.isNotEmpty) {
                    AppSnackBar.showSuccess(context, state.successMessage!);
                  }
                },
                builder: (context, state) {
                  if ((state.status == LibraryStatus.initial ||
                          state.status == LibraryStatus.loading) &&
                      state.materials.isEmpty) {
                    return const LibraryShimmerList(itemCount: 3);
                  }

                  final showMutationProgress =
                      state.status == LibraryStatus.loading ||
                      state.status == LibraryStatus.deleting ||
                      state.status == LibraryStatus.renaming ||
                      state.status == LibraryStatus.replacing;

                  final totalBytes = state.materials.fold<int>(
                    0,
                        (total, item) => total + item.fileSizeBytes,
                  );
                  final totalFormattedSize = totalBytes > 0
                      ? LibraryHelpers.formatFileSize(totalBytes)
                      : '0 KB';

                  return Column(
                    children: [
                      if (showMutationProgress)
                        LinearProgressIndicator(
                          color: AppColors.primaryLight,
                          backgroundColor: AppColors.surface,
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primaryLight,
                          backgroundColor: AppColors.surface,
                          onRefresh: () async {
                            context.read<LibraryBloc>().add(
                              const LoadMaterialsRequested(),
                            );
                          },
                          child: Column(children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                AppConstants.horizontalPadding.w,
                                20.h,
                                AppConstants.horizontalPadding.w,
                                state.materials.isEmpty ? 140.h : 10.h,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          LocaleKeys.libraryTitle.tr(),
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 21.sp,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        SizedBox(height: 2.h),
                                        Text(
                                          '${state.materials.length.trNum(context)} ${state.materials.length == 1 ? 'material' : 'materials'} • ${totalFormattedSize.trNum(context)}',
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.primaryLight.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.auto_stories_rounded,
                                          color: AppColors.primaryLight,
                                          size: 14.sp,
                                        ),
                                        SizedBox(width: 5.w),
                                        Text(
                                          LocaleKeys.libraryCountShown.tr(
                                            namedArgs: {
                                              'count': state.filteredMaterials.length.trNum(
                                                context,
                                              ),
                                            },
                                          ),
                                          style: TextStyle(
                                            color: AppColors.primaryLight,
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            state.materials.isEmpty
                                ? _buildEmptyState(context, state)
                                : _buildMaterialsList(context, state)
                          ],),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.selectionMode
          ? BlocBuilder<LibraryBloc, LibraryState>(
              builder: (context, state) {
                final selectedMaterials = state.materials
                    .where((m) => _selectedIds.contains(m.id))
                    .toList();
                final hasSelection = selectedMaterials.isNotEmpty;

                return Container(
                  padding: EdgeInsets.fromLTRB(
                    AppConstants.horizontalPadding.w,
                    12.h,
                    AppConstants.horizontalPadding.w,
                    18.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    border: Border(
                      top: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50.h,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppConstants.pillRadius,
                        ),
                        gradient: hasSelection
                            ? const LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.secondary,
                                ],
                              )
                            : null,
                        color: hasSelection ? null : AppColors.surface,
                        border: Border.all(
                          color: hasSelection
                              ? AppColors.primaryLight.withValues(alpha: 0.45)
                              : AppColors.border,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppConstants.pillRadius,
                          ),
                          onTap: hasSelection
                              ? () => Navigator.of(context)
                                    .pop<List<LibraryMaterialModel>>(
                                      selectedMaterials,
                                    )
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                hasSelection
                                    ? LocaleKeys.libraryContinueToQuiz.tr(
                                        namedArgs: {
                                          'count': selectedMaterials.length
                                              .trNum(context),
                                        },
                                      )
                                    : LocaleKeys.librarySelectAtLeast1.tr(),
                                style: TextStyle(
                                  color: hasSelection
                                      ? Colors.white
                                      : AppColors.textMuted,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (hasSelection) ...[
                                SizedBox(width: 8.w),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 18.sp,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            )
          : null,
      floatingActionButton: widget.selectionMode
          ? null
          : BlocBuilder<LibraryBloc, LibraryState>(
    builder: (context, state) {
      if (state.materials.isEmpty) {
        return const SizedBox.shrink();
      }

      return FloatingActionButton.extended(
        onPressed: () => _openUploadBottomSheet(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: Icon(Icons.cloud_upload_outlined, size: 20.sp),
        label: Text(
          LocaleKeys.libraryUploadFab.tr(),
          style: TextStyle(
            fontSize: 13.5.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    },
      )
    );
  }

  Widget _buildEmptyState(BuildContext context, LibraryState state) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding.w,
        ),
        child: Container(
          padding: EdgeInsets.all(28.w),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78.w,
                height: 78.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.folder_open_rounded,
                  size: 38.sp,
                  color: AppColors.primaryLight,
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                LocaleKeys.libraryEmptyTitle.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                LocaleKeys.libraryEmptySubtitle.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.sp,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 20.h),
              ElevatedButton.icon(
                onPressed: () => _openUploadBottomSheet(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: 22.w,
                    vertical: 12.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: Icon(Icons.add_rounded, size: 20.sp),
                label: Text(
                  LocaleKeys.libraryUploadMaterial.tr(),
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoResultsState(BuildContext context, LibraryState state) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 34.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68.w,
            height: 68.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.6),
              ),
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 34.sp,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            LocaleKeys.libraryNoResults.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            LocaleKeys.libraryNoResultsHint.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5.sp),
          ),
          if (state.searchQuery.isNotEmpty ||
              state.selectedExtension != null) ...[
            SizedBox(height: 14.h),
            OutlinedButton.icon(
              onPressed: () {
                _searchController.clear();
                final bloc = context.read<LibraryBloc>();
                bloc.add(const SearchQueryChanged(''));
                bloc.add(const ExtensionFilterChanged(null));
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: Icon(
                Icons.filter_alt_off_outlined,
                size: 16.sp,
                color: AppColors.primaryLight,
              ),
              label: Text(
                LocaleKeys.libraryResetFilters.tr(),
                style: TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMaterialsList(BuildContext context, LibraryState state) {

    final filterOptions = _buildFilterOptions(state);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppConstants.horizontalPadding.w,
        12.h,
        AppConstants.horizontalPadding.w,
        88.h,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Box
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.6),
              ),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                context.read<LibraryBloc>().add(SearchQueryChanged(value));
              },
              style: TextStyle(color: AppColors.textPrimary, fontSize: 14.sp),
              decoration: InputDecoration(
                filled: false,
                hintText: LocaleKeys.librarySearchHint.tr(),
                hintStyle: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5.sp,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                  size: 20.sp,
                ),
                suffixIcon: state.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          color: AppColors.textSecondary,
                          size: 19.sp,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          context.read<LibraryBloc>().add(
                            const SearchQueryChanged(''),
                          );
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              ),
            ),
          ),
          SizedBox(height: 12.h),

          // Extension Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterOptions.map((opt) {
                final isSelected = state.selectedExtension == opt.value;
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: InkWell(
                    onTap: () {
                      context.read<LibraryBloc>().add(
                        ExtensionFilterChanged(opt.value),
                      );
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: EdgeInsets.symmetric(
                        horizontal: 13.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? opt.color.withValues(alpha: 0.2)
                            : AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected
                              ? opt.color
                              : AppColors.border.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            opt.icon,
                            size: 14.sp,
                            color: isSelected
                                ? opt.color
                                : AppColors.textSecondary,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            '${opt.label} (${opt.count.trNum(context)})',
                            style: TextStyle(
                              color: isSelected
                                  ? opt.color
                                  : AppColors.textSecondary,
                              fontSize: 12.sp,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 16.h),

          if (state.filteredMaterials.isEmpty)
            _buildNoResultsState(context, state)
          else
            ...state.filteredMaterials.map((material) {
              return Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: LibraryMaterialCard(
                  material: material,
                  selectionMode: widget.selectionMode,
                  isSelected: _selectedIds.contains(material.id),
                  onToggleSelect: () => _toggleSelection(material.id),
                  onPreview: () => _handlePreview(context, material),
                  onRename: () => _handleRename(context, material),
                  onDelete: () => _handleDelete(context, material),
                ),
              );
            }),
        ],
      ),
    );
  }

  List<_ExtensionFilterOption> _buildFilterOptions(LibraryState state) {
    final materials = state.materials;
    int countExt(String ext) =>
        materials.where((m) => m.fileType.trim().toLowerCase() == ext).length;
    final imagesCount = materials.where((m) {
      final ext = m.fileType.trim().toLowerCase();
      return ext == 'png' || ext == 'jpg' || ext == 'jpeg';
    }).length;

    return [
      _ExtensionFilterOption(
        label: LocaleKeys.libraryFilterAll.tr(),
        value: null,
        count: materials.length,
        icon: Icons.apps_rounded,
        color: AppColors.primaryLight,
      ),
      _ExtensionFilterOption(
        label: 'PDF',
        value: 'pdf',
        count: countExt('pdf'),
        icon: Icons.picture_as_pdf_rounded,
        color: LibraryHelpers.getFileBadgeColor('pdf'),
      ),
      _ExtensionFilterOption(
        label: 'PPTX',
        value: 'pptx',
        count: countExt('pptx'),
        icon: Icons.slideshow_rounded,
        color: LibraryHelpers.getFileBadgeColor('pptx'),
      ),
      _ExtensionFilterOption(
        label: 'DOCX',
        value: 'docx',
        count: countExt('docx'),
        icon: Icons.description_rounded,
        color: LibraryHelpers.getFileBadgeColor('docx'),
      ),
      _ExtensionFilterOption(
        label: LocaleKeys.libraryFilterImages.tr(),
        value: 'images',
        count: imagesCount,
        icon: Icons.image_rounded,
        color: LibraryHelpers.getFileBadgeColor('png'),
      ),
    ];
  }

  void _handlePreview(BuildContext context, material) {
    LibraryHelpers.openDocument(context, material);
  }

  void _handleRename(BuildContext context, material) {
    LibraryHelpers.showRenameDialog(context, material, (newFileName) {
      context.read<LibraryBloc>().add(
        RenameMaterialRequested(material.id, newFileName),
      );
    });
  }

  void _handleDelete(BuildContext context, material) async {
    final confirmed = await LibraryHelpers.showDeleteConfirmDialog(
      context,
      material,
    );
    if (confirmed && context.mounted) {
      context.read<LibraryBloc>().add(DeleteMaterialRequested(material.id));
    }
  }

  Future<void> _openUploadBottomSheet(BuildContext context) async {
    final uploaded = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetContext) {
        return BlocProvider<UploadBloc>(
          create: (_) => getIt<UploadBloc>(),
          child: BlocConsumer<UploadBloc, UploadState>(
            listenWhen: (prev, curr) =>
                prev.status != curr.status ||
                prev.errorMessage != curr.errorMessage,
            listener: (ctx, uploadState) {
              if (uploadState.status == UploadStatus.ready &&
                  uploadState.hasDocument) {
                debugPrint(
                  '[LIBRARY_UPLOAD_SHEET] Upload succeeded (${uploadState.documents.length} file(s)); closing sheet.',
                );
                Navigator.of(sheetContext).pop(true);
              }
            },
            builder: (ctx, uploadState) {
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  12.h,
                  20.w,
                  MediaQuery.of(ctx).viewInsets.bottom + 24.h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      children: [
                        Text(
                          LocaleKeys.libraryAddStudyMaterial.tr(),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: uploadState.isBusy
                              ? null
                              : () => Navigator.of(sheetContext).pop(false),
                          icon: Icon(
                            Icons.close_rounded,
                            color: AppColors.textSecondary,
                            size: 20.sp,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    DropZoneCard(
                      isBusy: uploadState.isBusy,
                      progress: uploadState.progress,
                      activeStage: uploadState.activeStage,
                      onSourceSelected: (source) {
                        ctx.read<UploadBloc>().add(
                          PickDocumentRequested(
                            source: source,
                            append: true,
                            enableOcr: false,
                            suggestMetadata: false,
                          ),
                        );
                      },
                    ),
                    if (uploadState.errorMessage != null &&
                        uploadState.errorMessage!.isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          uploadState.errorMessage!,
                          style: TextStyle(
                            color: AppColors.error,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );

    if (uploaded == true && context.mounted) {
      context.read<LibraryBloc>().add(const LoadMaterialsRequested());
      AppSnackBar.showSuccess(
        context,
        LocaleKeys.libraryMaterialUploadedSuccess.tr(),
      );
    }
  }
}

class _ExtensionFilterOption {
  final String label;
  final String? value;
  final int count;
  final IconData icon;
  final Color color;

  const _ExtensionFilterOption({
    required this.label,
    required this.value,
    required this.count,
    required this.icon,
    required this.color,
  });
}
