import 'package:flutter/foundation.dart' show debugPrint;

import '../../../flashcard/domain/repositories/flashcard_repository.dart';
import '../../../quiz/data/models/quiz_attempt_model.dart';
import '../../../quiz/data/services/quiz_history_remote_service.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/services/quiz_storage_service.dart';
import '../models/assistant_models.dart';

/// Analyzes quiz attempts, topic performance, flashcard reviews and the
/// revision list to detect weak areas and produce prioritized learning
/// recommendations.
class PerformanceAnalyticsService {
  static const double weakTopicThreshold = 70.0;
  static const int maxRecommendations = 6;

  final QuizHistoryRemoteService _remoteHistory;
  final QuizStorageService _quizStorage;
  final FlashcardRepository _flashcardRepo;

  PerformanceAnalyticsService({
    required QuizHistoryRemoteService remoteHistory,
    required QuizStorageService quizStorage,
    required FlashcardRepository flashcardRepo,
  }) : _remoteHistory = remoteHistory,
       _quizStorage = quizStorage,
       _flashcardRepo = flashcardRepo;

  /// Runs the full performance analysis. Safe to call repeatedly — results
  /// always reflect the latest stored attempts and reviews.
  Future<PerformanceReport> analyze({int attemptLimit = 300}) async {
    final attemptsFuture = _remoteHistory.fetchRemoteAttempts(
      limit: attemptLimit,
    );
    final quizzesFuture = _fetchSavedQuizzes();
    final revisionFuture = _remoteHistory.fetchRevisionQuestions();

    final attempts = await attemptsFuture;
    final quizzes = await quizzesFuture;
    final revisionItems = await revisionFuture;

    final topicStats = _aggregateTopicStats(attempts);
    final deckStats = await _aggregateDeckStats();
    final dueFlashcardCount = deckStats.fold<int>(
      0,
      (sum, d) => sum + d.dueCount,
    );

    final weakTopics = _selectWeakTopics(topicStats);
    final recommendations = _buildRecommendations(
      weakTopics: weakTopics,
      topicStats: topicStats,
      quizzes: quizzes,
      deckStats: deckStats,
      revisionCount: revisionItems.length,
      dueFlashcardCount: dueFlashcardCount,
    );

    final report = PerformanceReport(
      topicStats: topicStats,
      weakTopics: weakTopics,
      deckStats: deckStats,
      recommendations: recommendations,
      revisionCount: revisionItems.length,
      dueFlashcardCount: dueFlashcardCount,
      totalAttempts: attempts.length,
      savedQuizCount: quizzes.length,
      overallAccuracy: _overallAccuracy(attempts),
    );

    debugPrint(
      '[ANALYTICS] Report: attempts=${report.totalAttempts}, '
      'quizzes=${report.savedQuizCount}, decks=${report.deckStats.length}, '
      'weakTopics=${report.weakTopics.length}, '
      'recs=${report.recommendations.length}, '
      'revision=${report.revisionCount}, dueCards=$dueFlashcardCount, '
      'accuracy=${report.overallAccuracy.toStringAsFixed(1)}%',
    );
    return report;
  }

  /// Saved quizzes live in Firestore (`users/{uid}/quizzes`). Failures are
  /// non-fatal — analytics simply proceed without quiz recommendations.
  Future<List<GeneratedQuizModel>> _fetchSavedQuizzes() async {
    try {
      return await _quizStorage.fetchUserQuizzes(limit: 100);
    } catch (e) {
      debugPrint('[ANALYTICS] Saved quizzes unavailable: $e');
      return const [];
    }
  }

