import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/document_summary_model.dart';
import '../models/flashcard_deck_model.dart';
import '../models/flashcard_model.dart';
import '../models/flashcard_session_model.dart';

/// Firestore-backed store for flashcard decks, cards (with SM-2 state),
/// resumable study sessions, review logs, and saved summaries.
///
/// Schema (all under the signed-in user's document):
///   users/{uid}/flashcard_decks/{deckId}
///   users/{uid}/flashcards/{cardId}              (field: deckId)
///   users/{uid}/flashcard_sessions/{sessionId}
///   users/{uid}/flashcard_sessions/{id}/reviews/{reviewId}
///   users/{uid}/flashcard_summaries/{summaryId}
class FlashcardRemoteService {
  static const int _batchLimit = 400;

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  FlashcardRemoteService({
    this._auth,
    this._firestore,
  });

  FirebaseAuth get _resolvedAuth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _resolvedFirestore =>
      _firestore ?? FirebaseFirestore.instance;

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

  DocumentReference<Map<String, dynamic>> get _userRef {
    final uid = _uid;
    if (uid == null) {
      throw StateError('FlashcardRemoteService requires a signed-in user.');
    }
    return _resolvedFirestore
        .collection(AppConstants.usersCollection)
        .doc(uid);
  }

  CollectionReference<Map<String, dynamic>> get _decksRef =>
      _userRef.collection('flashcard_decks');
  CollectionReference<Map<String, dynamic>> get _cardsRef =>
      _userRef.collection('flashcards');
  CollectionReference<Map<String, dynamic>> get _sessionsRef =>
      _userRef.collection('flashcard_sessions');
  CollectionReference<Map<String, dynamic>> get _summariesRef =>
      _userRef.collection('flashcard_summaries');

  // -------------------------------------------------------------------------
  // Decks
  // -------------------------------------------------------------------------

  Future<List<FlashcardDeckModel>> getDecks() async {
    final snap = await _decksRef.get();
    final decks = snap.docs
        .map((d) => FlashcardDeckModel.fromMap(d.data()))
        .toList();
    decks.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    debugPrint('[FLASHCARD_REMOTE] READ decks: count=${decks.length}');
    return decks;
  }

  Future<FlashcardDeckModel?> getDeckById(String id) async {
    final doc = await _decksRef.doc(id).get();
    if (!doc.exists) return null;
    return FlashcardDeckModel.fromMap(doc.data()!);
  }

  Future<void> saveDeck(FlashcardDeckModel deck) async {
    await _decksRef.doc(deck.id).set(deck.toMap());
  }

  /// Deletes a deck and every card that belongs to it.
  Future<void> deleteDeck(String deckId) async {
    final cards = await _cardsRef
        .where('deckId', isEqualTo: deckId)
        .get();
    var batch = _resolvedFirestore.batch();
    var ops = 0;
    for (final doc in cards.docs) {
      batch.delete(doc.reference);
      if (++ops >= _batchLimit) {
        await batch.commit();
        batch = _resolvedFirestore.batch();
        ops = 0;
      }
    }
    batch.delete(_decksRef.doc(deckId));
    await batch.commit();
    debugPrint('[FLASHCARD_REMOTE] DELETED deck: id=$deckId '
        '(${cards.docs.length} cards)');
  }

  // -------------------------------------------------------------------------
  // Cards
  // -------------------------------------------------------------------------

  Future<List<FlashcardModel>> getAllCards() async {
    final snap = await _cardsRef.get();
    final cards = snap.docs
        .map((d) => FlashcardModel.fromMap(d.data()))
        .toList();
    cards.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    debugPrint('[FLASHCARD_REMOTE] READ cards: count=${cards.length}');
    return cards;
  }

  Future<List<FlashcardModel>> getCardsForDeck(String deckId) async {
    final snap = await _cardsRef
        .where('deckId', isEqualTo: deckId)
        .get();
    final cards = snap.docs
        .map((d) => FlashcardModel.fromMap(d.data()))
        .toList();
    cards.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return cards;
  }

  Future<FlashcardModel?> getCardById(String id) async {
    final doc = await _cardsRef.doc(id).get();
    if (!doc.exists) return null;
    return FlashcardModel.fromMap(doc.data()!);
  }

  Future<void> saveCard(FlashcardModel card) =>
      _cardsRef.doc(card.id).set(card.toMap());

  Future<void> saveCards(List<FlashcardModel> cards) async {
    var batch = _resolvedFirestore.batch();
    var ops = 0;
    for (final card in cards) {
      batch.set(_cardsRef.doc(card.id), card.toMap());
      if (++ops >= _batchLimit) {
        await batch.commit();
        batch = _resolvedFirestore.batch();
        ops = 0;
      }
    }
    await batch.commit();
  }

  Future<void> deleteCard(String id) async {
    await _cardsRef.doc(id).delete();
  }

  // -------------------------------------------------------------------------
  // Study sessions (resumable)
  // -------------------------------------------------------------------------

  Future<List<FlashcardSessionModel>> getSessions() async {
    final snap = await _sessionsRef.get();
    final sessions = snap.docs
        .map((d) => FlashcardSessionModel.fromMap(d.data()))
        .toList();
    sessions.sort((a, b) => b.lastActiveAt.compareTo(a.lastActiveAt));
    return sessions;
  }

  Future<void> saveSession(FlashcardSessionModel session) async {
    await _sessionsRef.doc(session.id).set(session.toMap());
  }

  Future<void> recordReview({
    required String sessionId,
    required String cardId,
    required int quality,
  }) async {
    await _sessionsRef
        .doc(sessionId)
        .collection('reviews')
        .add({
      'cardId': cardId,
      'quality': quality,
      'reviewedAt': DateTime.now().toIso8601String(),
    });
  }

  // -------------------------------------------------------------------------
  // Summaries
  // -------------------------------------------------------------------------

  Future<void> saveSummary(DocumentSummaryModel summary) async {
    await _summariesRef.doc(summary.id).set(summary.toMap());
  }

  Future<List<DocumentSummaryModel>> getSummaries() async {
    final snap = await _summariesRef.get();
    final summaries = snap.docs
        .map((d) => DocumentSummaryModel.fromMap(d.data()))
        .toList();
    summaries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return summaries;
  }

  Future<DocumentSummaryModel?> getSummaryById(String id) async {
    final doc = await _summariesRef.doc(id).get();
    if (!doc.exists) return null;
    return DocumentSummaryModel.fromMap(doc.data()!);
  }

  Future<void> deleteSummary(String id) async {
    await _summariesRef.doc(id).delete();
  }
}
