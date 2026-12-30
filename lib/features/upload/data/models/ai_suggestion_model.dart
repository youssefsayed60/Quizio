import 'package:equatable/equatable.dart';

/// AI-suggested title and knowledge domain chips derived from a parsed document.
class AiDocumentSuggestionModel extends Equatable {
  final String suggestedTitle;
  final String primaryDomain;
  final List<String> suggestedDomains;
  final String detectedLanguage;

  const AiDocumentSuggestionModel({
    required this.suggestedTitle,
    required this.primaryDomain,
    required this.suggestedDomains,
    required this.detectedLanguage,
  });

  factory AiDocumentSuggestionModel.fromJson(Map<String, dynamic> json) {
    final rawDomains = (json['suggestedDomains'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final primary = (json['primaryDomain'] as String? ?? '').trim();
    final mergedDomains = <String>[
      if (primary.isNotEmpty) primary,
      ...rawDomains.where((d) => d != primary),
    ];

    return AiDocumentSuggestionModel(
      suggestedTitle: (json['suggestedTitle'] as String? ?? '').trim(),
      primaryDomain: primary,
      suggestedDomains: mergedDomains,
      detectedLanguage: (json['detectedLanguage'] as String? ?? 'en').trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'suggestedTitle': suggestedTitle,
      'primaryDomain': primaryDomain,
      'suggestedDomains': suggestedDomains,
      'detectedLanguage': detectedLanguage,
    };
  }

  @override
  List<Object?> get props => [
        suggestedTitle,
        primaryDomain,
        suggestedDomains,
        detectedLanguage,
      ];
}
