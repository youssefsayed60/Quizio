import 'package:firebase_ai/firebase_ai.dart';

class GeminiService {
  late final GenerativeModel _model;

  GeminiService() {
    _model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.1-flash-lite',
    );
  }

  Future<String> testGemini() async {
    try {
      final response = await _model.generateContent([
        Content.text(
          'Generate 3 simple multiple-choice questions '
              'about Flutter. Return the questions in English.',
        ),
      ]);

      return response.text ?? 'No response received';
    } catch (e) {
      return 'Error from Gemini Service: $e';
    }
  }
}
