import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../../core/supabase/supabase_db.dart';
import '../models/quiz_attempt_model.dart';
import '../models/revision_question_model.dart';

/// Syncs quiz learning history, revision items, topic mastery, and user XP
/// to Supabase PostgreSQL when an authenticated user is active.
class QuizHistoryRemoteService {
  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;

  QuizHistoryRemoteService({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
  }) : _injectedAuth = auth,
       _injectedSupabase = supabase;

  FirebaseAuth get _resolvedAuth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;

  String? get _uid {
    try {
      final uid = _resolvedAuth.currentUser?.uid;
      return (uid != null && uid.isNotEmpty) ? uid : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAttemptAndUpdateUserStats(QuizAttemptModel attempt) async {
    final uid = _uid;
    if (uid == null) {
      debugPrint(
        '[QUIZ_REMOTE] Skipping Supabase attempt sync (no signed-in user).',
      );
      return;
    }

    try {
      debugPrint(
        '[QUIZ_REMOTE] Syncing attempt id=${attempt.id} & user stats to Supabase (uid=$uid)...',
      );

      final attemptMap = attempt.toMap()..['userId'] = uid;
      await _db
          .from(SupabaseTables.quizAttempts)
          .upsert(SupabaseDb.attemptCamelToRow(attemptMap), onConflict: 'id');

      // Update weak-topic analytics for future learning recommendations.
      for (final entry in attempt.weakTopics.entries) {
        final safeKey = entry.key
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
        final topicKey = safeKey.isEmpty ? 'general' : safeKey;
        await _incrementTopicMistakes(
          uid: uid,
          topicKey: topicKey,
          topic: entry.key,
          knowledgeDomain: attempt.knowledgeDomain,
          delta: entry.value,
          completedAt: attempt.completedAt,
        );
      }

      // Update aggregate user profile metrics (XP, testsCount, accuracy, bars).
      final userRow = await _db
          .from(SupabaseTables.users)
          .select()
          .eq('id', uid)
          .maybeSingle();
      final data = userRow != null
          ? SupabaseDb.userRowToCamelMap(userRow)
          : const <String, dynamic>{};

      final prevXp = (data['totalXp'] as num?)?.toInt() ?? 0;
      final prevTests = (data['testsCount'] as num?)?.toInt() ?? 0;
      final prevAvg = (data['avgAccuracy'] as num?)?.toDouble() ?? 0.0;
      final prevBars = (data['recentAccuracyBars'] as List<dynamic>?)
              ?.whereType<num>()
              .map((e) => e.toDouble())
              .toList() ??
          <double>[];

      final newXp = prevXp + attempt.xpEarned;
      final newTests = prevTests + 1;
      final newAvg = prevTests == 0
          ? attempt.scorePercentage
          : ((prevAvg * prevTests) + attempt.scorePercentage) / newTests;

      final updatedBars = List<double>.from(prevBars)
        ..add((attempt.scorePercentage / 100.0).clamp(0.05, 1.0));
      if (updatedBars.length > 6) {
        updatedBars.removeRange(0, updatedBars.length - 6);
      }

      final newLevel = (newXp ~/ 250) + 1;
      final levelProgress = ((newXp % 250) / 250.0).clamp(0.0, 1.0);

      final prevStreak = (data['streakDays'] as num?)?.toInt() ?? 0;
      final lastDate = SupabaseDb.parseDateTime(data['lastQuizCompletedAt']);
      var nextStreak = prevStreak == 0 ? 1 : prevStreak;
      if (lastDate != null) {
        final today = DateTime(
          attempt.completedAt.year,
          attempt.completedAt.month,
          attempt.completedAt.day,
        );
        final lastDay = DateTime(lastDate.year, lastDate.month, lastDate.day);
        final diffDays = today.difference(lastDay).inDays;
        if (diffDays == 1) {
          nextStreak = prevStreak + 1;
        } else if (diffDays > 1) {
          nextStreak = 1;
        }
      }

      await _db.from(SupabaseTables.users).upsert({
        'id': uid,
        'total_xp': newXp,
        'xp': newXp,
        'level': newLevel,
        'level_progress': levelProgress,
        'tests_count': newTests,
        'avg_accuracy': double.parse(newAvg.toStringAsFixed(1)),
        'recent_accuracy_bars': updatedBars,
        'streak_days': nextStreak,
        'last_quiz_completed_at':
            attempt.completedAt.toUtc().toIso8601String(),
      }, onConflict: 'id');

      debugPrint(
        '[QUIZ_REMOTE] Supabase updated: totalXp=$newXp, level=$newLevel, '
        'testsCount=$newTests, streakDays=$nextStreak',
      );
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] saveAttempt warning: $e');
    }
  }

  Future<void> _incrementTopicMistakes({
    required String uid,
    required String topicKey,
    required String topic,
    required String knowledgeDomain,
    required int delta,
    required DateTime completedAt,
  }) async {
    try {
      await _db.rpc(
        'increment_topic_analytics',
        params: {
          'p_user_id': uid,
          'p_topic_key': topicKey,
          'p_topic': topic,
          'p_knowledge_domain': knowledgeDomain,
          'p_incorrect_delta': delta,
          'p_last_mistake_at': completedAt.toUtc().toIso8601String(),
        },
      );
      return;
    } catch (_) {
      // Fallback if RPC is not deployed yet: read-then-upsert.
    }

    final existing = await _db
        .from(SupabaseTables.topicAnalytics)
        .select('incorrect_count, total_answered')
        .eq('user_id', uid)
        .eq('topic_key', topicKey)
        .maybeSingle();

    final prevIncorrect = (existing?['incorrect_count'] as num?)?.toInt() ?? 0;
    final prevAnswered = (existing?['total_answered'] as num?)?.toInt() ?? 0;

    await _db.from(SupabaseTables.topicAnalytics).upsert({
      'user_id': uid,
      'topic_key': topicKey,
      'topic': topic,
      'knowledge_domain': knowledgeDomain,
      'total_answered': prevAnswered + delta,
      'incorrect_count': prevIncorrect + delta,
      'last_mistake_at': completedAt.toUtc().toIso8601String(),
      'last_updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,topic_key');
  }

  Future<void> saveRevisionQuestion(RevisionQuestionModel item) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final map = item.toMap()..['userId'] = uid;
      await _db
          .from(SupabaseTables.revisionQuestions)
          .upsert(SupabaseDb.revisionCamelToRow(map), onConflict: 'id');
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] saveRevisionQuestion warning: $e');
    }
  }

  Future<void> removeRevisionQuestion(String itemId) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db
          .from(SupabaseTables.revisionQuestions)
          .delete()
          .eq('user_id', uid)
          .or('id.eq.$itemId,question_id.eq.$itemId');
    } catch (e) {
      debugPrint(
        '[QuizHistoryRemoteService] removeRevisionQuestion warning: $e',
      );
    }
  }

  Future<List<RevisionQuestionModel>> fetchRevisionQuestions({
    int limit = 100,
  }) async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final rows = await _db
          .from(SupabaseTables.revisionQuestions)
          .select()
          .eq('user_id', uid)
          .order('added_at', ascending: false)
          .limit(limit);
      return (rows as List)
          .cast<Map<String, dynamic>>()
          .map(
            (row) => RevisionQuestionModel.fromMap(
              SupabaseDb.revisionRowToCamelMap(row),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] fetchRevisionQuestions warning: $e');
      return const [];
    }
  }

  Future<List<QuizAttemptModel>> fetchRemoteAttempts({int limit = 50}) async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final rows = await _db
          .from(SupabaseTables.quizAttempts)
          .select()
          .eq('user_id', uid)
          .order('completed_at', ascending: false)
          .limit(limit);
      return (rows as List)
          .cast<Map<String, dynamic>>()
          .map(
            (row) => QuizAttemptModel.fromMap(
              SupabaseDb.attemptRowToCamelMap(row),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] fetchRemoteAttempts warning: $e');
      return const [];
    }
  }
}
