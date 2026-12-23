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
  }

  Future<void> _onLoadMaterials(
    LoadMaterialsRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.loading));
    try {
      final materials = await _getAllMaterials();
      final filtered = _filterMaterials(materials, state.searchQuery);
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
    final filtered = _filterMaterials(state.materials, event.query);
    emit(state.copyWith(
      searchQuery: event.query,
      filteredMaterials: filtered,
    ));
  }

  List<LibraryMaterialModel> _filterMaterials(
    List<LibraryMaterialModel> materials,
    String query,
  ) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return materials;
    final lowerQuery = trimmed.toLowerCase();
    return materials
        .where((material) => material.fileName.toLowerCase().contains(lowerQuery))
        .toList();
  }

  Future<void> _onDeleteMaterial(
    DeleteMaterialRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.deleting));
    try {
      await _deleteMaterial(event.id);
      final materials = await _getAllMaterials();
      final filtered = _filterMaterials(materials, state.searchQuery);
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
      final filtered = _filterMaterials(materials, state.searchQuery);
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
      final filtered = _filterMaterials(materials, state.searchQuery);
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
