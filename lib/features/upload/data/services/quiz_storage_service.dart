import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/utils/notifications/FCM_service.dart';
import '../../../auth/data/repositories/education_repository.dart';
import '../../../community/data/models/community_models.dart';
import '../../domain/errors/upload_exception.dart';
import '../models/generated_quiz_model.dart';

/// Persists generated quizzes to Cloud Firestore for the active user and
/// syncs public quizzes to the `community_quizzes` collection.
class QuizStorageService {
  static const String communityQuizzesCollection = 'community_quizzes';

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;
  final EducationRepository? _educationRepository;

  QuizStorageService({
    this._auth,
    this._firestore,
    this._educationRepository,
  });

  FirebaseAuth get _resolvedAuth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _resolvedFirestore =>
      _firestore ?? FirebaseFirestore.instance;

  String get currentUserId => _resolvedAuth.currentUser?.uid ?? '';

  /// Saves [quiz] under `users/{uid}/quizzes/{quiz.id}` and syncs it to
  /// `community_quizzes/{quiz.id}` when `quiz.isPublic` is true.
  Future<void> saveGeneratedQuiz(GeneratedQuizModel quiz) async {
    final user = _resolvedAuth.currentUser;
    final uid = user?.uid;
    if (uid == null || uid.isEmpty) {
      debugPrint(
        '[QuizStorageService] No signed-in user; skipping Firestore save.',
      );
      return;
    }

    try {
      final userRef = _resolvedFirestore.collection('users').doc(uid);
      final userSnapshot = await userRef.get();
      final userData = userSnapshot.data();

      final enrichedQuiz = await _enrichQuizWithUserCommunity(
        quiz: quiz,
        uid: uid,
        authUser: user,
        userData: userData,
      );

      final quizRef = userRef.collection('quizzes').doc(enrichedQuiz.id);
      debugPrint(
        '[QuizStorageService] Saving quiz to Firestore path: '
        'users/$uid/quizzes/${enrichedQuiz.id} (isPublic=${enrichedQuiz.isPublic})',
      );
      await quizRef.set(enrichedQuiz.toMap());
      await _syncCommunityQuizDoc(enrichedQuiz);
      if (enrichedQuiz.isPublic) {
        _notifyCommunityTopicForPublicQuiz(
          quiz: enrichedQuiz,
          uid: uid,
          userData: userData,
        );
      }
      debugPrint('[QuizStorageService] Quiz saved successfully');

      // Decrement aiCredits only if the user document defines it, keeping
      // compatibility with user documents created before credits tracking.
      if (userData != null && userData['aiCredits'] is num) {
        final currentCredits = (userData['aiCredits'] as num).toInt();
        final nextCredits =
            (currentCredits - quiz.creditsConsumed).clamp(0, currentCredits);
        await userRef.update({'aiCredits': nextCredits});
        debugPrint(
          '[QuizStorageService] Credits updated: $currentCredits -> $nextCredits',
        );
      }
    } catch (e) {
      debugPrint('[QuizStorageService] Error saving quiz: $e');
      throw QuizPersistenceException(
        'Failed to save generated quiz: $e',
        cause: e,
      );
    }
  }

