import 'package:equatable/equatable.dart';

/// Origin of a flashcard deck.
enum DeckSource { ai, manual, mixed }

/// A named collection of flashcards, optionally organized by academic subject.
class FlashcardDeckModel extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String subject;
  final String description;
  final DeckSource source;
  final int cardCount;
  final int dueCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const FlashcardDeckModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.subject,
    this.description = '',
    this.source = DeckSource.manual,
    this.cardCount = 0,
    this.dueCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  FlashcardDeckModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? subject,
    String? description,
    DeckSource? source,
    int? cardCount,
    int? dueCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FlashcardDeckModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      source: source ?? this.source,
      cardCount: cardCount ?? this.cardCount,
      dueCount: dueCount ?? this.dueCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'title': title,
        'subject': subject,
        'description': description,
        'source': source.name,
        'cardCount': cardCount,
        'dueCount': dueCount,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory FlashcardDeckModel.fromMap(Map<String, dynamic> map) {
    return FlashcardDeckModel(
      id: map['id'] as String,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      description: map['description'] as String? ?? '',
      source: DeckSource.values.firstWhere(
        (e) => e.name == map['source'],
        orElse: () => DeckSource.manual,
      ),
      cardCount: (map['cardCount'] as num?)?.toInt() ?? 0,
      dueCount: (map['dueCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        subject,
        description,
        source,
        cardCount,
        dueCount,
        createdAt,
        updatedAt,
      ];
}
