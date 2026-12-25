import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../../../../core/utils/Gemini/gemini_service.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../models/document_summary_model.dart';
import '../models/flashcard_draft_model.dart';
import '../../../upload/domain/errors/upload_exception.dart';

/// Handles Gemini calls for AI flashcard generation and document summaries.
class FlashcardAiService {
  static const String defaultModelName = 'gemini-3.1-flash-lite';
  static const int _maxSourceTextChars = 60000;

  final Uuid _uuid;

  FlashcardAiService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  /// Generates flashcard drafts from academic content.
  ///
  /// [documents] provide file context; when [sourceTextOverride] is given it
  /// replaces the extracted text (used for "selected sections" generation).
  /// [existingFronts] are used to avoid duplicate cards.
  Future<List<FlashcardDraft>> generateFlashcards({
    required List<UploadedDocumentModel> documents,
    String? sourceTextOverride,
    required int count,
    String? deckTitle,
    String? subject,
    List<String> existingFronts = const [],
  }) async {
    if (documents.isEmpty && (sourceTextOverride?.trim().isEmpty ?? true)) {
      throw const DocumentParsingException(
        'Please provide study material before generating flashcards.',
      );
    }

    final schema = Schema.object(
      properties: {
        'cards': Schema.array(
          items: Schema.object(
            properties: {
              'front': Schema.string(
                description:
                    'The question, term, or prompt shown on the front of the card.',
              ),
              'back': Schema.string(
                description:
                    'The answer, definition, or explanation shown on the back.',
              ),
              'hint': Schema.string(
                nullable: true,
                description:
                    'Optional short hint (clue) for recalling the answer.',
              ),
              'topicTag': Schema.string(
                nullable: true,
                description: 'Short academic topic/sub-topic label.',
              ),
            },
            optionalProperties: ['hint', 'topicTag'],
          ),
        ),
      },
    );

    final dedupBlock = existingFronts.isEmpty
        ? ''
        : '\n- Do NOT create cards similar to these existing fronts:\n'
            '${existingFronts.take(80).map((f) => '  • $f').join('\n')}';

    final prompt = '''
Create exactly $count high-quality study flashcards from the academic content below.
- Subject: "${subject ?? deckTitle ?? 'General'}"
- Each card tests ONE concept: definitions, key facts, formulas, processes, comparisons.
- Front: a clear question or term. Back: a concise but complete answer/explanation.
- Keep cards concise (front <= 160 chars, back <= 400 chars) and grounded ONLY in the provided content.
- Match the language of the source material.
- Avoid duplicates and near-duplicates.$dedupBlock
''';

    final parts = _buildParts(
      documents: documents,
      sourceTextOverride: sourceTextOverride,
      prompt: prompt,
    );

    try {
      final response = await GeminiService.generateContent(
        model: defaultModelName,
        parts: parts,
        systemInstruction:
            'You are an expert academic tutor. Generate accurate, exam-focused '
            'flashcards strictly grounded in the provided study material. '
            'Always return valid JSON matching the schema.',
        responseSchema: schema,
      );

      final rawJson = _extractJsonPayload(response.text);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final rawCards = decoded['cards'] as List<dynamic>? ?? const [];

      final drafts = <FlashcardDraft>[];
      final seen = <String>{
        for (final f in existingFronts) _normalize(f),
      };

      for (final item in rawCards) {
        final map = (item as Map).cast<String, dynamic>();
        final front = (map['front'] as String? ?? '').trim();
        final back = (map['back'] as String? ?? '').trim();
        if (front.isEmpty || back.isEmpty) continue;
        final key = _normalize(front);
        if (!seen.add(key)) continue; // duplicate -> skip
        drafts.add(FlashcardDraft(
          id: _uuid.v4(),
          front: front,
          back: back,
          hint: (map['hint'] as String? ?? '').trim(),
          topicTag: (map['topicTag'] as String? ?? '').trim(),
        ));
        if (drafts.length >= count) break;
      }

      debugPrint('[FLASHCARD_AI] Generated ${drafts.length}/$count cards');
      if (drafts.isEmpty) {
        throw const QuizGenerationException(
          'AI returned no valid flashcards. Please try again.',
        );
      }
      return drafts;
    } on UploadException {
      rethrow;
    } catch (e) {
      throw QuizGenerationException(
        'Failed to generate flashcards: $e',
        cause: e,
      );
    }
  }

