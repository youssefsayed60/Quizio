import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/localization/locale_keys.dart';
import 'achievement_model.dart';
import 'recent_battle_model.dart';

/// Structured education info parsed from the Firestore user document.
/// Names are resolved to a single display language (profile `languageCode`).
class ProfileEducation extends Equatable {
  /// 'school_student' | 'university_student' | 'graduated' | ''
  final String status;
  final String schoolId;
  final String school;
  final String schoolDomain;
  final String grade;
  final String university;
  final String faculty;
  final String department;
  final String year;
  final int? graduationYear;

  const ProfileEducation({
    this.status = '',
    this.schoolId = '',
    this.school = '',
    this.schoolDomain = '',
    this.grade = '',
    this.university = '',
    this.faculty = '',
    this.department = '',
    this.year = '',
    this.graduationYear,
  });

  static const ProfileEducation empty = ProfileEducation();

  bool get isEmpty =>
      status.isEmpty &&
      schoolId.isEmpty &&
      school.isEmpty &&
      schoolDomain.isEmpty &&
      grade.isEmpty &&
      university.isEmpty &&
      faculty.isEmpty &&
      department.isEmpty &&
      year.isEmpty &&
      graduationYear == null;

  factory ProfileEducation.fromUserMap(Map<String, dynamic> map) {
    final isAr = map['languageCode'] == 'ar';

    String localized(String base) {
      final en = map['${base}En'];
      final ar = map['${base}Ar'];
      final picked = isAr ? (ar ?? en) : (en ?? ar);
      return (picked as String? ?? '').trim();
    }

    String plain(String key) => (map[key] as String? ?? '').trim();

    final status = plain('educationStatus');
    final academicFieldParts = plain('academicField')
        .split('•')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    // Legacy docs store the school name inside `universityName` and the
    // grade/year inside `academicYear`.
    final isSchool = status == 'school_student';
    final schoolId = plain('schoolId');
    final schoolDomain = plain('schoolDomain').isNotEmpty
        ? plain('schoolDomain')
        : plain('school_domain');
    final schoolLoc = localized('schoolName');
    final schoolPlain = plain('schoolName');
    final school = schoolLoc.isNotEmpty
        ? schoolLoc
        : (schoolPlain.isNotEmpty
              ? schoolPlain
              : (isSchool ? plain('universityName') : ''));
    final gradeLoc = localized('schoolGradeName');
    final grade = gradeLoc.isNotEmpty
        ? gradeLoc
        : (isSchool ? plain('academicYear') : '');
    final uniLoc = localized('universityName');
    final university = uniLoc.isNotEmpty
        ? uniLoc
        : (!isSchool ? plain('universityName') : '');
    final facLoc = localized('facultyName');
    final facPlain = plain('facultyName');
    final faculty = facLoc.isNotEmpty
        ? facLoc
        : (facPlain.isNotEmpty
              ? facPlain
              : (academicFieldParts.isNotEmpty ? academicFieldParts.first : ''));
    final depLoc = localized('departmentName');
    final depPlain = plain('departmentName');
    final department = depLoc.isNotEmpty
        ? depLoc
        : (depPlain.isNotEmpty
              ? depPlain
              : (academicFieldParts.length > 1 ? academicFieldParts[1] : ''));
    final yearLoc = localized('academicYearName');
    final year = yearLoc.isNotEmpty
        ? yearLoc
        : (!isSchool ? plain('academicYear') : '');

    return ProfileEducation(
      status: status,
      schoolId: schoolId,
      school: school,
      schoolDomain: schoolDomain,
      grade: grade,
      university: university,
      faculty: faculty,
      department: department,
      year: year,
      graduationYear: (map['graduationYear'] as num?)?.toInt(),
    );
  }

  ProfileEducation copyWith({
    String? status,
    String? schoolId,
    String? school,
    String? schoolDomain,
    String? grade,
    String? university,
    String? faculty,
    String? department,
    String? year,
    int? graduationYear,
  }) {
    return ProfileEducation(
      status: status ?? this.status,
      schoolId: schoolId ?? this.schoolId,
      school: school ?? this.school,
      schoolDomain: schoolDomain ?? this.schoolDomain,
      grade: grade ?? this.grade,
      university: university ?? this.university,
      faculty: faculty ?? this.faculty,
      department: department ?? this.department,
      year: year ?? this.year,
      graduationYear: graduationYear ?? this.graduationYear,
    );
  }

