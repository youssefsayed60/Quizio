import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Input source for picking study files.
enum UploadPickSource {
  filePicker,
  galleryImage,
  cameraImage,
}

/// Picks one or more study documents/images from the device and parses them locally.
class PickAndParseDocumentUseCase {
  final UploadRepository _repository;

  const PickAndParseDocumentUseCase(this._repository);

  Future<List<UploadedDocumentModel>> call({
    UploadPickSource source = UploadPickSource.filePicker,
    bool allowMultiple = true,
    UploadProgressCallback? onProgress,
  }) {
    return switch (source) {
      UploadPickSource.filePicker => _repository.pickAndParseDocuments(
          allowMultiple: allowMultiple,
          onProgress: onProgress,
        ),
      UploadPickSource.galleryImage => _repository.pickAndParseImages(
          fromCamera: false,
          allowMultiple: allowMultiple,
          onProgress: onProgress,
        ),
      UploadPickSource.cameraImage => _repository.pickAndParseImages(
          fromCamera: true,
          allowMultiple: false,
          onProgress: onProgress,
        ),
    };
  }
}