  /// Per-topic accuracy aggregated from every recorded answer.
  List<TopicStat> _aggregateTopicStats(List<QuizAttemptModel> attempts) {
    final map = <String, _TopicAgg>{};

    for (final attempt in attempts) {
      for (final answer in attempt.answers) {
        if (answer.isUnanswered) continue;
        final topic = answer.academicTopic.trim().isNotEmpty
            ? answer.academicTopic.trim()
            : (attempt.knowledgeDomain.trim().isNotEmpty
                  ? attempt.knowledgeDomain.trim()
                  : 'General');
        final domain = attempt.knowledgeDomain.trim().isNotEmpty
            ? attempt.knowledgeDomain.trim()
            : 'General';
        final key = topic.toLowerCase();

        final agg = map.putIfAbsent(
          key,
          () => _TopicAgg(topic: topic, domain: domain),
        );
        agg.answered++;
        if (answer.isCorrect) {
          agg.correct++;
        } else {
          agg.incorrect++;
          if (agg.lastIncorrectAt == null ||
              attempt.completedAt.isAfter(agg.lastIncorrectAt!)) {
            agg.lastIncorrectAt = attempt.completedAt;
          }
        }
        if (agg.lastActivityAt == null ||
            attempt.completedAt.isAfter(agg.lastActivityAt!)) {
          agg.lastActivityAt = attempt.completedAt;
        }
      }
    }

    final stats =
        map.values
            .map(
              (a) => TopicStat(
                topic: a.topic,
                knowledgeDomain: a.domain,
                answered: a.answered,
                correct: a.correct,
                incorrect: a.incorrect,
                lastIncorrectAt: a.lastIncorrectAt,
                lastActivityAt: a.lastActivityAt,
              ),
            )
            .toList()
          // Most practiced topics first for stable ordering.
          ..sort((a, b) => b.answered.compareTo(a.answered));
    return stats;
  }

  /// Weak topics sorted by lowest mastery first (prioritization rule).
  List<TopicStat> _selectWeakTopics(List<TopicStat> stats) {
    final weak = stats.where((t) => t.requiresRevision).toList()
      ..sort((a, b) {
        final byMastery = a.mastery.compareTo(b.mastery);
        if (byMastery != 0) return byMastery;
        return b.incorrect.compareTo(a.incorrect);
      });
    return weak.take(8).toList();
  }

  Future<List<DeckStat>> _aggregateDeckStats() async {
    try {
      final decks = await _flashcardRepo.getDecks();
      final stats = <DeckStat>[];
      for (final deck in decks) {
        try {
          final cards = await _flashcardRepo.getCardsForDeck(deck.id);
          var reviewed = 0;
          var mastered = 0;
          var due = 0;
          var totalReviews = 0;
          var successful = 0;
          for (final card in cards) {
            if (card.totalReviews > 0) reviewed++;
            if (card.isMastered) mastered++;
            if (card.isDue) due++;
            totalReviews += card.totalReviews;
            successful += card.successfulReviews;
          }
          stats.add(
            DeckStat(
              deckId: deck.id,
              title: deck.title,
              subject: deck.subject,
              totalCards: cards.length,
              reviewedCards: reviewed,
              dueCount: due,
              masteredCount: mastered,
              totalReviews: totalReviews,
              successfulReviews: successful,
            ),
          );
        } catch (e) {
          debugPrint('[ANALYTICS] Deck ${deck.id} stats failed: $e');
        }
      }
      return stats;
    } catch (e) {
      debugPrint('[ANALYTICS] Flashcard stats unavailable: $e');
      return const [];
    }
  }

