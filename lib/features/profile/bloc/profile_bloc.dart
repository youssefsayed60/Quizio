import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/state/app_settings_cubit.dart';
import '../repository/profile_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository _repository;
  final AppSettingsCubit? _appSettings;

  ProfileBloc({
    required this._repository,
    AppSettingsCubit? appSettings,
  })  : _appSettings = appSettings,
        super(const ProfileState()) {
    on<ProfileStarted>(_onStarted);
    on<ProfileRefreshed>(_onRefreshed);
    on<ProfileLanguageChanged>(_onLanguageChanged);
    on<ProfileThemeModeToggled>(_onThemeModeToggled);
    on<ProfilePushAlertsToggled>(_onPushAlertsToggled);
    on<ProfileNotificationsCleared>(_onNotificationsCleared);
    on<ProfileUpdated>(_onProfileUpdated);
    on<ProfileSignOutRequested>(_onSignOutRequested);
    on<ProfileDeleteAccountRequested>(_onDeleteAccountRequested);
  }

  Future<void> _onStarted(
      ProfileStarted event,
      Emitter<ProfileState> emit,
      ) async {
    emit(state.copyWith(status: ProfileStatus.loading));
    await _loadProfile(emit, userId: event.userId);
  }

  Future<void> _onRefreshed(
      ProfileRefreshed event,
      Emitter<ProfileState> emit,
      ) async {
    await _loadProfile(emit, userId: event.userId);
  }

  Future<void> _loadProfile(
      Emitter<ProfileState> emit, {
        String? userId,
      }) async {
    try {
      final profile = await _repository.fetchUserProfile(userId: userId);

      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: profile,
          errorMessage: null,
        ),
      );

      // Keep the app-wide theme in sync with the account preference.
      unawaited(_appSettings?.syncFromProfile(profile.isDarkTheme) ??
          Future.value());
    } catch (e) {
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onLanguageChanged(
      ProfileLanguageChanged event,
      Emitter<ProfileState> emit,
      ) async {
    final current = state.profile;

    if (current == null ||
        current.languageCode == event.languageCode) {
      return;
    }

    emit(
      state.copyWith(
        profile: current.copyWith(languageCode: event.languageCode),
      ),
    );

    try {
      await _repository.updateUserPreferences(
        userId: current.uid,
        languageCode: event.languageCode,
      );
    } catch (_) {
      // Keep local preference active if offline/unauthenticated.
    }
  }

  Future<void> _onThemeModeToggled(
      ProfileThemeModeToggled event,
      Emitter<ProfileState> emit,
      ) async {
    final current = state.profile;
    if (current == null) return;

    emit(
      state.copyWith(
        profile: current.copyWith(isDarkTheme: event.isDarkTheme),
      ),
    );

    try {
      await _repository.updateUserPreferences(
        userId: current.uid,
        isDarkTheme: event.isDarkTheme,
      );
    } catch (_) {
      // Keep local preference active if offline/unauthenticated.
    }
  }

  Future<void> _onPushAlertsToggled(
      ProfilePushAlertsToggled event,
      Emitter<ProfileState> emit,
      ) async {
    final current = state.profile;
    if (current == null) return;

    emit(
      state.copyWith(
        profile: current.copyWith(
          pushAlertsEnabled: event.enabled,
        ),
      ),
    );

    try {
      await _repository.updateUserPreferences(
        userId: current.uid,
        pushAlertsEnabled: event.enabled,
      );
    } catch (_) {
      // Keep local preference active if offline/unauthenticated.
    }
  }

  void _onNotificationsCleared(
      ProfileNotificationsCleared event,
      Emitter<ProfileState> emit,
      ) {
    final current = state.profile;

    if (current == null || !current.hasUnreadNotifications) return;

    emit(
      state.copyWith(
        profile: current.copyWith(hasUnreadNotifications: false),
      ),
    );
  }

  Future<void> _onProfileUpdated(
      ProfileUpdated event,
      Emitter<ProfileState> emit,
      ) async {
    final current = state.profile;
    if (current == null) return;

    try {
      final updatedProfile = await _repository.updateUserProfile(
        currentProfile: current,
        displayName: event.displayName,
        username: event.username,
        academicTrack: event.academicTrack,
        bio: event.bio,
        photoDataUrl: event.photoDataUrl,
        clearPhotoUrl: event.clearPhotoUrl,
      );

      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: updatedProfile,
          errorMessage: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          errorMessage: e.toString(),
        ),
      );

      rethrow;
    }
  }

  Future<void> _onSignOutRequested(
      ProfileSignOutRequested event,
      Emitter<ProfileState> emit,
      ) async {
    try {
      await _repository.signOut();

      emit(
        state.copyWith(
          status: ProfileStatus.signedOut,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProfileStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onDeleteAccountRequested(
      ProfileDeleteAccountRequested event,
      Emitter<ProfileState> emit,
      ) async {
    emit(
      state.copyWith(
        isDeletingAccount: true,
        errorMessage: null,
      ),
    );

    try {
      await _repository.deleteAccount();

      emit(
        state.copyWith(
          status: ProfileStatus.accountDeleted,
          isDeletingAccount: false,
          errorMessage: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          isDeletingAccount: false,
          errorMessage: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }
}