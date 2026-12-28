import 'package:equatable/equatable.dart';

import '../models/user_profile_model.dart';

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

final class ProfileStarted extends ProfileEvent {
  final String? userId;

  const ProfileStarted({this.userId});

  @override
  List<Object?> get props => [userId];
}

final class ProfileRefreshed extends ProfileEvent {
  final String? userId;

  const ProfileRefreshed({this.userId});

  @override
  List<Object?> get props => [userId];
}

final class ProfileLanguageChanged extends ProfileEvent {
  final String languageCode;

  const ProfileLanguageChanged(this.languageCode);

  @override
  List<Object?> get props => [languageCode];
}

final class ProfileThemeModeToggled extends ProfileEvent {
  final bool isDarkTheme;

  const ProfileThemeModeToggled(this.isDarkTheme);

  @override
  List<Object?> get props => [isDarkTheme];
}

final class ProfilePushAlertsToggled extends ProfileEvent {
  final bool enabled;

  const ProfilePushAlertsToggled(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

final class ProfileNotificationsCleared extends ProfileEvent {
  const ProfileNotificationsCleared();
}

final class ProfileUpdated extends ProfileEvent {
  final String displayName;
  final String username;
  final String academicTrack;
  final ProfileEducation? education;
  final String bio;
  final String? photoDataUrl;
  final bool clearPhotoUrl;

  const ProfileUpdated({
    required this.displayName,
    required this.username,
    required this.academicTrack,
    this.education,
    required this.bio,
    this.photoDataUrl,
    this.clearPhotoUrl = false,
  });

  @override
  List<Object?> get props => [
    displayName,
    username,
    academicTrack,
    education,
    bio,
    photoDataUrl,
    clearPhotoUrl,
  ];
}

final class ProfileSignOutRequested extends ProfileEvent {
  const ProfileSignOutRequested();
}

final class ProfileDeleteAccountRequested extends ProfileEvent {
  const ProfileDeleteAccountRequested();
}
