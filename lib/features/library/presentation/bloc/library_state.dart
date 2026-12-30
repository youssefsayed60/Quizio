import 'package:equatable/equatable.dart';

import '../../data/models/library_material_model.dart';

enum LibraryStatus {
  initial,
  loading,
  loaded,
  deleting,
  renaming,
  replacing,
  error,
}

class LibraryState extends Equatable {
  final LibraryStatus status;
  final List<LibraryMaterialModel> materials;
  final List<LibraryMaterialModel> filteredMaterials;
  final String searchQuery;
  final String? selectedExtension;
  final String? errorMessage;
  final String? successMessage;

  const LibraryState({
    this.status = LibraryStatus.initial,
    this.materials = const [],
    this.filteredMaterials = const [],
    this.searchQuery = '',
    this.selectedExtension,
    this.errorMessage,
    this.successMessage,
  });

  bool get isBusy =>
      status == LibraryStatus.loading ||
      status == LibraryStatus.deleting ||
      status == LibraryStatus.renaming ||
      status == LibraryStatus.replacing;

  LibraryState copyWith({
    LibraryStatus? status,
    List<LibraryMaterialModel>? materials,
    List<LibraryMaterialModel>? filteredMaterials,
    String? searchQuery,
    String? selectedExtension,
    bool clearSelectedExtension = false,
    String? errorMessage,
    String? successMessage,
  }) {
    return LibraryState(
      status: status ?? this.status,
      materials: materials ?? this.materials,
      filteredMaterials: filteredMaterials ?? this.filteredMaterials,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedExtension: clearSelectedExtension
          ? null
          : (selectedExtension ?? this.selectedExtension),
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        materials,
        filteredMaterials,
        searchQuery,
        selectedExtension,
        errorMessage,
        successMessage,
      ];
}
