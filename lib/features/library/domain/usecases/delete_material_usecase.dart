import '../repositories/library_repository.dart';

class DeleteMaterialUseCase {
  final LibraryRepository _repository;

  DeleteMaterialUseCase(this._repository);

  Future<void> call(String id) {
    return _repository.deleteMaterial(id);
  }
}
