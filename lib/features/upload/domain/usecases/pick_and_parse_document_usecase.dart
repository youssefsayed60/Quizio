import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Input source for picking a study file.
enum UploadPickSource {
  filePicker,
  galleryImage,
  cameraImage,
}

/// Picks a study document or image from the device and parses it locally.
class PickAndParseDocumentUseCase {
  final UploadRepository _repository;

  const PickAndParseDocumentUseCase(this._repository);

  Future<UploadedDocumentModel?> call({
    UploadPickSource source = UploadPickSource.filePicker,
    UploadProgressCallback? onProgress,
  }) {
    return switch (source) {
      UploadPickSource.filePicker =>
        _repository.pickAndParseDocument(onProgress: onProgress),
      UploadPickSource.galleryImage => _repository.pickAndParseImage(
          fromCamera: false,
          onProgress: onProgress,
        ),
      UploadPickSource.cameraImage => _repository.pickAndParseImage(
          fromCamera: true,
          onProgress: onProgress,
        ),
    };
  }
}
