import 'package:equatable/equatable.dart';

enum FlashcardSessionStatus { inProgress, completed, abandoned }

/// A study session over an ordered queue of flashcards.
/// Persisted so a session can be exited and resumed later.
class FlashcardSessionModel extends Equatable {
  final String id;
  final String deckId; // '' for cross-deck daily revision
  final String userId;
  final List<String> cardIds;
  final int currentIndex;
  final bool isDailyRevision;
  final FlashcardSessionStatus status;
  final int knownCount;
  final int unknownCount;
  final DateTime startedAt;
  final DateTime lastActiveAt;
  final DateTime? completedAt;

  const FlashcardSessionModel({
    required this.id,
    required this.deckId,
    this.userId = '',
    required this.cardIds,
    this.currentIndex = 0,
    this.isDailyRevision = false,
    this.status = FlashcardSessionStatus.inProgress,
    this.knownCount = 0,
    this.unknownCount = 0,
    required this.startedAt,
    required this.lastActiveAt,
    this.completedAt,
  });

  int get totalCards => cardIds.length;
  int get remaining => (totalCards - currentIndex).clamp(0, totalCards);
  bool get isCompleted => status == FlashcardSessionStatus.completed;
  double get progress =>
      totalCards == 0 ? 0 : (currentIndex / totalCards).clamp(0.0, 1.0);

  FlashcardSessionModel copyWith({
    String? id,
    String? deckId,
    String? userId,
    List<String>? cardIds,
    int? currentIndex,
    bool? isDailyRevision,
    FlashcardSessionStatus? status,
    int? knownCount,
    int? unknownCount,
    DateTime? startedAt,
    DateTime? lastActiveAt,
    DateTime? completedAt,
  }) {
    return FlashcardSessionModel(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      userId: userId ?? this.userId,
      cardIds: cardIds ?? this.cardIds,
      currentIndex: currentIndex ?? this.currentIndex,
      isDailyRevision: isDailyRevision ?? this.isDailyRevision,
      status: status ?? this.status,
      knownCount: knownCount ?? this.knownCount,
      unknownCount: unknownCount ?? this.unknownCount,
      startedAt: startedAt ?? this.startedAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'deckId': deckId,
        'userId': userId,
        'cardIds': cardIds,
        'currentIndex': currentIndex,
        'isDailyRevision': isDailyRevision,
        'status': status.name,
        'knownCount': knownCount,
        'unknownCount': unknownCount,
        'startedAt': startedAt.toIso8601String(),
        'lastActiveAt': lastActiveAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory FlashcardSessionModel.fromMap(Map<String, dynamic> map) {
    return FlashcardSessionModel(
      id: map['id'] as String,
      deckId: map['deckId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      cardIds: (map['cardIds'] as List?)?.cast<String>() ?? const [],
      currentIndex: (map['currentIndex'] as num?)?.toInt() ?? 0,
      isDailyRevision: map['isDailyRevision'] as bool? ?? false,
      status: FlashcardSessionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => FlashcardSessionStatus.inProgress,
      ),
      knownCount: (map['knownCount'] as num?)?.toInt() ?? 0,
      unknownCount: (map['unknownCount'] as num?)?.toInt() ?? 0,
      startedAt: DateTime.parse(map['startedAt'] as String),
      lastActiveAt: DateTime.parse(map['lastActiveAt'] as String),
      completedAt: map['completedAt'] != null
          ? DateTime.parse(map['completedAt'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        deckId,
        userId,
        cardIds,
        currentIndex,
        isDailyRevision,
        status,
        knownCount,
        unknownCount,
        startedAt,
        lastActiveAt,
        completedAt,
      ];
}

/// A single recorded review response inside a session.
class FlashcardReviewRecord extends Equatable {
  final String id;
  final String sessionId;
  final String cardId;
  final int quality; // SM-2 quality 0-5
  final DateTime reviewedAt;

  const FlashcardReviewRecord({
    required this.id,
    required this.sessionId,
    required this.cardId,
    required this.quality,
    required this.reviewedAt,
  });

  @override
  List<Object?> get props => [id, sessionId, cardId, quality, reviewedAt];
}

/// Aggregate learning statistics for the current user.
class FlashcardStatsModel extends Equatable {
  final int totalCards;
  final int totalDecks;
  final int dueToday;
  final int overdue;
  final int mastered;
  final int totalReviews;
  final int successfulReviews;
  final int sessionsCompleted;
  final int streakDays;

  const FlashcardStatsModel({
    this.totalCards = 0,
    this.totalDecks = 0,
    this.dueToday = 0,
    this.overdue = 0,
    this.mastered = 0,
    this.totalReviews = 0,
    this.successfulReviews = 0,
    this.sessionsCompleted = 0,
    this.streakDays = 0,
  });

  double get accuracy =>
      totalReviews == 0 ? 0 : successfulReviews / totalReviews;

  @override
  List<Object?> get props => [
        totalCards,
        totalDecks,
        dueToday,
        overdue,
        mastered,
        totalReviews,
        successfulReviews,
        sessionsCompleted,
        streakDays,
      ];
}
