import 'dart:convert';
import 'dart:math';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../../../../core/utils/Gemini/gemini_service.dart';
import '../../domain/errors/upload_exception.dart';
import '../../domain/repositories/upload_repository.dart';
import '../models/ai_suggestion_model.dart';
import '../models/generated_quiz_model.dart';
import '../models/quiz_config_model.dart';
import '../models/uploaded_document_model.dart';

/// Handles Gemini AI calls for document metadata suggestion and quiz generation.
class UploadAiService {
  static const String defaultModelName = 'gemini-3.1-flash-lite';
  static const int _maxSuggestionTextChars = 6000;
  static const int _maxQuizTextChars = 75000;

  final Uuid _uuid;

  UploadAiService({
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  /// Suggests a concise study subject title and relevant knowledge domains
  /// across one or more uploaded documents.
  Future<AiDocumentSuggestionModel> suggestDocumentsMetadata(
    List<UploadedDocumentModel> documents,
  ) async {
    if (documents.isEmpty) {
      throw const DocumentParsingException(
        'Please upload at least one document before requesting suggestions.',
      );
    }

    final schema = Schema.object(
      properties: {
        'suggestedTitle': Schema.string(
          description:
              'Concise, descriptive study topic title in the same language as the document(s).',
        ),
        'primaryDomain': Schema.string(
          description: 'Most fitting knowledge domain name.',
        ),
        'suggestedDomains': Schema.array(
          items: Schema.string(),
          description:
              '3 to 4 relevant academic subject domains in the document language.',
        ),
        'detectedLanguage': Schema.string(
          description: 'Two-letter ISO language code such as ar or en.',
        ),
      },
    );

    final fileNames = documents.map((d) => '"${d.fileName}"').join(', ');
    final parts = _buildDocumentsParts(
      documents: documents,
      maxTotalChars: _maxSuggestionTextChars,
      prompt:
          'Analyze these study materials (files: $fileNames) and suggest one '
          'unified concise course/topic title, primary knowledge domain, and '
          '3-4 related knowledge domain chips.',
    );

    try {
      final response = await GeminiService.generateContent(
        model: defaultModelName,
        parts: parts,
        systemInstruction:
            'You are an academic study assistant. Analyze the provided study material '
            'and return a clean subject title and academic knowledge domains matching '
            'the language of the material (Arabic if Arabic, English if English).',
        responseSchema: schema,
      );
      final rawJson = _extractJsonPayload(response.text);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final suggestion = AiDocumentSuggestionModel.fromJson(decoded);

      if (suggestion.suggestedTitle.isEmpty) {
        return _buildFallbackSuggestion(documents.first);
      }
      return suggestion;
    } catch (e) {
      throw QuizGenerationException(
        'Could not generate AI metadata suggestion: $e',
        cause: e,
      );
    }
  }

  /// Generates an interactive quiz matching the user's configuration
  /// synthesized across all uploaded documents.
  Future<List<QuizQuestionModel>> generateQuizQuestions({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
    UploadProgressCallback? onProgress,
  }) async {
    if (documents.isEmpty) {
      throw const DocumentParsingException(
        'Please upload at least one study document first.',
      );
    }

    onProgress?.call(UploadOperationStage.generatingQuestions, 0.35);

    final allowedTypes = config.questionTypes.map((e) => e.value).toList();
    final responseSchema = Schema.object(
      properties: {
        'questions': Schema.array(
          items: Schema.object(
            properties: {
              'id': Schema.string(),
              'type': Schema.enumString(enumValues: allowedTypes),
              'question': Schema.string(
                description:
                    'Clear, exam-grade question grounded in the source material.',
              ),
              'options': Schema.array(
                items: Schema.string(),
                description:
                    '4 options for multiple_choice, 2 options (True/False in the quiz language) for true_false, or empty array for fill_in_blank.',
              ),
              'correctOptionIndex': Schema.integer(
                nullable: true,
                description:
                    '0-based index of the correct option for multiple_choice and true_false; null for fill_in_blank.',
              ),
              'correctAnswer': Schema.string(
                description: 'Exact correct answer text.',
              ),
              'explanation': Schema.string(
                description:
                    'Concise explanation citing the key concept from the source material.',
              ),
              'topicTag': Schema.string(
                nullable: true,
                description: 'Short sub-topic label.',
              ),
              'difficulty': Schema.enumString(
                enumValues: QuizDifficulty.values.map((e) => e.value).toList(),
              ),
            },
            optionalProperties: ['topicTag', 'correctOptionIndex'],
          ),
        ),
      },
    );

    final prompt = _buildQuizPrompt(documents: documents, config: config);
    final parts = _buildDocumentsParts(
      documents: documents,
      maxTotalChars: _maxQuizTextChars,
      prompt: prompt,
    );

    try {
      final response = await GeminiService.generateContent(
        model: defaultModelName,
        parts: parts,
        systemInstruction:
            'You are an expert medical and academic exam author. '
            'Generate accurate, high-yield quiz questions strictly grounded in the '
            'provided study material. Always return valid JSON matching the schema.',
        responseSchema: responseSchema,
      );
      onProgress?.call(UploadOperationStage.generatingQuestions, 0.8);

      final rawJson = _extractJsonPayload(response.text);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final rawQuestions = decoded['questions'] as List<dynamic>? ?? const [];

      if (rawQuestions.isEmpty) {
        throw const QuizGenerationException(
          'AI returned an empty list of questions. Please try again.',
        );
      }

      final questions = <QuizQuestionModel>[];
      for (var i = 0; i < rawQuestions.length; i++) {
        final item = (rawQuestions[i] as Map).cast<String, dynamic>();
        final parsed = QuizQuestionModel.fromMap(
          item,
          fallbackId: _uuid.v4(),
          fallbackDifficulty: config.difficulty,
        );
        if (parsed.question.isNotEmpty &&
            parsed.correctAnswer.isNotEmpty &&
            config.questionTypes.contains(parsed.type)) {
          questions.add(parsed);
          if (questions.length == config.questionCount) break;
        }
      }

      if (questions.length != config.questionCount) {
        throw QuizGenerationException(
          'Gemini returned ${questions.length} valid questions; expected exactly ${config.questionCount}.',
        );
      }

      return balanceGeneratedQuestions(questions);
    } on UploadException {
      rethrow;
    } catch (e) {
      throw QuizGenerationException(
        'Failed to generate quiz with Gemini: $e',
        cause: e,
      );
    }
  }

  List<Part> _buildDocumentsParts({
    required List<UploadedDocumentModel> documents,
    required int maxTotalChars,
    required String prompt,
  }) {
    final parts = <Part>[TextPart(prompt)];
    final perDocCharBudget = (maxTotalChars / documents.length).floor().clamp(1000, maxTotalChars);
    var hasAnyUsablePayload = false;

    for (var i = 0; i < documents.length; i++) {
      final document = documents[i];
      if (document.hasExtractedText) {
        hasAnyUsablePayload = true;
        final text = document.extractedText.length > perDocCharBudget
            ? document.extractedText.substring(0, perDocCharBudget)
            : document.extractedText;
        parts.add(
          TextPart(
            '\n\n--- STUDY MATERIAL ${i + 1}/${documents.length}: ${document.fileName} ---\n$text',
          ),
        );
      }

      if (document.requiresMultimodalFallback && document.rawBytes != null) {
        hasAnyUsablePayload = true;
        parts.add(InlineDataPart(document.mimeType, document.rawBytes!));
      }
    }

    if (!hasAnyUsablePayload) {
      throw const DocumentParsingException(
        'No readable text or visual data was extracted from the uploaded files.',
      );
    }

    return parts;
  }

  String _buildQuizPrompt({
    required List<UploadedDocumentModel> documents,
    required QuizConfigModel config,
  }) {
    final typeDescriptions = config.questionTypes.map((type) {
      return switch (type) {
        QuizQuestionType.multipleChoice =>
          '- multiple_choice: Board/USMLE-style scenario or conceptual question with 4 plausible options.',
        QuizQuestionType.trueFalse =>
          '- true_false: Quick recall statement with 2 options (True/False in the quiz language).',
        QuizQuestionType.fillInBlank =>
          '- fill_in_blank: Active recall sentence with "_____" blank, empty options [], and a concise correctAnswer.',
      };
    }).join('\n');

    final sourceSummary = documents
        .asMap()
        .entries
        .map(
          (entry) =>
              '  ${entry.key + 1}. "${entry.value.fileName}" (${entry.value.unitCount} ${entry.value.isSlideBased ? 'slides' : 'pages'})',
        )
        .join('\n');

    final languageHint = config.quizLanguage != null
        ? 'Write all questions, options, and explanations in language "${config.quizLanguage}".'
        : 'Match the primary language of the study material (or the subject title "${config.subjectTitle}" if bilingual).';

    return '''
Create an interactive quiz with the following exact parameters:
- Subject Title: "${config.subjectTitle}"
- Knowledge Domain: "${config.knowledgeDomain.isEmpty ? 'General' : config.knowledgeDomain}"
- Source Files (${documents.length}):
$sourceSummary
- Exact Question Count: ${config.questionCount}
- Difficulty Level: ${config.difficulty.value}
- Allowed Question Types:
$typeDescriptions
- Language Rule: $languageHint
- Cover key concepts across all uploaded source files proportionally.
- Balance the generated questions across the selected question types.
- MULTIPLE CHOICE VARIETY (CRITICAL): Distribute correctOptionIndex evenly across 0, 1, 2, and 3 (A, B, C, D). Do NOT favor option B (index 1) or repeat the same letter consecutively.
- TRUE/FALSE BALANCE (CRITICAL): Across true_false questions, ensure an approximately equal 50/50 split between True and False answers mixed unpredictably (write clear affirmative true statements as well as false statements — do NOT make most statements False).
- Provide a clear explanation for every answer.
''';
  }

  /// Shuffles MCQ options so correct answer positions (A/B/C/D) are evenly
  /// distributed and never clustered on option B.
  static List<QuizQuestionModel> balanceGeneratedQuestions(
    List<QuizQuestionModel> questions, {
    Random? random,
  }) {
    final rng = random ?? Random();

    final eligibleIndices = <int>[];
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (q.type == QuizQuestionType.multipleChoice &&
          q.options.length >= 2 &&
          q.correctOptionIndex != null &&
          q.correctOptionIndex! >= 0 &&
          q.correctOptionIndex! < q.options.length &&
          !_hasPositionalMetaOption(q.options)) {
        eligibleIndices.add(i);
      }
    }

    if (eligibleIndices.isEmpty) return questions;

    // Build a balanced pool of target slots (0, 1, 2, 3...) and shuffle it.
    final targetSlots = <int>[];
    for (var i = 0; i < eligibleIndices.length; i++) {
      final optionCount = questions[eligibleIndices[i]].options.length;
      targetSlots.add(i % optionCount);
    }
    targetSlots.shuffle(rng);

    final balanced = List<QuizQuestionModel>.from(questions);
    for (var slotIdx = 0; slotIdx < eligibleIndices.length; slotIdx++) {
      final qIdx = eligibleIndices[slotIdx];
      final q = balanced[qIdx];
      final oldCorrectIdx = q.correctOptionIndex!;
      final correctText = q.options[oldCorrectIdx];
      final targetSlot = targetSlots[slotIdx].clamp(0, q.options.length - 1);

      final distractors = <String>[];
      for (var j = 0; j < q.options.length; j++) {
        if (j != oldCorrectIdx) {
          distractors.add(q.options[j]);
        }
      }
      distractors.shuffle(rng);

      final newOptions = List<String>.from(distractors)
        ..insert(targetSlot, correctText);

      balanced[qIdx] = QuizQuestionModel(
        id: q.id,
        type: q.type,
        question: q.question,
        options: newOptions,
        correctOptionIndex: targetSlot,
        correctAnswer: correctText,
        explanation: q.explanation,
        topicTag: q.topicTag,
        difficulty: q.difficulty,
      );
    }

    final mcqDist = <int, int>{};
    var tfTrue = 0;
    var tfFalse = 0;
    for (final q in balanced) {
      if (q.type == QuizQuestionType.multipleChoice &&
          q.correctOptionIndex != null) {
        mcqDist[q.correctOptionIndex!] =
            (mcqDist[q.correctOptionIndex!] ?? 0) + 1;
      } else if (q.type == QuizQuestionType.trueFalse) {
        if (q.correctOptionIndex == 0) {
          tfTrue++;
        } else {
          tfFalse++;
        }
      }
    }
    debugPrint(
      '[QUIZ_AI] Balanced answers -> MCQ index counts=$mcqDist, '
      'T/F (true=$tfTrue, false=$tfFalse)',
    );

    return balanced;
  }

  static bool _hasPositionalMetaOption(List<String> options) {
    final pattern = RegExp(
      r'(all of the above|none of the above|both a and b|both [a-d] and [a-d]|جميع ما سبق|كل ما سبق|لا شيء مما سبق)',
      caseSensitive: false,
    );
    return options.any((opt) => pattern.hasMatch(opt));
  }

  String _extractJsonPayload(String? rawText) {
    if (rawText == null || rawText.trim().isEmpty) {
      throw const QuizGenerationException('Empty response received from AI.');
    }

    final trimmed = rawText.trim();
    if (trimmed.startsWith('{')) return trimmed;

    final fenceMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(trimmed);
    if (fenceMatch != null && fenceMatch.group(1) != null) {
      return fenceMatch.group(1)!.trim();
    }

    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return trimmed.substring(start, end + 1);
    }

    throw const QuizGenerationException(
      'AI response did not contain valid JSON.',
    );
  }

  AiDocumentSuggestionModel _buildFallbackSuggestion(
    UploadedDocumentModel document,
  ) {
    return AiDocumentSuggestionModel(
      suggestedTitle: document.fileNameWithoutExtension,
      primaryDomain: QuizConfigModel.defaultKnowledgeDomains.first,
      suggestedDomains: QuizConfigModel.defaultKnowledgeDomains,
      detectedLanguage: 'en',
    );
  }
}
