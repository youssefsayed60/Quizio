import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../core/supabase/supabase_db.dart';
import '../../../core/utils/notifications/FCM_service.dart';
import '../../auth/data/models/education_models.dart';
import '../../auth/data/repositories/education_repository.dart';
import '../../community/data/models/community_models.dart';
import '../models/user_profile_model.dart';

abstract class ProfileRepository {
  Future<UserProfileModel> fetchUserProfile({String? userId});

  Future<UserProfileModel> updateUserProfile({
    required UserProfileModel currentProfile,
    required String displayName,
    required String username,
    required String academicTrack,
    ProfileEducation? education,
    required String bio,
    String? photoDataUrl,
    bool clearPhotoUrl = false,
  });

  Future<void> updateUserPreferences({
    required String userId,
    bool? isDarkTheme,
    bool? pushAlertsEnabled,
    String? languageCode,
  });

  Future<void> signOut();

  Future<void> deleteAccount();
}

class SupabaseProfileRepository implements ProfileRepository {
  final FirebaseAuth? _injectedAuth;
  final SupabaseClient? _injectedSupabase;
  final EducationRepository? _injectedEducationRepository;

  SupabaseProfileRepository({
    FirebaseAuth? auth,
    SupabaseClient? supabase,
    EducationRepository? educationRepository,
  }) : _injectedAuth = auth,
       _injectedSupabase = supabase,
       _injectedEducationRepository = educationRepository;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;
  SupabaseClient get _db => _injectedSupabase ?? SupabaseDb.client;
  EducationRepository? get _educationRepository => _injectedEducationRepository;

  @override
  Future<UserProfileModel> fetchUserProfile({String? userId}) async {
    final targetUid = userId ?? _auth.currentUser?.uid;

    if (targetUid != null && targetUid.isNotEmpty) {
      final row = await _db
          .from(SupabaseTables.users)
          .select()
          .eq('id', targetUid)
          .maybeSingle();

      if (row != null) {
        final camel = SupabaseDb.userRowToCamelMap(row);
        await _attachRecentBattles(targetUid, camel);
        debugPrint(
          '[PROFILE_FLOW] Loaded user profile from Supabase (uid=$targetUid).',
        );
        return UserProfileModel.fromMap(camel, uid: targetUid);
      }

      debugPrint(
        '[PROFILE_STATIC] No Supabase row for uid=$targetUid; '
        'returning static defaultProfile.',
      );
      return UserProfileModel.defaultProfile(uid: targetUid);
    }

    final fallbackRow = await _db
        .from(SupabaseTables.users)
        .select()
        .limit(1)
        .maybeSingle();

    if (fallbackRow != null) {
      final uid = (fallbackRow['id'] ?? '').toString();
      final camel = SupabaseDb.userRowToCamelMap(fallbackRow);
      await _attachRecentBattles(uid, camel);
      debugPrint(
        '[PROFILE_FLOW] Loaded fallback user profile from Supabase (uid=$uid).',
      );
      return UserProfileModel.fromMap(camel, uid: uid);
    }

    debugPrint('[PROFILE_STATIC] Returning static defaultProfile (guest).');
    return UserProfileModel.defaultProfile();
  }

  Future<void> _attachRecentBattles(
    String uid,
    Map<String, dynamic> targetMap,
  ) async {
    if (uid.isEmpty) return;
    try {
      final rows = await _db
          .from(SupabaseTables.recentBattles)
          .select()
          .eq('user_id', uid)
          .order('completed_at', ascending: false)
          .limit(10);
      final list = (rows as List).cast<Map<String, dynamic>>();
      if (list.isNotEmpty) {
        targetMap['recentBattles'] = list
            .map(
              (r) => {
                'id': r['battle_id'],
                'opponentName': r['opponent_name'],
                'opponentAvatarUrl': r['opponent_avatar_url'],
                'topicTag': r['topic_tag'],
                'myScore': r['my_score'],
                'opponentScore': r['opponent_score'],
                'timeAgo': r['time_ago'],
                'xpEarned': r['xp_earned'],
                'eloDelta': r['elo_delta'],
                'isWin': r['is_win'],
              },
            )
            .toList();
      }
    } catch (e) {
      debugPrint('[PROFILE] recent_battles lookup warning: $e');
    }
  }

