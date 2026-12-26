abstract class AppConstants {
  static const String appName = 'QuiZio';
  static const String fontFamily = 'Plus Jakarta Sans';

  // Assets
  static const String logoAsset = 'assets/images/QuiZioicon.png';
  static const String translationsPath = 'assets/lang';

  // Design dimensions (ScreenUtil)
  static const double designWidth = 393;
  static const double designHeight = 852;

  // Layout spacing & radii
  static const double horizontalPadding = 16;
  static const double sectionSpacing = 20;
  static const double cardRadius = 18;
  static const double innerCardRadius = 14;
  static const double pillRadius = 999;

  // Gamification defaults
  static const int streakShieldMaxDays = 10;
  static const String seasonLabel = 'SEASON 04';
  static const String engineVersion = 'V4.8.2';

  // Firestore collections
  static const String usersCollection = 'users';
}
