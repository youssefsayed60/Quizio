import 'package:equatable/equatable.dart';
import '../../data/models/user_model.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final UserModel user;
  // 'email_signup' | 'email_login' | 'google' | 'apple'
  final String provider;

  const AuthAuthenticated(this.user, {this.provider = 'email_login'});

  @override
  List<Object?> get props => [user, provider];
}

/// Emitted when an email/password login succeeds but the email is not verified yet.
class AuthEmailVerificationRequired extends AuthState {
  final UserModel user;

  const AuthEmailVerificationRequired(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthPasswordResetSent extends AuthState {
  const AuthPasswordResetSent();
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}
