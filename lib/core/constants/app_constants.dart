abstract final class AppConstants {
  // Storage Keys
  static const String tokenKey = 'bu_auth_token';
  static const String userKey = 'bu_auth_user';

  // Animation Timers (deliberate & restrained)
  static const Duration animDurationFast = Duration(milliseconds: 150);
  static const Duration animDurationMedium = Duration(milliseconds: 250);

  // Journal Moods
  static const List<String> moods = [
    'Reflective',
    'Calm',
    'Grateful',
    'Happy',
    'Excited',
    'Anxious',
    'Sad',
  ];

  // Memory Visibility Options
  static const String visibilityPrivate = 'private';
  static const String visibilityCompanions = 'companions';
  static const String visibilityShared = 'shared';
}
