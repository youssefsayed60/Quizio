import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../../core/supabase/supabase_db.dart';
import '../models/document_summary_model.dart';
import '../models/flashcard_deck_model.dart';
import '../models/flashcard_model.dart';
import '../models/flashcard_session_model.dart';

/// Supabase-backed store for flashcard decks, cards (with SM-2 state),
/// resumable study sessions, review logs, and saved summaries.
class FlashcardRemoteService {
  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;

  FlashcardRemoteService({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
  }) : _injectedAuth = auth,
       _injectedSupabase = supabase;

  FirebaseAuth get _resolvedAuth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;

  String? get _uid {
    try {
      final uid = _resolvedAuth.currentUser?.uid;
      return (uid != null && uid.isNotEmpty) ? uid : null;
    } catch (_) {
      return null;
    }
  }

  /// The signed-in user's id, or null when unauthenticated.
  String? get currentUserId => _uid;

  String get _requireUid {
    final uid = _uid;
    if (uid == null) {
      throw StateError('FlashcardRemoteService requires a signed-in user.');
    }
    return uid;
  }

  // -------------------------------------------------------------------------
  // Decks
  // -------------------------------------------------------------------------

  Future<List<FlashcardDeckModel>> getDecks() async {
    final uid = _requireUid;
    final rows = await _db
        .from(SupabaseTables.flashcardDecks)
        .select()
        .eq('user_id', uid)
        .order('updated_at', ascending: false);
    final decks = (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => FlashcardDeckModel.fromMap(SupabaseDb.deckRowToCamelMap(r)))
        .toList();
    debugPrint('[FLASHCARD_REMOTE] READ decks: count=${decks.length}');
    return decks;
  }

  Future<FlashcardDeckModel?> getDeckById(String id) async {
    final uid = _requireUid;
    final row = await _db
        .from(SupabaseTables.flashcardDecks)
        .select()
        .eq('user_id', uid)
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return FlashcardDeckModel.fromMap(SupabaseDb.deckRowToCamelMap(row));
  }

  Future<void> saveDeck(FlashcardDeckModel deck) async {
    final uid = _requireUid;
    final map = deck.toMap()..['userId'] = uid;
    await _db
        .from(SupabaseTables.flashcardDecks)
        .upsert(SupabaseDb.deckCamelToRow(map), onConflict: 'id');
  }

  /// Deletes a deck and every card that belongs to it (ON DELETE CASCADE).
  Future<void> deleteDeck(String deckId) async {
    final uid = _requireUid;
    await _db
        .from(SupabaseTables.flashcards)
        .delete()
        .eq('user_id', uid)
        .eq('deck_id', deckId);
    await _db
        .from(SupabaseTables.flashcardDecks)
        .delete()
        .eq('user_id', uid)
        .eq('id', deckId);
    debugPrint('[FLASHCARD_REMOTE] DELETED deck: id=$deckId');
  }

  // -------------------------------------------------------------------------
  // Cards
  // -------------------------------------------------------------------------

  Future<List<FlashcardModel>> getAllCards() async {
    final uid = _requireUid;
    final rows = await _db
        .from(SupabaseTables.flashcards)
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: true);
    final cards = (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => FlashcardModel.fromMap(SupabaseDb.cardRowToCamelMap(r)))
        .toList();
    debugPrint('[FLASHCARD_REMOTE] READ cards: count=${cards.length}');
    return cards;
  }

  Future<List<FlashcardModel>> getCardsForDeck(String deckId) async {
    final uid = _requireUid;
    final rows = await _db
        .from(SupabaseTables.flashcards)
        .select()
        .eq('user_id', uid)
        .eq('deck_id', deckId)
        .order('created_at', ascending: true);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map((r) => FlashcardModel.fromMap(SupabaseDb.cardRowToCamelMap(r)))
        .toList();
  }

  Future<FlashcardModel?> getCardById(String id) async {
    final uid = _requireUid;
    final row = await _db
        .from(SupabaseTables.flashcards)
        .select()
        .eq('user_id', uid)
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return FlashcardModel.fromMap(SupabaseDb.cardRowToCamelMap(row));
  }

  Future<void> saveCard(FlashcardModel card) async {
    final uid = _requireUid;
    final map = card.toMap()..['userId'] = uid;
    await _db
        .from(SupabaseTables.flashcards)
        .upsert(SupabaseDb.cardCamelToRow(map), onConflict: 'id');
  }

  Future<void> saveCards(List<FlashcardModel> cards) async {
    if (cards.isEmpty) return;
    final uid = _requireUid;
    final rows = cards
        .map((c) => SupabaseDb.cardCamelToRow(c.toMap()..['userId'] = uid))
        .toList();
    await _db
        .from(SupabaseTables.flashcards)
        .upsert(rows, onConflict: 'id');
  }

  Future<void> deleteCard(String id) async {
    final uid = _requireUid;
    await _db
        .from(SupabaseTables.flashcards)
        .delete()
        .eq('user_id', uid)
        .eq('id', id);
  }

  // -------------------------------------------------------------------------
  // Study sessions (resumable)
  // -------------------------------------------------------------------------

  Future<List<FlashcardSessionModel>> getSessions() async {
    final uid = _requireUid;
    final rows = await _db
        .from(SupabaseTables.flashcardSessions)
        .select()
        .eq('user_id', uid)
        .order('last_active_at', ascending: false);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(
          (r) =>
              FlashcardSessionModel.fromMap(SupabaseDb.sessionRowToCamelMap(r)),
        )
        .toList();
  }

  Future<void> saveSession(FlashcardSessionModel session) async {
    final uid = _requireUid;
    final map = session.toMap()..['userId'] = uid;
    await _db
        .from(SupabaseTables.flashcardSessions)
        .upsert(SupabaseDb.sessionCamelToRow(map), onConflict: 'id');
  }

  Future<void> recordReview({
    required String sessionId,
    required String cardId,
    required int quality,
  }) async {
    final uid = _requireUid;
    await _db.from(SupabaseTables.flashcardSessionReviews).insert({
      'session_id': sessionId,
      'user_id': uid,
      'card_id': cardId,
      'quality': quality,
      'reviewed_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // -------------------------------------------------------------------------
  // Summaries
  // -------------------------------------------------------------------------

  Future<void> saveSummary(DocumentSummaryModel summary) async {
    final uid = _requireUid;
    final map = summary.toMap()..['userId'] = uid;
    await _db
        .from(SupabaseTables.flashcardSummaries)
        .upsert(SupabaseDb.summaryCamelToRow(map), onConflict: 'id');
  }

  Future<List<DocumentSummaryModel>> getSummaries() async {
    final uid = _requireUid;
    final rows = await _db
        .from(SupabaseTables.flashcardSummaries)
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(
          (r) =>
              DocumentSummaryModel.fromMap(SupabaseDb.summaryRowToCamelMap(r)),
        )
        .toList();
  }

  Future<DocumentSummaryModel?> getSummaryById(String id) async {
    final uid = _requireUid;
    final row = await _db
        .from(SupabaseTables.flashcardSummaries)
        .select()
        .eq('user_id', uid)
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return DocumentSummaryModel.fromMap(SupabaseDb.summaryRowToCamelMap(row));
  }

  Future<void> deleteSummary(String id) async {
    final uid = _requireUid;
    await _db
        .from(SupabaseTables.flashcardSummaries)
        .delete()
        .eq('user_id', uid)
        .eq('id', id);
  }
}
