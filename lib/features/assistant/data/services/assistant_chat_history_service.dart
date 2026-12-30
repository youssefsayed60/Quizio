import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:uuid/uuid.dart';

import '../../../../core/supabase/supabase_db.dart';
import '../models/assistant_models.dart';

/// Supabase-backed store for AI assistant conversations.
///
/// Tables:
///   assistant_chats (id, user_id, title, created_at, updated_at)
///   assistant_chat_messages (id, chat_id, user_id, role, text, is_error, created_at)
class AssistantChatHistoryService {
  static const int maxStoredMessages = 300;
  static const int maxTitleLength = 48;

  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;
  final Uuid _uuid;

  AssistantChatHistoryService({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
    Uuid? uuid,
  }) : _injectedAuth = auth,
       _injectedSupabase = supabase,
       _uuid = uuid ?? const Uuid();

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

  /// Creates a new chat row and returns its id (null when signed out
  /// or unavailable — the caller keeps chatting without persistence).
  Future<String?> createChat({required String firstUserText}) async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final chatId = _uuid.v4();
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await _db.from(SupabaseTables.assistantChats).insert({
        'id': chatId,
        'user_id': uid,
        'title': _buildTitle(firstUserText),
        'created_at': nowIso,
        'updated_at': nowIso,
      });
      debugPrint('[CHAT_HISTORY] Created chat $chatId');
      return chatId;
    } catch (e) {
      debugPrint('[CHAT_HISTORY] createChat failed: $e');
      return null;
    }
  }

  /// Inserts a message into `assistant_chat_messages` and bumps `updated_at`.
  Future<void> appendMessage(String chatId, ChatMessage message) async {
    final uid = _uid;
    if (uid == null || chatId.isEmpty) return;
    try {
      final msgId = message.id.isNotEmpty ? message.id : _uuid.v4();
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await _db.from(SupabaseTables.assistantChatMessages).upsert({
        'id': msgId,
        'chat_id': chatId,
        'user_id': uid,
        'role': message.isUser ? 'user' : 'assistant',
        'text': message.text,
        'is_error': message.isError,
        'created_at': message.createdAt.toUtc().toIso8601String(),
      }, onConflict: 'id');

      await _db
          .from(SupabaseTables.assistantChats)
          .update({'updated_at': nowIso})
          .eq('id', chatId)
          .eq('user_id', uid);
    } catch (e) {
      debugPrint('[CHAT_HISTORY] appendMessage failed: $e');
    }
  }

  /// Loads the most recent chats for the signed-in user.
  Future<List<AssistantChatSummary>> listChats({int limit = 20}) async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final chatRows = await _db
          .from(SupabaseTables.assistantChats)
          .select('id, title, updated_at, assistant_chat_messages(id, text, created_at)')
          .eq('user_id', uid)
          .order('updated_at', ascending: false)
          .limit(limit);

      return (chatRows as List).cast<Map<String, dynamic>>().map((row) {
        final rawMessages =
            (row['assistant_chat_messages'] as List<dynamic>? ?? const [])
                .whereType<Map>()
                .map((m) => m.cast<String, dynamic>())
                .toList()
              ..sort((a, b) {
                final da =
                    SupabaseDb.parseDateTime(a['created_at']) ?? DateTime(1970);
                final db =
                    SupabaseDb.parseDateTime(b['created_at']) ?? DateTime(1970);
                return da.compareTo(db);
              });

        final lastText = rawMessages.isEmpty
            ? ''
            : (rawMessages.last['text'] as String? ?? '');
        final rawTitle = (row['title'] as String? ?? '').trim();

        return AssistantChatSummary(
          id: (row['id'] ?? '').toString(),
          title: rawTitle.isNotEmpty ? rawTitle : 'Chat',
          messageCount: rawMessages.length,
          lastMessagePreview: lastText.length > 80
              ? '${lastText.substring(0, 80)}…'
              : lastText,
          updatedAt:
              SupabaseDb.parseDateTime(row['updated_at']) ?? DateTime.now(),
        );
      }).toList();
    } catch (e) {
      debugPrint('[CHAT_HISTORY] listChats failed: $e');
      return const [];
    }
  }

  /// Loads a full chat including its message history.
  Future<AssistantChatDocument?> getChat(String chatId) async {
    final uid = _uid;
    if (uid == null || chatId.isEmpty) return null;
    try {
      final chatRow = await _db
          .from(SupabaseTables.assistantChats)
          .select()
          .eq('id', chatId)
          .eq('user_id', uid)
          .maybeSingle();
      if (chatRow == null) return null;

      final msgRows = await _db
          .from(SupabaseTables.assistantChatMessages)
          .select()
          .eq('chat_id', chatId)
          .eq('user_id', uid)
          .order('created_at', ascending: true)
          .limit(maxStoredMessages);

      final messages = (msgRows as List)
          .cast<Map<String, dynamic>>()
          .map(
            (m) => ChatMessage.fromMap({
              'id': m['id'],
              'role': m['role'],
              'text': m['text'],
              'isError': m['is_error'] ?? false,
              'createdAt': m['created_at'],
            }),
          )
          .where((m) => m.text.trim().isNotEmpty)
          .toList();

      return AssistantChatDocument(
        id: (chatRow['id'] ?? '').toString(),
        title: (chatRow['title'] as String? ?? '').trim(),
        messages: messages,
        createdAt:
            SupabaseDb.parseDateTime(chatRow['created_at']) ?? DateTime.now(),
        updatedAt:
            SupabaseDb.parseDateTime(chatRow['updated_at']) ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('[CHAT_HISTORY] getChat failed: $e');
      return null;
    }
  }

  Future<void> deleteChat(String chatId) async {
    final uid = _uid;
    if (uid == null || chatId.isEmpty) return;
    try {
      await _db
          .from(SupabaseTables.assistantChats)
          .delete()
          .eq('id', chatId)
          .eq('user_id', uid);
      debugPrint('[CHAT_HISTORY] Deleted chat $chatId');
    } catch (e) {
      debugPrint('[CHAT_HISTORY] deleteChat failed: $e');
    }
  }

  static String _buildTitle(String text) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return 'Chat';
    return cleaned.length > maxTitleLength
        ? '${cleaned.substring(0, maxTitleLength)}…'
        : cleaned;
  }
}
