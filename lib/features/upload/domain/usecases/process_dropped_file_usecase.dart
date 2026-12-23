import 'dart:typed_data';

import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Validates and parses a file received via drag-and-drop or share intent.
class ProcessDroppedFileUseCase {
  final UploadRepository _repository;

  const ProcessDroppedFileUseCase(this._repository);

  Future<UploadedDocumentModel> call({
    required String filePath,
    String? fileName,
    Uint8List? bytes,
    UploadProgressCallback? onProgress,
  }) {
    return _repository.parseDroppedFile(
      filePath: filePath,
      fileName: fileName,
      bytes: bytes,
      onProgress: onProgress,
    );
  }
}
