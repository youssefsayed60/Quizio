import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../community/data/models/community_models.dart';
import '../../library/data/models/library_material_model.dart';
import '../../library/domain/repositories/library_repository.dart';
import '../../quiz/data/models/quiz_attempt_model.dart';
import '../../quiz/data/models/revision_question_model.dart';
import '../../quiz/data/models/topic_performance_model.dart';
import '../../quiz/data/services/quiz_local_database.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../../upload/data/models/quiz_config_model.dart' as upload_cfg;
import '../models/daily_mission_model.dart';
import '../models/home_data_model.dart';
import '../models/recommended_quiz_model.dart';
import '../models/study_material_model.dart';
import '../models/user_stats_model.dart';

abstract class HomeRepository {
  Future<HomeDataModel> fetchHomeData();

  Future<HomeDataModel> completeMission({
    required HomeDataModel currentData,
    required String missionId,
  });
}

class FirestoreHomeRepository implements HomeRepository {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;
  final QuizLocalDatabase? _quizLocalDatabase;
  final LibraryRepository? _libraryRepository;

  FirestoreHomeRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    HomeRepository? baseRepository,
    this._quizLocalDatabase,
    this._libraryRepository,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  @override
  Future<HomeDataModel> fetchHomeData() async {
    final user = await _resolveCurrentUser();
    final uid = user?.uid;
    final userData = uid != null && uid.isNotEmpty
        ? await _fetchUserDoc(uid)
        : null;

    final userName = _resolveNameFromUserAndDoc(user, userData);
    final communityProfile = UserCommunityProfile.fromUserMap(
      userData,
      uid: uid ?? '',
    );
    final attempts = await _fetchMergedAttempts(uid);
    final upcomingReviews = await _fetchMergedRevisionList(uid);
    final communityQuizzes = await _fetchCommunityQuizzes(uid: uid);
    final weakTopics = await _fetchMergedWeakTopics(uid);
    final libraryMaterials = await _fetchLibraryMaterials();

    // Compute stats from Firestore user document with real fallbacks from attempts.
    final totalXp = (userData?['totalXp'] as num?)?.toInt() ??
        (userData?['xp'] as num?)?.toInt() ??
        0;
    final level = (userData?['level'] as num?)?.toInt() ??
        ((totalXp ~/ 250) + 1);
    final levelProgress = (userData?['levelProgress'] as num?)?.toDouble() ??
        ((totalXp % 250) / 250.0).clamp(0.0, 1.0);
    final streakDays = (userData?['streakDays'] as num?)?.toInt() ??
        (userData?['streak'] as num?)?.toInt() ??
        0;
    final testsCount = (userData?['testsCount'] as num?)?.toInt() ??
        attempts.length;
    final avgAccuracy = (userData?['avgAccuracy'] as num?)?.toDouble() ??
        _computeAverageAccuracy(attempts);
    final academicTrack =
        (userData?['academicTrack'] as String?)?.trim() ?? '';
    final photoUrl = (userData?['photoUrl'] as String?)?.trim();

    final nextMilestoneDays = ((streakDays ~/ 5) + 1) * 5;
    final nextMilestoneXp = nextMilestoneDays * 20;
    final streakShieldDays =
        streakDays.clamp(0, AppConstants.streakShieldMaxDays);

    final stats = UserStatsModel(
      userName: userName,
      avatarUrl: (photoUrl != null && photoUrl.isNotEmpty) ? photoUrl : null,
      academicTrack: academicTrack,
      streakDays: streakDays,
      nextMilestoneDays: nextMilestoneDays,
      nextMilestoneXp: nextMilestoneXp,
      totalXp: totalXp,
      level: level,
      levelProgress: levelProgress.clamp(0.0, 1.0),
      testsCount: testsCount,
      avgAccuracy: avgAccuracy,
      rankTitleKey: _rankKeyForLevel(level),
      streakShieldDays: streakShieldDays,
      streakShieldMaxDays: AppConstants.streakShieldMaxDays,
      dailyQuestBoostXp: 150,
      dailyQuestBoostHours: 3,
      hasUnreadNotifications: upcomingReviews.isNotEmpty,
      isSchool: communityProfile.isSchool,
    );

    final missions = _buildDailyGoals(attempts);
    final materials = _mapStudyMaterials(libraryMaterials, attempts);
    final recommended = communityQuizzes.isNotEmpty
        ? _buildCommunityRecommendations(communityQuizzes)
        : _buildRecommendations(weakTopics);

    debugPrint(
      '[HOME_FLOW] Loaded real Home data: user="$userName", xp=$totalXp, '
      'level=$level, streak=$streakDays, tests=$testsCount, '
      'activities=${attempts.length}, reviews=${upcomingReviews.length}, '
      'materials=${libraryMaterials.length}, recs=${recommended.length}',
    );

    return HomeDataModel(
      stats: stats,
      missions: missions,
      materials: materials,
      totalMaterialsCount: libraryMaterials.length,
      recommendedQuizzes: recommended,
      recentActivities: attempts.take(5).toList(),
      upcomingReviews: upcomingReviews,
    );
  }

