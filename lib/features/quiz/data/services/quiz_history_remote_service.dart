import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/quiz_attempt_model.dart';
import '../models/revision_question_model.dart';

/// Syncs quiz learning history, revision items, topic mastery, and user XP
/// to Cloud Firestore when an authenticated user is active.
class QuizHistoryRemoteService {
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  QuizHistoryRemoteService({
    this._auth,
    this._firestore,
  });

  FirebaseAuth get _resolvedAuth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _resolvedFirestore =>
      _firestore ?? FirebaseFirestore.instance;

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
      debugPrint('[QUIZ_REMOTE] Skipping Firestore attempt sync (no signed-in user).');
      return;
    }

    try {
      debugPrint(
        '[QUIZ_REMOTE] Syncing attempt id=${attempt.id} & user stats to Firestore (uid=$uid)...',
      );
      final userRef =
          _resolvedFirestore.collection(AppConstants.usersCollection).doc(uid);

      await userRef
          .collection('quiz_attempts')
          .doc(attempt.id)
          .set(attempt.toFirestoreMap());

      // Update weak-topic analytics for future learning recommendations.
      for (final entry in attempt.weakTopics.entries) {
        final safeKey = entry.key
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
        final docId = safeKey.isEmpty ? 'general' : safeKey;
        await userRef.collection('topic_analytics').doc(docId).set(
          {
            'topic': entry.key,
            'knowledgeDomain': attempt.knowledgeDomain,
            'incorrectCount': FieldValue.increment(entry.value),
            'lastMistakeAt': Timestamp.fromDate(attempt.completedAt),
          },
          SetOptions(merge: true),
        );
      }

      // Update aggregate user profile metrics (XP, testsCount, accuracy, bars).
      final userSnap = await userRef.get();
      final data = userSnap.data() ?? const <String, dynamic>{};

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
      final lastQuizAtRaw = data['lastQuizCompletedAt'];
      var nextStreak = prevStreak == 0 ? 1 : prevStreak;
      if (lastQuizAtRaw is Timestamp) {
        final lastDate = lastQuizAtRaw.toDate();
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

      await userRef.set(
        {
          'totalXp': newXp,
          'xp': newXp,
          'level': newLevel,
          'levelProgress': levelProgress,
          'testsCount': newTests,
          'avgAccuracy': double.parse(newAvg.toStringAsFixed(1)),
          'recentAccuracyBars': updatedBars,
          'streakDays': nextStreak,
          'lastQuizCompletedAt': Timestamp.fromDate(attempt.completedAt),
        },
        SetOptions(merge: true),
      );
      debugPrint(
        '[QUIZ_REMOTE] Firestore updated: totalXp=$newXp, level=$newLevel, '
        'testsCount=$newTests, streakDays=$nextStreak',
      );
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] saveAttempt warning: $e');
    }
  }

  Future<void> saveRevisionQuestion(RevisionQuestionModel item) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _resolvedFirestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection('revision_list')
          .doc(item.id)
          .set(item.toFirestoreMap());
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] saveRevisionQuestion warning: $e');
    }
  }

  Future<void> removeRevisionQuestion(String itemId) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _resolvedFirestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection('revision_list')
          .doc(itemId)
          .delete();
    } catch (e) {
      debugPrint(
        '[QuizHistoryRemoteService] removeRevisionQuestion warning: $e',
      );
    }
  }

  /// Fetches the user's revision list from Firestore.
  Future<List<RevisionQuestionModel>> fetchRevisionQuestions({
    int limit = 100,
  }) async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final snapshot = await _resolvedFirestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection('revision_list')
          .limit(limit)
          .get();
      return snapshot.docs
          .map((doc) => RevisionQuestionModel.fromMap(doc.data()))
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
      final snapshot = await _resolvedFirestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .collection('quiz_attempts')
          .orderBy('completedAt', descending: true)
          .limit(limit)
          .get();
      return snapshot.docs
          .map((doc) => QuizAttemptModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('[QuizHistoryRemoteService] fetchRemoteAttempts warning: $e');
      return const [];
    }
  }
}
