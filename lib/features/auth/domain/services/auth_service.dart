import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../data/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.reload();
      return _auth.currentUser?.emailVerified ?? false;
    }
    return false;
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  String extractOobCode(String link) {
    try {
      final uri = Uri.parse(link);
      return uri.queryParameters['oobCode'] ?? uri.queryParameters['token'] ?? link.trim();
    } catch (e) {
      return link.trim();
    }
  }

  Future<String> verifyPasswordResetCode(String code) async {
    try {
      return await _auth.verifyPasswordResetCode(code.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  Future<void> confirmPasswordReset({String? code, String? oobCode, required String newPassword}) async {
    try {
      final resolvedCode = (code ?? oobCode ?? '').trim();
      await _auth.confirmPasswordReset(
        code: resolvedCode,
        newPassword: newPassword.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  Future<UserModel?> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required String username,
    required String universityName,
    required String educationalLevel,
  }) async {
    try {
      final trimmedEmail = email.trim().toLowerCase();
      final resolvedUsername = username.trim().toLowerCase();
      final resolvedUniversity = universityName.trim();

      debugPrint('[AUTH] signUpWithEmail start: email=$trimmedEmail, username="$resolvedUsername", university="$resolvedUniversity", level=$educationalLevel');

      if (resolvedUsername.isEmpty) {
        throw 'Please enter a username.';
      }
      if (resolvedUniversity.isEmpty) {
        throw 'Please enter your university or school name.';
      }

      // Check if email already exists in Firestore users collection
      final emailQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: trimmedEmail)
          .get();

      if (emailQuery.docs.isNotEmpty) {
        debugPrint('[AUTH] signUpWithEmail: email already exists in Firestore');
        throw 'An account already exists for this email address.';
      }

      // Check if username already exists in Firestore users collection
      final usernameQuery = await _firestore
          .collection('users')
          .where('username', isEqualTo: resolvedUsername)
          .get();

      if (usernameQuery.docs.isNotEmpty) {
        debugPrint('[AUTH] signUpWithEmail: username already exists in Firestore');
        throw 'This username is already taken. Please choose another one.';
      }

      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password.trim(),
      );

      final user = credential.user;
      if (user == null) return null;

      await user.sendEmailVerification();
      await user.updateDisplayName(name.trim());

      final userModel = UserModel(
        uid: user.uid,
        name: name.trim(),
        username: resolvedUsername,
        email: trimmedEmail,
        universityName: resolvedUniversity,
        educationalLevel: educationalLevel,
        xp: 600, // 100 email + 500 welcome bonus
        streak: 1,
      );

      await _firestore.collection('users').doc(user.uid).set(userModel.toMap());

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  Future<UserModel?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      String resolvedEmail = email.trim();

      // If input doesn't contain '@', treat it as a username / account ID and resolve to email
      if (!resolvedEmail.contains('@')) {
        String queryUsername = resolvedEmail.startsWith('@')
            ? resolvedEmail.substring(1).toLowerCase()
            : resolvedEmail.toLowerCase();

        final userQuery = await _firestore
            .collection('users')
            .where('username', isEqualTo: queryUsername)
            .get();

        if (userQuery.docs.isEmpty) {
          throw 'No account found with this username. Please use your email.';
        }

        resolvedEmail = userQuery.docs.first.data()['email'] as String;
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: resolvedEmail,
        password: password.trim(),
      );

      final user = credential.user;
      if (user == null) return null;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }

      // If user document doesn't exist yet in Firestore, create it
      final emailPrefix = resolvedEmail.split('@').first;
      final authName = user.displayName?.trim();
      final userModel = UserModel(
        uid: user.uid,
        name: (authName != null && authName.isNotEmpty) ? authName : emailPrefix,
        username: emailPrefix,
        email: resolvedEmail,
        universityName: 'Not specified',
        educationalLevel: 'University / College',
      );
      await _firestore.collection('users').doc(user.uid).set(userModel.toMap());
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    try {
      String resolvedEmail = email.trim();
      if (!resolvedEmail.contains('@')) {
        String queryUsername = resolvedEmail.startsWith('@')
            ? resolvedEmail.substring(1).toLowerCase()
            : resolvedEmail.toLowerCase();

        final userQuery = await _firestore
            .collection('users')
            .where('username', isEqualTo: queryUsername)
            .get();

        if (userQuery.docs.isNotEmpty) {
          resolvedEmail = userQuery.docs.first.data()['email'] as String;
        }
      }

      await _auth.sendPasswordResetEmail(email: resolvedEmail);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw e.toString();
    }
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email address.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'operation-not-allowed':
        return 'Operation not allowed. Please contact support.';
      case 'weak-password':
        return 'The password provided is too weak (min 8 characters).';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
        return 'No user found for this email address or username.';
      case 'wrong-password':
        return 'Incorrect password provided.';
      case 'invalid-credential':
        return 'Invalid email/username or password.';
      default:
        return e.message ?? 'Authentication error occurred.';
    }
  }
}