  /// Firestore keys written when the user edits their education info.
  Map<String, dynamic> toFirestoreMap() {
    final map = <String, dynamic>{'educationStatus': status};

    if (status == 'school_student') {
      if (school.isNotEmpty) {
        map['schoolName'] = school;
        map['schoolNameEn'] = school;
        map['schoolNameAr'] = school;
      }
      if (schoolId.isNotEmpty) map['schoolId'] = schoolId;
      if (schoolDomain.isNotEmpty) map['schoolDomain'] = schoolDomain;
      if (grade.isNotEmpty) {
        map['academicYear'] = grade;
        map['schoolGradeNameEn'] = grade;
        map['schoolGradeNameAr'] = grade;
      }
    } else {
      if (university.isNotEmpty) map['universityName'] = university;
      if (faculty.isNotEmpty) map['facultyName'] = faculty;
      if (department.isNotEmpty) map['departmentName'] = department;
      if (year.isNotEmpty) map['academicYear'] = year;
      if (status == 'graduated' && graduationYear != null) {
        map['graduationYear'] = graduationYear;
      }
    }

    return map;
  }

  @override
  List<Object?> get props => [
    status,
    schoolId,
    school,
    schoolDomain,
    grade,
    university,
    faculty,
    department,
    year,
    graduationYear,
  ];
}

class UserProfileModel extends Equatable {
  final String uid;
  final String displayName;
  final String username;
  final String? photoUrl;
  final bool isVerified;
  final String? academicTrackKey;
  final String academicTrack;
  final ProfileEducation education;
  final String? bioKey;
  final String bio;

  // Mastery & Ranking
  final int totalXp;
  final int level;
  final double levelProgress;
  final int streakDays;
  final bool isStreakFrozen;
  final int nextMilestoneDays;
  final int nextMilestoneXp;
  final String rankTier;
  final int cohortRank;
  final int topPercent;
  final int promotedDaysAgo;
  final double avgAccuracy;
  final int testsCount;
  final List<double> recentAccuracyBars;

  // Achievements & Battles
  final int unlockedAchievementsCount;
  final int totalAchievementsCount;
  final List<AchievementModel> achievements;
  final List<RecentBattleModel> recentBattles;

  // Preferences & Systems
  final String? aiPersonaSubtitleKey;
  final String aiPersonaSubtitle;
  final String aiPersonaDifficulty;
  final String languageCode;
  final bool isDarkTheme;
  final bool pushAlertsEnabled;
  final String? privacySummaryKey;
  final String privacySummary;
  final bool hasUnreadNotifications;

  const UserProfileModel({
    required this.uid,
    required this.displayName,
    required this.username,
    this.photoUrl,
    this.isVerified = true,
    this.academicTrackKey,
    required this.academicTrack,
    this.education = ProfileEducation.empty,
    this.bioKey,
    required this.bio,
    required this.totalXp,
    required this.level,
    required this.levelProgress,
    required this.streakDays,
    required this.isStreakFrozen,
    required this.nextMilestoneDays,
    required this.nextMilestoneXp,
    required this.rankTier,
    required this.cohortRank,
    required this.topPercent,
    required this.promotedDaysAgo,
    required this.avgAccuracy,
    required this.testsCount,
    required this.recentAccuracyBars,
    required this.unlockedAchievementsCount,
    required this.totalAchievementsCount,
    required this.achievements,
    required this.recentBattles,
    this.aiPersonaSubtitleKey,
    required this.aiPersonaSubtitle,
    required this.aiPersonaDifficulty,
    required this.languageCode,
    required this.isDarkTheme,
    required this.pushAlertsEnabled,
    this.privacySummaryKey,
    required this.privacySummary,
    this.hasUnreadNotifications = true,
  });

