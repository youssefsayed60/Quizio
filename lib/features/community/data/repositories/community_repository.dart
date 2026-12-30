import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/constants/app_constants.dart';
import '../../../auth/data/models/education_models.dart';
import '../../../auth/data/repositories/education_repository.dart';
import '../../../home/repository/home_repository.dart';
import '../../../upload/data/models/generated_quiz_model.dart';
import '../../../upload/data/services/quiz_storage_service.dart';
import '../models/community_models.dart';

abstract class CommunityRepository {
  Future<CommunityFeedResult> fetchCommunityQuizzes();
}

class FirestoreCommunityRepository implements CommunityRepository {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;
  final EducationRepository? _educationRepository;

  FirestoreCommunityRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this._educationRepository,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  @override
  Future<CommunityFeedResult> fetchCommunityQuizzes() async {
    final user = await _resolveCurrentUser();
    final uid = user?.uid ?? '';
    final userData = uid.isNotEmpty ? await _fetchUserDoc(uid) : null;

    final schools = await _loadSchoolsSafe();

    var myProfile = UserCommunityProfile.fromUserMap(
      userData,
      uid: uid,
      fallbackName: user?.displayName ?? user?.email?.split('@').first,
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

    // Collect unique owner IDs so we only fetch each owner document once.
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
          ? FirestoreHomeRepository.resolveUserName(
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
      final usersCollection =
          _firestore.collection(AppConstants.usersCollection);
      final doc = await usersCollection.doc(uid).get();
      if (doc.exists) return doc.data();

      final query =
          await usersCollection.where('uid', isEqualTo: uid).limit(1).get();
      if (query.docs.isNotEmpty) return query.docs.first.data();
    } catch (e) {
      debugPrint('[COMMUNITY] Failed reading user doc $uid: $e');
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

    void collectDocs(QuerySnapshot<Map<String, dynamic>> snap) {
      for (final doc in snap.docs) {
        final data = doc.data();
        final quiz = GeneratedQuizModel.fromMap({
          ...data,
          if ((data['id'] as String?)?.isEmpty ?? true) 'id': doc.id,
        });
        if (quiz.questions.isNotEmpty && quiz.isPublic) {
          byId.putIfAbsent(quiz.id, () => quiz);
        }
      }
    }

    // 1. Primary index-free top-level query on community_quizzes by communityKey.
    try {
      final snap = await _firestore
          .collection(QuizStorageService.communityQuizzesCollection)
          .where('communityKey', isEqualTo: profile.communityKey)
          .limit(60)
          .get();
      collectDocs(snap);
    } catch (e) {
      debugPrint('[COMMUNITY] community_quizzes query warning: $e');
    }

    // 2. For school users, also query by schoolDomain and school scope so
    // quizzes generated from any branch (even with older communityKey formats)
    // are fetched and matched by schoolDomain.
    if (profile.isSchool) {
      final domain = profile.schoolDomain?.trim() ?? '';
      if (domain.isNotEmpty) {
        try {
          final domainSnap = await _firestore
              .collection(QuizStorageService.communityQuizzesCollection)
              .where('schoolDomain', isEqualTo: domain)
              .limit(60)
              .get();
          collectDocs(domainSnap);
        } catch (e) {
          debugPrint('[COMMUNITY] schoolDomain query warning: $e');
        }
      }

      try {
        final schoolScopeSnap = await _firestore
            .collection(QuizStorageService.communityQuizzesCollection)
            .where('communityScopeType', isEqualTo: CommunityScopeType.school.code)
            .limit(100)
            .get();
        collectDocs(schoolScopeSnap);
      } catch (e) {
        debugPrint('[COMMUNITY] school scope query warning: $e');
      }
    }

    // 3. Fallback / merge from users/{uid}/quizzes collectionGroup for quizzes
    // marked public directly on user subcollections.
    try {
      QuerySnapshot<Map<String, dynamic>> groupSnap;
      try {
        groupSnap = await _firestore
            .collectionGroup('quizzes')
            .where('isPublic', isEqualTo: true)
            .limit(100)
            .get();
      } catch (_) {
        groupSnap = await _firestore
            .collectionGroup('quizzes')
            .limit(100)
            .get();
      }
      collectDocs(groupSnap);
    } catch (e) {
      debugPrint('[COMMUNITY] collectionGroup quizzes query warning: $e');
    }

    return byId.values.toList();
  }

  Future<Map<String, Map<String, dynamic>>> _fetchOwnerDocs(
    Set<String> ownerIds,
  ) async {
    if (ownerIds.isEmpty) return const {};
    final entries = await Future.wait(
      ownerIds.map((id) async {
        final data = await _fetchUserDoc(id);
        return MapEntry(id, data);
      }),
    );

    final result = <String, Map<String, dynamic>>{};
    for (final entry in entries) {
      if (entry.value != null) {
        result[entry.key] = entry.value!;
      }
    }
    return result;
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
