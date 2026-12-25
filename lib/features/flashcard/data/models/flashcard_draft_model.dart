import 'package:equatable/equatable.dart';

/// A flashcard draft produced by the AI (or manually) before it is
/// persisted into a deck. Used by the review-before-saving flow.
class FlashcardDraft extends Equatable {
  final String id;
  final String front;
  final String back;
  final String hint;
  final String topicTag;
  final bool selected;

  const FlashcardDraft({
    required this.id,
    required this.front,
    required this.back,
    this.hint = '',
    this.topicTag = '',
    this.selected = true,
  });

  FlashcardDraft copyWith({
    String? id,
    String? front,
    String? back,
    String? hint,
    String? topicTag,
    bool? selected,
  }) {
    return FlashcardDraft(
      id: id ?? this.id,
      front: front ?? this.front,
      back: back ?? this.back,
      hint: hint ?? this.hint,
      topicTag: topicTag ?? this.topicTag,
      selected: selected ?? this.selected,
    );
  }

  @override
  List<Object?> get props => [id, front, back, hint, topicTag, selected];
}
