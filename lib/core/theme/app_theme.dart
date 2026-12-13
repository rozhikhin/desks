import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Light desktop theme and bundled Golos Text typography for Desks.
abstract final class AppTheme {
  /// Bundled offline font family declared in `pubspec.yaml`.
  static const String fontFamily = 'GolosText';

  /// High-contrast neutral ink for headings and card titles.
  static const Color primaryTextColor = Color(0xFF181C20);

  /// Asset path for the SIL Open Font License 1.1 text of Golos Text.
  static const String fontLicenseAssetPath = 'assets/fonts/OFL-GolosText.txt';

  static bool _licensesRegistered = false;

  /// Registers the bundled Golos Text SIL OFL 1.1 license once in
  /// [LicenseRegistry].
  static void registerLicenses() {
    if (_licensesRegistered) {
      return;
    }
    _licensesRegistered = true;
    LicenseRegistry.addLicense(() async* {
      final licenseText = await rootBundle.loadString(fontLicenseAssetPath);
      yield LicenseEntryWithLineBreaks(const <String>[
        'Golos Text',
      ], licenseText);
    });
  }

  /// Material 3 light theme calibrated for Linux desktop readability.
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
      fontFamily: fontFamily,
      appBarTheme: const AppBarTheme(
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: primaryTextColor,
        ),
      ),
      textTheme: const TextTheme(
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
          height: 1.3,
          color: primaryTextColor,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          letterSpacing: 0,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.1,
          height: 1.35,
          color: primaryTextColor,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          letterSpacing: 0,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
        ),
      ),
    );
  }
}