  /// Generates a structured summary (title + headed sections) from content.
  Future<DocumentSummaryModel> generateSummary({
    required List<UploadedDocumentModel> documents,
    String? sourceTextOverride,
    String? titleHint,
  }) async {
    if (documents.isEmpty && (sourceTextOverride?.trim().isEmpty ?? true)) {
      throw const DocumentParsingException(
        'Please provide study material before generating a summary.',
      );
    }

    final schema = Schema.object(
      properties: {
        'title': Schema.string(
          description: 'Concise summary title in the source language.',
        ),
        'sections': Schema.array(
          items: Schema.object(
            properties: {
              'heading': Schema.string(
                description: 'Clear section heading.',
              ),
              'body': Schema.string(
                description:
                    'Summary body for this section: key definitions, facts and details. Remove repetition but keep important academic terminology.',
              ),
            },
          ),
        ),
      },
    );

    final prompt = '''
Summarize the academic content below.
- Title hint: "${titleHint ?? 'auto'}"
- Organize into 3-6 clear sections with descriptive headings.
- Preserve important definitions and academic terminology.
- Remove unnecessary repetition while keeping all important details.
- Match the language of the source material.
''';

    final parts = _buildParts(
      documents: documents,
      sourceTextOverride: sourceTextOverride,
      prompt: prompt,
    );

    try {
      final response = await GeminiService.generateContent(
        model: defaultModelName,
        parts: parts,
        systemInstruction:
            'You are an expert academic summarizer. Produce a well-structured, '
            'faithful summary strictly grounded in the provided study material. '
            'Always return valid JSON matching the schema.',
        responseSchema: schema,
      );

      final rawJson = _extractJsonPayload(response.text);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final rawSections = decoded['sections'] as List<dynamic>? ?? const [];

      final sections = rawSections
          .map((s) {
            final m = (s as Map).cast<String, dynamic>();
            return SummarySection(
              heading: (m['heading'] as String? ?? '').trim(),
              body: (m['body'] as String? ?? '').trim(),
            );
          })
          .where((s) => s.heading.isNotEmpty && s.body.isNotEmpty)
          .toList();

      if (sections.isEmpty) {
        throw const QuizGenerationException(
          'AI returned an empty summary. Please try again.',
        );
      }

      return DocumentSummaryModel(
        id: _uuid.v4(),
        title: (decoded['title'] as String? ?? '').trim().isNotEmpty
            ? (decoded['title'] as String).trim()
            : (titleHint ?? 'Summary'),
        sourceFileName: documents.isNotEmpty ? documents.first.fileName : '',
        sections: sections,
        createdAt: DateTime.now(),
      );
    } on UploadException {
      rethrow;
    } catch (e) {
      throw QuizGenerationException(
        'Failed to generate summary: $e',
        cause: e,
      );
    }
  }

  List<Part> _buildParts({
    required List<UploadedDocumentModel> documents,
    required String prompt,
    String? sourceTextOverride,
  }) {
    final parts = <Part>[TextPart(prompt)];

    if (sourceTextOverride != null && sourceTextOverride.trim().isNotEmpty) {
      final text = sourceTextOverride.length > _maxSourceTextChars
          ? sourceTextOverride.substring(0, _maxSourceTextChars)
          : sourceTextOverride;
      parts.add(TextPart('\n\n--- SELECTED STUDY CONTENT ---\n$text'));
      return parts;
    }

    var hasPayload = false;
    final perDocBudget =
        (_maxSourceTextChars / documents.length.clamp(1, 999999))
            .floor()
            .clamp(1000, _maxSourceTextChars);

    for (var i = 0; i < documents.length; i++) {
      final doc = documents[i];
      if (doc.hasExtractedText) {
        hasPayload = true;
        final text = doc.extractedText.length > perDocBudget
            ? doc.extractedText.substring(0, perDocBudget)
            : doc.extractedText;
        parts.add(TextPart(
          '\n\n--- STUDY MATERIAL ${i + 1}/${documents.length}: ${doc.fileName} ---\n$text',
        ));
      }
      if (doc.requiresMultimodalFallback && doc.rawBytes != null) {
        hasPayload = true;
        parts.add(InlineDataPart(doc.mimeType, doc.rawBytes!));
      }
    }

    if (!hasPayload) {
      throw const DocumentParsingException(
        'No readable text or visual data was extracted from the files.',
      );
    }
    return parts;
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _extractJsonPayload(String? rawText) {
    if (rawText == null || rawText.trim().isEmpty) {
      throw const QuizGenerationException('Empty response received from AI.');
    }
    final trimmed = rawText.trim();
    if (trimmed.startsWith('{')) return trimmed;
    final fence =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(trimmed);
    if (fence != null && fence.group(1) != null) return fence.group(1)!.trim();
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return trimmed.substring(start, end + 1);
    }
    throw const QuizGenerationException(
      'AI response did not contain valid JSON.',
    );
  }
}
