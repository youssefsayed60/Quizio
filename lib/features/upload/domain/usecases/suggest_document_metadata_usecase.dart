import '../../data/models/ai_suggestion_model.dart';
import '../../data/models/uploaded_document_model.dart';
import '../repositories/upload_repository.dart';

/// Suggests a unified subject title and knowledge domain chips using Gemini AI.
class SuggestDocumentMetadataUseCase {
  final UploadRepository _repository;

  const SuggestDocumentMetadataUseCase(this._repository);

  Future<AiDocumentSuggestionModel> call(
    List<UploadedDocumentModel> documents,
  ) {
    return _repository.suggestDocumentsMetadata(documents);
  }
}
