/// Static application metadata synced with `pubspec.yaml`.
abstract final class AppInfo {
  /// Display name shown in the About dialog.
  static const String appName = 'Desks («Доски»)';

  /// Short product summary shown in the About dialog.
  static const String description =
      'Локальный офлайн-канбан для Ubuntu Desktop.';

  /// Semantic version synchronized with `pubspec.yaml`.
  static const String version = String.fromEnvironment(
    'DESKS_APP_VERSION',
    defaultValue: '1.3.0',
  );

  /// Markdown user guide on GitHub.
  static const String documentationUrl =
      'https://github.com/rozhikhin/desks/blob/main/'
      'docs/user/linux-deb/user-guide.md';

  /// Parsed [Uri] for [documentationUrl].
  static final Uri documentationUri = Uri.parse(documentationUrl);
}
