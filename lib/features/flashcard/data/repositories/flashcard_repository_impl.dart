import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../../../library/data/models/library_material_model.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../../../upload/data/services/document_parser_service.dart';
import '../../../upload/data/services/file_picker_service.dart';
import '../../../upload/data/services/quiz_material_persistence_service.dart';
import '../../domain/repositories/flashcard_repository.dart';
import '../../domain/sm2/sm2_scheduler.dart';
import '../models/document_summary_model.dart';
import '../models/flashcard_deck_model.dart';
import '../models/flashcard_draft_model.dart';
import '../models/flashcard_model.dart';
import '../models/flashcard_session_model.dart';
import '../services/flashcard_remote_service.dart';

class FlashcardRepositoryImpl implements FlashcardRepository {
  final FlashcardRemoteService remote;
  final QuizMaterialPersistenceService materialPersistence;
  final DocumentParserService documentParser;
  final Uuid _uuid;

  FlashcardRepositoryImpl({
    required this.remote,
    required this.materialPersistence,
    required this.documentParser,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  // -------------------------------------------------------------------------
  // Decks
  // -------------------------------------------------------------------------

  @override
  Future<List<FlashcardDeckModel>> getDecks({String? subject}) async {
    final decks = await remote.getDecks();
    final cards = await remote.getAllCards();

    final byDeck = <String, List<FlashcardModel>>{};
    for (final card in cards) {
      byDeck.putIfAbsent(card.deckId, () => []).add(card);
    }

    final filtered = decks.where((d) {
      if (subject == null || subject.isEmpty) return true;
      return d.subject.trim() == subject.trim();
    }).toList();

    return filtered.map((deck) {
      final deckCards = byDeck[deck.id] ?? const <FlashcardModel>[];
      return deck.copyWith(
        cardCount: deckCards.length,
        dueCount: deckCards.where(_isDueToday).length,
      );
    }).toList();
  }

  @override
  Future<List<String>> getSubjects() async {
    final decks = await remote.getDecks();
    final subjects =
        decks
            .map((d) => d.subject.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return subjects;
  }

  @override
  Future<FlashcardDeckModel?> getDeckById(String id) => remote.getDeckById(id);

  @override
  Future<FlashcardDeckModel> createDeck({
    required String title,
    required String subject,
    String description = '',
    DeckSource source = DeckSource.manual,
  }) async {
    final now = DateTime.now();
    final deck = FlashcardDeckModel(
      id: _uuid.v4(),
      userId: remote.currentUserId ?? '',
      title: title.trim(),
      subject: subject.trim(),
      description: description.trim(),
      source: source,
      createdAt: now,
      updatedAt: now,
    );
    await remote.saveDeck(deck);
    debugPrint('[FLASHCARD_REPO] Created deck "${deck.title}" (${deck.id})');
    return deck;
  }

  @override
  Future<void> renameDeck(String id, String title, {String? subject}) async {
    final deck = await remote.getDeckById(id);
    if (deck == null) return;
    await remote.saveDeck(
      deck.copyWith(
        title: title.trim().isEmpty ? deck.title : title.trim(),
        subject: subject?.trim() ?? deck.subject,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> deleteDeck(String id) => remote.deleteDeck(id);

  // -------------------------------------------------------------------------
  // Cards
  // -------------------------------------------------------------------------

  @override
  Future<List<FlashcardModel>> getCardsForDeck(String deckId) =>
      remote.getCardsForDeck(deckId);

  @override
  Future<List<FlashcardModel>> getCardsByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final all = await remote.getAllCards();
    final byId = {for (final c in all) c.id: c};
    // Preserve the session ordering.
    return ids.map((id) => byId[id]).whereType<FlashcardModel>().toList();
  }

  @override
  Future<FlashcardModel?> getCardById(String id) => remote.getCardById(id);

  @override
  Future<FlashcardModel> saveManualCard(FlashcardModel card) async {
    final now = DateTime.now();
    final saved = card.copyWith(
      id: card.id.isEmpty ? _uuid.v4() : card.id,
      userId: remote.currentUserId ?? card.userId,
      source: 'manual',
      createdAt: card.createdAt,
      updatedAt: now,
    );
    await remote.saveCard(saved);
    await _touchDeck(card.deckId);
    return saved;
  }

  @override
  Future<void> deleteCard(String id) async {
    final card = await remote.getCardById(id);
    await remote.deleteCard(id);
    if (card != null) await _touchDeck(card.deckId);
  }

  @override
  Future<int> saveDrafts({
    required String deckId,
    required List<FlashcardDraft> drafts,
    String source = 'ai',
  }) async {
    final now = DateTime.now();
    final uid = remote.currentUserId ?? '';
    final cards = drafts
        .where((d) => d.front.trim().isNotEmpty && d.back.trim().isNotEmpty)
        .map(
          (d) => FlashcardModel(
            id: _uuid.v4(),
            deckId: deckId,
            userId: uid,
            front: d.front.trim(),
            back: d.back.trim(),
            hint: d.hint.trim(),
            topicTag: d.topicTag.trim(),
            source: source,
            createdAt: now,
            updatedAt: now,
            // New cards are immediately due for their first review.
            nextReviewAt: null,
          ),
        )
        .toList();
    if (cards.isEmpty) return 0;
    await remote.saveCards(cards);
    await _touchDeck(deckId);
    debugPrint(
      '[FLASHCARD_REPO] Saved ${cards.length} cards into deck $deckId',
    );
    return cards.length;
  }

  Future<void> _touchDeck(String deckId) async {
    final deck = await remote.getDeckById(deckId);
    if (deck == null) return;
    await remote.saveDeck(deck.copyWith(updatedAt: DateTime.now()));
  }

  // -------------------------------------------------------------------------
  // Study / spaced repetition
  // -------------------------------------------------------------------------

  @override
  Future<int> getDueCount({String? deckId}) async {
    final cards = deckId != null && deckId.isNotEmpty
        ? await remote.getCardsForDeck(deckId)
        : await remote.getAllCards();
    return cards.where(_isDueToday).length;
  }

  @override
  Future<FlashcardStatsModel> getStats() async {
    final decks = await remote.getDecks();
    final cards = await remote.getAllCards();
    final sessions = await remote.getSessions();

    var totalReviews = 0;
    var successfulReviews = 0;
    var mastered = 0;
    var overdue = 0;
    var dueToday = 0;
    for (final card in cards) {
      totalReviews += card.totalReviews;
      successfulReviews += card.successfulReviews;
      if (card.isMastered) mastered++;
      final next = card.nextReviewAt;
      if (next != null && next.isBefore(DateTime.now())) overdue++;
      if (_isDueToday(card)) dueToday++;
    }

    final completed = sessions
        .where((s) => s.status == FlashcardSessionStatus.completed)
        .toList();

    return FlashcardStatsModel(
      totalDecks: decks.length,
      totalCards: cards.length,
      totalReviews: totalReviews,
      successfulReviews: successfulReviews,
      mastered: mastered,
      overdue: overdue,
      dueToday: dueToday,
      sessionsCompleted: completed.length,
      streakDays: _computeStreakDays(completed),
    );
  }

  /// Consecutive days (ending today or yesterday) with >= 1 completed session.
  int _computeStreakDays(List<FlashcardSessionModel> completed) {
    final days =
        completed
            .map((s) => s.completedAt ?? s.lastActiveAt)
            .map((d) => DateTime(d.year, d.month, d.day))
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));
    if (days.isEmpty) return 0;

    final today = DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    // Streak may end today or yesterday.
    if (days.first.isBefore(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    for (final day in days) {
      if (day == cursor) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (day.isBefore(cursor)) {
        break;
      }
    }
    return streak;
  }

  @override
  Future<FlashcardSessionModel?> getActiveSession({String? deckId}) async {
    final sessions = await remote.getSessions();
    for (final s in sessions) {
      if (s.status != FlashcardSessionStatus.inProgress) continue;
      if (deckId != null && deckId.isNotEmpty) {
        if (s.deckId != deckId || s.isDailyRevision) continue;
      }
      if (s.cardIds.isNotEmpty) return s;
    }
    return null;
  }

  List<FlashcardModel> _orderForStudy(List<FlashcardModel> cards) {
    // Overdue first (oldest scheduled), then due today, then future cards.
    final now = DateTime.now();
    int key(FlashcardModel c) {
      final next = c.nextReviewAt;
      if (next == null) return 1; // never reviewed -> due now
      if (next.isBefore(now)) return 0; // overdue
      return 2;
    }

    final sorted = List<FlashcardModel>.from(cards);
    sorted.sort((a, b) {
      final ka = key(a);
      final kb = key(b);
      if (ka != kb) return ka.compareTo(kb);
      final da = a.nextReviewAt ?? a.createdAt;
      final db = b.nextReviewAt ?? b.createdAt;
      return da.compareTo(db);
    });
    return sorted;
  }

  Future<FlashcardSessionModel> _createSession({
    required String deckId,
    required bool isDailyRevision,
  }) async {
    final cards = isDailyRevision
        ? _orderForStudy(
            (await remote.getAllCards()).where(_isDueToday).toList(),
          )
        : _orderForStudy(await remote.getCardsForDeck(deckId));

    final cardIds = cards.map((c) => c.id).toList();
    final now = DateTime.now();
    final session = FlashcardSessionModel(
      id: _uuid.v4(),
      deckId: deckId,
      userId: remote.currentUserId ?? '',
      cardIds: cardIds,
      isDailyRevision: isDailyRevision,
      status: FlashcardSessionStatus.inProgress,
      startedAt: now,
      lastActiveAt: now,
    );
    await remote.saveSession(session);
    debugPrint(
      '[FLASHCARD_REPO] Started ${isDailyRevision ? 'daily' : 'deck'} '
      'session ${session.id} with ${cardIds.length} cards',
    );
    return session;
  }

  @override
  Future<FlashcardSessionModel> startDeckSession(String deckId) async {
    final existing = await getActiveSession(deckId: deckId);
    if (existing != null && existing.cardIds.isNotEmpty) return existing;
    return _createSession(deckId: deckId, isDailyRevision: false);
  }

  @override
  Future<FlashcardSessionModel> startDailySession() async {
    final sessions = await remote.getSessions();
    FlashcardSessionModel? existing;
    for (final s in sessions) {
      if (s.status == FlashcardSessionStatus.inProgress &&
          s.isDailyRevision &&
          s.cardIds.isNotEmpty) {
        existing = s;
        break;
      }
    }
    if (existing != null) return existing;
    return _createSession(deckId: '', isDailyRevision: true);
  }

  @override
  Future<void> saveSessionProgress(FlashcardSessionModel session) =>
      remote.saveSession(session.copyWith(lastActiveAt: DateTime.now()));

  @override
  Future<void> submitReview({
    required FlashcardSessionModel session,
    required FlashcardModel card,
    required ReviewQuality quality,
  }) async {
    final result = Sm2Scheduler.review(card, quality);
    final successful = quality.sm2Quality >= 3;
    final now = DateTime.now();

    final updated = card.copyWith(
      repetitions: result.repetitions,
      easinessFactor: result.easinessFactor,
      intervalDays: result.intervalDays,
      nextReviewAt: result.nextReviewAt,
      lastReviewedAt: now,
      totalReviews: card.totalReviews + 1,
      successfulReviews: card.successfulReviews + (successful ? 1 : 0),
      updatedAt: now,
    );
    await remote.saveCard(updated);
    await remote.recordReview(
      sessionId: session.id,
      cardId: card.id,
      quality: quality.sm2Quality,
    );
    debugPrint(
      '[FLASHCARD_REPO] Reviewed card ${card.id} q=${quality.sm2Quality} '
      '-> EF=${result.easinessFactor.toStringAsFixed(2)}, '
      'interval=${result.intervalDays}d',
    );
  }

  @override
  Future<FlashcardSessionModel> completeSession(
    FlashcardSessionModel session,
  ) async {
    final completed = session.copyWith(
      status: FlashcardSessionStatus.completed,
      currentIndex: session.cardIds.length,
      lastActiveAt: DateTime.now(),
      completedAt: DateTime.now(),
    );
    await remote.saveSession(completed);
    return completed;
  }

  // -------------------------------------------------------------------------
  // Summaries
  // -------------------------------------------------------------------------

  @override
  Future<void> saveSummary(DocumentSummaryModel summary) {
    final s = summary.userId.isEmpty
        ? DocumentSummaryModel(
            id: summary.id,
            userId: remote.currentUserId ?? '',
            title: summary.title,
            sourceFileName: summary.sourceFileName,
            sections: summary.sections,
            createdAt: summary.createdAt,
          )
        : summary;
    return remote.saveSummary(s);
  }

  @override
  Future<List<DocumentSummaryModel>> getSummaries() => remote.getSummaries();

  @override
  Future<DocumentSummaryModel?> getSummaryById(String id) =>
      remote.getSummaryById(id);

  @override
  Future<void> deleteSummary(String id) => remote.deleteSummary(id);

  // -------------------------------------------------------------------------
  // Library material reuse
  // -------------------------------------------------------------------------

  @override
  Future<List<LibraryMaterialModel>> getLibraryMaterials() =>
      materialPersistence.getAllMaterials();

  @override
  Future<UploadedDocumentModel> loadMaterialAsDocument(
    LibraryMaterialModel material,
  ) async {
    final fileType =
        SupportedDocumentType.tryFromExtension(material.fileType) ??
        SupportedDocumentType.pdf;
    final payload = PickedFilePayload(
      fileName: material.fileName,
      filePath: material.localFilePath,
      fileType: fileType,
      sizeBytes: material.fileSizeBytes,
    );
    return documentParser.parse(payload, enableOcr: false);
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  /// Due = never reviewed, or scheduled on/before end of today.
  bool _isDueToday(FlashcardModel card) {
    final next = card.nextReviewAt;
    if (next == null) return true;
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return !next.isAfter(endOfToday);
  }
}