  List<LearningActivity> _buildRecommendations({
    required List<TopicStat> weakTopics,
    required List<TopicStat> topicStats,
    required List<GeneratedQuizModel> quizzes,
    required List<DeckStat> deckStats,
    required int revisionCount,
    required int dueFlashcardCount,
  }) {
    final recs = <LearningActivity>[];
    final usedQuizIds = <String>{};
    final usedDeckIds = <String>{};

    // 1. Quiz recommendations driven by the weakest topics.
    for (final topic in weakTopics.take(4)) {
      final match = _findQuizForTopic(quizzes, topic, usedQuizIds);
      if (match != null) {
        usedQuizIds.add(match.id);
        recs.add(
          LearningActivity(
            id: 'quiz_${match.id}',
            type: ActivityType.quiz,
            title: match.title,
            subtitle:
                'Targets "${topic.topic}" (${topic.accuracy.round()}% mastery)',
            topicTag: topic.topic,
            knowledgeDomain: topic.knowledgeDomain,
            priority: _priorityFor(topic.mastery),
            quiz: match,
          ),
        );
      } else {
        recs.add(
          LearningActivity(
            id: 'genquiz_${topic.topic.toLowerCase()}',
            type: ActivityType.generateQuiz,
            title: 'Practice: ${topic.topic}',
            subtitle:
                'Generate a focused quiz (${topic.accuracy.round()}% mastery)',
            topicTag: topic.topic,
            knowledgeDomain: topic.knowledgeDomain,
            priority: _priorityFor(topic.mastery),
          ),
        );
      }
    }

    // 2. Flashcard decks that need practice: weak-topic match, overdue
    //    cards, or low review accuracy.
    for (final deck in deckStats) {
      if (recs.length >= maxRecommendations) break;
      final matchesWeak = weakTopics.any(
        (t) =>
            _textMatches(t.topic, deck.subject) ||
            _textMatches(t.topic, deck.title),
      );
      final needsPractice =
          deck.dueCount > 0 ||
          (deck.totalReviews > 0 && deck.accuracy < weakTopicThreshold);
      if (!matchesWeak && !needsPractice) continue;
      if (!usedDeckIds.add(deck.deckId)) continue;

      recs.add(
        LearningActivity(
          id: 'deck_${deck.deckId}',
          type: ActivityType.flashcards,
          title: deck.title,
          subtitle: deck.dueCount > 0
              ? '${deck.dueCount} cards due for revision'
              : '${deck.accuracy.round()}% recall accuracy',
          topicTag: deck.subject,
          knowledgeDomain: deck.subject,
          priority: matchesWeak
              ? _priorityFor(
                  weakTopics
                      .firstWhere(
                        (t) =>
                            _textMatches(t.topic, deck.subject) ||
                            _textMatches(t.topic, deck.title),
                        orElse: () => weakTopics.first,
                      )
                      .mastery,
                )
              : 0.9,
          deckId: deck.deckId,
          deckTitle: deck.title,
        ),
      );
    }

    // 3. Revision list when it holds saved questions.
    if (revisionCount > 0 && recs.length < maxRecommendations) {
      recs.add(
        LearningActivity(
          id: 'revision_list',
          type: ActivityType.revision,
          title: 'Revision List',
          subtitle: '$revisionCount saved questions to review',
          priority: 0.85,
        ),
      );
    }

    // 4. Fallback: suggest asking the assistant when there is no quiz data.
    if (recs.isEmpty && topicStats.isEmpty) {
      recs.add(
        const LearningActivity(
          id: 'explore_assistant',
          type: ActivityType.explain,
          title: 'Ask your AI tutor',
          subtitle: 'Get explanations grounded in your study materials',
          priority: 1.0,
        ),
      );
    }

    recs.sort((a, b) => a.priority.compareTo(b.priority));
    return recs.take(maxRecommendations).toList();
  }

  /// Finds the saved quiz whose content best matches [topic].
  GeneratedQuizModel? _findQuizForTopic(
    List<GeneratedQuizModel> quizzes,
    TopicStat topic,
    Set<String> usedIds,
  ) {
    GeneratedQuizModel? best;
    var bestScore = 0;

    for (final quiz in quizzes) {
      if (usedIds.contains(quiz.id)) continue;
      var score = 0;
      if (_textMatches(topic.topic, quiz.title)) score += 3;
      if (_textMatches(topic.topic, quiz.knowledgeDomain)) score += 2;
      if (_textMatches(topic.knowledgeDomain, quiz.knowledgeDomain) &&
          topic.knowledgeDomain.isNotEmpty) {
        score += 1;
      }
      for (final q in quiz.questions) {
        final tag = q.topicTag ?? '';
        if (tag.isNotEmpty && _textMatches(topic.topic, tag)) {
          score += 2;
          break;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = quiz;
      }
    }
    return bestScore >= 2 ? best : null;
  }

  static bool _textMatches(String a, String b) {
    final na = a.trim().toLowerCase();
    final nb = b.trim().toLowerCase();
    if (na.isEmpty || nb.isEmpty) return false;
    return na == nb || na.contains(nb) || nb.contains(na);
  }

  static double _priorityFor(double mastery) {
    // mastery 0 -> priority 0.1, mastery 70 -> ~0.8
    return (0.1 + (mastery.clamp(0, 100) / 100) * 0.7).clamp(0.05, 0.95);
  }

  static double _overallAccuracy(List<QuizAttemptModel> attempts) {
    if (attempts.isEmpty) return 0;
    final total = attempts.fold<double>(0, (s, a) => s + a.scorePercentage);
    return double.parse((total / attempts.length).toStringAsFixed(1));
  }
}

class _TopicAgg {
  final String topic;
  final String domain;
  int answered = 0;
  int correct = 0;
  int incorrect = 0;
  DateTime? lastIncorrectAt;
  DateTime? lastActivityAt;

  _TopicAgg({required this.topic, required this.domain});
}
