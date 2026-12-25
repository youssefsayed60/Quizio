import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constants/app_constants.dart';
import '../models/user_profile_model.dart';

abstract class ProfileRepository {
  Future<UserProfileModel> fetchUserProfile({String? userId});

  Future<UserProfileModel> updateUserProfile({
    required UserProfileModel currentProfile,
    required String displayName,
    required String username,
    required String academicTrack,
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

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreProfileRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection(AppConstants.usersCollection);

  @override
  Future<UserProfileModel> fetchUserProfile({String? userId}) async {
    final targetUid = userId ?? _auth.currentUser?.uid;

    if (targetUid != null && targetUid.isNotEmpty) {
      final doc = await _usersCollection.doc(targetUid).get();

      if (doc.exists && doc.data() != null) {
        debugPrint(
          '[PROFILE_FLOW] Loaded user profile from Firestore (uid=$targetUid).',
        );
        return UserProfileModel.fromMap(doc.data()!, uid: doc.id);
      }

      debugPrint(
        '[PROFILE_STATIC] No Firestore doc for uid=$targetUid; '
        'returning static defaultProfile.',
      );
      return UserProfileModel.defaultProfile(uid: targetUid);
    }

    final snapshot = await _usersCollection.limit(1).get();

    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      debugPrint(
        '[PROFILE_FLOW] Loaded fallback user profile from Firestore '
        '(uid=${doc.id}).',
      );
      return UserProfileModel.fromMap(doc.data(), uid: doc.id);
    }

    debugPrint('[PROFILE_STATIC] Returning static defaultProfile (guest).');
    return UserProfileModel.defaultProfile();
  }

  @override
  Future<UserProfileModel> updateUserProfile({
    required UserProfileModel currentProfile,
    required String displayName,
    required String username,
    required String academicTrack,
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

    String? updatedPhotoUrl = null;

    if (clearPhotoUrl) {
      updatedPhotoUrl = null;
    } else if (photoDataUrl != null) {
      updatedPhotoUrl = photoDataUrl;
    }

    if (currentUid != null && currentUid.isNotEmpty && currentUid != 'guest') {
      if (normalizedUsername != currentProfile.username.toLowerCase()) {
        final existing = await _usersCollection
            .where('username', isEqualTo: normalizedUsername)
            .get();

        final takenByOther = existing.docs.any((doc) => doc.id != currentUid);

        if (takenByOther) {
          throw Exception(
            'This username is already taken. Please choose another one.',
          );
        }
      }

      final updates = <String, dynamic>{
        'displayName': trimmedName,
        'name': trimmedName,
        'username': normalizedUsername,
        'academicTrack': trimmedTrack,
        'bio': trimmedBio,
      };

      if (clearPhotoUrl) {
        updates['photoUrl'] = FieldValue.delete();
      } else if (photoDataUrl != null) {
        updates['photoUrl'] = photoDataUrl;
      }

      await _usersCollection
          .doc(currentUid)
          .set(updates, SetOptions(merge: true));

      final authUser = _auth.currentUser;

      if (authUser != null && authUser.uid == currentUid) {
        try {
          await authUser.updateDisplayName(trimmedName);
          if (clearPhotoUrl) {
            await authUser.updatePhotoURL(null);
          }
        } catch (e) {
          debugPrint('Could not sync Firebase Auth profile: $e');
        }
      }
    }

    return currentProfile.copyWith(
      uid: currentUid ?? currentProfile.uid,
      displayName: trimmedName,
      username: normalizedUsername,
      clearAcademicTrackKey: true,
      academicTrack: trimmedTrack,
      clearBioKey: true,
      bio: trimmedBio,
      // Photo fields depend on your UserProfileModel implementation.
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

    final updates = <String, dynamic>{};

    if (isDarkTheme != null) {
      updates['isDarkTheme'] = isDarkTheme;
    }

    if (pushAlertsEnabled != null) {
      updates['pushAlertsEnabled'] = pushAlertsEnabled;
    }

    if (languageCode != null) {
      updates['languageCode'] = languageCode;
    }

    if (updates.isEmpty) return;

    await _usersCollection.doc(userId).set(updates, SetOptions(merge: true));
  }

  @override
  Future<void> signOut() async {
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
      // Delete the user's Firestore document.
      await _usersCollection.doc(uid).delete();

      // Delete the Firebase Authentication account.
      await user.delete();

      // Sign out Google if applicable.
      try {
        await GoogleSignIn().signOut();
      } catch (e) {
        debugPrint('Google Sign-In sign-out failed: $e');
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception(
          'For security, please sign in again before deleting your account.',
        );
      }

      rethrow;
    } catch (e) {
      debugPrint('Account deletion failed: $e');
      rethrow;
    }
  }
}
