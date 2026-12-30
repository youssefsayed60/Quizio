import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/supabase/supabase_db.dart';
import '../../../../core/utils/notifications/FCM_service.dart';
import '../../domain/services/auth_service.dart';
import '../../data/models/user_model.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Web Client ID from Firebase Console (Project Settings > Your apps > Web app).
/// Required so Google returns an ID token that Firebase Auth accepts on Android.
/// Leave empty on platforms where it is not needed (e.g. iOS uses its own client ID).
const String _googleServerClientId = '';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _authService;

  AuthBloc({AuthService? authService})
    : _authService = authService ?? AuthService(),
      super(const AuthInitial()) {
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthAppleSignInRequested>(_onAppleSignInRequested);
    on<AuthPasswordResetRequested>(_onPasswordResetRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    debugPrint('[BLOC] AuthSignUpRequested: email=${event.email}');
    emit(const AuthLoading());
    try {
      final user = await _authService.signUpWithEmail(
        email: event.email,
        password: event.password,
        name: event.name,
        username: event.username,
        universityName: event.universityName,
        educationalLevel: event.educationalLevel,
        academicField: event.academicField,
        academicYear: event.academicYear,
        educationSelection: event.educationSelection,
        isArabic: event.isArabic,
      );
      if (user != null) {
        debugPrint(
          '[BLOC] signUp success -> AuthAuthenticated(provider=email_signup)',
        );
        emit(AuthAuthenticated(user, provider: 'email_signup'));
      } else {
        emit(const AuthError('Sign up failed. Please try again.'));
      }
    } catch (e) {
      debugPrint('[BLOC] signUp error: $e');
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    debugPrint('[BLOC] AuthLoginRequested: email=${event.email}');
    emit(const AuthLoading());
    try {
      final user = await _authService.loginWithEmail(
        email: event.email,
        password: event.password,
      );
      if (user != null) {
        final verified = await _authService.checkEmailVerified();
        if (verified) {
          debugPrint(
            '[BLOC] login success, email verified -> AuthAuthenticated(provider=email_login)',
          );
          emit(AuthAuthenticated(user, provider: 'email_login'));
        } else {
          debugPrint(
            '[BLOC] login success but email NOT verified -> AuthEmailVerificationRequired',
          );
          emit(AuthEmailVerificationRequired(user));
        }
      } else {
        emit(const AuthError('Login failed. Please check your credentials.'));
      }
    } catch (e) {
      debugPrint('[BLOC] login error: $e');
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    debugPrint('[BLOC] AuthGoogleSignInRequested');
    emit(const AuthLoading());
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: _googleServerClientId.isEmpty
            ? null
            : _googleServerClientId,
      );
      try {
        await googleSignIn.signOut();
      } catch (_) {}

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        debugPrint('[BLOC] Google sign-in cancelled by user');
        emit(const AuthInitial());
        return;
      }
      debugPrint('[BLOC] Google account picked: ${googleUser.email}');

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      debugPrint(
        '[BLOC] Google auth: idToken=${googleAuth.idToken != null}, accessToken=${googleAuth.accessToken != null}',
      );
      if (googleAuth.idToken == null) {
        throw 'Google Sign-In did not return an ID token. '
            'Set the Firebase Web Client ID as serverClientId in AuthBloc.';
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );

      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;
      debugPrint(
        '[BLOC] Google Firebase sign-in: uid=${user?.uid}, isNewUser=${userCredential.additionalUserInfo?.isNewUser}',
      );

      if (user != null) {
        final row = await SupabaseDb.client
            .from(SupabaseTables.users)
            .select()
            .eq('id', user.uid)
            .maybeSingle();
        debugPrint('[BLOC] Google Supabase row exists=${row != null}');

        UserModel userModel;
        if (row != null) {
          final camel = SupabaseDb.userRowToCamelMap(row);
          unawaited(FCMServices.subscribeToUserTopic(camel));
          userModel = UserModel.fromMap(camel);
        } else {
          final emailPrefix = googleUser.email.split('@').first;
          userModel = UserModel(
            uid: user.uid,
            name: user.displayName ?? googleUser.displayName ?? emailPrefix,
            username: emailPrefix,
            email: googleUser.email,
            universityName: 'Google Account',
            educationalLevel: 'University / College',
            xp: 600,
            streak: 1,
            photoUrl: user.photoURL ?? googleUser.photoUrl ?? '',
          );
          await SupabaseDb.client
              .from(SupabaseTables.users)
              .upsert(
                SupabaseDb.userCamelToRow(userModel.toMap()),
                onConflict: 'id',
              );
          debugPrint(
            '[BLOC] Google: new user row saved to Supabase uid=${user.uid}',
          );
        }

        emit(AuthAuthenticated(userModel, provider: 'google'));
      } else {
        emit(const AuthError('Google Sign-In failed.'));
      }
    } catch (e) {
      debugPrint('[BLOC] Google Sign-In error: $e');
      emit(AuthError('Google Sign-In error: $e'));
    }
  }

  Future<void> _onAppleSignInRequested(
    AuthAppleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final AppleAuthProvider appleProvider = AppleAuthProvider();
      final UserCredential credential =
          await FirebaseAuth.instance.signInWithProvider(appleProvider);

      final user = credential.user;
      if (user != null) {
        final row = await SupabaseDb.client
            .from(SupabaseTables.users)
            .select()
            .eq('id', user.uid)
            .maybeSingle();

        UserModel userModel;
        if (row != null) {
          final data = SupabaseDb.userRowToCamelMap(row);
          unawaited(FCMServices.subscribeToUserTopic(data));
          userModel = UserModel.fromMap(data);
        } else {
          userModel = UserModel(
            uid: user.uid,
            name: user.displayName ?? 'Apple User',
            username: user.email?.split('@').first ?? 'apple_user',
            email: user.email ?? '',
            universityName: 'Apple Account',
            educationalLevel: 'University / College',
            xp: 600,
            streak: 1,
          );
          await SupabaseDb.client
              .from(SupabaseTables.users)
              .upsert(
                SupabaseDb.userCamelToRow(userModel.toMap()),
                onConflict: 'id',
              );
        }

        emit(AuthAuthenticated(userModel, provider: 'apple'));
      } else {
        emit(const AuthError('Apple Sign-In failed.'));
      }
    } catch (e) {
      emit(AuthError('Apple Sign-In error: $e'));
    }
  }

  Future<void> _onPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _authService.resetPassword(event.email);
      emit(const AuthPasswordResetSent());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _authService.signOut();
      emit(const AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}
