import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../flashcard/data/models/flashcard_deck_model.dart';
import '../../../flashcard/domain/repositories/flashcard_repository.dart';
import '../../../library/data/models/library_material_model.dart';
import '../../../quiz/data/models/quiz_attempt_model.dart';
import '../../../quiz/data/services/quiz_history_remote_service.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/services/quiz_material_persistence_service.dart';
import '../../../upload/data/services/quiz_storage_service.dart';
import '../models/assistant_models.dart';
import 'performance_analytics_service.dart';

/// Builds the personalized learning path from uploaded materials and the
/// student's quiz/flashcard performance. Path steps are recomputed on every
/// load so progress always reflects the latest results; students can also
/// manually mark steps as done (persisted in SharedPreferences).
class LearningPathService {
  static const double _masteredThreshold = 70.0;
  static const int _maxQuizzesPerSection = 3;
  static const int _maxDecksPerSection = 2;

  final PerformanceAnalyticsService _analytics;
  final QuizHistoryRemoteService _remoteHistory;
  final QuizStorageService _quizStorage;
  final QuizMaterialPersistenceService _materialPersistence;
  final FlashcardRepository _flashcardRepo;

  SharedPreferences? _prefs;
  static const String _doneKeyPrefix = 'learning_path_done';

  LearningPathService({
    required PerformanceAnalyticsService analytics,
    required QuizHistoryRemoteService remoteHistory,
    required QuizStorageService quizStorage,
    required QuizMaterialPersistenceService materialPersistence,
    required FlashcardRepository flashcardRepo,
  })  : _analytics = analytics,
        _remoteHistory = remoteHistory,
        _quizStorage = quizStorage,
        _materialPersistence = materialPersistence,
        _flashcardRepo = flashcardRepo;

  /// Builds the full learning path. Safe to call on every screen open.
  Future<LearningPath> build() async {
    final report = await _analytics.analyze();
    final quizzes = await _safeQuizzes();
    final attempts = await _remoteHistory.fetchRemoteAttempts(limit: 200);
    final revisionItems =
        await _remoteHistory.fetchRevisionQuestions();
    final materials = await _safeMaterials();
    final decks = await _safeDecks();
    final deckStats = {
      for (final d in report.deckStats) d.deckId: d,
    };
    final doneSteps = await _loadDoneSteps();

    final path = _assemble(
      report: report,
      quizzes: quizzes,
      attempts: attempts,
      revisionCount: revisionItems.length,
      materials: materials,
      decks: decks,
      deckStats: deckStats,
      doneSteps: doneSteps,
    );

    debugPrint(
      '[LEARNING_PATH] sections=${path.sections.length}, '
      'steps=${path.totalSteps}, done=${path.completedSteps}, '
      'progress=${(path.overallProgress * 100).round()}%',
    );
    return path;
  }

  /// Persists a manual "mark as done" for [stepId] and returns the rebuilt
  /// path so the UI can refresh in place.
  Future<LearningPath> markStepCompleted(LearningPathStep step) async {
    final prefs = await _getPrefs();
    final uid = await _userId();
    await prefs.setStringList(
      '$_doneKeyPrefix:$uid',
      {...?prefs.getStringList('$_doneKeyPrefix:$uid'), step.id}.toList(),
    );
    return build();
  }

  // ---------------------------------------------------------------------------
  // Assembly
  // ---------------------------------------------------------------------------

