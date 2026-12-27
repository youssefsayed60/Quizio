import 'package:equatable/equatable.dart';

/// Quality rating the user gives a card during a study session.
/// Mapped onto the SM-2 quality scale (0-5).
enum ReviewQuality {
  again(1, 'Again'),
  hard(3, 'Hard'),
  good(4, 'Good'),
  easy(5, 'Easy');

  final int sm2Quality;
  final String label;
  const ReviewQuality(this.sm2Quality, this.label);
}

/// A single flashcard with its SM-2 spaced-repetition scheduling state.
class FlashcardModel extends Equatable {
  final String id;
  final String deckId;
  final String userId;
  final String front;
  final String back;
  final String hint;
  final String topicTag;
  final String source; // 'ai' | 'manual'
  final DateTime createdAt;
  final DateTime updatedAt;

  // SM-2 state
  final int repetitions;
  final double easinessFactor;
  final int intervalDays;
  final DateTime? nextReviewAt;
  final DateTime? lastReviewedAt;
  final int totalReviews;
  final int successfulReviews;

  const FlashcardModel({
    required this.id,
    required this.deckId,
    this.userId = '',
    required this.front,
    required this.back,
    this.hint = '',
    this.topicTag = '',
    this.source = 'manual',
    required this.createdAt,
    required this.updatedAt,
    this.repetitions = 0,
    this.easinessFactor = 2.5,
    this.intervalDays = 0,
    this.nextReviewAt,
    this.lastReviewedAt,
    this.totalReviews = 0,
    this.successfulReviews = 0,
  });

  bool get isNew => totalReviews == 0;

  bool get isDue {
    final next = nextReviewAt;
    if (next == null) return true;
    return !next.isAfter(DateTime.now());
  }

  bool get isMastered => intervalDays >= 21 && repetitions >= 3;

  FlashcardModel copyWith({
    String? id,
    String? deckId,
    String? userId,
    String? front,
    String? back,
    String? hint,
    String? topicTag,
    String? source,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? repetitions,
    double? easinessFactor,
    int? intervalDays,
    DateTime? nextReviewAt,
    DateTime? lastReviewedAt,
    int? totalReviews,
    int? successfulReviews,
  }) {
    return FlashcardModel(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      userId: userId ?? this.userId,
      front: front ?? this.front,
      back: back ?? this.back,
      hint: hint ?? this.hint,
      topicTag: topicTag ?? this.topicTag,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      repetitions: repetitions ?? this.repetitions,
      easinessFactor: easinessFactor ?? this.easinessFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      totalReviews: totalReviews ?? this.totalReviews,
      successfulReviews: successfulReviews ?? this.successfulReviews,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'deckId': deckId,
        'userId': userId,
        'front': front,
        'back': back,
        'hint': hint,
        'topicTag': topicTag,
        'source': source,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'repetitions': repetitions,
        'easinessFactor': easinessFactor,
        'intervalDays': intervalDays,
        'nextReviewAt': nextReviewAt?.toIso8601String(),
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
        'totalReviews': totalReviews,
        'successfulReviews': successfulReviews,
      };

  factory FlashcardModel.fromMap(Map<String, dynamic> map) {
    return FlashcardModel(
      id: map['id'] as String,
      deckId: map['deckId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      front: map['front'] as String? ?? '',
      back: map['back'] as String? ?? '',
      hint: map['hint'] as String? ?? '',
      topicTag: map['topicTag'] as String? ?? '',
      source: map['source'] as String? ?? 'manual',
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
      easinessFactor: (map['easinessFactor'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (map['intervalDays'] as num?)?.toInt() ?? 0,
      nextReviewAt: map['nextReviewAt'] != null
          ? DateTime.parse(map['nextReviewAt'] as String)
          : null,
      lastReviewedAt: map['lastReviewedAt'] != null
          ? DateTime.parse(map['lastReviewedAt'] as String)
          : null,
      totalReviews: (map['totalReviews'] as num?)?.toInt() ?? 0,
      successfulReviews: (map['successfulReviews'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        deckId,
        userId,
        front,
        back,
        hint,
        topicTag,
        source,
        createdAt,
        updatedAt,
        repetitions,
        easinessFactor,
        intervalDays,
        nextReviewAt,
        lastReviewedAt,
        totalReviews,
        successfulReviews,
      ];
}
