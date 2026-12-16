import 'package:equatable/equatable.dart';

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

final class ProfileSignOutRequested extends ProfileEvent {
  const ProfileSignOutRequested();
}