  LearningPath _assemble({
    required PerformanceReport report,
    required List<GeneratedQuizModel> quizzes,
    required List<QuizAttemptModel> attempts,
    required int revisionCount,
    required List<LibraryMaterialModel> materials,
    required List<FlashcardDeckModel> decks,
    required Map<String, DeckStat> deckStats,
    required Set<String> doneSteps,
  }) {
    // Group everything by knowledge domain.
    final domains = <String, _DomainBucket>{};

    String domainOf(String? raw) {
      final d = (raw ?? '').trim();
      return d.isEmpty ? 'General' : d;
    }

    _DomainBucket bucketFor(String domain) {
      final key = domain.toLowerCase();
      return domains.putIfAbsent(
        key,
        () => _DomainBucket(domain: domainOf(domain)),
      );
    }

    // Topics -> domains, weakest first.
    for (final stat in report.topicStats) {
      final b = bucketFor(stat.knowledgeDomain);
      b.topicStats.add(stat);
    }
    // Saved quizzes -> domains + materials linkage.
    for (final quiz in quizzes) {
      final b = bucketFor(quiz.knowledgeDomain);
      b.quizzes.add(quiz);
      for (final docId in quiz.sourceDocumentIds) {
        b.materialIds.add(docId);
      }
    }
    // Decks -> domains via subject.
    for (final deck in decks) {
      final stat = deckStats[deck.id];
      // Only attach decks that actually have cards.
      if (stat == null || stat.totalCards == 0) continue;
      final b = bucketFor(deck.subject.isNotEmpty ? deck.subject : 'General');
      b.deckStats.add(stat);
    }
    // Materials not referenced by any quiz still deserve a section.
    final referencedMaterialIds = <String>{
      for (final b in domains.values) ...b.materialIds,
    };
    for (final material in materials) {
      if (referencedMaterialIds.contains(material.id)) continue;
      final b = bucketFor(material.fileNameWithoutExtension);
      b.materials.add(material);
    }
    // Revision items count towards the domains they belong to.
    if (revisionCount > 0) {
      // Revision topics are surfaced inside their matching domain buckets
      // through weakTopics; a dedicated section is only needed when no
      // domain exists yet.
      if (domains.isEmpty) {
        bucketFor('Revision').isRevisionOnly = true;
      }
    }

    final sections = <LearningPathSection>[];
    for (final entry in domains.entries) {
      final section = _buildSection(
        bucket: entry.value,
        report: report,
        attempts: attempts,
        revisionCount: revisionCount,
        doneSteps: doneSteps,
      );
      if (section != null) sections.add(section);
    }

    // Weakest domains first.
    sections.sort((a, b) => a.priority.compareTo(b.priority));

    final totalSteps =
        sections.fold<int>(0, (s, sec) => s + sec.totalCount);
    final doneStepsCount =
        sections.fold<int>(0, (s, sec) => s + sec.doneCount);
    final progress =
        totalSteps == 0 ? 0.0 : doneStepsCount / totalSteps;

    return LearningPath(
      sections: sections,
      nextActivity: _pickNextActivity(sections, report),
      overallProgress: progress,
      generatedAt: DateTime.now(),
    );
  }