  @override
  Future<HomeDataModel> completeMission({
    required HomeDataModel currentData,
    required String missionId,
  }) async {
    return currentData;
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
      debugPrint('[HOME] Firestore user doc read failed: $e');
    }
    return null;
  }

  String _resolveNameFromUserAndDoc(
    User? user,
    Map<String, dynamic>? userData,
  ) {
    if (user == null && userData == null) return 'Student';
    final providerDisplayName = user == null
        ? null
        : _firstNonEmpty(user.providerData.map((p) => p.displayName).toList());
    final providerEmail = user == null
        ? null
        : _firstNonEmpty(user.providerData.map((p) => p.email).toList());

    return resolveUserName(
      userData: userData,
      authDisplayName: _firstNonEmpty([user?.displayName, providerDisplayName]),
      authEmail: _firstNonEmpty([user?.email, providerEmail]),
    );
  }

  Future<List<QuizAttemptModel>> _fetchMergedAttempts(String? uid) async {
    final byId = <String, QuizAttemptModel>{};

    if (_quizLocalDatabase != null) {
      try {
        final local = await _quizLocalDatabase.getAllAttempts(limit: 50);
        for (final attempt in local) {
          byId[attempt.id] = attempt;
        }
      } catch (e) {
        debugPrint('[HOME] Local attempts read failed: $e');
      }
    }

    if (uid != null && uid.isNotEmpty) {
      try {
        final snapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .collection('quiz_attempts')
            .orderBy('completedAt', descending: true)
            .limit(50)
            .get();
        for (final doc in snapshot.docs) {
          final attempt = QuizAttemptModel.fromMap(doc.data());
          byId.putIfAbsent(attempt.id, () => attempt);
        }
      } catch (e) {
        debugPrint('[HOME] Firestore quiz_attempts read failed: $e');
      }
    }

    final merged = byId.values.toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return merged;
  }

  Future<List<RevisionQuestionModel>> _fetchMergedRevisionList(
    String? uid,
  ) async {
    final byId = <String, RevisionQuestionModel>{};

    if (_quizLocalDatabase != null) {
      try {
        final local = await _quizLocalDatabase.getRevisionList();
        for (final item in local) {
          byId[item.id] = item;
        }
      } catch (e) {
        debugPrint('[HOME] Local revision list read failed: $e');
      }
    }

    if (uid != null && uid.isNotEmpty) {
      try {
        final snapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .collection('revision_list')
            .limit(50)
            .get();
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final item = RevisionQuestionModel.fromMap({
            ...data,
            if ((data['id'] as String?)?.isEmpty ?? true) 'id': doc.id,
          });
          byId.putIfAbsent(item.id, () => item);
        }
      } catch (e) {
        debugPrint('[HOME] Firestore revision_list read failed: $e');
      }
    }

    final list = byId.values.toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return list;
  }

  Future<List<TopicPerformanceModel>> _fetchMergedWeakTopics(
    String? uid,
  ) async {
    final byTopic = <String, TopicPerformanceModel>{};

    if (_quizLocalDatabase != null) {
      try {
        final local = await _quizLocalDatabase.getWeakTopics(limit: 4);
        for (final item in local) {
          byTopic[item.topic.toLowerCase()] = item;
        }
      } catch (e) {
        debugPrint('[HOME] Local weak topics read failed: $e');
      }
    }

    if (uid != null && uid.isNotEmpty) {
      try {
        final snapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .collection('topic_analytics')
            .orderBy('incorrectCount', descending: true)
            .limit(4)
            .get();
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final topic = (data['topic'] as String? ?? '').trim();
          if (topic.isEmpty) continue;
          final key = topic.toLowerCase();
          if (!byTopic.containsKey(key)) {
            final incorrectCount =
                (data['incorrectCount'] as num?)?.toInt() ?? 1;
            final lastMistakeRaw = data['lastMistakeAt'];
            final lastUpdated = lastMistakeRaw is Timestamp
                ? lastMistakeRaw.toDate()
                : DateTime.now();
            byTopic[key] = TopicPerformanceModel(
              topic: topic,
              knowledgeDomain:
                  (data['knowledgeDomain'] as String? ?? '').trim(),
              totalAnswered: incorrectCount + 1,
              correctCount: 1,
              incorrectCount: incorrectCount,
              lastUpdatedAt: lastUpdated,
            );
          }
        }
      } catch (e) {
        debugPrint('[HOME] Firestore topic_analytics read failed: $e');
      }
    }

    final list = byTopic.values.toList()
      ..sort((a, b) => b.incorrectCount.compareTo(a.incorrectCount));
    return list.take(4).toList();
  }

  Future<List<GeneratedQuizModel>> _fetchCommunityQuizzes({String? uid}) async {
    try {
      QuerySnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await _firestore
            .collectionGroup('quizzes')
            .orderBy('createdAt', descending: true)
            .limit(15)
            .get();
      } catch (_) {
        // Fallback if collectionGroup index on createdAt is not configured yet.
        snapshot = await _firestore
            .collectionGroup('quizzes')
            .limit(20)
            .get();
      }

      final byId = <String, GeneratedQuizModel>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final quiz = GeneratedQuizModel.fromMap({
          ...data,
          if ((data['id'] as String?)?.isEmpty ?? true) 'id': doc.id,
        });
        if (quiz.questions.isNotEmpty &&
            (quiz.isPublic || (uid != null && quiz.userId == uid))) {
          byId.putIfAbsent(quiz.id, () => quiz);
        }
      }

      final quizzes = byId.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return quizzes.take(6).toList();
    } catch (e) {
      debugPrint('[HOME] Firestore community quizzes read failed: $e');
      return const [];
    }
  }

  List<RecommendedQuizModel> _buildCommunityRecommendations(
    List<GeneratedQuizModel> quizzes,
  ) {
    return quizzes.asMap().entries.map((entry) {
      final idx = entry.key;
      final quiz = entry.value;
      final diff = switch (quiz.config.difficulty) {
        upload_cfg.QuizDifficulty.easy => QuizDifficulty.easy,
        upload_cfg.QuizDifficulty.medium => QuizDifficulty.medium,
        upload_cfg.QuizDifficulty.hard => QuizDifficulty.hard,
      };
      final domain = quiz.knowledgeDomain.trim();
      final source = quiz.sourceFileName.trim();

      return RecommendedQuizModel(
        id: quiz.id,
        category: domain.isNotEmpty ? domain.toUpperCase() : 'COMMUNITY',
        difficulty: diff,
        title: quiz.title,
        description: source.isNotEmpty
            ? '$source • ${quiz.questionCount} questions'
            : '${quiz.questionCount} questions • ${domain.isNotEmpty ? domain : 'General'}',
        durationMinutes: quiz.estimatedMinutes,
        questionCount: quiz.questionCount,
        xpReward: (quiz.questionCount * 20).clamp(50, 500),
        isPrimaryCta: idx == 0,
        iconType: idx.isEven ? QuizIconType.neuro : QuizIconType.bio,
        quiz: quiz,
      );
    }).toList();
  }

  Future<List<LibraryMaterialModel>> _fetchLibraryMaterials() async {
    if (_libraryRepository == null) return const [];
    try {
      return await _libraryRepository.getAllMaterials();
    } catch (e) {
      debugPrint('[HOME] Library materials read failed: $e');
      return const [];
    }
  }

  List<DailyMissionModel> _buildDailyGoals(List<QuizAttemptModel> attempts) {
    final now = DateTime.now();
    final todayAttempts = attempts.where((a) {
      return a.completedAt.year == now.year &&
          a.completedAt.month == now.month &&
          a.completedAt.day == now.day;
    }).toList();

    final todayQuizzesCount = todayAttempts.length;
    final todayRevisionCount = todayAttempts
        .where((a) => a.quizTitle.toLowerCase().startsWith('revision'))
        .length;
    final todayXp = todayAttempts.fold<int>(0, (acc, a) => acc + a.xpEarned);

    return [
      DailyMissionModel(
        id: 'goal_quiz_today',
        titleKey: LocaleKeys.goalQuizTodayTitle,
        title: 'Complete 1 quiz today',
        type: MissionType.quiz,
        xpReward: 50,
        currentProgress: todayQuizzesCount.clamp(0, 1),
        targetProgress: 1,
        isCompleted: todayQuizzesCount >= 1,
        hasActionButton: todayQuizzesCount < 1,
      ),
      DailyMissionModel(
        id: 'goal_revision_today',
        titleKey: LocaleKeys.goalRevisionTodayTitle,
        title: 'Complete 1 revision session',
        type: MissionType.revision,
        xpReward: 40,
        currentProgress: todayRevisionCount.clamp(0, 1),
        targetProgress: 1,
        isCompleted: todayRevisionCount >= 1,
        hasActionButton: todayRevisionCount < 1,
      ),
      DailyMissionModel(
        id: 'goal_xp_today',
        titleKey: LocaleKeys.goalXpTodayTitle,
        title: 'Earn 100 XP today',
        type: MissionType.study,
        xpReward: 75,
        currentProgress: todayXp.clamp(0, 100),
        targetProgress: 100,
        isCompleted: todayXp >= 100,
        showProgressBar: todayXp < 100,
      ),
    ];
  }

  List<StudyMaterialModel> _mapStudyMaterials(
    List<LibraryMaterialModel> materials,
    List<QuizAttemptModel> attempts,
  ) {
    return materials.take(5).map((mat) {
      final isPptx = mat.fileType.toLowerCase().contains('ppt');
      final title = mat.fileNameWithoutExtension;
      final relatedAttempts = attempts.where(
        (a) => a.quizTitle.toLowerCase().contains(title.toLowerCase()),
      );
      final avgMastery = relatedAttempts.isEmpty
          ? 0
          : (relatedAttempts
                      .map((a) => a.scorePercentage)
                      .reduce((a, b) => a + b) /
                  relatedAttempts.length)
              .round()
              .clamp(0, 100);

      return StudyMaterialModel(
        id: mat.id,
        fileType: isPptx ? StudyMaterialType.pptx : StudyMaterialType.pdf,
        pageOrSlideCount: (mat.sizeInMb * 10).round().clamp(1, 120),
        title: title,
        subtitle: '${mat.fileType.toUpperCase()} • ${mat.sizeInMb.toStringAsFixed(1)} MB',
        masteryPercent: avgMastery,
        quizzesReady: relatedAttempts.length,
      );
    }).toList();
  }

  List<RecommendedQuizModel> _buildRecommendations(
    List<TopicPerformanceModel> weakTopics,
  ) {
    return weakTopics.asMap().entries.map((entry) {
      final idx = entry.key;
      final topic = entry.value;
      final diff = topic.accuracy < 50
          ? QuizDifficulty.easy
          : (topic.accuracy < 75
              ? QuizDifficulty.medium
              : QuizDifficulty.hard);

      return RecommendedQuizModel(
        id: 'weak_${topic.topic}',
        category: topic.knowledgeDomain.isNotEmpty
            ? topic.knowledgeDomain.toUpperCase()
            : 'WEAK TOPIC',
        difficulty: diff,
        title: 'Focus Drill: ${topic.topic}',
        description:
            '${topic.incorrectCount} recent mistakes (${topic.accuracy.round()}% accuracy). Recommended for revision.',
        durationMinutes: 5,
        questionCount: 5,
        xpReward: 120 + (topic.incorrectCount * 15),
        isPrimaryCta: idx == 0,
        iconType: idx.isEven ? QuizIconType.neuro : QuizIconType.bio,
      );
    }).toList();
  }

  static double _computeAverageAccuracy(List<QuizAttemptModel> attempts) {
    if (attempts.isEmpty) return 0.0;
    final total = attempts.fold<double>(0.0, (s, a) => s + a.scorePercentage);
    return double.parse((total / attempts.length).toStringAsFixed(1));
  }

  static String _rankKeyForLevel(int level) {
    if (level < 3) return LocaleKeys.rankNovice;
    if (level < 6) return LocaleKeys.rankLearner;
    if (level < 12) return LocaleKeys.rankScholar;
    if (level < 20) return LocaleKeys.rankMaster;
    return LocaleKeys.rankGrandmaster;
  }

  static const Set<String> _placeholderNames = {
    'student',
    'apple user',
    'user',
    'null',
  };

  /// Resolves the best display name for the currently signed-in Firebase user.
  static String resolveUserName({
    Map<String, dynamic>? userData,
    String? authDisplayName,
    String? authEmail,
    String fallback = 'Student',
  }) {
    final firestoreName = _firstNonRealPlaceholderIgnored([
      userData?['displayName'],
      userData?['name'],
      userData?['fullName'],
      userData?['full_name'],
    ]);
    if (firestoreName != null) return firestoreName;

    final firebaseName = _nonPlaceholderName(authDisplayName);
    if (firebaseName != null) return firebaseName;

    final firestoreUsername = _firstNonEmpty([
      userData?['username'],
      userData?['userName'],
      userData?['handle'],
    ]);
    if (firestoreUsername != null) {
      final cleaned =
          firestoreUsername.replaceFirst(RegExp(r'^@+'), '').trim();
      if (cleaned.isNotEmpty) return cleaned;
    }

    final email = _nonEmpty(authEmail);
    if (email != null && email.contains('@')) {
      final prefix = email.split('@').first.trim();
      if (prefix.isNotEmpty) return prefix;
    }

    return fallback;
  }

  static String? _firstNonRealPlaceholderIgnored(List<dynamic> values) {
    for (final value in values) {
      if (value is String) {
        final valid = _nonPlaceholderName(value);
        if (valid != null) return valid;
      }
    }
    return null;
  }

  static String? _nonPlaceholderName(String? value) {
    final trimmed = _nonEmpty(value);
    if (trimmed == null) return null;
    if (_placeholderNames.contains(trimmed.toLowerCase())) return null;
    return trimmed;
  }

  static String? _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      if (value is String) {
        final trimmed = _nonEmpty(value);
        if (trimmed != null) return trimmed;
      }
    }
    return null;
  }

  static String? _nonEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