  @override
  Future<UserProfileModel> updateUserProfile({
    required UserProfileModel currentProfile,
    required String displayName,
    required String username,
    required String academicTrack,
    ProfileEducation? education,
    required String bio,
    String? photoDataUrl,
    bool clearPhotoUrl = false,
  }) async {
    final trimmedName = displayName.trim();
    final normalizedUsername = username
        .trim()
        .replaceFirst(RegExp(r'^@+'), '')
        .toLowerCase();
    final trimmedTrack = academicTrack.trim();
    final trimmedBio = bio.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Please enter a display name.');
    }

    if (normalizedUsername.length < 3) {
      throw Exception('Username must be at least 3 characters.');
    }

    final currentUid =
        currentProfile.uid.isNotEmpty && currentProfile.uid != 'guest'
        ? currentProfile.uid
        : _auth.currentUser?.uid;

    final resolvedEducation = education != null
        ? await _resolveSchoolEducation(currentProfile.education, education)
        : null;

    if (currentUid != null && currentUid.isNotEmpty && currentUid != 'guest') {
      if (normalizedUsername != currentProfile.username.toLowerCase()) {
        final existing = await _db
            .from(SupabaseTables.users)
            .select('id')
            .eq('username', normalizedUsername)
            .neq('id', currentUid)
            .limit(1)
            .maybeSingle();

        if (existing != null) {
          throw Exception(
            'This username is already taken. Please choose another one.',
          );
        }
      }

      final updates = <String, dynamic>{
        'id': currentUid,
        'displayName': trimmedName,
        'name': trimmedName,
        'username': normalizedUsername,
        'academicTrack': trimmedTrack,
        'bio': trimmedBio,
        if (resolvedEducation != null) ...resolvedEducation.toFirestoreMap(),
      };

      if (resolvedEducation != null &&
          resolvedEducation.status == 'school_student') {
        if (resolvedEducation.schoolId.isEmpty) {
          updates['schoolId'] = null;
        }
        if (resolvedEducation.schoolDomain.isEmpty) {
          updates['schoolDomain'] = null;
        }
      }

      if (clearPhotoUrl) {
        updates['photoUrl'] = '';
      } else if (photoDataUrl != null) {
        updates['photoUrl'] = photoDataUrl;
      }

      await _db
          .from(SupabaseTables.users)
          .upsert(SupabaseDb.userCamelToRow(updates), onConflict: 'id');

      if (resolvedEducation != null) {
        try {
          final updatedRow = await _db
              .from(SupabaseTables.users)
              .select()
              .eq('id', currentUid)
              .maybeSingle();
          if (updatedRow != null) {
            final updatedData = SupabaseDb.userRowToCamelMap(updatedRow);
            final nextTopic = FCMServices.buildCommunityTopicFromUserMap(
              updatedData,
            );
            if (nextTopic != null && nextTopic.isNotEmpty) {
              await _db
                  .from(SupabaseTables.users)
                  .update({'fcm_topic': nextTopic})
                  .eq('id', currentUid);
            }
            unawaited(FCMServices.subscribeToUserTopic(updatedData));
          }
        } catch (e) {
          debugPrint('[PROFILE] FCM topic sync warning: $e');
        }
      }

      final authUser = _auth.currentUser;
      if (authUser != null && authUser.uid == currentUid) {
        try {
          await authUser.updateDisplayName(trimmedName);
          if (clearPhotoUrl) {
            await authUser.updatePhotoURL(null);
          }
        } catch (e) {
          debugPrint('Could not sync FirebaseAuth profile: $e');
        }
      }
    }

