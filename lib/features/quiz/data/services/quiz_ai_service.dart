import 'dart:convert';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/Gemini/gemini_service.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/models/quiz_config_model.dart';
import '../../../upload/data/models/uploaded_document_model.dart';
import '../../../upload/data/services/document_parser_service.dart';
import '../../../upload/data/services/file_picker_service.dart';
import '../../../upload/data/services/quiz_material_persistence_service.dart';
import '../../../upload/data/services/quiz_storage_service.dart';
import '../../../upload/data/services/upload_ai_service.dart';

/// Handles AI hints during quiz sessions and generating fresh questions
/// from existing quiz source material at any chosen difficulty.
class QuizAiService {
  static const String defaultModelName = UploadAiService.defaultModelName;

  final UploadAiService _uploadAiService;
  final QuizMaterialPersistenceService _materialPersistenceService;
  final DocumentParserService _documentParserService;
  final QuizStorageService _quizStorageService;
  final Uuid _uuid;

  QuizAiService({
    required this._uploadAiService,
    required this._materialPersistenceService,
    required this._documentParserService,
    required this._quizStorageService,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  /// Generates a concise Socratic hint for [question] without revealing the answer.
  Future<String> generateQuestionHint({
    required QuizQuestionModel question,
    required String knowledgeDomain,
    String? quizLanguage,
  }) async {
    final schema = Schema.object(
      properties: {
        'hint': Schema.string(
          description:
              'A helpful 1-2 sentence conceptual hint that guides the student toward the answer without naming the exact correct option.',
        ),
      },
    );

    final optionsSection = question.options.isNotEmpty
        ? '\nOptions:\n${question.options.asMap().entries.map((e) => '${String.fromCharCode(65 + e.key)}. ${e.value}').join('\n')}'
        : '';

    final topicLine = question.topicTag != null && question.topicTag!.isNotEmpty
        ? question.topicTag!
        : knowledgeDomain;

    final langRule = quizLanguage != null && quizLanguage.isNotEmpty
        ? 'Respond in language "$quizLanguage".'
        : 'Respond in the same language as the question.';

    final prompt = '''
Provide a subtle, high-yield study hint for this question without giving away the final answer or option letter.
- Knowledge Domain: $knowledgeDomain
- Topic: $topicLine
- Difficulty: ${question.difficulty.value}
- Question: ${question.question}$optionsSection
- Language Rule: $langRule
''';

    try {
      debugPrint(
        '[QUIZ_AI] Requesting AI hint from Gemini for questionId=${question.id}, topic="$topicLine"',
      );
      final response = await GeminiService.generateContent(
        model: defaultModelName,
        parts: [TextPart(prompt)],
        systemInstruction:
            'You are a Socratic tutor. Give a concise 1-2 sentence hint that nudges '
            'the student to recall the underlying mechanism or rule without stating the exact answer.',
        responseSchema: schema,
      );

      final raw = response.text?.trim() ?? '';
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(_extractJson(raw)) as Map<String, dynamic>;
        final hint = (decoded['hint'] as String? ?? '').trim();
        if (hint.isNotEmpty) {
          debugPrint('[QUIZ_AI] Received Gemini hint: "$hint"');
          return hint;
        }
      }
    } catch (e) {
      debugPrint('[QUIZ_AI] generateQuestionHint failed, using STATIC fallback hint: $e');
    }

    final fallback = _buildFallbackHint(question, knowledgeDomain);
    debugPrint('[QUIZ_AI_STATIC] Returning static fallback hint: "$fallback"');
    return fallback;
  }

  /// Generates a brand new quiz from the same source material (and optionally
  /// a different difficulty level), preserving `seriesId` for attempt comparison.
  Future<GeneratedQuizModel> generateNewQuestionsFromSource({
    required GeneratedQuizModel baseQuiz,
    required QuizDifficulty targetDifficulty,
    int? questionCount,
  }) async {
    final targetCount = questionCount ?? baseQuiz.questionCount;
    final updatedConfig = baseQuiz.config.copyWith(
      difficulty: targetDifficulty,
      questionCount: targetCount,
      isPublic: false,
    );

    final documents = await _resolveSourceDocuments(baseQuiz);
    List<QuizQuestionModel> questions;

    if (documents.isNotEmpty) {
      debugPrint(
        '[QUIZ_AI] Regenerating $targetCount questions (${targetDifficulty.value}) '
        'from ${documents.length} resolved source document(s) for quiz="${baseQuiz.title}"',
      );
      questions = await _uploadAiService.generateQuizQuestions(
        documents: documents,
        config: updatedConfig,
      );
    } else {
      debugPrint(
        '[QUIZ_AI] No local file or sourceExcerpt found; regenerating $targetCount '
        'questions (${targetDifficulty.value}) from quiz title/topic context only.',
      );
      questions = await _generateQuestionsFromContextOnly(
        baseQuiz: baseQuiz,
        config: updatedConfig,
      );
    }

    final newQuizId = _uuid.v4();
    final regenerated = GeneratedQuizModel(
      id: newQuizId,
      seriesId: baseQuiz.seriesId,
      parentQuizId: baseQuiz.id,
      userId: baseQuiz.userId.isNotEmpty
          ? baseQuiz.userId
          : _quizStorageService.currentUserId,
      title: baseQuiz.title,
      knowledgeDomain: baseQuiz.knowledgeDomain,
      sourceFileName: baseQuiz.sourceFileName,
      sourceFileNames: baseQuiz.sourceFileNames,
      sourceDocumentIds: baseQuiz.sourceDocumentIds,
      sourceExcerpt: baseQuiz.sourceExcerpt,
      sourceFileSizeBytes: baseQuiz.sourceFileSizeBytes,
      sourceUnitCount: baseQuiz.sourceUnitCount,
      config: updatedConfig,
      questions: questions,
      creditsConsumed: 1,
      createdAt: DateTime.now(),
    );

    try {
      await _quizStorageService.saveGeneratedQuiz(regenerated);
    } catch (e) {
      debugPrint('[QuizAiService] Firestore save warning for retry quiz: $e');
    }

    return regenerated;
  }

  Future<List<UploadedDocumentModel>> _resolveSourceDocuments(
    GeneratedQuizModel baseQuiz,
  ) async {
    final resolved = <UploadedDocumentModel>[];

    // 1. Try reconstructing from locally persisted study files.
    for (final docId in baseQuiz.sourceDocumentIds) {
      try {
        final material =
            await _materialPersistenceService.getMaterialById(docId);
        if (material != null &&
            material.localFilePath.isNotEmpty &&
            await File(material.localFilePath).exists()) {
          final fileType = SupportedDocumentType.tryFromExtension(
            material.fileType,
          );
          if (fileType != null) {
            final parsed = await _documentParserService.parse(
              PickedFilePayload(
                fileName: material.fileName,
                filePath: material.localFilePath,
                fileType: fileType,
                sizeBytes: material.fileSizeBytes,
              ),
            );
            resolved.add(parsed);
          }
        }
      } catch (e) {
        debugPrint('[QuizAiService] Failed reading local material $docId: $e');
      }
    }

    if (resolved.isNotEmpty) return resolved;

    // 2. Fallback to the stored source excerpt on the quiz itself.
    if (baseQuiz.sourceExcerpt != null &&
        baseQuiz.sourceExcerpt!.trim().isNotEmpty) {
      return [
        UploadedDocumentModel(
          id: baseQuiz.id,
          fileName: baseQuiz.sourceFileName.isNotEmpty
              ? baseQuiz.sourceFileName
              : '${baseQuiz.title}.pdf',
          filePath: '',
          fileType: SupportedDocumentType.pdf,
          sizeBytes: baseQuiz.sourceFileSizeBytes,
          unitCount: baseQuiz.sourceUnitCount > 0 ? baseQuiz.sourceUnitCount : 1,
          extractedText: baseQuiz.sourceExcerpt!,
          isOcrUsed: false,
          requiresMultimodalFallback: false,
          uploadedAt: baseQuiz.createdAt,
        ),
      ];
    }

    return const [];
  }

  Future<List<QuizQuestionModel>> _generateQuestionsFromContextOnly({
    required GeneratedQuizModel baseQuiz,
    required QuizConfigModel config,
  }) async {
    final allowedTypes = config.questionTypes.map((e) => e.value).toList();
    final responseSchema = Schema.object(
      properties: {
        'questions': Schema.array(
          items: Schema.object(
            properties: {
              'id': Schema.string(),
              'type': Schema.enumString(enumValues: allowedTypes),
              'question': Schema.string(),
              'options': Schema.array(items: Schema.string()),
              'correctOptionIndex': Schema.integer(nullable: true),
              'correctAnswer': Schema.string(),
              'explanation': Schema.string(),
              'topicTag': Schema.string(nullable: true),
              'difficulty': Schema.enumString(
                enumValues: QuizDifficulty.values.map((e) => e.value).toList(),
              ),
            },
            optionalProperties: ['topicTag', 'correctOptionIndex'],
          ),
        ),
      },
    );

    final previousQuestions = baseQuiz.questions
        .take(15)
        .map((q) => '- ${q.question} (Topic: ${q.topicTag ?? baseQuiz.knowledgeDomain})')
        .join('\n');

    final prompt = '''
Generate ${config.questionCount} BRAND NEW, distinct quiz questions for a retry session.
- Subject Title: "${baseQuiz.title}"
- Knowledge Domain: "${baseQuiz.knowledgeDomain}"
- Difficulty Level: ${config.difficulty.value}
- Allowed Question Types: ${allowedTypes.join(', ')}
- MULTIPLE CHOICE VARIETY: Distribute correctOptionIndex evenly across 0, 1, 2, and 3 (A, B, C, D) — do NOT favor B.
- TRUE/FALSE BALANCE: Ensure ~50% True and ~50% False answers mixed unpredictably — do NOT make most statements False.
- Do NOT repeat these previous questions; test fresh angles and concepts on the same topics:
$previousQuestions
''';

    final response = await GeminiService.generateContent(
      model: defaultModelName,
      parts: [TextPart(prompt)],
      systemInstruction:
          'You are an expert academic exam author. Generate new questions matching '
          'the requested difficulty and topic domain. Return valid JSON only.',
      responseSchema: responseSchema,
    );

    final rawJson = _extractJson(response.text ?? '');
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawQuestions = decoded['questions'] as List<dynamic>? ?? const [];

    final questions = <QuizQuestionModel>[];
    for (final raw in rawQuestions) {
      if (raw is Map) {
        final parsed = QuizQuestionModel.fromMap(
          raw.cast<String, dynamic>(),
          fallbackId: _uuid.v4(),
          fallbackDifficulty: config.difficulty,
        );
        if (parsed.question.isNotEmpty && parsed.correctAnswer.isNotEmpty) {
          questions.add(parsed);
          if (questions.length == config.questionCount) break;
        }
      }
    }

    if (questions.isEmpty) {
      throw Exception('AI did not return new questions. Please try again.');
    }
    return UploadAiService.balanceGeneratedQuestions(questions);
  }

  String _extractJson(String rawText) {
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
    return trimmed;
  }

  String _buildFallbackHint(QuizQuestionModel question, String domain) {
    final topic = (question.topicTag != null && question.topicTag!.isNotEmpty)
        ? question.topicTag!
        : domain;
    if (question.type == QuizQuestionType.fillInBlank &&
        question.correctAnswer.isNotEmpty) {
      final firstChar = question.correctAnswer.trim().substring(0, 1);
      final wordCount = question.correctAnswer.trim().split(RegExp(r'\s+')).length;
      return 'Focus on "$topic". The answer starts with "$firstChar" ($wordCount word${wordCount > 1 ? 's' : ''}).';
    }
    return 'Think carefully about the core principles of $topic and eliminate options that contradict the primary mechanism.';
  }
}