  factory UserProfileModel.fromMap(
    Map<String, dynamic> map, {
    required String uid,
  }) {
    final defaults = UserProfileModel.defaultProfile(uid: uid);

    final rawAchievements = map['achievements'] as List<dynamic>?;
    final achievements = rawAchievements != null && rawAchievements.isNotEmpty
        ? rawAchievements
              .whereType<Map<String, dynamic>>()
              .map(AchievementModel.fromMap)
              .toList()
        : defaults.achievements;
    if (rawAchievements == null || rawAchievements.isEmpty) {
      debugPrint(
        '[PROFILE_STATIC] Using static default achievements for uid=$uid.',
      );
    }

    final rawBattles = map['recentBattles'] as List<dynamic>?;
    final battles = rawBattles != null && rawBattles.isNotEmpty
        ? rawBattles
              .whereType<Map<String, dynamic>>()
              .map(RecentBattleModel.fromMap)
              .toList()
        : defaults.recentBattles;
    if (rawBattles == null || rawBattles.isEmpty) {
      debugPrint(
        '[PROFILE_STATIC] Using static default recentBattles for uid=$uid.',
      );
    }

    final rawBars = map['recentAccuracyBars'] as List<dynamic>?;
    final bars = rawBars != null && rawBars.isNotEmpty
        ? rawBars.whereType<num>().map((e) => e.toDouble()).toList()
        : defaults.recentAccuracyBars;
    if (rawBars == null || rawBars.isEmpty) {
      debugPrint(
        '[PROFILE_STATIC] Using static default recentAccuracyBars for uid=$uid.',
      );
    }

    final rawName =
        (map['displayName'] ?? map['name'] ?? map['fullName']) as String?;
    final rawUsername = (map['username'] ?? map['handle']) as String?;
    final rawTrack = map['academicTrack'] as String?;
    final rawBio = map['bio'] as String?;

    final cleanedUsername =
        (rawUsername != null && rawUsername.trim().isNotEmpty)
        ? rawUsername.trim().replaceFirst(RegExp(r'^@+'), '')
        : defaults.username;
    final trimmedName = rawName?.trim() ?? '';
    final isPlaceholderName =
        trimmedName.isEmpty ||
        const {
          'student',
          'apple user',
          'user',
          'null',
        }.contains(trimmedName.toLowerCase());

    return UserProfileModel(
      uid: uid,
      displayName: !isPlaceholderName
          ? trimmedName
          : (rawUsername != null && rawUsername.trim().isNotEmpty
                ? cleanedUsername
                : defaults.displayName),
      username: cleanedUsername,
      photoUrl: (map['photoUrl'] ?? map['avatarUrl']) as String?,
      isVerified: map['isVerified'] as bool? ?? defaults.isVerified,
      academicTrackKey: rawTrack == null ? defaults.academicTrackKey : null,
      academicTrack: rawTrack ?? defaults.academicTrack,
      education: ProfileEducation.fromUserMap(map),
      bioKey: rawBio == null ? defaults.bioKey : null,
      bio: rawBio ?? defaults.bio,
      totalXp:
          (map['totalXp'] ?? map['xp'] as num?)?.toInt() ?? defaults.totalXp,
      level: (map['level'] as num?)?.toInt() ?? defaults.level,
      levelProgress:
          (map['levelProgress'] as num?)?.toDouble() ?? defaults.levelProgress,
      streakDays: (map['streakDays'] as num?)?.toInt() ?? defaults.streakDays,
      isStreakFrozen: map['isStreakFrozen'] as bool? ?? defaults.isStreakFrozen,
      nextMilestoneDays:
          (map['nextMilestoneDays'] as num?)?.toInt() ??
          defaults.nextMilestoneDays,
      nextMilestoneXp:
          (map['nextMilestoneXp'] as num?)?.toInt() ?? defaults.nextMilestoneXp,
      rankTier: map['rankTier'] as String? ?? defaults.rankTier,
      cohortRank: (map['cohortRank'] as num?)?.toInt() ?? defaults.cohortRank,
      topPercent: (map['topPercent'] as num?)?.toInt() ?? defaults.topPercent,
      promotedDaysAgo:
          (map['promotedDaysAgo'] as num?)?.toInt() ?? defaults.promotedDaysAgo,
      avgAccuracy:
          (map['avgAccuracy'] as num?)?.toDouble() ?? defaults.avgAccuracy,
      testsCount: (map['testsCount'] as num?)?.toInt() ?? defaults.testsCount,
      recentAccuracyBars: bars,
      unlockedAchievementsCount:
          (map['unlockedAchievementsCount'] as num?)?.toInt() ??
          defaults.unlockedAchievementsCount,
      totalAchievementsCount:
          (map['totalAchievementsCount'] as num?)?.toInt() ??
          defaults.totalAchievementsCount,
      achievements: achievements,
      recentBattles: battles,
      aiPersonaSubtitleKey: map['aiPersonaSubtitle'] == null
          ? defaults.aiPersonaSubtitleKey
          : null,
      aiPersonaSubtitle:
          map['aiPersonaSubtitle'] as String? ?? defaults.aiPersonaSubtitle,
      aiPersonaDifficulty:
          map['aiPersonaDifficulty'] as String? ?? defaults.aiPersonaDifficulty,
      languageCode: map['languageCode'] as String? ?? defaults.languageCode,
      isDarkTheme: map['isDarkTheme'] as bool? ?? defaults.isDarkTheme,
      pushAlertsEnabled:
          map['pushAlertsEnabled'] as bool? ?? defaults.pushAlertsEnabled,
      privacySummaryKey: map['privacySummary'] == null
          ? defaults.privacySummaryKey
          : null,
      privacySummary:
          map['privacySummary'] as String? ?? defaults.privacySummary,
      hasUnreadNotifications:
          map['hasUnreadNotifications'] as bool? ??
          defaults.hasUnreadNotifications,
    );
  }

