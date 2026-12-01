/// Application identity shared by the About page and settings.
class AppInfo {
  AppInfo._();

  static const String name = 'Roost';

  /// Marketing version, kept in sync with `pubspec.yaml`.
  static const String version = '0.1';

  static const String buildNumber = '1';

  /// Version string shown in the UI. Only the first two components are
  /// rendered, so `0.1.0+1` in `pubspec.yaml` appears as `0.1`.
  static const String versionLabel = '0.1';

  /// Full version from `pubspec.yaml`, used by the consistency test.
  static const String pubspecVersion = '0.1.0+1';

  static const String githubUrl = 'https://github.com/whynbnb/roost';
  static const String githubLabel = 'whynbnb/roost';
  static const String license = 'MIT';
  static const String copyright = '© 2026 0x574859';
  static const String tagline =
      'Local-first journaling and note-taking, built with Flutter and SQLite.';
}
