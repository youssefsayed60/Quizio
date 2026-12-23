import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../upload/presentation/UI/upload_presenter.dart';
import '../bloc/library_bloc.dart';
import '../bloc/library_event.dart';
import '../bloc/library_state.dart';
import 'helpers/library_helpers.dart';
import 'widgets/library_material_card.dart';

class LibraryPresenter extends StatelessWidget {
  const LibraryPresenter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LibraryBloc>(
      create: (_) => getIt<LibraryBloc>()..add(const LoadMaterialsRequested()),
      child: const _LibraryPresenterBody(),
    );
  }
}

class _LibraryPresenterBody extends StatefulWidget {
  const _LibraryPresenterBody();

  @override
  State<_LibraryPresenterBody> createState() => _LibraryPresenterBodyState();
}

class _LibraryPresenterBodyState extends State<_LibraryPresenterBody> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              showBackButton: false,
              onBackTap: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: BlocConsumer<LibraryBloc, LibraryState>(
                listener: (context, state) {
                  if (state.errorMessage != null &&
                      state.errorMessage!.isNotEmpty) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(state.errorMessage!),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  } else if (state.successMessage != null &&
                      state.successMessage!.isNotEmpty) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(state.successMessage!),
                          backgroundColor: AppColors.primaryLight,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  }
                },
                builder: (context, state) {
                  if (state.status == LibraryStatus.loading &&
                      state.materials.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final showMutationProgress =
                      state.status == LibraryStatus.deleting ||
                          state.status == LibraryStatus.renaming ||
                          state.status == LibraryStatus.replacing;

                  return Column(
                    children: [
                      if (showMutationProgress)
                        const LinearProgressIndicator(
                          color: AppColors.primaryLight,
                          backgroundColor: AppColors.surface,
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primaryLight,
                          backgroundColor: AppColors.surface,
                          onRefresh: () async {
                            context
                                .read<LibraryBloc>()
                                .add(const LoadMaterialsRequested());
                          },
                          child: state.materials.isEmpty
                              ? _buildEmptyState(context)
                              : _buildMaterialsList(context, state),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => _handleUpload(context),
        backgroundColor: AppColors.primaryLight,
        elevation: 4,
        child: Icon(
          Icons.add_rounded,
          color: Colors.white,
          size: 28.sp,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: AppConstants.horizontalPadding.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.folder_open_outlined,
                size: 40.sp,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 20.h),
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
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: AppConstants.horizontalPadding.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 40.sp,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              LocaleKeys.libraryNoResults.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMaterialsList(BuildContext context, LibraryState state) {
    return SingleChildScrollView(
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
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: Text(
              LocaleKeys.libraryTitle.tr(),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.5),
              ),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                context.read<LibraryBloc>().add(SearchQueryChanged(value));
              },
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.sp,
              ),
              decoration: InputDecoration(
                hintText: LocaleKeys.librarySearchHint.tr(),
                hintStyle: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14.sp,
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
                          size: 20.sp,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          context
                              .read<LibraryBloc>()
                              .add(const SearchQueryChanged(''));
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          if (state.filteredMaterials.isEmpty && state.searchQuery.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 48.h),
              child: _buildNoResultsState(context),
            )
          else
            ...state.filteredMaterials.map((material) {
              return Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: LibraryMaterialCard(
                  material: material,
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

  void _handlePreview(BuildContext context, material) {
    LibraryHelpers.openDocument(context, material);
  }

  void _handleRename(BuildContext context, material) {
    LibraryHelpers.showRenameDialog(
      context,
      material,
      (newFileName) {
        context.read<LibraryBloc>().add(
              RenameMaterialRequested(material.id, newFileName),
            );
      },
    );
  }

  void _handleDelete(BuildContext context, material) async {
    final confirmed = await LibraryHelpers.showDeleteConfirmDialog(context, material);
    if (confirmed && context.mounted) {
      context.read<LibraryBloc>().add(DeleteMaterialRequested(material.id));
    }
  }

  Future<void> _handleUpload(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const UploadPresenter(showBackButton: true),
      ),
    );
    if (context.mounted) {
      context.read<LibraryBloc>().add(const LoadMaterialsRequested());
    }
  }
}
