import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/errors/upload_exception.dart';
import '../models/generated_quiz_model.dart';

/// Persists generated quizzes to Cloud Firestore for the active user.
class QuizStorageService {
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  QuizStorageService({
    this._auth,
    this._firestore,
  });

  FirebaseAuth get _resolvedAuth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _resolvedFirestore =>
      _firestore ?? FirebaseFirestore.instance;

  String get currentUserId => _resolvedAuth.currentUser?.uid ?? '';

  /// Saves [quiz] under `users/{uid}/quizzes/{quiz.id}`.
  /// If no user is currently signed in, returns gracefully without failing local flow.
  Future<void> saveGeneratedQuiz(GeneratedQuizModel quiz) async {
    final uid = _resolvedAuth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      debugPrint(
        '[QuizStorageService] No signed-in user; skipping Firestore save.',
      );
      return;
    }

    try {
      final userRef = _resolvedFirestore.collection('users').doc(uid);
      final quizRef = userRef.collection('quizzes').doc(quiz.id);

      debugPrint('[QuizStorageService] Saving quiz to Firestore path: users/$uid/quizzes/${quiz.id}');
      await quizRef.set(quiz.toMap());
      debugPrint('[QuizStorageService] Quiz saved successfully');

      // Decrement aiCredits only if the user document defines it, keeping
      // compatibility with user documents created before credits tracking.
      final userSnapshot = await userRef.get();
      final userData = userSnapshot.data();
      if (userData != null && userData['aiCredits'] is num) {
        final currentCredits = (userData['aiCredits'] as num).toInt();
        final nextCredits =
            (currentCredits - quiz.creditsConsumed).clamp(0, currentCredits);
        await userRef.update({'aiCredits': nextCredits});
        debugPrint('[QuizStorageService] Credits updated: $currentCredits -> $nextCredits');
      }
    } catch (e) {
      debugPrint('[QuizStorageService] Error saving quiz: $e');
      throw QuizPersistenceException(
        'Failed to save generated quiz: $e',
        cause: e,
      );
    }
  }

  /// Fetches the user's most recently generated quizzes from Firestore.
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20}) async {
    final uid = _resolvedAuth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return const [];
    }

    try {
      final snapshot = await _resolvedFirestore
          .collection('users')
          .doc(uid)
          .collection('quizzes')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => GeneratedQuizModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      throw QuizPersistenceException(
        'Failed to load user quizzes: $e',
        cause: e,
      );
    }
  }
}