  /// Updates the public visibility of an existing quiz owned by the active user.
  Future<GeneratedQuizModel> updateQuizPublicStatus({
    required GeneratedQuizModel quiz,
    required bool isPublic,
  }) async {
    final user = _resolvedAuth.currentUser;
    final uid = user?.uid;
    final baseUpdated = quiz.copyWith(
      isPublic: isPublic,
      config: quiz.config.copyWith(isPublic: isPublic),
    );

    if (uid == null || uid.isEmpty) {
      return baseUpdated;
    }
    if (quiz.userId.isNotEmpty && quiz.userId != uid) {
      return quiz;
    }

    try {
      final userRef = _resolvedFirestore.collection('users').doc(uid);
      final userSnap = await userRef.get();
      final userData = userSnap.data();
      final enriched = await _enrichQuizWithUserCommunity(
        quiz: baseUpdated.copyWith(userId: uid),
        uid: uid,
        authUser: user,
        userData: userData,
      );

      await userRef
          .collection('quizzes')
          .doc(enriched.id)
          .set(enriched.toMap(), SetOptions(merge: true));

      await _syncCommunityQuizDoc(enriched);
      if (isPublic && !quiz.isPublic) {
        _notifyCommunityTopicForPublicQuiz(
          quiz: enriched,
          uid: uid,
          userData: userData,
        );
      }
      debugPrint(
        '[QuizStorageService] Updated quiz visibility: id=${enriched.id}, '
        'isPublic=$isPublic, communityKey=${enriched.communityKey}',
      );
      return enriched;
    } catch (e) {
      debugPrint('[QuizStorageService] Error updating quiz visibility: $e');
      throw QuizPersistenceException(
        'Failed to update quiz visibility: $e',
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

  Future<GeneratedQuizModel> _enrichQuizWithUserCommunity({
    required GeneratedQuizModel quiz,
    required String uid,
    required User? authUser,
    required Map<String, dynamic>? userData,
  }) async {
    var profile = UserCommunityProfile.fromUserMap(
      userData,
      uid: uid,
      fallbackName: authUser?.displayName ?? authUser?.email?.split('@').first,
      fallbackPhotoUrl: authUser?.photoURL,
    );

    if (profile.isSchool &&
        (profile.schoolDomain == null || profile.schoolDomain!.isEmpty) &&
        _educationRepository != null) {
      try {
        final schools = await _educationRepository.getSchools();
        profile = profile.enrichWithSchools(schools);
      } catch (e) {
        debugPrint('[QuizStorageService] schoolDomain lookup warning: $e');
      }
    }

    return quiz.copyWith(
      userId: quiz.userId.isNotEmpty ? quiz.userId : uid,
      communityKey: profile.communityKey.isNotEmpty ? profile.communityKey : null,
      communityScopeType: profile.scopeType.code,
      schoolDomain: profile.schoolDomain,
      schoolId: profile.schoolId,
      universityId: profile.universityId,
      facultyId: profile.facultyId,
      departmentId: profile.departmentId,
      ownerName: profile.displayName,
      ownerPhotoUrl: profile.photoUrl,
      ownerXp: profile.xp,
    );
  }

  Future<void> _syncCommunityQuizDoc(GeneratedQuizModel quiz) async {
    final docRef =
        _resolvedFirestore.collection(communityQuizzesCollection).doc(quiz.id);
    if (quiz.isPublic) {
      await docRef.set(quiz.toMap());
    } else {
      try {
        await docRef.delete();
      } catch (e) {
        debugPrint('[QuizStorageService] community delete warning: $e');
      }
    }
  }

  void _notifyCommunityTopicForPublicQuiz({
    required GeneratedQuizModel quiz,
    required String uid,
    required Map<String, dynamic>? userData,
  }) {
    final topicSourceMap = <String, dynamic>{
      ...?userData,
      if (quiz.schoolDomain != null && quiz.schoolDomain!.trim().isNotEmpty)
        'schoolDomain': quiz.schoolDomain!.trim(),
      if (quiz.schoolId != null && quiz.schoolId!.trim().isNotEmpty)
        'schoolId': quiz.schoolId!.trim(),
    };

    final topic = FCMServices.buildCommunityTopicFromUserMap(topicSourceMap);
    if (topic == null || topic.isEmpty) {
      debugPrint(
        '[QuizStorageService] Skipping FCM topic notification: incomplete topic for uid=$uid',
      );
      return;
    }

    final ownerName =
        (quiz.ownerName != null && quiz.ownerName!.trim().isNotEmpty)
            ? quiz.ownerName!.trim()
            : 'Student';
    final quizTitle = quiz.title.trim().isNotEmpty ? quiz.title.trim() : 'Quiz';

    unawaited(
      FCMServices.sendTopicNotification(
        topic: topic,
        title: 'New Public Quiz • $ownerName',
        body: 'New public quiz at your community - $quizTitle',
        data: {
          'type': 'community_quiz',
          'quizId': quiz.id,
          'senderUid': uid,
          'topic': topic,
        },
      ),
    );
  }
}
