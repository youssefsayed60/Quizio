import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/library_material_model.dart';
import '../../domain/usecases/delete_material_usecase.dart';
import '../../domain/usecases/get_all_materials_usecase.dart';
import '../../domain/usecases/rename_material_usecase.dart';
import '../../domain/usecases/replace_material_usecase.dart';
import 'library_event.dart';
import 'library_state.dart';

class LibraryBloc extends Bloc<LibraryEvent, LibraryState> {
  final GetAllMaterialsUseCase _getAllMaterials;
  final DeleteMaterialUseCase _deleteMaterial;
  final RenameMaterialUseCase _renameMaterial;
  final ReplaceMaterialUseCase _replaceMaterial;

  LibraryBloc({
    required this._getAllMaterials,
    required this._deleteMaterial,
    required this._renameMaterial,
    required this._replaceMaterial,
  }) : super(const LibraryState()) {
    on<LoadMaterialsRequested>(_onLoadMaterials);
    on<DeleteMaterialRequested>(_onDeleteMaterial);
    on<RenameMaterialRequested>(_onRenameMaterial);
    on<ReplaceMaterialRequested>(_onReplaceMaterial);
    on<SearchQueryChanged>(_onSearchQueryChanged);
    on<ExtensionFilterChanged>(_onExtensionFilterChanged);
  }

  Future<void> _onLoadMaterials(
    LoadMaterialsRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.loading));
    try {
      final materials = await _getAllMaterials();
      final filtered = _filterMaterials(
        materials,
        state.searchQuery,
        state.selectedExtension,
      );
      emit(state.copyWith(
        status: LibraryStatus.loaded,
        materials: materials,
        filteredMaterials: filtered,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LibraryStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  void _onSearchQueryChanged(
    SearchQueryChanged event,
    Emitter<LibraryState> emit,
  ) {
    final filtered = _filterMaterials(
      state.materials,
      event.query,
      state.selectedExtension,
    );
    emit(state.copyWith(
      searchQuery: event.query,
      filteredMaterials: filtered,
    ));
  }

  void _onExtensionFilterChanged(
    ExtensionFilterChanged event,
    Emitter<LibraryState> emit,
  ) {
    final filtered = _filterMaterials(
      state.materials,
      state.searchQuery,
      event.extension,
    );
    emit(state.copyWith(
      selectedExtension: event.extension,
      clearSelectedExtension: event.extension == null,
      filteredMaterials: filtered,
    ));
  }

  List<LibraryMaterialModel> _filterMaterials(
    List<LibraryMaterialModel> materials,
    String query,
    String? extensionFilter,
  ) {
    final trimmed = query.trim().toLowerCase();
    final extFilter = extensionFilter?.trim().toLowerCase();

    return materials.where((material) {
      final matchesQuery = trimmed.isEmpty ||
          material.fileName.toLowerCase().contains(trimmed);
      if (!matchesQuery) return false;

      if (extFilter == null || extFilter.isEmpty) return true;
      final fileExt = material.fileType.trim().toLowerCase();
      if (extFilter == 'images') {
        return fileExt == 'png' || fileExt == 'jpg' || fileExt == 'jpeg';
      }
      return fileExt == extFilter;
    }).toList();
  }

  Future<void> _onDeleteMaterial(
    DeleteMaterialRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.deleting));
    try {
      await _deleteMaterial(event.id);
      final materials = await _getAllMaterials();
      final filtered = _filterMaterials(
        materials,
        state.searchQuery,
        state.selectedExtension,
      );
      emit(state.copyWith(
        status: LibraryStatus.loaded,
        materials: materials,
        filteredMaterials: filtered,
        successMessage: 'Material deleted successfully.',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LibraryStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onRenameMaterial(
    RenameMaterialRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.renaming));
    try {
      await _renameMaterial(event.id, event.newFileName);
      final materials = await _getAllMaterials();
      final filtered = _filterMaterials(
        materials,
        state.searchQuery,
        state.selectedExtension,
      );
      emit(state.copyWith(
        status: LibraryStatus.loaded,
        materials: materials,
        filteredMaterials: filtered,
        successMessage: 'Material renamed successfully.',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LibraryStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onReplaceMaterial(
    ReplaceMaterialRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.replacing));
    try {
      await _replaceMaterial(
        event.id,
        event.newFilePath,
        event.newFileName,
        event.fileSizeBytes,
        event.fileType,
      );
      final materials = await _getAllMaterials();
      final filtered = _filterMaterials(
        materials,
        state.searchQuery,
        state.selectedExtension,
      );
      emit(state.copyWith(
        status: LibraryStatus.loaded,
        materials: materials,
        filteredMaterials: filtered,
        successMessage: 'Material replaced successfully.',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LibraryStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
}
