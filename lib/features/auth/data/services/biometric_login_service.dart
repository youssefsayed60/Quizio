import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the email/password credential pair encrypted in the platform
/// keystore (Android Keystore / iOS Keychain) so the user can sign in with
/// biometrics instead of typing the password. Only written after the user
/// explicitly enables the feature and passes a biometric check.
class BiometricLoginService {
  static const String _credentialsKey = 'biometric_login_credentials';

  final FlutterSecureStorage _storage;

  BiometricLoginService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Whether biometric sign-in credentials are stored on this device.
  Future<bool> hasCredentials() async {
    try {
      return await _storage.containsKey(key: _credentialsKey);
    } catch (e) {
      debugPrint('[BIOMETRIC_LOGIN] hasCredentials failed: $e');
      return false;
    }
  }

  Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {
    try {
      await _storage.write(
        key: _credentialsKey,
        value: jsonEncode({'email': email, 'password': password}),
      );
      debugPrint('[BIOMETRIC_LOGIN] Credentials saved for $email');
    } catch (e) {
      debugPrint('[BIOMETRIC_LOGIN] saveCredentials failed: $e');
      rethrow;
    }
  }

  /// Returns the stored credential pair, or null when none exists / unreadable.
  Future<({String email, String password})?> readCredentials() async {
    try {
      final raw = await _storage.read(key: _credentialsKey);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final email = map['email'];
      final password = map['password'];
      if (email is! String || password is! String) return null;
      return (email: email, password: password);
    } catch (e) {
      debugPrint('[BIOMETRIC_LOGIN] readCredentials failed: $e');
      return null;
    }
  }

  /// The email the stored credentials belong to (for UI hints).
  Future<String?> storedEmail() async {
    final creds = await readCredentials();
    return creds?.email;
  }

  Future<void> clearCredentials() async {
    try {
      await _storage.delete(key: _credentialsKey);
      debugPrint('[BIOMETRIC_LOGIN] Credentials cleared');
    } catch (e) {
      debugPrint('[BIOMETRIC_LOGIN] clearCredentials failed: $e');
    }
  }
}
