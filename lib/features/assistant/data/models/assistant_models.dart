import 'package:equatable/equatable.dart';

import '../../../upload/data/models/generated_quiz_model.dart';

/// A single message inside the AI study assistant conversation.
class ChatMessage extends Equatable {
  final String id;
  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final bool isError;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.isError = false,
  });

  bool get isUser => role == ChatRole.user;

  Map<String, dynamic> toMap() => {
        'role': role == ChatRole.user ? 'user' : 'assistant',
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String? ?? '',
      role: map['role'] == 'user' ? ChatRole.user : ChatRole.assistant,
      text: map['text'] as String? ?? '',
      createdAt: map['createdAt'] != null
          ? (DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      isError: map['isError'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [id, role, text, createdAt, isError];
}

/// Lightweight record used by the "recent chats" list.
class AssistantChatSummary extends Equatable {
  final String id;
  final String title;
  final int messageCount;
  final String lastMessagePreview;
  final DateTime updatedAt;

  const AssistantChatSummary({
    required this.id,
    required this.title,
    required this.messageCount,
    required this.lastMessagePreview,
    required this.updatedAt,
  });

  @override
  List<Object?> get props =>
      [id, title, messageCount, lastMessagePreview, updatedAt];
}

/// A fully loaded chat document ready to be resumed.
class AssistantChatDocument extends Equatable {
  final String id;
  final String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AssistantChatDocument({
    required this.id,
    required this.title,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [id, title, messages, createdAt, updatedAt];
}

enum ChatRole { user, assistant }

/// Aggregated quiz performance for a single academic topic.
class TopicStat extends Equatable {
  final String topic;
  final String knowledgeDomain;
  final int answered;
  final int correct;
  final int incorrect;
  final DateTime? lastIncorrectAt;
  final DateTime? lastActivityAt;

  const TopicStat({
    required this.topic,
    required this.knowledgeDomain,
    required this.answered,
    required this.correct,
    required this.incorrect,
    this.lastIncorrectAt,
    this.lastActivityAt,
  });

  double get accuracy => answered > 0 ? (correct / answered) * 100 : 0;

  /// Mastery percentage used for prioritization (0-100). Topics never
  /// attempted score 0 so they surface as learning opportunities.
  double get mastery => accuracy;

  bool get requiresRevision => incorrect > 0 || accuracy < 70;

  @override
  List<Object?> get props => [
        topic,
        knowledgeDomain,
        answered,
        correct,
        incorrect,
        lastIncorrectAt,
        lastActivityAt,
      ];
}

/// Aggregated spaced-repetition stats for a single flashcard deck.
class DeckStat extends Equatable {
  final String deckId;
  final String title;
  final String subject;
  final int totalCards;
  final int reviewedCards;
  final int dueCount;
  final int masteredCount;
  final int totalReviews;
  final int successfulReviews;

  const DeckStat({
    required this.deckId,
    required this.title,
    required this.subject,
    required this.totalCards,
    required this.reviewedCards,
    required this.dueCount,
    required this.masteredCount,
    this.totalReviews = 0,
    this.successfulReviews = 0,
  });

  /// Review success rate across all cards in the deck (0-100).
  double get accuracy =>
      totalReviews > 0 ? (successfulReviews / totalReviews) * 100 : 0;

  /// Fraction of cards that have been studied at least once (0-100).
  double get coverage =>
      totalCards > 0 ? (reviewedCards / totalCards) * 100 : 0;

  @override
  List<Object?> get props => [
        deckId,
        title,
        subject,
        totalCards,
        reviewedCards,
        dueCount,
        masteredCount,
        totalReviews,
        successfulReviews,
      ];
}

/// Kind of learning activity the assistant can recommend.
enum ActivityType {
  /// Open an existing generated quiz.
  quiz,

  /// Open an existing flashcard deck for study.
  flashcards,

  /// Open the revision list of saved questions.
  revision,

  /// Ask the AI assistant to explain a concept.
  explain,

  /// Start the quiz generator for a weak topic.
  generateQuiz,
}

/// A concrete, actionable learning recommendation derived from performance.
class LearningActivity extends Equatable {
  final String id;
  final ActivityType type;
  final String title;
  final String subtitle;
  final String? topicTag;
  final String? knowledgeDomain;

  /// Lower value = higher priority.
  final double priority;

  /// Optional payload used for navigation.
  final GeneratedQuizModel? quiz;
  final String? deckId;
  final String? deckTitle;
  final String? prompt;

  const LearningActivity({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    this.topicTag,
    this.knowledgeDomain,
    this.priority = 1.0,
    this.quiz,
    this.deckId,
    this.deckTitle,
    this.prompt,
  });

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        subtitle,
        topicTag,
        knowledgeDomain,
        priority,
        quiz?.id,
        deckId,
        deckTitle,
        prompt,
      ];
}

/// Complete output of [PerformanceAnalyticsService.analyze].
class PerformanceReport extends Equatable {
  final List<TopicStat> topicStats;
  final List<TopicStat> weakTopics;
  final List<DeckStat> deckStats;
  final List<LearningActivity> recommendations;
  final int revisionCount;
  final int dueFlashcardCount;
  final int totalAttempts;
  final int savedQuizCount;
  final double overallAccuracy;

  const PerformanceReport({
    this.topicStats = const [],
    this.weakTopics = const [],
    this.deckStats = const [],
    this.recommendations = const [],
    this.revisionCount = 0,
    this.dueFlashcardCount = 0,
    this.totalAttempts = 0,
    this.savedQuizCount = 0,
    this.overallAccuracy = 0,
  });

  bool get isEmpty =>
      totalAttempts == 0 &&
      savedQuizCount == 0 &&
      deckStats.isEmpty &&
      revisionCount == 0;

  @override
  List<Object?> get props => [
        topicStats,
        weakTopics,
        deckStats,
        recommendations,
        revisionCount,
        dueFlashcardCount,
        totalAttempts,
        savedQuizCount,
        overallAccuracy,
      ];
}

/// Lifecycle status of a single step inside the learning path.
enum PathStepStatus { done, current, todo }

/// Kind of action attached to a learning-path step.
enum PathStepType {
  explain,
  flashcards,
  quiz,
  revision,
  generateQuiz,
  reviewMaterial,
}

/// One actionable step inside a [LearningPathSection].
class LearningPathStep extends Equatable {
  final String id;
  final PathStepType type;
  final String title;
  final String subtitle;
  final PathStepStatus status;

  /// Mastery percentage (0-100) backing this step, when measurable.
  final double masteryPercent;

  final LearningActivity? activity;

  const LearningPathStep({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.status,
    this.masteryPercent = 0,
    this.activity,
  });

  LearningPathStep copyWith({PathStepStatus? status}) {
    return LearningPathStep(
      id: id,
      type: type,
      title: title,
      subtitle: subtitle,
      status: status ?? this.status,
      masteryPercent: masteryPercent,
      activity: activity,
    );
  }

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        subtitle,
        status,
        masteryPercent,
        activity,
      ];
}

/// A themed group of learning steps (one per academic domain/topic area).
class LearningPathSection extends Equatable {
  final String id;
  final String title;
  final String? knowledgeDomain;
  final List<LearningPathStep> steps;

  /// Lower value = shown first (weakest areas first).
  final double priority;

  const LearningPathSection({
    required this.id,
    required this.title,
    this.knowledgeDomain,
    required this.steps,
    this.priority = 1.0,
  });

  int get doneCount =>
      steps.where((s) => s.status == PathStepStatus.done).length;
  int get totalCount => steps.length;
  double get progress =>
      totalCount == 0 ? 0 : doneCount / totalCount;

  @override
  List<Object?> get props => [id, title, knowledgeDomain, steps, priority];
}

/// The personalized learning path shown to the student.
class LearningPath extends Equatable {
  final List<LearningPathSection> sections;
  final LearningActivity? nextActivity;
  final double overallProgress;
  final DateTime generatedAt;

  const LearningPath({
    this.sections = const [],
    this.nextActivity,
    this.overallProgress = 0,
    required this.generatedAt,
  });

  int get totalSteps =>
      sections.fold<int>(0, (sum, s) => sum + s.totalCount);
  int get completedSteps =>
      sections.fold<int>(0, (sum, s) => sum + s.doneCount);

  bool get isEmpty => sections.isEmpty;

  @override
  List<Object?> get props =>
      [sections, nextActivity, overallProgress, generatedAt];
}
