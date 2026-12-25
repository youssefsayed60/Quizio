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
  });

  Future<void> updateUserPreferences({
    required String userId,
    bool? isDarkTheme,
    bool? pushAlertsEnabled,
    String? languageCode,
  });

  Future<void> signOut();
}

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection(AppConstants.usersCollection);

  @override
  Future<UserProfileModel> fetchUserProfile({String? userId}) async {
    final targetUid = userId ?? _auth.currentUser?.uid;

    if (targetUid != null && targetUid.isNotEmpty) {
      final doc = await _usersCollection.doc(targetUid).get();
      if (doc.exists && doc.data() != null) {
        debugPrint('[PROFILE_FLOW] Loaded user profile from Firestore (uid=$targetUid).');
        return UserProfileModel.fromMap(doc.data()!, uid: doc.id);
      }
      debugPrint('[PROFILE_STATIC] No Firestore doc for uid=$targetUid; returning static defaultProfile.');
      return UserProfileModel.defaultProfile(uid: targetUid);
    }

    // Fallback when no authenticated user exists yet: query first document
    // from the "users" collection if available.
    final snapshot = await _usersCollection.limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      debugPrint('[PROFILE_FLOW] Loaded fallback user profile from Firestore (uid=${doc.id}).');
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
  }) async {
    final trimmedName = displayName.trim();
    final normalizedUsername =
        username.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
    final trimmedTrack = academicTrack.trim();
    final trimmedBio = bio.trim();

    if (trimmedName.isEmpty) {
      throw 'Please enter a display name.';
    }
    if (normalizedUsername.length < 3) {
      throw 'Username must be at least 3 characters.';
    }

    final currentUid = currentProfile.uid.isNotEmpty &&
            currentProfile.uid != 'guest'
        ? currentProfile.uid
        : _auth.currentUser?.uid;

    if (currentUid != null && currentUid.isNotEmpty && currentUid != 'guest') {
      if (normalizedUsername != currentProfile.username.toLowerCase()) {
        final existing = await _usersCollection
            .where('username', isEqualTo: normalizedUsername)
            .get();
        final takenByOther = existing.docs.any((doc) => doc.id != currentUid);
        if (takenByOther) {
          throw 'This username is already taken. Please choose another one.';
        }
      }

      await _usersCollection.doc(currentUid).set(
        {
          'displayName': trimmedName,
          'name': trimmedName,
          'username': normalizedUsername,
          'academicTrack': trimmedTrack,
          'bio': trimmedBio,
        },
        SetOptions(merge: true),
      );

      final authUser = _auth.currentUser;
      if (authUser != null && authUser.uid == currentUid) {
        try {
          await authUser.updateDisplayName(trimmedName);
        } catch (_) {
          // Firestore already saved; ignore transient Auth profile sync failure.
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

    final updates = <String, dynamic>{
      'isDarkTheme': ?isDarkTheme,
      'pushAlertsEnabled': ?pushAlertsEnabled,
      'languageCode': ?languageCode,
    };

    if (updates.isEmpty) return;

    await _usersCollection
        .doc(userId)
        .set(updates, SetOptions(merge: true));
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
