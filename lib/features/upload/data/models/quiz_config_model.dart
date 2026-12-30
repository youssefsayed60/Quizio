import 'package:equatable/equatable.dart';

/// Difficulty options shown in the quiz settings card.
enum QuizDifficulty {
  easy('easy'),
  medium('medium'),
  hard('hard');

  final String value;
  const QuizDifficulty(this.value);

  static QuizDifficulty fromString(String? raw) {
    for (final item in values) {
      if (item.value == raw?.toLowerCase()) {
        return item;
      }
    }
    return QuizDifficulty.medium;
  }
}

/// Question types selectable by the user.
enum QuizQuestionType {
  multipleChoice('multiple_choice'),
  trueFalse('true_false'),
  fillInBlank('fill_in_blank');

  final String value;
  const QuizQuestionType(this.value);

  static QuizQuestionType fromString(String? raw) {
    for (final item in values) {
      if (item.value == raw?.toLowerCase()) {
        return item;
      }
    }
    return QuizQuestionType.multipleChoice;
  }
}

/// Holds the user's quiz configuration and metadata selections.
class QuizConfigModel extends Equatable {
  static const List<int> presetQuestionCounts = [5, 10, 15, 25];

  static const List<String> defaultKnowledgeDomains = [
    'Medicine',
    'Neuroscience',
    'Biology',
    'Psychology',
  ];

  final String subjectTitle;
  final String knowledgeDomain;
  final List<String> availableDomains;
  final int questionCount;
  final QuizDifficulty difficulty;
  final Set<QuizQuestionType> questionTypes;
  final String? quizLanguage;
  final bool isPublic;

  const QuizConfigModel({
    this.subjectTitle = '',
    this.knowledgeDomain = '',
    this.availableDomains = defaultKnowledgeDomains,
    this.questionCount = 15,
    this.difficulty = QuizDifficulty.medium,
    this.questionTypes = const {
      QuizQuestionType.multipleChoice,
      QuizQuestionType.trueFalse,
    },
    this.quizLanguage,
    this.isPublic = false,
  });

  /// Estimated completion time in minutes (e.g. 15 questions -> ~6 mins).
  int get estimatedMinutes => (questionCount * 0.4).ceil().clamp(1, 60);

  /// Number of AI credits consumed per generation.
  int get creditsRequired => 1;

  bool get isValid =>
      subjectTitle.trim().isNotEmpty &&
      knowledgeDomain.trim().isNotEmpty &&
      questionCount > 0 &&
      questionTypes.isNotEmpty;

  QuizConfigModel copyWith({
    String? subjectTitle,
    String? knowledgeDomain,
    List<String>? availableDomains,
    int? questionCount,
    QuizDifficulty? difficulty,
    Set<QuizQuestionType>? questionTypes,
    String? quizLanguage,
    bool? isPublic,
  }) {
    return QuizConfigModel(
      subjectTitle: subjectTitle ?? this.subjectTitle,
      knowledgeDomain: knowledgeDomain ?? this.knowledgeDomain,
      availableDomains: availableDomains ?? this.availableDomains,
      questionCount: questionCount ?? this.questionCount,
      difficulty: difficulty ?? this.difficulty,
      questionTypes: questionTypes ?? this.questionTypes,
      quizLanguage: quizLanguage ?? this.quizLanguage,
      isPublic: isPublic ?? this.isPublic,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subjectTitle': subjectTitle,
      'knowledgeDomain': knowledgeDomain,
      'availableDomains': availableDomains,
      'questionCount': questionCount,
      'difficulty': difficulty.value,
      'questionTypes': questionTypes.map((e) => e.value).toList(),
      'quizLanguage': quizLanguage,
      'isPublic': isPublic,
    };
  }

  factory QuizConfigModel.fromMap(Map<String, dynamic> map) {
    final rawTypes = (map['questionTypes'] as List<dynamic>? ?? const [])
        .map((e) => QuizQuestionType.fromString(e.toString()))
        .toSet();

    return QuizConfigModel(
      subjectTitle: map['subjectTitle'] as String? ?? '',
      knowledgeDomain: map['knowledgeDomain'] as String? ?? '',
      availableDomains: (map['availableDomains'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          defaultKnowledgeDomains,
      questionCount: (map['questionCount'] as num?)?.toInt() ?? 15,
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      questionTypes: rawTypes.isEmpty
          ? const {
              QuizQuestionType.multipleChoice,
              QuizQuestionType.trueFalse,
            }
          : rawTypes,
      quizLanguage: map['quizLanguage'] as String?,
      isPublic: map['isPublic'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
        subjectTitle,
        knowledgeDomain,
        availableDomains,
        questionCount,
        difficulty,
        questionTypes,
        quizLanguage,
        isPublic,
      ];
}
