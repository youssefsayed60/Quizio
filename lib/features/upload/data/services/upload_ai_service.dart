import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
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

      return questions;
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
- Provide a clear explanation for every answer.
''';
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
