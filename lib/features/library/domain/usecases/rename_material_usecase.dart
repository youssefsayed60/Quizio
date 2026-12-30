import '../repositories/library_repository.dart';

class RenameMaterialUseCase {
  final LibraryRepository _repository;

  RenameMaterialUseCase(this._repository);

  Future<void> call(String id, String newFileName) {
    return _repository.renameMaterial(id, newFileName);
  }
}
