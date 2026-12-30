import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Centralized table and view names in Supabase PostgreSQL.
abstract final class SupabaseTables {
  static const String users = 'users';
  static const String quizzes = 'quizzes';
  static const String communityQuizzes = 'community_quizzes';
  static const String quizAttempts = 'quiz_attempts';
  static const String topicAnalytics = 'topic_analytics';
  static const String revisionQuestions = 'revision_questions';

  static const String flashcardDecks = 'flashcard_decks';
  static const String flashcards = 'flashcards';
  static const String flashcardSessions = 'flashcard_sessions';
  static const String flashcardSessionReviews = 'flashcard_session_reviews';
  static const String flashcardSummaries = 'flashcard_summaries';

  static const String assistantChats = 'assistant_chats';
  static const String assistantChatMessages = 'assistant_chat_messages';

  static const String battles = 'battles';
  static const String userFriends = 'user_friends';
  static const String friendRequests = 'friend_requests';
  static const String battleInvitations = 'battle_invitations';
  static const String arenaNotifications = 'arena_notifications';
  static const String recentBattles = 'recent_battles';

  static const String educationMeta = 'education_meta';
  static const String educationGradeSystems = 'education_grade_systems';
  static const String educationGrades = 'education_grades';
  static const String educationAcademicYearSystems =
      'education_academic_year_systems';
  static const String educationAcademicYears = 'education_academic_years';
  static const String educationSchools = 'education_schools';
  static const String educationUniversities = 'education_universities';
  static const String educationFaculties = 'education_faculties';
  static const String educationDepartments = 'education_departments';
  static const String educationSubmissions = 'education_submissions';
}

/// Shared Supabase client accessor and snake_case <-> camelCase row mappers.
/// Authentication is handled by Firebase Auth.
abstract final class SupabaseDb {
  static SupabaseClient get client => Supabase.instance.client;

