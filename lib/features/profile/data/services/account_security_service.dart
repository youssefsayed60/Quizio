import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Account-security operations that run against Firebase Auth:
/// password change (requires re-authentication with the old password).
class AccountSecurityService {
  final FirebaseAuth _auth;

  AccountSecurityService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  /// Whether the signed-in user can change their password — i.e. they
  /// authenticated with email/password (not Google-only).
  bool get canChangePassword {
    final user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData.any((p) => p.providerId == 'password');
  }

  String? get _email => _auth.currentUser?.email;

  /// Verifies [password] against the signed-in account WITHOUT changing it.
  /// Returns `null` on success, or a user-friendly error message.
  Future<String?> verifyPassword(String password) async {
    final user = _auth.currentUser;
    final email = _email;
    if (user == null) return 'Not signed in.';
    if (email == null || email.isEmpty || !canChangePassword) {
      return 'Password verification is only available for email accounts.';
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Password is incorrect.';
        default:
          return e.message ?? 'Could not verify password.';
      }
    } catch (e) {
      debugPrint('[SECURITY] verifyPassword failed: $e');
      return 'Could not verify password. Try again.';
    }
  }

  /// Re-authenticates with [currentPassword] then sets [newPassword].
  /// Returns `null` on success, or a user-friendly error message.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return 'Not signed in.';
    final email = _email;
    if (email == null || email.isEmpty || !canChangePassword) {
      return 'Password change is only available for email accounts.';
    }
    if (newPassword.length < 8) {
      return 'New password must be at least 8 characters.';
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      debugPrint('[SECURITY] Password updated for uid=${user.uid}');
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Current password is incorrect.';
        case 'weak-password':
          return 'New password is too weak (min 8 characters).';
        case 'requires-recent-login':
          return 'Please sign out and sign in again, then retry.';
        default:
          return e.message ?? 'Could not update password.';
      }
    } catch (e) {
      debugPrint('[SECURITY] changePassword failed: $e');
      return 'Could not update password. Try again.';
    }
  }
}
