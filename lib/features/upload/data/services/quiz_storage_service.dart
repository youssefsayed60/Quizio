import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../../core/supabase/supabase_db.dart';
import '../../../../core/utils/notifications/FCM_service.dart';
import '../../../auth/data/repositories/education_repository.dart';
import '../../../community/data/models/community_models.dart';
import '../../domain/errors/upload_exception.dart';
import '../models/generated_quiz_model.dart';

/// Persists generated quizzes to Supabase PostgreSQL for the active user.
/// Public quizzes (`is_public = true`) are automatically exposed via the
/// `community_quizzes` view.
class QuizStorageService {
  static const String communityQuizzesCollection = 'community_quizzes';

  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;
  final EducationRepository? _injectedEducationRepository;

  QuizStorageService({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
    EducationRepository? educationRepository,
  }) : _injectedAuth = auth,
       _injectedSupabase = supabase,
       _injectedEducationRepository = educationRepository;

  FirebaseAuth get _resolvedAuth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;
  EducationRepository? get _educationRepository => _injectedEducationRepository;

  String get currentUserId => _resolvedAuth.currentUser?.uid ?? '';

  /// Saves [quiz] into `public.quizzes`.
  Future<void> saveGeneratedQuiz(GeneratedQuizModel quiz) async {
    final user = _resolvedAuth.currentUser;
    final uid = user?.uid;
    if (uid == null || uid.isEmpty) {
      debugPrint(
        '[QuizStorageService] No signed-in user; skipping Supabase save.',
      );
      return;
    }

    try {
      final userRow = await _db
          .from(SupabaseTables.users)
          .select()
          .eq('id', uid)
          .maybeSingle();
      final userData =
          userRow != null ? SupabaseDb.userRowToCamelMap(userRow) : null;

      final enrichedQuiz = await _enrichQuizWithUserCommunity(
        quiz: quiz,
        uid: uid,
        authUser: user,
        userData: userData,
      );

      debugPrint(
        '[QuizStorageService] Saving quiz to Supabase quizzes/${enrichedQuiz.id} '
        '(user=$uid, isPublic=${enrichedQuiz.isPublic})',
      );
      await _db
          .from(SupabaseTables.quizzes)
          .upsert(SupabaseDb.quizCamelToRow(enrichedQuiz.toMap()), onConflict: 'id');

      if (enrichedQuiz.isPublic) {
        _notifyCommunityTopicForPublicQuiz(
          quiz: enrichedQuiz,
          uid: uid,
          userData: userData,
        );
      }
      debugPrint('[QuizStorageService] Quiz saved successfully');

      if (userData != null && userData['aiCredits'] is num) {
        final currentCredits = (userData['aiCredits'] as num).toInt();
        final nextCredits =
            (currentCredits - quiz.creditsConsumed).clamp(0, currentCredits);
        await _db
            .from(SupabaseTables.users)
            .update({'ai_credits': nextCredits})
            .eq('id', uid);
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
      final userRow = await _db
          .from(SupabaseTables.users)
          .select()
          .eq('id', uid)
          .maybeSingle();
      final userData =
          userRow != null ? SupabaseDb.userRowToCamelMap(userRow) : null;
      final enriched = await _enrichQuizWithUserCommunity(
        quiz: baseUpdated.copyWith(userId: uid),
        uid: uid,
        authUser: user,
        userData: userData,
      );

      await _db
          .from(SupabaseTables.quizzes)
          .upsert(SupabaseDb.quizCamelToRow(enriched.toMap()), onConflict: 'id');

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

  /// Fetches the user's most recently generated quizzes from Supabase.
  Future<List<GeneratedQuizModel>> fetchUserQuizzes({int limit = 20}) async {
    final uid = _resolvedAuth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return const [];
    }

    try {
      final rows = await _db
          .from(SupabaseTables.quizzes)
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(limit);

      return (rows as List)
          .cast<Map<String, dynamic>>()
          .map((row) => GeneratedQuizModel.fromMap(SupabaseDb.quizRowToCamelMap(row)))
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
      fallbackName:
          authUser?.displayName ?? authUser?.email?.split('@').first,
      fallbackPhotoUrl: authUser?.photoURL,
    );

    final educationRepository = _educationRepository;
    if (profile.isSchool &&
        (profile.schoolDomain == null || profile.schoolDomain!.isEmpty) &&
        educationRepository != null) {
      try {
        final schools = await educationRepository.getSchools();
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
