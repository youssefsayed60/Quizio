import '../repositories/library_repository.dart';

class ReplaceMaterialUseCase {
  final LibraryRepository _repository;

  ReplaceMaterialUseCase(this._repository);

  Future<void> call(
    String id,
    String newFilePath,
    String newFileName,
    int fileSizeBytes,
    String fileType,
  ) {
    return _repository.replaceMaterial(
      id,
      newFilePath,
      newFileName,
      fileSizeBytes,
      fileType,
    );
  }
}
