import 'package:firebase_ai/firebase_ai.dart';

class GeminiService {
  static const String defaultModelName = 'gemini-3.1-flash-lite';

  final GenerativeModel Function({
    GenerationConfig? generationConfig,
    Content? systemInstruction,
  }) _modelBuilder;

  GeminiService({
    GenerativeModel Function({
      GenerationConfig? generationConfig,
      Content? systemInstruction,
    })? modelBuilder,
  }) : _modelBuilder = modelBuilder ??
            (({
              GenerationConfig? generationConfig,
              Content? systemInstruction,
            }) =>
                FirebaseAI.googleAI().generativeModel(
                  model: defaultModelName,
                  generationConfig: generationConfig,
                  systemInstruction: systemInstruction,
                ));

  GenerativeModel createModel({
    GenerationConfig? generationConfig,
    Content? systemInstruction,
  }) {
    return _modelBuilder(
      generationConfig: generationConfig,
      systemInstruction: systemInstruction,
    );
  }

  Future<String> testGemini() async {
    final model = createModel();
    final response = await model.generateContent([
      Content.text(
        'Generate 3 simple multiple-choice questions '
            'about Flutter. Return the questions in English.',
      ),
    ]);

    return response.text ?? 'No response received';
  }

  static Future<GenerateContentResponse> generateContent({
    required String model,
    required List<Part> parts,
    required String systemInstruction,
    required Schema responseSchema,
  }) async {
    final generativeModel = FirebaseAI.googleAI().generativeModel(
      model: model,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: responseSchema,
      ),
      systemInstruction: Content.system(systemInstruction),
    );

    return generativeModel.generateContent([Content.multi(parts)]);
  }
}