  LearningPathSection? _buildSection({
    required _DomainBucket bucket,
    required PerformanceReport report,
    required List<QuizAttemptModel> attempts,
    required int revisionCount,
    required Set<String> doneSteps,
  }) {
    final domain = bucket.domain;
    final domainKey = domain.toLowerCase();
    final steps = <LearningPathStep>[];

    final domainTopics = report.topicStats
        .where((t) => t.knowledgeDomain.toLowerCase() == domainKey)
        .toList();
    final weakestTopic = domainTopics.isEmpty
        ? null
        : (domainTopics.toList()
          ..sort((a, b) => a.mastery.compareTo(b.mastery)))
            .first;
    final domainMastery = domainTopics.isEmpty
        ? null
        : domainTopics.map((t) => t.mastery).reduce((a, b) => a + b) /
            domainTopics.length;

    // 1. Learn / explain step — always present for populated domains.
    final learnPrompt = weakestTopic != null
        ? 'Explain "${weakestTopic.topic}" in simple terms with an example.'
        : 'Explain the key concepts of "$domain" with examples.';
    final learnDone =
        doneSteps.contains('learn_$domainKey') ||
            _domainHasPassingAttempt(attempts, domain) ||
            (domainMastery != null && domainMastery >= _masteredThreshold);
    steps.add(
      LearningPathStep(
        id: 'learn_$domainKey',
        type: PathStepType.explain,
        title: weakestTopic != null
            ? 'Learn: ${weakestTopic.topic}'
            : 'Learn: $domain',
        subtitle: 'Ask the AI assistant for a guided explanation',
        status: _statusOf(learnDone, steps),
        masteryPercent: domainMastery ?? 0,
        activity: LearningActivity(
          id: 'explain_$domainKey',
          type: ActivityType.explain,
          title: 'Ask AI: $domain',
          subtitle: learnPrompt,
          topicTag: weakestTopic?.topic ?? domain,
          knowledgeDomain: domain,
          priority: _priority(domainMastery),
          prompt: learnPrompt,
        ),
      ),
    );

    // 2. Review uploaded material for this domain (if any linked).
    for (final material in bucket.materials) {
      final stepId = 'material_${material.id}';
      final done = doneSteps.contains(stepId);
      steps.add(
        LearningPathStep(
          id: stepId,
          type: PathStepType.reviewMaterial,
          title: 'Review: ${material.fileNameWithoutExtension}',
          subtitle: 'Study the uploaded material with the assistant',
          status: _statusOf(done, steps),
          activity: LearningActivity(
            id: 'mat_${material.id}',
            type: ActivityType.explain,
            title: material.fileNameWithoutExtension,
            subtitle:
                'Help me study "${material.fileNameWithoutExtension}" — summarize the key concepts.',
            knowledgeDomain: domain,
            prompt:
                'Summarize the key concepts of my uploaded material '
                '"${material.fileName}" and quiz me on the important points.',
          ),
        ),
      );
    }

    // 3. Flashcard steps for matching decks.
    for (final deck in bucket.deckStats.take(_maxDecksPerSection)) {
      final stepId = 'deck_${deck.deckId}';
      final done =
          doneSteps.contains(stepId) ||
              (deck.dueCount == 0 && deck.reviewedCards > 0);
      final cardMastery = deck.totalReviews > 0
          ? (deck.successfulReviews / deck.totalReviews) * 100
          : 0.0;
      steps.add(
        LearningPathStep(
          id: stepId,
          type: PathStepType.flashcards,
          title: 'Practice: ${deck.title}',
          subtitle: deck.dueCount > 0
              ? '${deck.dueCount} cards due'
              : '${deck.totalCards} cards',
          status: _statusOf(done, steps),
          masteryPercent: cardMastery,
          activity: LearningActivity(
            id: 'deckact_${deck.deckId}',
            type: ActivityType.flashcards,
            title: deck.title,
            subtitle: '${deck.totalCards} flashcards',
            topicTag: deck.subject,
            knowledgeDomain: domain,
            priority: _priority(cardMastery),
            deckId: deck.deckId,
            deckTitle: deck.title,
          ),
        ),
      );
    }

    // 4. Quiz steps for saved quizzes in this domain.
    for (final quiz in bucket.quizzes.take(_maxQuizzesPerSection)) {
      final quizAttempts = attempts
          .where((a) => a.seriesId == quiz.seriesId || a.quizId == quiz.id)
          .toList();
      final bestScore = quizAttempts.isEmpty
          ? 0.0
          : quizAttempts
                  .map((a) => a.scorePercentage)
                  .reduce((a, b) => a > b ? a : b);
      final stepId = 'quiz_${quiz.id}';
      final done =
          doneSteps.contains(stepId) || bestScore >= _masteredThreshold;
      steps.add(
        LearningPathStep(
          id: stepId,
          type: PathStepType.quiz,
          title: 'Quiz: ${quiz.title}',
          subtitle: quizAttempts.isEmpty
              ? '${quiz.questionCount} questions'
              : 'Best score ${bestScore.round()}%',
          status: _statusOf(done, steps),
          masteryPercent: bestScore,
          activity: LearningActivity(
            id: 'quizact_${quiz.id}',
            type: ActivityType.quiz,
            title: quiz.title,
            subtitle:
                '${quiz.questionCount} questions • ${quiz.knowledgeDomain}',
            topicTag: weakestTopic?.topic ?? domain,
            knowledgeDomain: domain,
            priority: _priority(bestScore),
            quiz: quiz,
          ),
        ),
      );
    }

    // 5. Revision step when the domain has weak topics or saved questions.
    final hasWeakInDomain = domainTopics.any((t) => t.requiresRevision);
    final domainRevision = bucket.isRevisionOnly ||
        (revisionCount > 0 && hasWeakInDomain);
    if (domainRevision || (weakestTopic != null && hasWeakInDomain)) {
      final stepId = 'revision_$domainKey';
      final done = doneSteps.contains(stepId) || !hasWeakInDomain;
      steps.add(
        LearningPathStep(
          id: stepId,
          type: PathStepType.revision,
          title: 'Revise weak concepts',
          subtitle: hasWeakInDomain
              ? '${domainTopics.where((t) => t.requiresRevision).length} topic(s) below ${_masteredThreshold.round()}% mastery'
              : 'Clear your revision list',
          status: _statusOf(done, steps),
          masteryPercent: domainMastery ?? 0,
          activity: const LearningActivity(
            id: 'revisionact',
            type: ActivityType.revision,
            title: 'Revision List',
            subtitle: 'Review saved questions',
            priority: 0.8,
          ),
        ),
      );
    }

    // 6. Fallback: no materials/quizzes yet -> offer to generate one.
    if (bucket.quizzes.isEmpty && bucket.deckStats.isEmpty &&
        bucket.materials.isEmpty && domainTopics.isEmpty) {
      return null;
    }
    if (bucket.quizzes.isEmpty && bucket.deckStats.isEmpty) {
      steps.add(
        LearningPathStep(
          id: 'genquiz_$domainKey',
          type: PathStepType.generateQuiz,
          title: 'Generate a quiz',
          subtitle: 'Create questions for $domain',
          status: _statusOf(false, steps),
          activity: LearningActivity(
            id: 'genact_$domainKey',
            type: ActivityType.generateQuiz,
            title: 'Generate quiz: $domain',
            subtitle: 'AI-generated questions from your materials',
            knowledgeDomain: domain,
            priority: _priority(domainMastery),
          ),
        ),
      );
    }

    if (steps.isEmpty) return null;

    // First incomplete step becomes "current".
    var hasCurrent = false;
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      if (s.status == PathStepStatus.done) continue;
      if (!hasCurrent) {
        steps[i] = s.copyWith(status: PathStepStatus.current);
        hasCurrent = true;
      }
    }

