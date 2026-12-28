import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/utils/Gemini/gemini_service.dart';
import '../../../library/data/models/library_material_model.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../../../upload/data/services/document_parser_service.dart';
import '../../../upload/data/services/file_picker_service.dart';
import '../../../upload/data/services/quiz_material_persistence_service.dart';
import '../models/assistant_models.dart';
import 'performance_analytics_service.dart';

/// A single uploaded study material excerpt made available to the assistant.
class StudyMaterialExcerpt {
  final String fileName;
  final String text;

  const StudyMaterialExcerpt({required this.fileName, required this.text});
}

/// Everything the assistant knows about the student before a conversation:
/// study-material excerpts, weak topics and overall activity level.
class AssistantContext {
  final List<StudyMaterialExcerpt> materials;
  final List<TopicStat> weakTopics;
  final int totalAttempts;
  final double overallAccuracy;

  const AssistantContext({
    this.materials = const [],
    this.weakTopics = const [],
    this.totalAttempts = 0,
    this.overallAccuracy = 0,
  });

  bool get hasMaterials => materials.isNotEmpty;
}

/// An active Gemini chat session. Maintains conversation history so the
/// student can ask follow-up questions naturally.
class AssistantChatSession {
  final ChatSession _chat;

  AssistantChatSession._(this._chat);

  /// Sends [text] and returns the assistant reply. Throws on AI failures —
  /// callers are expected to surface a friendly error and allow retry.
  Future<String> sendMessage(String text) async {
    final response = await _chat.sendMessage(Content.text(text));
    final reply = response.text?.trim() ?? '';
    if (reply.isEmpty) {
      throw Exception('The assistant returned an empty response.');
    }
    return reply;
  }
}

/// Builds the student context (materials + performance) and creates
/// bilingual Gemini chat sessions for the AI study assistant.
class AssistantChatService {
  static const String defaultModelName = 'gemini-3.1-flash-lite';
  static const int _maxMaterials = 4;
  static const int _charsPerMaterial = 6000;
  static const int _maxContextChars = 24000;

  final QuizMaterialPersistenceService _materialPersistence;
  final DocumentParserService _documentParser;
  final PerformanceAnalyticsService _analytics;
  final GeminiService _gemini;

  /// Parsed-text cache keyed by material id + update timestamp so reopening
  /// the chat does not re-parse every file.
  final Map<String, String> _extractedTextCache = {};

  AssistantChatService({
    required QuizMaterialPersistenceService materialPersistence,
    required DocumentParserService documentParser,
    required PerformanceAnalyticsService analytics,
    GeminiService? gemini,
  }) : _materialPersistence = materialPersistence,
       _documentParser = documentParser,
       _analytics = analytics,
       _gemini = gemini ?? GeminiService();

  /// Gathers uploaded materials (as text excerpts) and the latest
  /// performance report to personalize the assistant.
  Future<AssistantContext> buildContext() async {
    final materials = await _loadMaterialExcerpts();

    PerformanceReport report;
    try {
      report = await _analytics.analyze(attemptLimit: 150);
    } catch (e) {
      debugPrint('[ASSISTANT] Analytics unavailable for context: $e');
      report = const PerformanceReport();
    }

    debugPrint(
      '[ASSISTANT] Context ready: ${materials.length} material(s), '
      '${report.weakTopics.length} weak topic(s), '
      '${report.totalAttempts} attempts',
    );

    return AssistantContext(
      materials: materials,
      weakTopics: report.weakTopics,
      totalAttempts: report.totalAttempts,
      overallAccuracy: report.overallAccuracy,
    );
  }

  /// Creates a new chat session grounded in [context]. When [history] is
  /// provided (resumed chat), it is replayed so follow-ups keep context.
  AssistantChatSession startSession(
    AssistantContext context, {
    List<ChatMessage> history = const [],
  }) {
    final model = _gemini.createModel(
      systemInstruction: Content.system(_buildSystemInstruction(context)),
    );
    final contents = history
        .where((m) => m.text.trim().isNotEmpty && !m.isError)
        .map((m) => Content(m.isUser ? 'user' : 'model', [TextPart(m.text)]))
        .toList();
    return AssistantChatSession._(model.startChat(history: contents));
  }

  Future<List<StudyMaterialExcerpt>> _loadMaterialExcerpts() async {
    List<LibraryMaterialModel> materials;
    try {
      materials = await _materialPersistence.getAllMaterials();
    } catch (e) {
      debugPrint('[ASSISTANT] Failed to list materials: $e');
      return const [];
    }
    if (materials.isEmpty) return const [];

    final excerpts = <StudyMaterialExcerpt>[];
    var budget = _maxContextChars;

    for (final material in materials.take(_maxMaterials)) {
      if (budget <= 500) break;
      try {
        final text = await _extractMaterialText(material);
        if (text.trim().isEmpty) continue;
        final clipped = text.length > _charsPerMaterial
            ? text.substring(0, _charsPerMaterial)
            : text;
        final allowed = clipped.length > budget ? budget : clipped.length;
        excerpts.add(
          StudyMaterialExcerpt(
            fileName: material.fileName,
            text: clipped.substring(0, allowed),
          ),
        );
        budget -= allowed;
      } catch (e) {
        debugPrint('[ASSISTANT] Skipping material ${material.fileName}: $e');
      }
    }
    return excerpts;
  }

