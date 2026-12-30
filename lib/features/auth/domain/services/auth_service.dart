import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/notifications/FCM_service.dart';
import '../../data/models/education_models.dart';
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
        resolvedEducationalLevel = educationSelection.educationalLevelLabel;
        resolvedUniversity = educationSelection.resolvedUniversityOrSchoolName(
          isArabic,
        );
        switch (educationSelection.status) {
          case EducationStatus.schoolStudent:
            resolvedAcademicField =
                educationSelection.school?.localizedName(isArabic) ?? '';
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
      }

      debugPrint(
        '[AUTH] signUpWithEmail start: email=$trimmedEmail, username="$resolvedUsername", university="$resolvedUniversity", level=$resolvedEducationalLevel, field=$resolvedAcademicField, year=$resolvedAcademicYear',
      );

      if (resolvedUsername.isEmpty) {
        throw 'Please enter a username.';
      }
      if (educationSelection != null) {
        if (!educationSelection.isComplete) {
          throw 'Please complete your education information.';
        }
      } else {
        if (resolvedUniversity.isEmpty) {
          throw 'Please enter your university or school name.';
        }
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
        debugPrint(
          '[AUTH] signUpWithEmail: username already exists in Firestore',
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

      await user.updateDisplayName(name.trim());

      final userModel = UserModel(
        uid: user.uid,
        name: name.trim(),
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
        xp: 600, // 100 email + 500 welcome bonus
        streak: 1,
      );

      final userMap = userModel.toMap();
      final fcmTopic = FCMServices.buildCommunityTopicFromUserMap(userMap);
      if (fcmTopic != null && fcmTopic.isNotEmpty) {
        userMap['fcmTopic'] = fcmTopic;
      }

      await _firestore.collection('users').doc(user.uid).set(userMap);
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
        unawaited(FCMServices.subscribeToUserTopic(doc.data()!));
        return UserModel.fromMap(doc.data()!);
      }

      // If user document doesn't exist yet in Firestore, create it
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
