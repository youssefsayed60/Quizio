import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/supabase/supabase_db.dart';
import '../../../../core/utils/notifications/FCM_service.dart';
import '../../data/models/education_models.dart';
import '../../data/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<bool> checkEmailVerified({String? email}) async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.reload();
      return _auth.currentUser?.emailVerified ?? false;
    }
    return false;
  }

  Future<void> resendVerificationEmail({String? email}) async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        debugPrint('[AUTH] Resending verification email to ${user.email}');
        await user.sendEmailVerification();
        debugPrint('[AUTH] Verification email successfully resent.');
      } catch (e) {
        debugPrint('[AUTH] Failed to resend verification email: $e');
        throw e.toString();
      }
    } else {
      throw 'No user signed in to resend verification.';
    }
  }

  String extractOobCode(String link) {
    try {
      final uri = Uri.parse(link);
      return uri.queryParameters['oobCode'] ??
          uri.queryParameters['token'] ??
          link.trim();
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

  Future<void> confirmPasswordReset({
    String? code,
    String? oobCode,
    required String newPassword,
  }) async {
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
    String academicField = '',
    String academicYear = '',
    EducationSelection? educationSelection,
    bool isArabic = false,
  }) async {
    try {
      final trimmedEmail = email.trim().toLowerCase();
      final resolvedUsername = username.trim().toLowerCase();

      String resolvedUniversity = universityName.trim();
      String resolvedEducationalLevel = educationalLevel.trim();
      String resolvedAcademicField = academicField.trim();
      String resolvedAcademicYear = academicYear.trim();

      if (educationSelection != null) {
        if (!educationSelection.isComplete) {
          throw 'Please complete your education information.';
        }
        resolvedUniversity = educationSelection.resolvedUniversityOrSchoolName(
          isArabic,
        );
        resolvedEducationalLevel = educationSelection.educationalLevelLabel;
        switch (educationSelection.status) {
          case EducationStatus.schoolStudent:
            resolvedAcademicField = resolvedUniversity;
            resolvedAcademicYear =
                educationSelection.grade?.localizedName(isArabic) ?? '';
            break;
          case EducationStatus.universityStudent:
            final fac =
                educationSelection.faculty?.localizedName(isArabic) ?? '';
            final dep =
                educationSelection.department?.localizedName(isArabic) ?? '';
            resolvedAcademicField = [
              fac,
              dep,
            ].where((e) => e.isNotEmpty).join(' • ');
            resolvedAcademicYear =
                educationSelection.academicYear?.localizedName(isArabic) ?? '';
            break;
          case EducationStatus.graduated:
            final fac =
                educationSelection.faculty?.localizedName(isArabic) ?? '';
            final dep =
                educationSelection.department?.localizedName(isArabic) ?? '';
            resolvedAcademicField = [
              fac,
              dep,
            ].where((e) => e.isNotEmpty).join(' • ');
            resolvedAcademicYear = educationSelection.graduationYear != null
                ? '${educationSelection.graduationYear}'
                : '';
            break;
        }
      } else {
        if (resolvedUniversity.isEmpty) {
          throw 'Please enter your university or school name.';
        }
      }

      // Check if email already exists in Supabase users table
      final existingEmail = await SupabaseDb.client
          .from(SupabaseTables.users)
          .select('id')
          .eq('email', trimmedEmail)
          .limit(1)
          .maybeSingle();

      if (existingEmail != null) {
        debugPrint('[AUTH] signUpWithEmail: email already exists in Supabase');
        throw 'An account already exists for this email address.';
      }

      // Check if username already exists in Supabase users table
      final existingUsername = await SupabaseDb.client
          .from(SupabaseTables.users)
          .select('id')
          .eq('username', resolvedUsername)
          .limit(1)
          .maybeSingle();

      if (existingUsername != null) {
        debugPrint(
          '[AUTH] signUpWithEmail: username already exists in Supabase',
        );
        throw 'This username is already taken. Please choose another one.';
      }

      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password.trim(),
      );

      final user = credential.user;
      if (user == null) return null;

      try {
        debugPrint('[AUTH] Sending email verification to ${user.email}');
        await user.sendEmailVerification();
        debugPrint('[AUTH] Email verification sent successfully.');
      } catch (e) {
        debugPrint('[AUTH] Warning: Failed to send email verification: $e');
      }

      final displayName =
          name.trim().isNotEmpty ? name.trim() : resolvedUsername;
      await user.updateDisplayName(displayName);

      final userModel = UserModel(
        uid: user.uid,
        name: displayName,
        username: resolvedUsername,
        email: trimmedEmail,
        universityName: resolvedUniversity,
        educationalLevel: resolvedEducationalLevel,
        academicField: resolvedAcademicField,
        academicYear: resolvedAcademicYear,
        educationStatus: educationSelection?.status.code ?? '',
        schoolId: educationSelection?.school?.id,
        schoolNameEn: educationSelection?.school?.nameEn,
        schoolNameAr: educationSelection?.school?.nameAr,
        schoolDomain: educationSelection?.school?.schoolDomain,
        schoolGradeId: educationSelection?.grade?.id,
        schoolGradeNameEn: educationSelection?.grade?.nameEn,
        schoolGradeNameAr: educationSelection?.grade?.nameAr,
        universityId: educationSelection?.university?.id,
        universityNameEn: educationSelection?.university?.nameEn,
        universityNameAr: educationSelection?.university?.nameAr,
        facultyId: educationSelection?.faculty?.id,
        facultyNameEn: educationSelection?.faculty?.nameEn,
        facultyNameAr: educationSelection?.faculty?.nameAr,
        departmentId: educationSelection?.department?.id,
        departmentNameEn: educationSelection?.department?.nameEn,
        departmentNameAr: educationSelection?.department?.nameAr,
        academicYearId: educationSelection?.academicYear?.id,
        academicYearNameEn: educationSelection?.academicYear?.nameEn,
        academicYearNameAr: educationSelection?.academicYear?.nameAr,
        graduationYear: educationSelection?.graduationYear,
        xp: 600,
        streak: 1,
      );

      final userMap = userModel.toMap();
      final fcmTopic = FCMServices.buildCommunityTopicFromUserMap(userMap);
      if (fcmTopic != null && fcmTopic.isNotEmpty) {
        userMap['fcmTopic'] = fcmTopic;
      }

      await SupabaseDb.client
          .from(SupabaseTables.users)
          .upsert(SupabaseDb.userCamelToRow(userMap), onConflict: 'id');
      await FCMServices.subscribeToUserTopic(userMap, force: true);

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

      // If input doesn't contain '@', treat it as a username and resolve to email
      if (!resolvedEmail.contains('@')) {
        final queryUsername = resolvedEmail.startsWith('@')
            ? resolvedEmail.substring(1).toLowerCase()
            : resolvedEmail.toLowerCase();

        final userRow = await SupabaseDb.client
            .from(SupabaseTables.users)
            .select('email')
            .eq('username', queryUsername)
            .limit(1)
            .maybeSingle();

        if (userRow == null || (userRow['email'] as String? ?? '').isEmpty) {
          throw 'No account found with this username. Please use your email.';
        }

        resolvedEmail = (userRow['email'] as String).trim();
      } else {
        resolvedEmail = resolvedEmail.toLowerCase();
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: resolvedEmail,
        password: password.trim(),
      );

      final user = credential.user;
      if (user == null) return null;

      final row = await SupabaseDb.client
          .from(SupabaseTables.users)
          .select()
          .eq('id', user.uid)
          .maybeSingle();
      if (row != null) {
        final camel = SupabaseDb.userRowToCamelMap(row);
        unawaited(FCMServices.subscribeToUserTopic(camel));
        return UserModel.fromMap(camel);
      }

      final authName = user.displayName?.trim();
      final userModel = UserModel(
        uid: user.uid,
        name: (authName != null && authName.isNotEmpty)
            ? authName
            : resolvedEmail.split('@').first,
        username: resolvedEmail.split('@').first,
        email: resolvedEmail,
        universityName: 'Not specified',
        educationalLevel: 'University / College',
      );
      await SupabaseDb.client
          .from(SupabaseTables.users)
          .upsert(SupabaseDb.userCamelToRow(userModel.toMap()), onConflict: 'id');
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
        final queryUsername = resolvedEmail.startsWith('@')
            ? resolvedEmail.substring(1).toLowerCase()
            : resolvedEmail.toLowerCase();

        final userRow = await SupabaseDb.client
            .from(SupabaseTables.users)
            .select('email')
            .eq('username', queryUsername)
            .limit(1)
            .maybeSingle();

        if (userRow != null && (userRow['email'] as String? ?? '').isEmpty == false) {
          resolvedEmail = userRow['email'] as String;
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
    debugPrint('[AUTH] FirebaseAuthException: code=${e.code}, message=${e.message}');
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email address.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      case 'weak-password':
        return 'The password is too weak. Please choose a stronger password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'expired-action-code':
        return 'This verification code has expired. Please request a new one.';
      case 'invalid-action-code':
        return 'The verification code is invalid.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }
}
