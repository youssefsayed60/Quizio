import '../../data/models/document_summary_model.dart';
import '../../data/models/flashcard_deck_model.dart';
import '../../data/models/flashcard_draft_model.dart';
import '../../data/models/flashcard_model.dart';
import '../../data/models/flashcard_session_model.dart';
import '../../../library/data/models/library_material_model.dart';
import '../../../upload/data/models/uploaded_document_model.dart';

/// Contract for all flashcard persistence, scheduling, and session logic.
abstract class FlashcardRepository {
  // Decks
  Future<List<FlashcardDeckModel>> getDecks({String? subject});
  Future<List<String>> getSubjects();
  Future<FlashcardDeckModel?> getDeckById(String id);
  Future<FlashcardDeckModel> createDeck({
    required String title,
    required String subject,
    String description = '',
    DeckSource source = DeckSource.manual,
  });
  Future<void> renameDeck(String id, String title, {String? subject});
  Future<void> deleteDeck(String id);

  // Cards
  Future<List<FlashcardModel>> getCardsForDeck(String deckId);
  Future<List<FlashcardModel>> getCardsByIds(List<String> ids);
  Future<FlashcardModel?> getCardById(String id);
  Future<FlashcardModel> saveManualCard(FlashcardModel card);
  Future<void> deleteCard(String id);
  Future<int> saveDrafts({
    required String deckId,
    required List<FlashcardDraft> drafts,
    String source = 'ai',
  });

  // Study / spaced repetition
  Future<int> getDueCount({String? deckId});
  Future<FlashcardStatsModel> getStats();
  Future<FlashcardSessionModel?> getActiveSession({String? deckId});
  Future<FlashcardSessionModel> startDeckSession(String deckId);
  Future<FlashcardSessionModel> startDailySession();
  Future<void> saveSessionProgress(FlashcardSessionModel session);
  Future<void> submitReview({
    required FlashcardSessionModel session,
    required FlashcardModel card,
    required ReviewQuality quality,
  });
  Future<FlashcardSessionModel> completeSession(FlashcardSessionModel session);

  // Summaries
  Future<void> saveSummary(DocumentSummaryModel summary);
  Future<List<DocumentSummaryModel>> getSummaries();
  Future<DocumentSummaryModel?> getSummaryById(String id);
  Future<void> deleteSummary(String id);

  // Library material re-use as AI source
  Future<List<LibraryMaterialModel>> getLibraryMaterials();
  Future<UploadedDocumentModel> loadMaterialAsDocument(
    LibraryMaterialModel material,
  );
}
