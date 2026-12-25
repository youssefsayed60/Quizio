import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/locale_keys.dart';
import '../../quiz/data/services/quiz_local_database.dart';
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
  final HomeRepository _baseRepository;
  final QuizLocalDatabase? _quizLocalDatabase;

  FirestoreHomeRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    HomeRepository? baseRepository,
    this._quizLocalDatabase,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth,
        _baseRepository = baseRepository ?? MockHomeRepository();

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  @override
  Future<HomeDataModel> fetchHomeData() async {
    final baseData = await _baseRepository.fetchHomeData();
    final userName = await _fetchFirebaseUserName();

    var stats = baseData.stats.copyWith(userName: userName);
    var recommended = baseData.recommendedQuizzes;

    // Personalize XP/Streak from Firestore user document if available.
    try {
      final uid = _auth.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        final userDoc = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .get();
        final data = userDoc.data();
        if (data != null) {
          final xp = (data['totalXp'] as num?)?.toInt();
          final level = (data['level'] as num?)?.toInt();
          final streak = (data['streakDays'] as num?)?.toInt();
          debugPrint(
            '[HOME_FLOW] Firestore user stats loaded: totalXp=$xp, level=$level, streak=$streak '
            '(fallback static stats used where null)',
          );
          stats = stats.copyWith(
            totalXp: xp ?? stats.totalXp,
            level: level ?? stats.level,
            streakDays: streak ?? stats.streakDays,
          );
        } else {
          debugPrint('[HOME_STATIC] No Firestore user doc found; using static stats.');
        }
      } else {
        debugPrint('[HOME_STATIC] No signed-in user; using static Home stats.');
      }
    } catch (e) {
      debugPrint('[HOME_STATIC] Firestore stats read failed, using static stats: $e');
    }

    // Use recorded incorrect answers (weak topics) to improve future learning recommendations.
    if (_quizLocalDatabase != null) {
      try {
        final weakTopics = await _quizLocalDatabase.getWeakTopics(limit: 3);
        if (weakTopics.isNotEmpty) {
          debugPrint(
            '[HOME_FLOW] Building ${weakTopics.length} dynamic recommendation(s) from local DB weak topics.',
          );
          final weakRecs = weakTopics.asMap().entries.map((entry) {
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

          recommended = [...weakRecs, ...baseData.recommendedQuizzes]
              .take(4)
              .toList();
        } else {
          debugPrint(
            '[HOME_STATIC] No weak topics in local DB yet; showing static recommended quizzes.',
          );
        }
      } catch (e) {
        debugPrint('[HOME_STATIC] Local DB weak topics error, using static recommendations: $e');
      }
    }

    return baseData.copyWith(
      stats: stats,
      recommendedQuizzes: recommended,
    );
  }

  @override
  Future<HomeDataModel> completeMission({
    required HomeDataModel currentData,
    required String missionId,
  }) {
    return _baseRepository.completeMission(
      currentData: currentData,
      missionId: missionId,
    );
  }

  Future<String> _fetchFirebaseUserName() async {
    User? user;
    try {
      user = _auth.currentUser ??
          await _auth.authStateChanges().first.timeout(
            const Duration(seconds: 2),
            onTimeout: () => _auth.currentUser,
          );
    } catch (_) {
      return 'Student';
    }

    if (user == null) {
      debugPrint('[HOME] _fetchFirebaseUserName: currentUser is null');
      return 'Student';
    }

    Map<String, dynamic>? userData;
    try {
      final usersCollection =
          _firestore.collection(AppConstants.usersCollection);
      final doc = await usersCollection.doc(user.uid).get();
      if (doc.exists) {
        userData = doc.data();
      } else {
        final query = await usersCollection
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          userData = query.docs.first.data();
        }
      }
    } catch (e) {
      // Fall back to FirebaseAuth user fields if Firestore is unavailable.
      debugPrint('[HOME] _fetchFirebaseUserName Firestore error: $e');
    }

    final providerDisplayName = _firstNonEmpty(
      user.providerData.map((p) => p.displayName).toList(),
    );
    final providerEmail = _firstNonEmpty(
      user.providerData.map((p) => p.email).toList(),
    );

    final resolved = resolveUserName(
      userData: userData,
      authDisplayName: _firstNonEmpty([user.displayName, providerDisplayName]),
      authEmail: _firstNonEmpty([user.email, providerEmail]),
    );
    debugPrint(
      '[HOME] _fetchFirebaseUserName: uid=${user.uid}, '
      'authDisplayName="${user.displayName}", email="${user.email}", '
      'firestoreName="${userData?['name'] ?? userData?['displayName']}", '
      'firestoreUsername="${userData?['username']}", resolved="$resolved"',
    );
    return resolved;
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

class MockHomeRepository implements HomeRepository {
  @override
  Future<HomeDataModel> fetchHomeData() async {
    debugPrint(
      '[HOME_STATIC] MockHomeRepository.fetchHomeData: returning static missions, '
      'study materials, and fallback recommended quizzes.',
    );
    return const HomeDataModel(
      stats: UserStatsModel(
        userName: 'Alex',
        streakDays: 7,
        nextMilestoneDays: 10,
        nextMilestoneXp: 200,
        totalXp: 2450,
        level: 14,
        rankTitleKey: LocaleKeys.rankScholar,
        streakShieldDays: 7,
        streakShieldMaxDays: AppConstants.streakShieldMaxDays,
        dailyQuestBoostXp: 150,
        dailyQuestBoostHours: 3,
      ),
      missions: [
        DailyMissionModel(
          id: 'm1',
          titleKey: LocaleKeys.mission1Title,
          title: 'Complete 1 Neuroscience quiz',
          type: MissionType.quiz,
          xpReward: 75,
          currentProgress: 1,
          targetProgress: 1,
          isCompleted: true,
        ),
        DailyMissionModel(
          id: 'm2',
          titleKey: LocaleKeys.mission2Title,
          title: 'Score 80%+ in a Friend Battle',
          type: MissionType.battle,
          xpReward: 50,
          currentProgress: 0,
          targetProgress: 1,
          isCompleted: false,
          hasActionButton: true,
        ),
        DailyMissionModel(
          id: 'm3',
          titleKey: LocaleKeys.mission3Title,
          title: 'Study for 20 minutes',
          type: MissionType.study,
          xpReward: 60,
          currentProgress: 15,
          targetProgress: 20,
          isCompleted: false,
          showProgressBar: true,
        ),
      ],
      materials: [
        StudyMaterialModel(
          id: 'mat1',
          fileType: StudyMaterialType.pdf,
          pageOrSlideCount: 24,
          titleKey: LocaleKeys.material1Title,
          title: 'Cognitive Psych Ch. 4',
          subtitleKey: LocaleKeys.material1Subtitle,
          subtitle: 'Memory encoding & neural pathways',
          masteryPercent: 94,
          quizzesReady: 18,
        ),
        StudyMaterialModel(
          id: 'mat2',
          fileType: StudyMaterialType.pptx,
          pageOrSlideCount: 42,
          titleKey: LocaleKeys.material2Title,
          title: 'Organic Chemistry Ch. 7',
          subtitleKey: LocaleKeys.material2Subtitle,
          subtitle: 'Nucleophilic addition & reactions',
          masteryPercent: 78,
          quizzesReady: 12,
        ),
      ],
      totalMaterialsCount: 8,
      recommendedQuizzes: [
        RecommendedQuizModel(
          id: 'q1',
          categoryKey: LocaleKeys.quiz1Category,
          category: 'NEUROSCIENCE',
          difficulty: QuizDifficulty.medium,
          titleKey: LocaleKeys.quiz1Title,
          title: 'Synaptic Plasticity & LTP Mechanisms',
          descriptionKey: LocaleKeys.quiz1Desc,
          description: 'Consolidate long-term potentiation...',
          durationMinutes: 5,
          questionCount: 10,
          xpReward: 120,
          isPrimaryCta: true,
          iconType: QuizIconType.neuro,
        ),
        RecommendedQuizModel(
          id: 'q2',
          categoryKey: LocaleKeys.quiz2Category,
          category: 'BIOCHEMISTRY',
          difficulty: QuizDifficulty.hard,
          titleKey: LocaleKeys.quiz2Title,
          title: 'Cellular Respiration: Krebs Cycle Drill',
          descriptionKey: LocaleKeys.quiz2Desc,
          description: 'High failure rate chapter. Recommended...',
          durationMinutes: 7,
          questionCount: 15,
          xpReward: 180,
          isPrimaryCta: false,
          iconType: QuizIconType.bio,
        ),
      ],
    );
  }

  @override
  Future<HomeDataModel> completeMission({
    required HomeDataModel currentData,
    required String missionId,
  }) async {
    var earnedXp = 0;
    final updatedMissions = currentData.missions.map((mission) {
      if (mission.id == missionId && !mission.isCompleted) {
        earnedXp = mission.xpReward;
        return mission.copyWith(
          currentProgress: mission.targetProgress,
          isCompleted: true,
          hasActionButton: false,
          showProgressBar: false,
        );
      }
      return mission;
    }).toList();

    return currentData.copyWith(
      missions: updatedMissions,
      stats: currentData.stats.copyWith(
        totalXp: currentData.stats.totalXp + earnedXp,
      ),
    );
  }
}