  Future<String> _extractMaterialText(LibraryMaterialModel material) async {
    final cacheKey =
        '${material.id}_${material.updatedAt?.toIso8601String() ?? material.createdAt.toIso8601String()}';
    final cached = _extractedTextCache[cacheKey];
    if (cached != null) return cached;

    final fileType =
        SupportedDocumentType.tryFromExtension(
          material.fileType.toString().replaceAll('.', ''),
        ) ??
        SupportedDocumentType.pdf;

    final parsed = await _documentParser.parse(
      PickedFilePayload(
        fileName: material.fileName,
        filePath: material.localFilePath,
        fileType: fileType,
        sizeBytes: material.fileSizeBytes,
      ),
      enableOcr: false,
    );

    final text = parsed.extractedText;
    if (text.trim().isNotEmpty) {
      _extractedTextCache[cacheKey] = text;
    }
    return text;
  }

  String _buildSystemInstruction(AssistantContext context) {
    final buffer = StringBuffer()
      ..writeln(
        'You are Quizio, a friendly AI study assistant inside a student '
        'learning app. You tutor students in any academic subject.',
      )
      ..writeln()
      ..writeln('CORE RULES:')
      ..writeln(
        '- Support BOTH Arabic and English. Always reply in the same '
        'language the student writes in. If the student mixes languages, '
        'use the dominant one. Never refuse to answer in Arabic.',
      )
      ..writeln(
        '- When STUDY MATERIAL excerpts are provided below, treat them as '
        'the PRIMARY reference. Ground your explanations in them and prefer '
        'their terminology and facts.',
      )
      ..writeln(
        '- NEVER invent facts, citations, formulas, or statistics. If the '
        'material does not cover the question, say so briefly, then answer '
        'from general academic knowledge and clearly flag what is '
        'uncertain.',
      )
      ..writeln(
        '- Explain concepts in simple, clear language. Define technical '
        'terms the first time you use them.',
      )
      ..writeln(
        '- Give concrete examples when they make a concept easier to '
        'understand, especially for "explain X" requests.',
      )
      ..writeln(
        '- Adapt the depth to the student\'s academic level. If the level '
        'is unclear, default to a clear, beginner-friendly explanation and '
        'offer to go deeper.',
      )
      ..writeln(
        '- This is a conversation: remember earlier messages, answer '
        'follow-up questions naturally, and build on what was already said.',
      )
      ..writeln(
        '- For "explain <concept>" requests, structure the answer as: '
        '(1) simple definition, (2) key points, (3) a concrete example, '
        '(4) a common mistake or a quick self-check question.',
      )
      ..writeln(
        '- Keep answers focused and readable. Short paragraphs and simple '
        'lists are fine; avoid walls of text.',
      )
      ..writeln(
        '- RESPONSE FORMAT: Start EVERY reply with a short, descriptive '
        'title on the very first line wrapped in double asterisks, e.g. '
        '"**Photosynthesis Explained**". Write the body on the following '
        'lines. Use **double asterisks** to bold key terms and start list '
        'items with "- ".',
      );

    if (context.totalAttempts > 0 || context.weakTopics.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('STUDENT PERFORMANCE CONTEXT:')
        ..writeln(
          '- Completed quizzes: ${context.totalAttempts} '
          '(average score ${context.overallAccuracy.round()}%)',
        );
      if (context.weakTopics.isNotEmpty) {
        buffer.writeln('- Topics needing revision:');
        for (final t in context.weakTopics.take(5)) {
          buffer.writeln(
            '  • ${t.topic} — ${t.accuracy.round()}% mastery '
            '(${t.incorrect} mistakes)',
          );
        }
        buffer.writeln(
          '- You may proactively suggest reviewing these topics when '
          'relevant, but always answer the student\'s actual question first.',
        );
      }
    }

    if (context.hasMaterials) {
      buffer
        ..writeln()
        ..writeln('STUDY MATERIAL EXCERPTS (primary reference):');
      for (final m in context.materials) {
        buffer
          ..writeln('--- ${m.fileName} ---')
          ..writeln(m.text)
          ..writeln();
      }
    } else {
      buffer
        ..writeln()
        ..writeln(
          'NOTE: The student has not uploaded study materials yet. Answer '
          'from general academic knowledge and suggest uploading notes for '
          'more grounded answers.',
        );
    }

    return buffer.toString();
  }
}