    return currentProfile.copyWith(
      uid: currentUid ?? currentProfile.uid,
      displayName: trimmedName,
      username: normalizedUsername,
      clearAcademicTrackKey: true,
      academicTrack: trimmedTrack,
      education: resolvedEducation,
      clearBioKey: true,
      bio: trimmedBio,
    );
  }

  Future<ProfileEducation> _resolveSchoolEducation(
    ProfileEducation current,
    ProfileEducation next,
  ) async {
    if (next.status != 'school_student') return next;

    List<EducationSchool> schools = const [];
    final educationRepository = _educationRepository;
    if (educationRepository != null) {
      try {
        schools = await educationRepository.getSchools();
      } catch (e) {
        debugPrint('[PROFILE] schoolDomain lookup warning: $e');
      }
    }

    final schoolNameChanged = next.school.trim() != current.school.trim();
    final matched = UserCommunityProfile.findMatchingSchool(
      schools,
      schoolId: !schoolNameChanged ? next.schoolId : null,
      schoolNameEn: next.school,
      schoolNameAr: next.school,
    );

    final resolvedSchoolId =
        matched?.id ?? (!schoolNameChanged ? next.schoolId.trim() : '');
    final nextDomain = next.schoolDomain.trim();
    final prevDomain = current.schoolDomain.trim();
    final domainChanged = nextDomain != prevDomain;

    final String resolvedDomain;
    if (domainChanged) {
      resolvedDomain = nextDomain;
    } else if (schoolNameChanged && matched != null) {
      resolvedDomain = matched.schoolDomain?.trim() ?? '';
    } else if (nextDomain.isEmpty &&
        matched != null &&
        (matched.schoolDomain?.trim().isNotEmpty ?? false)) {
      resolvedDomain = matched.schoolDomain!.trim();
    } else {
      resolvedDomain = nextDomain;
    }

    return next.copyWith(
      schoolId: resolvedSchoolId,
      schoolDomain: resolvedDomain,
    );
  }

  @override
  Future<void> updateUserPreferences({
    required String userId,
    bool? isDarkTheme,
    bool? pushAlertsEnabled,
    String? languageCode,
  }) async {
    if (userId.isEmpty || userId == 'guest') return;

    final updates = <String, dynamic>{'id': userId};

    if (isDarkTheme != null) {
      updates['is_dark_theme'] = isDarkTheme;
    }

    if (pushAlertsEnabled != null) {
      updates['push_alerts_enabled'] = pushAlertsEnabled;
    }

    if (languageCode != null) {
      updates['language_code'] = languageCode;
    }

    if (updates.length <= 1) return;

    await _db.from(SupabaseTables.users).upsert(updates, onConflict: 'id');
  }

  @override
  Future<void> signOut() async {
    unawaited(FCMServices.unsubscribeFromSavedTopic());
    try {
      await GoogleSignIn().signOut();
    } catch (e) {
      debugPrint('Google Sign-In sign-out failed: $e');
    }

    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('No authenticated user found.');
    }

    final uid = user.uid;

    try {
      unawaited(FCMServices.unsubscribeFromSavedTopic());
      try {
        await _db.from(SupabaseTables.users).delete().eq('id', uid);
      } catch (e) {
        debugPrint('Supabase user row deletion warning: $e');
      }

      await user.delete();

      try {
        await GoogleSignIn().signOut();
      } catch (e) {
        debugPrint('Google Sign-In sign-out failed: $e');
      }

      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      debugPrint('Account deletion FirebaseAuthException: ${e.code} ${e.message}');
      if (e.code == 'requires-recent-login') {
        throw Exception(
          'For security, please sign out and sign in again before deleting your account.',
        );
      }
      rethrow;
    } catch (e) {
      debugPrint('Account deletion failed: $e');
      rethrow;
    }
  }
}