  factory UserProfileModel.defaultProfile({String uid = 'guest'}) {
    return UserProfileModel(
      uid: uid,
      displayName: 'Alex Morgan',
      username: 'alex_scholar',
      isVerified: true,
      academicTrackKey: LocaleKeys.sampleTrack,
      academicTrack: 'Pre-Med • Undergrad Year 3',
      bioKey: LocaleKeys.sampleBio,
      bio: '"Grinding Anki decks & USMLE Step 1 Renal..."',
      totalXp: 2450,
      level: 14,
      levelProgress: 0.85,
      streakDays: 7,
      isStreakFrozen: true,
      nextMilestoneDays: 10,
      nextMilestoneXp: 150,
      rankTier: 'Diamond III',
      cohortRank: 7,
      topPercent: 5,
      promotedDaysAgo: 2,
      avgAccuracy: 88.4,
      testsCount: 42,
      recentAccuracyBars: const [0.35, 0.45, 0.72, 0.82, 0.94, 1.0],
      unlockedAchievementsCount: 3,
      totalAchievementsCount: 12,
      achievements: const [
        AchievementModel(
          id: 'ach1',
          titleKey: LocaleKeys.sampleAch1Title,
          title: 'Neural Pioneer',
          subtitleKey: LocaleKeys.sampleAch1Subtitle,
          subtitle: 'AI Beta User',
          isUnlocked: true,
          iconType: AchievementIconType.ai,
        ),
        AchievementModel(
          id: 'ach2',
          titleKey: LocaleKeys.sampleAch2Title,
          title: 'Duel Master',
          subtitleKey: LocaleKeys.sampleAch2Subtitle,
          subtitle: '10 PvP Wins',
          isUnlocked: true,
          iconType: AchievementIconType.duel,
        ),
        AchievementModel(
          id: 'ach3',
          titleKey: LocaleKeys.sampleAch3Title,
          title: 'Vault Keeper',
          subtitleKey: LocaleKeys.sampleAch3Subtitle,
          subtitle: '25 PDFs Uploaded',
          isUnlocked: false,
          iconType: AchievementIconType.vault,
        ),
      ],
      recentBattles: const [
        RecentBattleModel(
          id: 'b1',
          opponentName: 'Sarah J.',
          topicTag: 'Cardio Quiz',
          myScore: 950,
          opponentScore: 720,
          timeAgoKey: LocaleKeys.sampleBattle1Time,
          timeAgo: '2 hrs ago',
          xpEarned: 40,
          eloDelta: 18,
          isWin: true,
        ),
        RecentBattleModel(
          id: 'b2',
          opponentName: 'Marcus K.',
          topicTag: 'Endocrine',
          myScore: 880,
          opponentScore: 690,
          timeAgoKey: LocaleKeys.sampleBattle2Time,
          timeAgo: 'Yesterday',
          xpEarned: 40,
          eloDelta: 14,
          isWin: true,
        ),
      ],
      aiPersonaSubtitleKey: LocaleKeys.aiStudyPersonaSubtitle,
      aiPersonaSubtitle: 'Socratic USMLE Step 1 Examiner',
      aiPersonaDifficulty: 'hard',
      languageCode: 'en',
      isDarkTheme: true,
      pushAlertsEnabled: true,
      privacySummaryKey: LocaleKeys.privacyVisibilitySubtitle,
      privacySummary: 'Public ranking, friend battles only',
      hasUnreadNotifications: true,
    );
  }

