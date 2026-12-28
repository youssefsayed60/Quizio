import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide user settings that must be available above the widget tree
/// (theme mode). Persisted locally in SharedPreferences so the choice
/// survives restarts even before/without Firestore sync.
class AppSettingsCubit extends Cubit<AppSettingsState> {
  static const String _darkThemeKey = 'app_settings_is_dark';

  AppSettingsCubit() : super(const AppSettingsState(isDark: true));

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool(_darkThemeKey) ?? true;
      emit(state.copyWith(isDark: isDark));
    } catch (_) {
      // Keep defaults on failure.
    }
  }

  /// Explicit user choice (e.g. profile theme toggle). Persists locally;
  /// Firestore sync is handled by the caller (ProfileBloc).
  Future<void> setDarkTheme(bool isDark) async {
    if (state.isDark == isDark) return;
    emit(state.copyWith(isDark: isDark));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkThemeKey, isDark);
    } catch (_) {}
  }

  /// Syncs the theme from the signed-in profile without treating it as an
  /// explicit local override failure — still persists so it sticks.
  Future<void> syncFromProfile(bool isDark) => setDarkTheme(isDark);
}

class AppSettingsState {
  final bool isDark;

  const AppSettingsState({required this.isDark});

  AppSettingsState copyWith({bool? isDark}) =>
      AppSettingsState(isDark: isDark ?? this.isDark);
}
