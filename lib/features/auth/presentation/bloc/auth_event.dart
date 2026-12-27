import 'package:equatable/equatable.dart';
import '../../../education/domain/models/education_models.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthSignUpRequested extends AuthEvent {
  final String email;
  final String password;
  final String name;
  final String username;
  final String universityName;
  final String educationalLevel;
  final String academicField;
  final String academicYear;
  final EducationSelection? educationSelection;
  final bool isArabic;

  const AuthSignUpRequested({
    required this.email,
    required this.password,
    this.name = '',
    required this.username,
    this.universityName = '',
    required this.educationalLevel,
    this.academicField = '',
    this.academicYear = '',
    this.educationSelection,
    this.isArabic = false,
  });

  @override
  List<Object?> get props => [
    email,
    password,
    name,
    username,
    universityName,
    educationalLevel,
    academicField,
    academicYear,
    educationSelection,
    isArabic,
  ];
}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

class AuthAppleSignInRequested extends AuthEvent {
  const AuthAppleSignInRequested();
}

class AuthPasswordResetRequested extends AuthEvent {
  final String email;

  const AuthPasswordResetRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
