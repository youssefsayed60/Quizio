import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_constants.dart';
import '../models/user_profile_model.dart';

abstract class ProfileRepository {
  Future<UserProfileModel> fetchUserProfile({String? userId});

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
        return UserProfileModel.fromMap(doc.data()!, uid: doc.id);
      }
      return UserProfileModel.defaultProfile(uid: targetUid);
    }

    // Fallback when no authenticated user exists yet: query first document
    // from the "users" collection if available.
    final snapshot = await _usersCollection.limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      return UserProfileModel.fromMap(doc.data(), uid: doc.id);
    }

    return UserProfileModel.defaultProfile();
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
    await _auth.signOut();
  }
}
