import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Input source for picking study files.
enum UploadPickSource {
  filePicker,
  galleryImage,
  cameraImage,
}

/// Picks one or more study documents/images from the device, parses them,
/// saves them to local DB, and uploads them to Supabase.
class PickAndParseDocumentUseCase {
  final UploadRepository _repository;

  const PickAndParseDocumentUseCase(this._repository);

  Future<List<UploadedDocumentModel>> call({
    UploadPickSource source = UploadPickSource.filePicker,
    bool allowMultiple = true,
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
    bool enableOcr = true,
  }) {
    return switch (source) {
      UploadPickSource.filePicker => _repository.pickAndParseDocuments(
          allowMultiple: allowMultiple,
          config: config,
          onProgress: onProgress,
          enableOcr: enableOcr,
        ),
      UploadPickSource.galleryImage => _repository.pickAndParseImages(
          fromCamera: false,
          allowMultiple: allowMultiple,
          config: config,
          onProgress: onProgress,
          enableOcr: enableOcr,
        ),
      UploadPickSource.cameraImage => _repository.pickAndParseImages(
          fromCamera: true,
          allowMultiple: false,
          config: config,
          onProgress: onProgress,
          enableOcr: enableOcr,
        ),
    };
  }
}
