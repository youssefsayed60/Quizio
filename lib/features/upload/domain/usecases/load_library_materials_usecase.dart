import '../../../library/data/models/library_material_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Parses already-saved library materials with OCR enabled for quiz generation.
class LoadLibraryMaterialsUseCase {
  final UploadRepository _repository;

  const LoadLibraryMaterialsUseCase(this._repository);

  Future<List<UploadedDocumentModel>> call({
    required List<LibraryMaterialModel> materials,
    UploadProgressCallback? onProgress,
  }) {
    return _repository.parseLibraryMaterials(
      materials: materials,
      onProgress: onProgress,
    );
  }
}