  static fb.User? get currentUser {
    try {
      return fb.FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  static String? get currentUid {
    final id = currentUser?.uid;
    return (id != null && id.isNotEmpty) ? id : null;
  }

  static String? get currentEmail => currentUser?.email;

  static String? userDisplayName([fb.User? user]) {
    final u = user ?? currentUser;
    final raw = u?.displayName;
    if (raw != null && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  static String? userPhotoUrl([fb.User? user]) {
    final u = user ?? currentUser;
    final raw = u?.photoURL;
    if (raw != null && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  static bool isEmailVerified([fb.User? user]) {
    final u = user ?? currentUser;
    return u?.emailVerified ?? false;
  }

  static DateTime? parseDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  static String? toIsoUtc(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toUtc().toIso8601String();
    if (raw is String) return raw;
    return null;
  }

  static List<String> stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).toList();
  }

  // ---------------------------------------------------------------------------
  // Users mapping
  // ---------------------------------------------------------------------------

  static const Map<String, String> _userCamelToSnake = {
    'uid': 'id',
    'id': 'id',
    'name': 'name',
    'displayName': 'display_name',
    'username': 'username',
    'email': 'email',
    'photoUrl': 'photo_url',
    'bio': 'bio',
    'isVerified': 'is_verified',
    'fcmTopic': 'fcm_topic',
    'universityName': 'university_name',
    'educationalLevel': 'educational_level',
    'academicField': 'academic_field',
    'academicYear': 'academic_year',
    'academicTrack': 'academic_track',
    'educationStatus': 'education_status',
    'schoolId': 'school_id',
    'schoolName': 'school_name',
    'schoolNameEn': 'school_name_en',
    'schoolNameAr': 'school_name_ar',
    'schoolDomain': 'school_domain',
    'school_domain': 'school_domain',
    'schoolGradeId': 'school_grade_id',
    'schoolGradeNameEn': 'school_grade_name_en',
    'schoolGradeNameAr': 'school_grade_name_ar',
    'universityId': 'university_id',
    'universityNameEn': 'university_name_en',
    'universityNameAr': 'university_name_ar',
    'facultyId': 'faculty_id',
    'facultyName': 'faculty_name',
    'facultyNameEn': 'faculty_name_en',
    'facultyNameAr': 'faculty_name_ar',
    'departmentId': 'department_id',
    'departmentName': 'department_name',
    'departmentNameEn': 'department_name_en',
    'departmentNameAr': 'department_name_ar',
    'academicYearId': 'academic_year_id',
    'academicYearNameEn': 'academic_year_name_en',
    'academicYearNameAr': 'academic_year_name_ar',
    'graduationYear': 'graduation_year',
    'xp': 'xp',
    'totalXp': 'total_xp',
    'level': 'level',
    'levelProgress': 'level_progress',
    'streak': 'streak',
    'streakDays': 'streak_days',
    'isStreakFrozen': 'is_streak_frozen',
    'nextMilestoneDays': 'next_milestone_days',
    'nextMilestoneXp': 'next_milestone_xp',
    'rankTier': 'rank_tier',
    'cohortRank': 'cohort_rank',
    'topPercent': 'top_percent',
    'promotedDaysAgo': 'promoted_days_ago',
    'testsCount': 'tests_count',
    'avgAccuracy': 'avg_accuracy',
    'recentAccuracyBars': 'recent_accuracy_bars',
    'lastQuizCompletedAt': 'last_quiz_completed_at',
    'aiCredits': 'ai_credits',
    'battlesPlayed': 'battles_played',
    'battlesWon': 'battles_won',
    'battlesDrawn': 'battles_drawn',
    'battlesLost': 'battles_lost',
    'unlockedAchievementsCount': 'unlocked_achievements_count',
    'totalAchievementsCount': 'total_achievements_count',
    'achievements': 'achievements',
    'aiPersonaSubtitle': 'ai_persona_subtitle',
    'aiPersonaDifficulty': 'ai_persona_difficulty',
    'languageCode': 'language_code',
    'isDarkTheme': 'is_dark_theme',
    'pushAlertsEnabled': 'push_alerts_enabled',
    'privacySummary': 'privacy_summary',
    'hasUnreadNotifications': 'has_unread_notifications',
    'createdAt': 'created_at',
  };

  /// Converts a camelCase user map (e.g. from `UserModel.toMap()` or partial updates)
  /// into a Supabase `users` table row.
  static Map<String, dynamic> userCamelToRow(Map<String, dynamic> camel) {
    final row = <String, dynamic>{};
    camel.forEach((key, value) {
      final col = _userCamelToSnake[key];
      if (col == null) return;
      if (value is DateTime) {
        row[col] = value.toUtc().toIso8601String();
      } else {
        row[col] = value;
      }
    });
    return row;
  }

  /// Converts a Supabase `users` table row into the camelCase map expected by
  /// `UserModel`, `UserProfileModel`, `UserCommunityProfile`, `ArenaPlayerModel`, and `FCMServices`.
  static Map<String, dynamic> userRowToCamelMap(Map<String, dynamic> row) {
    final uid = (row['id'] ?? row['uid'] ?? '').toString();
    return {
      'uid': uid,
      'name': row['name'] ?? '',
      'displayName': row['display_name'] ?? row['name'] ?? '',
      'username': row['username'] ?? '',
      'email': row['email'] ?? '',
      'photoUrl': row['photo_url'] ?? '',
      'bio': row['bio'],
      'isVerified': row['is_verified'] ?? false,
      'fcmTopic': row['fcm_topic'],
      'universityName': row['university_name'] ?? '',
      'educationalLevel': row['educational_level'] ?? 'University / College',
      'academicField': row['academic_field'] ?? '',
      'academicYear': row['academic_year'] ?? '',
      'academicTrack': row['academic_track'],
      'educationStatus': row['education_status'] ?? '',
      'schoolId': row['school_id'],
      'schoolName': row['school_name'],
      'schoolNameEn': row['school_name_en'],
      'schoolNameAr': row['school_name_ar'],
      'schoolDomain': row['school_domain'],
      'schoolGradeId': row['school_grade_id'],
      'schoolGradeNameEn': row['school_grade_name_en'],
      'schoolGradeNameAr': row['school_grade_name_ar'],
      'universityId': row['university_id'],
      'universityNameEn': row['university_name_en'],
      'universityNameAr': row['university_name_ar'],
      'facultyId': row['faculty_id'],
      'facultyName': row['faculty_name'],
      'facultyNameEn': row['faculty_name_en'],
      'facultyNameAr': row['faculty_name_ar'],
      'departmentId': row['department_id'],
      'departmentName': row['department_name'],
      'departmentNameEn': row['department_name_en'],
      'departmentNameAr': row['department_name_ar'],
      'academicYearId': row['academic_year_id'],
      'academicYearNameEn': row['academic_year_name_en'],
      'academicYearNameAr': row['academic_year_name_ar'],
      'graduationYear': row['graduation_year'],
      'xp': row['xp'] ?? 600,
      'totalXp': row['total_xp'] ?? row['xp'] ?? 600,
      'level': row['level'] ?? 1,
      'levelProgress': row['level_progress'] ?? 0.0,
      'streak': row['streak'] ?? 1,
      'streakDays': row['streak_days'] ?? row['streak'] ?? 1,
      'isStreakFrozen': row['is_streak_frozen'] ?? false,
      'nextMilestoneDays': row['next_milestone_days'] ?? 5,
      'nextMilestoneXp': row['next_milestone_xp'] ?? 100,
      'rankTier': row['rank_tier'] ?? 'Novice',
      'cohortRank': row['cohort_rank'] ?? 0,
      'topPercent': row['top_percent'] ?? 100,
      'promotedDaysAgo': row['promoted_days_ago'] ?? 0,
      'testsCount': row['tests_count'] ?? 0,
      'avgAccuracy': row['avg_accuracy'] ?? 0.0,
      'recentAccuracyBars': row['recent_accuracy_bars'] ?? const [],
      'lastQuizCompletedAt': row['last_quiz_completed_at'],
      'aiCredits': row['ai_credits'],
      'battlesPlayed': row['battles_played'] ?? 0,
      'battlesWon': row['battles_won'] ?? 0,
      'battlesDrawn': row['battles_drawn'] ?? 0,
      'battlesLost': row['battles_lost'] ?? 0,
      'unlockedAchievementsCount': row['unlocked_achievements_count'] ?? 0,
      'totalAchievementsCount': row['total_achievements_count'] ?? 12,
      'achievements': row['achievements'] ?? const [],
      'aiPersonaSubtitle': row['ai_persona_subtitle'],
      'aiPersonaDifficulty': row['ai_persona_difficulty'] ?? 'medium',
      'languageCode': row['language_code'] ?? 'en',
      'isDarkTheme': row['is_dark_theme'] ?? true,
      'pushAlertsEnabled': row['push_alerts_enabled'] ?? true,
      'privacySummary': row['privacy_summary'],
      'hasUnreadNotifications': row['has_unread_notifications'] ?? false,
      'createdAt': row['created_at'],
    };
  }

  // ---------------------------------------------------------------------------
  // Quizzes mapping
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> quizCamelToRow(Map<String, dynamic> map) {
    return {
      'id': map['id'],
      'series_id': map['seriesId'] ?? map['id'],
      'parent_quiz_id': map['parentQuizId'],
      'user_id': map['userId'],
      'title': map['title'],
      'knowledge_domain': map['knowledgeDomain'] ?? 'General',
      'source_file_name': map['sourceFileName'] ?? '',
      'source_file_names': stringList(map['sourceFileNames']),
      'source_document_ids': stringList(map['sourceDocumentIds']),
      'source_excerpt': map['sourceExcerpt'],
      'source_file_size_bytes': map['sourceFileSizeBytes'] ?? 0,
      'source_unit_count': map['sourceUnitCount'] ?? 0,
      'config': map['config'] ?? const <String, dynamic>{},
      'questions': map['questions'] ?? const <dynamic>[],
      'credits_consumed': map['creditsConsumed'] ?? 1,
      'is_public': map['isPublic'] ?? false,
      'community_key': map['communityKey'],
      'community_scope_type': map['communityScopeType'],
      'school_domain': map['schoolDomain'],
      'school_id': map['schoolId'],
      'university_id': map['universityId'],
      'faculty_id': map['facultyId'],
      'department_id': map['departmentId'],
      'owner_name': map['ownerName'],
      'owner_photo_url': map['ownerPhotoUrl'],
      'owner_xp': map['ownerXp'],
      'created_at': toIsoUtc(map['createdAt']) ?? DateTime.now().toUtc().toIso8601String(),
    };
  }

  static Map<String, dynamic> quizRowToCamelMap(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'seriesId': row['series_id'],
      'parentQuizId': row['parent_quiz_id'],
      'userId': row['user_id'],
      'title': row['title'],
      'knowledgeDomain': row['knowledge_domain'],
      'sourceFileName': row['source_file_name'],
      'sourceFileNames': row['source_file_names'] ?? const [],
      'sourceDocumentIds': row['source_document_ids'] ?? const [],
      'sourceExcerpt': row['source_excerpt'],
      'sourceFileSizeBytes': row['source_file_size_bytes'] ?? 0,
      'sourceUnitCount': row['source_unit_count'] ?? 0,
      'config': row['config'] ?? const {},
      'questions': row['questions'] ?? const [],
      'creditsConsumed': row['credits_consumed'] ?? 1,
      'createdAt': row['created_at'],
      'isPublic': row['is_public'] ?? false,
      'communityKey': row['community_key'],
      'communityScopeType': row['community_scope_type'],
      'schoolDomain': row['school_domain'],
      'schoolId': row['school_id'],
      'universityId': row['university_id'],
      'facultyId': row['faculty_id'],
      'departmentId': row['department_id'],
      'ownerName': row['live_owner_name'] ?? row['owner_name'],
      'ownerPhotoUrl': row['live_owner_photo_url'] ?? row['owner_photo_url'],
      'ownerXp': row['live_owner_xp'] ?? row['owner_xp'],
    };
  }

  // ---------------------------------------------------------------------------
  // Quiz Attempts mapping
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> attemptCamelToRow(Map<String, dynamic> map) {
    return {
      'id': map['id'],
      'quiz_id': map['quizId'],
      'series_id': map['seriesId'],
      'user_id': map['userId'],
      'quiz_title': map['quizTitle'],
      'knowledge_domain': map['knowledgeDomain'] ?? 'General',
      'difficulty': map['difficulty'] ?? 'medium',
      'generation_mode': map['generationMode'] ?? 'initial',
      'attempt_number': map['attemptNumber'] ?? 1,
      'total_questions': map['totalQuestions'] ?? 0,
      'correct_count': map['correctCount'] ?? 0,
      'incorrect_count': map['incorrectCount'] ?? 0,
      'unanswered_count': map['unansweredCount'] ?? 0,
      'score_percentage': map['scorePercentage'] ?? 0.0,
      'completion_time_seconds': map['completionTimeSeconds'] ?? 0,
      'xp_earned': map['xpEarned'] ?? 0,
      'hints_used_count': map['hintsUsedCount'] ?? 0,
      'timer_mode': map['timerMode'] ?? 'total_quiz',
      'timer_value_seconds': map['timerValueSeconds'] ?? 0,
      'immediate_feedback': map['immediateFeedback'] ?? true,
      'answers': map['answers'] ?? const [],
      'weak_topics': map['weakTopics'] ?? const {},
      'unlocked_achievements': map['unlockedAchievements'] ?? const [],
      'completed_at': toIsoUtc(map['completedAt']) ?? DateTime.now().toUtc().toIso8601String(),
    };
  }

  static Map<String, dynamic> attemptRowToCamelMap(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'quizId': row['quiz_id'],
      'seriesId': row['series_id'],
      'userId': row['user_id'],
      'quizTitle': row['quiz_title'],
      'knowledgeDomain': row['knowledge_domain'],
      'difficulty': row['difficulty'],
      'generationMode': row['generation_mode'],
      'attemptNumber': row['attempt_number'],
      'totalQuestions': row['total_questions'],
      'correctCount': row['correct_count'],
      'incorrectCount': row['incorrect_count'],
      'unansweredCount': row['unanswered_count'],
      'scorePercentage': row['score_percentage'],
      'completionTimeSeconds': row['completion_time_seconds'],
      'xpEarned': row['xp_earned'],
      'hintsUsedCount': row['hints_used_count'],
      'timerMode': row['timer_mode'],
      'timerValueSeconds': row['timer_value_seconds'],
      'immediateFeedback': row['immediate_feedback'],
      'answers': row['answers'] ?? const [],
      'weakTopics': row['weak_topics'] ?? const {},
      'unlockedAchievements': row['unlocked_achievements'] ?? const [],
      'completedAt': row['completed_at'],
    };
  }

  // ---------------------------------------------------------------------------
  // Revision Questions mapping
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> revisionCamelToRow(Map<String, dynamic> map) {
    return {
      'id': map['id'],
      'user_id': map['userId'],
      'quiz_id': map['quizId'],
      'quiz_title': map['quizTitle'] ?? '',
      'knowledge_domain': map['knowledgeDomain'] ?? 'General',
      'academic_topic': map['academicTopic'] ?? 'General',
      'question_id': map['questionId'],
      'question_type': map['questionType'] ?? 'multiple_choice',
      'question': map['question'],
      'options': stringList(map['options']),
      'user_selected_answer': map['userSelectedAnswer'] ?? '',
      'correct_option_index': map['correctOptionIndex'],
      'correct_answer': map['correctAnswer'] ?? '',
      'explanation': map['explanation'] ?? '',
      'difficulty': map['difficulty'] ?? 'medium',
      'added_at': toIsoUtc(map['addedAt']) ?? DateTime.now().toUtc().toIso8601String(),
    };
  }

  static Map<String, dynamic> revisionRowToCamelMap(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'userId': row['user_id'],
      'quizId': row['quiz_id'],
      'quizTitle': row['quiz_title'],
      'knowledgeDomain': row['knowledge_domain'],
      'academicTopic': row['academic_topic'],
      'questionId': row['question_id'],
      'questionType': row['question_type'],
      'question': row['question'],
      'options': row['options'] ?? const [],
      'userSelectedAnswer': row['user_selected_answer'],
      'correctOptionIndex': row['correct_option_index'],
      'correctAnswer': row['correct_answer'],
      'explanation': row['explanation'],
      'difficulty': row['difficulty'],
      'addedAt': row['added_at'],
    };
  }

  // ---------------------------------------------------------------------------
  // Flashcards & Summaries mapping
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> deckCamelToRow(Map<String, dynamic> map) => {
        'id': map['id'],
        'user_id': map['userId'],
        'title': map['title'],
        'subject': map['subject'] ?? '',
        'description': map['description'] ?? '',
        'source': map['source'] ?? 'manual',
        'card_count': map['cardCount'] ?? 0,
        'due_count': map['dueCount'] ?? 0,
        'created_at': toIsoUtc(map['createdAt']) ?? DateTime.now().toUtc().toIso8601String(),
        'updated_at': toIsoUtc(map['updatedAt']) ?? DateTime.now().toUtc().toIso8601String(),
      };

  static Map<String, dynamic> deckRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'userId': row['user_id'],
        'title': row['title'],
        'subject': row['subject'] ?? '',
        'description': row['description'] ?? '',
        'source': row['source'] ?? 'manual',
        'cardCount': row['card_count'] ?? 0,
        'dueCount': row['due_count'] ?? 0,
        'createdAt': row['created_at'],
        'updatedAt': row['updated_at'],
      };