  UserProfileModel copyWith({
    String? uid,
    String? displayName,
    String? username,
    String? photoUrl,
    bool? isVerified,
    String? academicTrackKey,
    bool clearAcademicTrackKey = false,
    String? academicTrack,
    ProfileEducation? education,
    String? bioKey,
    bool clearBioKey = false,
    String? bio,
    int? totalXp,
    int? level,
    double? levelProgress,
    int? streakDays,
    bool? isStreakFrozen,
    int? nextMilestoneDays,
    int? nextMilestoneXp,
    String? rankTier,
    int? cohortRank,
    int? topPercent,
    int? promotedDaysAgo,
    double? avgAccuracy,
    int? testsCount,
    List<double>? recentAccuracyBars,
    int? unlockedAchievementsCount,
    int? totalAchievementsCount,
    List<AchievementModel>? achievements,
    List<RecentBattleModel>? recentBattles,
    String? aiPersonaSubtitleKey,
    String? aiPersonaSubtitle,
    String? aiPersonaDifficulty,
    String? languageCode,
    bool? isDarkTheme,
    bool? pushAlertsEnabled,
    String? privacySummaryKey,
    String? privacySummary,
    bool? hasUnreadNotifications,
  }) {
    return UserProfileModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      photoUrl: photoUrl ?? this.photoUrl,
      isVerified: isVerified ?? this.isVerified,
      academicTrackKey: clearAcademicTrackKey
          ? null
          : (academicTrackKey ?? this.academicTrackKey),
      academicTrack: academicTrack ?? this.academicTrack,
      education: education ?? this.education,
      bioKey: clearBioKey ? null : (bioKey ?? this.bioKey),
      bio: bio ?? this.bio,
      totalXp: totalXp ?? this.totalXp,
      level: level ?? this.level,
      levelProgress: levelProgress ?? this.levelProgress,
      streakDays: streakDays ?? this.streakDays,
      isStreakFrozen: isStreakFrozen ?? this.isStreakFrozen,
      nextMilestoneDays: nextMilestoneDays ?? this.nextMilestoneDays,
      nextMilestoneXp: nextMilestoneXp ?? this.nextMilestoneXp,
      rankTier: rankTier ?? this.rankTier,
      cohortRank: cohortRank ?? this.cohortRank,
      topPercent: topPercent ?? this.topPercent,
      promotedDaysAgo: promotedDaysAgo ?? this.promotedDaysAgo,
      avgAccuracy: avgAccuracy ?? this.avgAccuracy,
      testsCount: testsCount ?? this.testsCount,
      recentAccuracyBars: recentAccuracyBars ?? this.recentAccuracyBars,
      unlockedAchievementsCount:
          unlockedAchievementsCount ?? this.unlockedAchievementsCount,
      totalAchievementsCount:
          totalAchievementsCount ?? this.totalAchievementsCount,
      achievements: achievements ?? this.achievements,
      recentBattles: recentBattles ?? this.recentBattles,
      aiPersonaSubtitleKey: aiPersonaSubtitleKey ?? this.aiPersonaSubtitleKey,
      aiPersonaSubtitle: aiPersonaSubtitle ?? this.aiPersonaSubtitle,
      aiPersonaDifficulty: aiPersonaDifficulty ?? this.aiPersonaDifficulty,
      languageCode: languageCode ?? this.languageCode,
      isDarkTheme: isDarkTheme ?? this.isDarkTheme,
      pushAlertsEnabled: pushAlertsEnabled ?? this.pushAlertsEnabled,
      privacySummaryKey: privacySummaryKey ?? this.privacySummaryKey,
      privacySummary: privacySummary ?? this.privacySummary,
      hasUnreadNotifications:
          hasUnreadNotifications ?? this.hasUnreadNotifications,
    );
  }

  @override
  List<Object?> get props => [
    uid,
    displayName,
    username,
    photoUrl,
    isVerified,
    academicTrackKey,
    academicTrack,
    education,
    bioKey,
    bio,
    totalXp,
    level,
    levelProgress,
    streakDays,
    isStreakFrozen,
    nextMilestoneDays,
    nextMilestoneXp,
    rankTier,
    cohortRank,
    topPercent,
    promotedDaysAgo,
    avgAccuracy,
    testsCount,
    recentAccuracyBars,
    unlockedAchievementsCount,
    totalAchievementsCount,
    achievements,
    recentBattles,
    aiPersonaSubtitleKey,
    aiPersonaSubtitle,
    aiPersonaDifficulty,
    languageCode,
    isDarkTheme,
    pushAlertsEnabled,
    privacySummaryKey,
    privacySummary,
    hasUnreadNotifications,
  ];
}
