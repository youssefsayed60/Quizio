import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/constants/app_constants.dart';
import '../models/assistant_models.dart';

/// Firestore-backed store for AI assistant conversations.
///
/// Schema:
///   users/{uid}/assistant_chats/{chatId}
///     { id, title, createdAt, updatedAt, messages: [{role, text, createdAt}] }
///
/// All operations degrade gracefully to no-ops when the user is signed out
/// or Firestore is unreachable, so chatting still works offline-ish.
class AssistantChatHistoryService {
  static const int maxStoredMessages = 300;
  static const int maxTitleLength = 48;

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  AssistantChatHistoryService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth,
        _firestore = firestore;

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

  CollectionReference<Map<String, dynamic>>? get _chatsRef {
    final uid = _uid;
    if (uid == null) return null;
    return _resolvedFirestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .collection('assistant_chats');
  }

  /// Creates a new chat document and returns its id (null when signed out
  /// or unavailable — the caller keeps chatting without persistence).
  Future<String?> createChat({required String firstUserText}) async {
    final ref = _chatsRef;
    if (ref == null) return null;
    try {
      final doc = ref.doc();
      final now = DateTime.now();
      await doc.set({
        'id': doc.id,
        'title': _buildTitle(firstUserText),
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
        'messages': const [],
      });
      debugPrint('[CHAT_HISTORY] Created chat ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('[CHAT_HISTORY] createChat failed: $e');
      return null;
    }
  }

  /// Appends a single message to an existing chat and bumps updatedAt.
  Future<void> appendMessage(String chatId, ChatMessage message) async {
    final ref = _chatsRef;
    if (ref == null || chatId.isEmpty) return;
    try {
      await ref.doc(chatId).update({
        'updatedAt': Timestamp.fromDate(DateTime.now()),
        'messages': FieldValue.arrayUnion([
          {
            ...message.toMap(),
            'id': message.id,
          },
        ]),
      });
    } catch (e) {
      debugPrint('[CHAT_HISTORY] appendMessage failed: $e');
    }
  }

  /// Loads the most recent chats for the signed-in user.
  Future<List<AssistantChatSummary>> listChats({int limit = 20}) async {
    final ref = _chatsRef;
    if (ref == null) return const [];
    try {
      final snap = await ref
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map(_summaryFromDoc).toList();
    } catch (e) {
      debugPrint('[CHAT_HISTORY] listChats failed: $e');
      return const [];
    }
  }

  /// Loads a full chat including its message history.
  Future<AssistantChatDocument?> getChat(String chatId) async {
    final ref = _chatsRef;
    if (ref == null || chatId.isEmpty) return null;
    try {
      final doc = await ref.doc(chatId).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return _documentFromMap(doc.id, data);
    } catch (e) {
      debugPrint('[CHAT_HISTORY] getChat failed: $e');
      return null;
    }
  }

  Future<void> deleteChat(String chatId) async {
    final ref = _chatsRef;
    if (ref == null || chatId.isEmpty) return;
    try {
      await ref.doc(chatId).delete();
      debugPrint('[CHAT_HISTORY] Deleted chat $chatId');
    } catch (e) {
      debugPrint('[CHAT_HISTORY] deleteChat failed: $e');
    }
  }

  AssistantChatSummary _summaryFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final messages = (data['messages'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .toList();
    final lastText = messages.isEmpty
        ? ''
        : (messages.last['text'] as String? ?? '');
    return AssistantChatSummary(
      id: doc.id,
      title: (data['title'] as String? ?? '').trim().isNotEmpty
          ? data['title'] as String
          : 'Chat',
      messageCount: messages.length,
      lastMessagePreview: lastText.length > 80
          ? '${lastText.substring(0, 80)}…'
          : lastText,
      updatedAt: _dateFrom(data['updatedAt']) ?? DateTime.now(),
    );
  }

  AssistantChatDocument _documentFromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawMessages = (data['messages'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => ChatMessage.fromMap(m.cast<String, dynamic>()))
        .where((m) => m.text.trim().isNotEmpty)
        .toList();
    // Defensive cap for very long chats.
    final messages = rawMessages.length > maxStoredMessages
        ? rawMessages.sublist(rawMessages.length - maxStoredMessages)
        : rawMessages;
    return AssistantChatDocument(
      id: id,
      title: (data['title'] as String? ?? '').trim(),
      messages: messages,
      createdAt: _dateFrom(data['createdAt']) ?? DateTime.now(),
      updatedAt: _dateFrom(data['updatedAt']) ?? DateTime.now(),
    );
  }

  static DateTime? _dateFrom(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  static String _buildTitle(String text) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return 'Chat';
    return cleaned.length > maxTitleLength
        ? '${cleaned.substring(0, maxTitleLength)}…'
        : cleaned;
  }
}