  static Map<String, dynamic> cardCamelToRow(Map<String, dynamic> map) => {
        'id': map['id'],
        'deck_id': map['deckId'],
        'user_id': map['userId'],
        'front': map['front'],
        'back': map['back'],
        'hint': map['hint'] ?? '',
        'topic_tag': map['topicTag'] ?? '',
        'source': map['source'] ?? 'manual',
        'repetitions': map['repetitions'] ?? 0,
        'easiness_factor': map['easinessFactor'] ?? 2.5,
        'interval_days': map['intervalDays'] ?? 0,
        'next_review_at': toIsoUtc(map['nextReviewAt']),
        'last_reviewed_at': toIsoUtc(map['lastReviewedAt']),
        'total_reviews': map['totalReviews'] ?? 0,
        'successful_reviews': map['successfulReviews'] ?? 0,
        'created_at': toIsoUtc(map['createdAt']) ?? DateTime.now().toUtc().toIso8601String(),
        'updated_at': toIsoUtc(map['updatedAt']) ?? DateTime.now().toUtc().toIso8601String(),
      };

  static Map<String, dynamic> cardRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'deckId': row['deck_id'],
        'userId': row['user_id'],
        'front': row['front'],
        'back': row['back'],
        'hint': row['hint'] ?? '',
        'topicTag': row['topic_tag'] ?? '',
        'source': row['source'] ?? 'manual',
        'repetitions': row['repetitions'] ?? 0,
        'easinessFactor': row['easiness_factor'] ?? 2.5,
        'intervalDays': row['interval_days'] ?? 0,
        'nextReviewAt': row['next_review_at'],
        'lastReviewedAt': row['last_reviewed_at'],
        'totalReviews': row['total_reviews'] ?? 0,
        'successfulReviews': row['successful_reviews'] ?? 0,
        'createdAt': row['created_at'],
        'updatedAt': row['updated_at'],
      };

  static Map<String, dynamic> sessionCamelToRow(Map<String, dynamic> map) => {
        'id': map['id'],
        'deck_id': map['deckId'] ?? '',
        'user_id': map['userId'],
        'card_ids': stringList(map['cardIds']),
        'current_index': map['currentIndex'] ?? 0,
        'is_daily_revision': map['isDailyRevision'] ?? false,
        'status': map['status'] ?? 'inProgress',
        'known_count': map['knownCount'] ?? 0,
        'unknown_count': map['unknownCount'] ?? 0,
        'started_at': toIsoUtc(map['startedAt']) ?? DateTime.now().toUtc().toIso8601String(),
        'last_active_at': toIsoUtc(map['lastActiveAt']) ?? DateTime.now().toUtc().toIso8601String(),
        'completed_at': toIsoUtc(map['completedAt']),
      };

  static Map<String, dynamic> sessionRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'deckId': row['deck_id'] ?? '',
        'userId': row['user_id'],
        'cardIds': row['card_ids'] ?? const [],
        'currentIndex': row['current_index'] ?? 0,
        'isDailyRevision': row['is_daily_revision'] ?? false,
        'status': row['status'] ?? 'inProgress',
        'knownCount': row['known_count'] ?? 0,
        'unknownCount': row['unknown_count'] ?? 0,
        'startedAt': row['started_at'],
        'lastActiveAt': row['last_active_at'],
        'completedAt': row['completed_at'],
      };

  static Map<String, dynamic> summaryCamelToRow(Map<String, dynamic> map) => {
        'id': map['id'],
        'user_id': map['userId'],
        'title': map['title'],
        'source_file_name': map['sourceFileName'] ?? '',
        'sections': map['sections'] ?? const [],
        'created_at': toIsoUtc(map['createdAt']) ?? DateTime.now().toUtc().toIso8601String(),
      };

  static Map<String, dynamic> summaryRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'userId': row['user_id'],
        'title': row['title'],
        'sourceFileName': row['source_file_name'] ?? '',
        'sections': row['sections'] ?? const [],
        'createdAt': row['created_at'],
      };

  // ---------------------------------------------------------------------------
  // Arena mapping (Battles, Invitations, Notifications, Recent Battles)
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> battleCamelToRow(Map<String, dynamic> map) => {
        'id': map['id'],
        'room_code': map['roomCode'],
        'invite_link': map['inviteLink'],
        'host_uid': map['hostUid'],
        'host_name': map['hostName'] ?? 'Host',
        'host_photo_url': map['hostPhotoUrl'] ?? '',
        'host_level': map['hostLevel'] ?? 1,
        'guest_uid': map['guestUid'],
        'guest_name': map['guestName'],
        'guest_photo_url': map['guestPhotoUrl'],
        'guest_level': map['guestLevel'],
        'participant_ids': stringList(map['participantIds']),
        'allowed_guest_uids': stringList(map['allowedGuestUids']),
        'category': map['category'] ?? 'General',
        'difficulty': map['difficulty'] ?? 'medium',
        'question_count': map['questionCount'] ?? 5,
        'question_time_limit_seconds': map['questionTimeLimitSeconds'] ?? 20,
        'is_private': map['isPrivate'] ?? false,
        'scoring_mode': map['scoringMode'] ?? 'independent',
        'status': map['status'] ?? 'waiting',
        'questions': map['questions'] ?? const [],
        'current_question_index': map['currentQuestionIndex'] ?? 0,
        'host_answers': map['hostAnswers'] ?? const {},
        'guest_answers': map['guestAnswers'] ?? const {},
        'host_score': map['hostScore'] ?? 0,
        'guest_score': map['guestScore'] ?? 0,
        'host_correct_count': map['hostCorrectCount'] ?? 0,
        'guest_correct_count': map['guestCorrectCount'] ?? 0,
        'winner_uid': map['winnerUid'],
        'is_draw': map['isDraw'] ?? false,
        'results_recorded_for_uids': stringList(map['resultsRecordedForUids']),
        'countdown_start_at': toIsoUtc(map['countdownStartAt']),
        'started_at': toIsoUtc(map['startedAt']),
        'question_started_at': toIsoUtc(map['questionStartedAt']),
        'completed_at': toIsoUtc(map['completedAt']),
        'expires_at': toIsoUtc(map['expiresAt']),
        'created_at': toIsoUtc(map['createdAt']) ?? DateTime.now().toUtc().toIso8601String(),
      };

  static Map<String, dynamic> battleRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'roomCode': row['room_code'],
        'inviteLink': row['invite_link'],
        'hostUid': row['host_uid'],
        'hostName': row['host_name'],
        'hostPhotoUrl': row['host_photo_url'],
        'hostLevel': row['host_level'],
        'guestUid': row['guest_uid'],
        'guestName': row['guest_name'],
        'guestPhotoUrl': row['guest_photo_url'],
        'guestLevel': row['guest_level'],
        'participantIds': row['participant_ids'] ?? const [],
        'allowedGuestUids': row['allowed_guest_uids'] ?? const [],
        'category': row['category'],
        'difficulty': row['difficulty'],
        'questionCount': row['question_count'],
        'questionTimeLimitSeconds': row['question_time_limit_seconds'],
        'isPrivate': row['is_private'] ?? false,
        'scoringMode': row['scoring_mode'],
        'status': row['status'],
        'questions': row['questions'] ?? const [],
        'currentQuestionIndex': row['current_question_index'] ?? 0,
        'hostAnswers': row['host_answers'] ?? const {},
        'guestAnswers': row['guest_answers'] ?? const {},
        'hostScore': row['host_score'] ?? 0,
        'guestScore': row['guest_score'] ?? 0,
        'hostCorrectCount': row['host_correct_count'] ?? 0,
        'guestCorrectCount': row['guest_correct_count'] ?? 0,
        'winnerUid': row['winner_uid'],
        'isDraw': row['is_draw'] ?? false,
        'resultsRecordedForUids': row['results_recorded_for_uids'] ?? const [],
        'countdownStartAt': row['countdown_start_at'],
        'startedAt': row['started_at'],
        'questionStartedAt': row['question_started_at'],
        'completedAt': row['completed_at'],
        'expiresAt': row['expires_at'],
        'createdAt': row['created_at'],
      };

  static Map<String, dynamic> invitationCamelToRow(Map<String, dynamic> map) => {
        'id': map['id'],
        'battle_id': map['battleId'],
        'room_code': map['roomCode'],
        'invite_link': map['inviteLink'],
        'inviter_uid': map['inviterUid'],
        'inviter_name': map['inviterName'],
        'inviter_photo_url': map['inviterPhotoUrl'] ?? '',
        'inviter_level': map['inviterLevel'] ?? 1,
        'invitee_uid': map['inviteeUid'],
        'invitee_name': map['inviteeName'] ?? '',
        'category': map['category'] ?? 'General',
        'difficulty': map['difficulty'] ?? 'medium',
        'question_count': map['questionCount'] ?? 5,
        'status': map['status'] ?? 'pending',
        'created_at': toIsoUtc(map['createdAt']) ?? DateTime.now().toUtc().toIso8601String(),
        'expires_at': toIsoUtc(map['expiresAt']),
      };

  static Map<String, dynamic> invitationRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'battleId': row['battle_id'],
        'roomCode': row['room_code'],
        'inviteLink': row['invite_link'],
        'inviterUid': row['inviter_uid'],
        'inviterName': row['inviter_name'],
        'inviterPhotoUrl': row['inviter_photo_url'],
        'inviterLevel': row['inviter_level'],
        'inviteeUid': row['invitee_uid'],
        'inviteeName': row['invitee_name'],
        'category': row['category'],
        'difficulty': row['difficulty'],
        'questionCount': row['question_count'],
        'status': row['status'],
        'createdAt': row['created_at'],
        'expiresAt': row['expires_at'],
      };

  static Map<String, dynamic> notificationRowToCamelMap(Map<String, dynamic> row) => {
        'id': row['id'],
        'title': row['title'],
        'body': row['body'],
        'type': row['type'],
        'battleId': row['battle_id'],
        'roomCode': row['room_code'],
        'inviterUid': row['inviter_uid'],
        'inviterName': row['inviter_name'],
        'inviterPhotoUrl': row['inviter_photo_url'],
        'isRead': row['is_read'] ?? false,
        'createdAt': row['created_at'],
      };
}
