import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../../core/supabase/supabase_db.dart';
import '../../../auth/data/models/education_models.dart';
import '../../../auth/data/repositories/education_repository.dart';
import '../../../home/repository/home_repository.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../models/community_models.dart';

abstract class CommunityRepository {
  Future<CommunityFeedResult> fetchCommunityQuizzes();
}

class SupabaseCommunityRepository implements CommunityRepository {
  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;
  final EducationRepository? _educationRepository;

  SupabaseCommunityRepository({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
    this._educationRepository,
  })  : _injectedAuth = auth,
        _injectedSupabase = supabase;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;

  @override
  Future<CommunityFeedResult> fetchCommunityQuizzes() async {
    final user = await _resolveCurrentUser();
    final uid = user?.uid ?? '';
    final userData = uid.isNotEmpty ? await _fetchUserDoc(uid) : null;

    final schools = await _loadSchoolsSafe();

    var myProfile = UserCommunityProfile.fromUserMap(
      userData,
      uid: uid,
      fallbackName:
          user?.displayName ?? user?.email?.split('@').first,
      fallbackPhotoUrl: user?.photoURL,
    ).enrichWithSchools(schools);

    if (!myProfile.hasCommunityTarget) {
      debugPrint(
        '[COMMUNITY] Incomplete academic profile for uid=$uid '
        '(scope=${myProfile.scopeType.code})',
      );
      return CommunityFeedResult(
        profile: myProfile,
        quizzes: const [],
        isProfileIncomplete: true,
      );
    }

    final rawQuizzes = await _fetchCandidatePublicQuizzes(
      profile: myProfile,
    );

    final uniqueOwnerIds = rawQuizzes
        .map((q) => q.userId.trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    final ownerDocs = await _fetchOwnerDocs(uniqueOwnerIds);
    final ownerProfiles = <String, UserCommunityProfile>{};
    for (final entry in ownerDocs.entries) {
      ownerProfiles[entry.key] = UserCommunityProfile.fromUserMap(
        entry.value,
        uid: entry.key,
      ).enrichWithSchools(schools);
    }

    final matchedItems = <CommunityQuizItem>[];
    for (final quiz in rawQuizzes) {
      if (!quiz.isPublic || quiz.questions.isEmpty) continue;

      final ownerId = quiz.userId.trim();
      final ownerData = ownerDocs[ownerId];
      final ownerProfile = ownerProfiles[ownerId];
      final effectiveQuiz = _enrichQuizSchoolDomainFromCatalog(quiz, schools);

      if (!myProfile.matchesQuiz(effectiveQuiz, ownerProfile: ownerProfile)) {
        continue;
      }

      final resolvedName = ownerData != null
          ? SupabaseHomeRepository.resolveUserName(
              userData: ownerData,
              fallback: quiz.ownerName ?? 'Student',
            )
          : ((quiz.ownerName != null && quiz.ownerName!.trim().isNotEmpty)
              ? quiz.ownerName!.trim()
              : 'Student');

      final resolvedPhoto = _firstNonEmpty([
        ownerData?['photoUrl'],
        ownerData?['avatarUrl'],
        quiz.ownerPhotoUrl,
      ]);

      final resolvedXp = (ownerData?['totalXp'] as num?)?.toInt() ??
          (ownerData?['xp'] as num?)?.toInt() ??
          quiz.ownerXp ??
          0;

      matchedItems.add(
        CommunityQuizItem(
          quiz: quiz.copyWith(
            ownerName: resolvedName,
            ownerPhotoUrl: resolvedPhoto,
            ownerXp: resolvedXp,
          ),
          ownerName: resolvedName,
          ownerPhotoUrl: resolvedPhoto,
          ownerXp: resolvedXp,
          isOwnedByCurrentUser: uid.isNotEmpty && ownerId == uid,
        ),
      );
    }

    matchedItems.sort((a, b) => b.quiz.createdAt.compareTo(a.quiz.createdAt));

    debugPrint(
      '[COMMUNITY] Loaded ${matchedItems.length} public quizzes for '
      'key="${myProfile.communityKey}" (candidates=${rawQuizzes.length})',
    );

    return CommunityFeedResult(
      profile: myProfile,
      quizzes: matchedItems,
      isProfileIncomplete: false,
    );
  }

  Future<User?> _resolveCurrentUser() async {
    try {
      return _auth.currentUser ??
          await _auth.authStateChanges().first.timeout(
            const Duration(seconds: 2),
            onTimeout: () => _auth.currentUser,
          );
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _fetchUserDoc(String uid) async {
    try {
      final row = await _db
          .from(SupabaseTables.users)
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (row != null) return SupabaseDb.userRowToCamelMap(row);
    } catch (e) {
      debugPrint('[COMMUNITY] Failed reading user row $uid: $e');
    }
    return null;
  }

  Future<List<EducationSchool>> _loadSchoolsSafe() async {
    if (_educationRepository == null) return const [];
    try {
      return await _educationRepository.getSchools();
    } catch (e) {
      debugPrint('[COMMUNITY] schoolDomain catalog warning: $e');
      return const [];
    }
  }

  GeneratedQuizModel _enrichQuizSchoolDomainFromCatalog(
    GeneratedQuizModel quiz,
    List<EducationSchool> schools,
  ) {
    if (schools.isEmpty ||
        (quiz.schoolDomain?.trim().isNotEmpty ?? false) ||
        (quiz.schoolId?.trim().isEmpty ?? true)) {
      return quiz;
    }
    final matched = UserCommunityProfile.findMatchingSchool(
      schools,
      schoolId: quiz.schoolId,
    );
    final domain = matched?.schoolDomain?.trim() ?? '';
    if (domain.isEmpty) return quiz;
    return quiz.copyWith(schoolDomain: domain);
  }

  Future<List<GeneratedQuizModel>> _fetchCandidatePublicQuizzes({
    required UserCommunityProfile profile,
  }) async {
    final byId = <String, GeneratedQuizModel>{};

    void collectRows(dynamic rawList) {
      for (final row in (rawList as List).cast<Map<String, dynamic>>()) {
        final quiz = GeneratedQuizModel.fromMap(
          SupabaseDb.quizRowToCamelMap(row),
        );
        if (quiz.questions.isNotEmpty && quiz.isPublic) {
          byId.putIfAbsent(quiz.id, () => quiz);
        }
      }
    }

    // 1. Primary query by community_key.
    try {
      final rows = await _db
          .from(SupabaseTables.quizzes)
          .select()
          .eq('is_public', true)
          .eq('community_key', profile.communityKey)
          .order('created_at', ascending: false)
          .limit(60);
      collectRows(rows);
    } catch (e) {
      debugPrint('[COMMUNITY] community_key query warning: $e');
    }

    // 2. For school users, also query by school_domain and school scope.
    if (profile.isSchool) {
      final domain = profile.schoolDomain?.trim() ?? '';
      if (domain.isNotEmpty) {
        try {
          final rows = await _db
              .from(SupabaseTables.quizzes)
              .select()
              .eq('is_public', true)
              .eq('school_domain', domain)
              .order('created_at', ascending: false)
              .limit(60);
          collectRows(rows);
        } catch (e) {
          debugPrint('[COMMUNITY] schoolDomain query warning: $e');
        }
      }

      try {
        final rows = await _db
            .from(SupabaseTables.quizzes)
            .select()
            .eq('is_public', true)
            .eq('community_scope_type', CommunityScopeType.school.code)
            .order('created_at', ascending: false)
            .limit(100);
        collectRows(rows);
      } catch (e) {
        debugPrint('[COMMUNITY] school scope query warning: $e');
      }
    }

    // 3. Fallback general public quizzes.
    try {
      final rows = await _db
          .from(SupabaseTables.quizzes)
          .select()
          .eq('is_public', true)
          .order('created_at', ascending: false)
          .limit(100);
      collectRows(rows);
    } catch (e) {
      debugPrint('[COMMUNITY] fallback public quizzes warning: $e');
    }

    return byId.values.toList();
  }

  Future<Map<String, Map<String, dynamic>>> _fetchOwnerDocs(
    Set<String> ownerIds,
  ) async {
    if (ownerIds.isEmpty) return const {};
    try {
      final rows = await _db
          .from(SupabaseTables.users)
          .select()
          .inFilter('id', ownerIds.toList());
      final result = <String, Map<String, dynamic>>{};
      for (final row in (rows as List).cast<Map<String, dynamic>>()) {
        final id = (row['id'] ?? '').toString();
        if (id.isNotEmpty) {
          result[id] = SupabaseDb.userRowToCamelMap(row);
        }
      }
      return result;
    } catch (e) {
      debugPrint('[COMMUNITY] owner batch fetch warning: $e');
      return const {};
    }
  }

  String? _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }
}