    final minMastery = domainTopics.isEmpty
        ? 100.0
        : domainTopics.map((t) => t.mastery).reduce((a, b) => a < b ? a : b);

    return LearningPathSection(
      id: 'section_$domainKey',
      title: domain,
      knowledgeDomain: domain,
      steps: steps,
      // Weakest domains first; revision-heavy domains boosted.
      priority: _priority(minMastery) - (hasWeakInDomain ? 0.05 : 0),
    );
  }

  /// Picks the single most valuable next action across the whole path.
  LearningActivity? _pickNextActivity(
    List<LearningPathSection> sections,
    PerformanceReport report,
  ) {
    for (final section in sections) {
      for (final step in section.steps) {
        if (step.status != PathStepStatus.done && step.activity != null) {
          return step.activity;
        }
      }
    }
    return report.recommendations.isNotEmpty
        ? report.recommendations.first
        : null;
  }

  PathStepStatus _statusOf(bool done, List<LearningPathStep> existing) {
    if (done) return PathStepStatus.done;
    return existing.any((s) => s.status == PathStepStatus.current)
        ? PathStepStatus.todo
        : PathStepStatus.current;
  }

  bool _domainHasPassingAttempt(
    List<QuizAttemptModel> attempts,
    String domain,
  ) {
    return attempts.any(
      (a) =>
          a.knowledgeDomain.toLowerCase() == domain.toLowerCase() &&
          a.scorePercentage >= _masteredThreshold,
    );
  }

  double _priority(double? mastery) {
    if (mastery == null) return 0.9;
    return (0.1 + (mastery.clamp(0, 100) / 100) * 0.7).clamp(0.05, 0.95);
  }

  // ---------------------------------------------------------------------------
  // Data sources
  // ---------------------------------------------------------------------------

  Future<Set<String>> _loadDoneSteps() async {
    try {
      final prefs = await _getPrefs();
      final uid = await _userId();
      return {
        ...?prefs.getStringList('$_doneKeyPrefix:$uid'),
      };
    } catch (e) {
      debugPrint('[LEARNING_PATH] Failed to load done steps: $e');
      return const {};
    }
  }

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<String> _userId() async {
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<List<LibraryMaterialModel>> _safeMaterials() async {
    try {
      return await _materialPersistence.getAllMaterials();
    } catch (e) {
      debugPrint('[LEARNING_PATH] Materials unavailable: $e');
      return const [];
    }
  }

  Future<List<GeneratedQuizModel>> _safeQuizzes() async {
    try {
      return await _quizStorage.fetchUserQuizzes(limit: 100);
    } catch (e) {
      debugPrint('[LEARNING_PATH] Quizzes unavailable: $e');
      return const [];
    }
  }

  Future<List<FlashcardDeckModel>> _safeDecks() async {
    try {
      return await _flashcardRepo.getDecks();
    } catch (e) {
      debugPrint('[LEARNING_PATH] Decks unavailable: $e');
      return const [];
    }
  }
}

class _DomainBucket {
  final String domain;
  final List<TopicStat> topicStats = [];
  final List<GeneratedQuizModel> quizzes = [];
  final List<DeckStat> deckStats = [];
  final List<LibraryMaterialModel> materials = [];
  final Set<String> materialIds = {};
  bool isRevisionOnly = false;

  _DomainBucket({required this.domain});
}
