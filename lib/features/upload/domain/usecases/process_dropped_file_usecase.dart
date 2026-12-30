import 'dart:typed_data';

import '../../data/models/quiz_config_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Validates, parses, saves locally, and uploads a file received via
/// drag-and-drop or share intent.
class ProcessDroppedFileUseCase {
  final UploadRepository _repository;

  const ProcessDroppedFileUseCase(this._repository);

  Future<UploadedDocumentModel> call({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    QuizConfigModel config = const QuizConfigModel(),
    UploadProgressCallback? onProgress,
  }) {
    return _repository.parseDroppedFile(
      filePath: filePath,
      fileName: fileName,
      bytes: bytes,
      config: config,
      onProgress: onProgress,
    );
  }
}
