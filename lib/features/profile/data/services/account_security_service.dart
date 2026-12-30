import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class AccountSecurityService {
  final FirebaseAuth _auth;

  AccountSecurityService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  bool get canChangePassword {
    final user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData.any((p) => p.providerId == 'password');
  }

  /// Verifies the user's current password via Firebase re-authentication.
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> verifyPassword(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      return 'No signed-in user found.';
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('verifyPassword FirebaseAuthException: ${e.code} ${e.message}');
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect password.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'user-mismatch':
        case 'user-not-found':
          return 'Account session mismatch. Please sign in again.';
        case 'network-request-failed':
          return 'Network error. Please check your connection.';
        default:
          return e.message ?? 'Could not verify password.';
      }
    } catch (e) {
      debugPrint('verifyPassword error: $e');
      return 'Could not verify password.';
    }
  }

  /// Re-authenticates and updates the signed-in user's password.
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      return 'No signed-in user found.';
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('changePassword FirebaseAuthException: ${e.code} ${e.message}');
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Current password is incorrect.';
        case 'weak-password':
          return 'The new password is too weak.';
        case 'requires-recent-login':
          return 'Please sign out and sign back in before changing your password.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'Network error. Please check your connection.';
        default:
          return e.message ?? 'Failed to update password.';
      }
    } catch (e) {
      debugPrint('changePassword error: $e');
      return 'Failed to update password.';
    }
  }
}
