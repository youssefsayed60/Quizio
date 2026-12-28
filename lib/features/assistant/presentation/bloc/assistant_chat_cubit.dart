import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/assistant_models.dart';
import '../../data/services/assistant_chat_history_service.dart';
import '../../data/services/assistant_chat_service.dart';

enum AssistantChatStatus { loading, ready, error }

class AssistantChatState extends Equatable {
  final AssistantChatStatus status;
  final List<ChatMessage> messages;
  final bool isSending;
  final String? errorMessage;
  final bool hasStudyMaterials;
  final int materialCount;
  final String? chatId;
  final String? chatTitle;

  const AssistantChatState({
    this.status = AssistantChatStatus.loading,
    this.messages = const [],
    this.isSending = false,
    this.errorMessage,
    this.hasStudyMaterials = false,
    this.materialCount = 0,
    this.chatId,
    this.chatTitle,
  });

  AssistantChatState copyWith({
    AssistantChatStatus? status,
    List<ChatMessage>? messages,
    bool? isSending,
    String? errorMessage,
    bool clearError = false,
    bool? hasStudyMaterials,
    int? materialCount,
    String? chatId,
    String? chatTitle,
  }) {
    return AssistantChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      hasStudyMaterials: hasStudyMaterials ?? this.hasStudyMaterials,
      materialCount: materialCount ?? this.materialCount,
      chatId: chatId ?? this.chatId,
      chatTitle: chatTitle ?? this.chatTitle,
    );
  }

  @override
  List<Object?> get props => [
        status,
        messages,
        isSending,
        errorMessage,
        hasStudyMaterials,
        materialCount,
        chatId,
        chatTitle,
      ];
}

/// Drives the AI study assistant conversation: builds the student context,
/// opens a Gemini chat session, persists messages to Firestore and supports
/// resuming previous conversations.
class AssistantChatCubit extends Cubit<AssistantChatState> {
  final AssistantChatService _chatService;
  final AssistantChatHistoryService _historyService;
  final String _welcomeText;
  final String? _initialPrompt;
  final String? _resumeChatId;
  final Uuid _uuid;

  AssistantChatSession? _session;
  String? _retryableText;

  AssistantChatCubit({
    required AssistantChatService chatService,
    required AssistantChatHistoryService historyService,
    required String welcomeText,
    String? initialPrompt,
    String? resumeChatId,
    Uuid? uuid,
  })  : _chatService = chatService,
        _historyService = historyService,
        _welcomeText = welcomeText,
        _initialPrompt = initialPrompt,
        _resumeChatId = resumeChatId,
        _uuid = uuid ?? const Uuid(),
        super(const AssistantChatState());

  /// Loads materials + performance context, then opens the chat session —
  /// either a fresh one or a resumed conversation when [resumeChatId] is set.
  Future<void> start() async {
    emit(state.copyWith(status: AssistantChatStatus.loading));
    try {
      final context = await _chatService.buildContext();

      // Resume an existing conversation when possible.
      if (_resumeChatId != null && _resumeChatId.isNotEmpty) {
        final doc = await _historyService.getChat(_resumeChatId);
        if (doc != null) {
          _session = _chatService.startSession(
            context,
            history: doc.messages,
          );
          emit(
            state.copyWith(
              status: AssistantChatStatus.ready,
              messages: doc.messages,
              hasStudyMaterials: context.hasMaterials,
              materialCount: context.materials.length,
              chatId: doc.id,
              chatTitle: doc.title,
            ),
          );
          return;
        }
        debugPrint('[CHAT] Resume target $_resumeChatId not found, starting fresh.');
      }

      _session = _chatService.startSession(context);
      emit(
        state.copyWith(
          status: AssistantChatStatus.ready,
          messages: [
            ChatMessage(
              id: _uuid.v4(),
              role: ChatRole.assistant,
              text: _welcomeText,
              createdAt: DateTime.now(),
            ),
          ],
          hasStudyMaterials: context.hasMaterials,
          materialCount: context.materials.length,
        ),
      );

      final prompt = _initialPrompt?.trim();
      if (prompt != null && prompt.isNotEmpty) {
        await sendMessage(prompt);
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: AssistantChatStatus.error,
          errorMessage: _classifyError(e),
        ),
      );
    }
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isSending) return;
    await _deliver(text, appendUserMessage: true);
  }

  /// Re-sends the last message that failed, without duplicating the
  /// user's bubble in the transcript.
  Future<void> retryLast() async {
    final text = _retryableText;
    if (text == null || text.isEmpty || state.isSending) return;
    _removeErrorBubbles();
    await _deliver(text, appendUserMessage: false);
  }

  Future<void> _deliver(
    String text, {
    required bool appendUserMessage,
  }) async {
    final session = _session;
    if (session == null) {
      emit(state.copyWith(errorMessage: 'generic'));
      return;
    }

    var messages = state.messages;
    ChatMessage? userMessage;
    if (appendUserMessage) {
      userMessage = ChatMessage(
        id: _uuid.v4(),
        role: ChatRole.user,
        text: text,
        createdAt: DateTime.now(),
      );
      messages = [...messages, userMessage];
    }

    emit(state.copyWith(messages: messages, isSending: true));

    // Persist the user message as soon as it is sent.
    if (userMessage != null) {
      await _persistMessage(userMessage, seedTitle: text);
    }

    try {
      final reply = await session.sendMessage(text);
      _retryableText = null;
      final assistantMessage = ChatMessage(
        id: _uuid.v4(),
        role: ChatRole.assistant,
        text: reply,
        createdAt: DateTime.now(),
      );
      emit(
        state.copyWith(
          messages: [...state.messages, assistantMessage],
          isSending: false,
        ),
      );
      await _persistMessage(assistantMessage);
    } catch (e) {
      _retryableText = text;
      final errorBubble = ChatMessage(
        id: _uuid.v4(),
        role: ChatRole.assistant,
        text: _classifyError(e),
        createdAt: DateTime.now(),
        isError: true,
      );
      emit(
        state.copyWith(
          messages: [...state.messages, errorBubble],
          isSending: false,
        ),
      );
    }
  }

  /// Ensures a Firestore chat document exists, then appends [message].
  /// Failures are swallowed inside the history service.
  Future<void> _persistMessage(
    ChatMessage message, {
    String? seedTitle,
  }) async {
    try {
      var chatId = state.chatId;
      if (chatId == null || chatId.isEmpty) {
        chatId = await _historyService.createChat(
          firstUserText: seedTitle ?? message.text,
        );
        if (chatId == null) return; // signed out / offline -> skip
        emit(state.copyWith(chatId: chatId));
      }
      await _historyService.appendMessage(chatId, message);
    } catch (e) {
      // Persistence is best-effort; never break the chat UX.
    }
  }

  void _removeErrorBubbles() {
    final cleaned = state.messages.where((m) => !m.isError).toList();
    if (cleaned.length != state.messages.length) {
      emit(state.copyWith(messages: cleaned));
    }
  }

  void clearError() => emit(state.copyWith(clearError: true));

  static String _classifyError(Object e) {
    final raw = e.toString();
    if (raw.contains('network') ||
        raw.contains('SocketException') ||
        raw.contains('Failed host lookup') ||
        raw.contains('Connection') ||
        raw.contains('timeout') ||
        raw.contains('Timeout')) {
      return 'connection';
    }
    return 'generic';
  }
}
