import 'dart:io';

import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/changes/golos-text-typography.md — AppTheme', () {
    test(
      'Requirement: Десктопная типографика — GolosText family and calibrated '
      'textTheme tokens',
      () {
        final theme = AppTheme.light();

        expect(theme.useMaterial3, isTrue);

        final textTheme = theme.textTheme;
        expect(textTheme.titleMedium?.fontFamily, 'GolosText');
        expect(textTheme.bodyLarge?.fontFamily, 'GolosText');
        expect(textTheme.bodyMedium?.fontFamily, 'GolosText');
        expect(textTheme.bodySmall?.fontFamily, 'GolosText');
        expect(textTheme.labelLarge?.fontFamily, 'GolosText');
        expect(textTheme.headlineSmall?.fontFamily, 'GolosText');
        expect(textTheme.titleLarge?.fontFamily, 'GolosText');

        expect(textTheme.titleMedium?.fontSize, 15);
        expect(textTheme.titleMedium?.fontWeight, FontWeight.w600);
        expect(textTheme.titleMedium?.letterSpacing, -0.15);
        expect(textTheme.titleMedium?.height, 1.3);
        expect(textTheme.titleMedium?.color, const Color(0xFF181C20));

        expect(textTheme.bodyLarge?.fontSize, 15);
        expect(textTheme.bodyLarge?.fontWeight, FontWeight.w400);
        expect(textTheme.bodyLarge?.letterSpacing, 0.0);
        expect(textTheme.bodyLarge?.height, 1.4);

        expect(textTheme.bodyMedium?.fontSize, 14);
        expect(textTheme.bodyMedium?.fontWeight, FontWeight.w500);
        expect(textTheme.bodyMedium?.letterSpacing, -0.1);
        expect(textTheme.bodyMedium?.height, 1.35);
        expect(textTheme.bodyMedium?.color, const Color(0xFF181C20));

        expect(textTheme.bodySmall?.fontSize, 12.5);
        expect(textTheme.bodySmall?.fontWeight, FontWeight.w400);
        expect(textTheme.bodySmall?.letterSpacing, 0.0);
        expect(textTheme.bodySmall?.height, 1.4);

        expect(textTheme.labelLarge?.fontSize, 13.5);
        expect(textTheme.labelLarge?.fontWeight, FontWeight.w500);
        expect(textTheme.labelLarge?.letterSpacing, 0.0);
      },
    );

    test('Requirement: appBarTheme.titleTextStyle — calibrated GolosText with '
        'primaryTextColor', () {
      final titleStyle = AppTheme.light().appBarTheme.titleTextStyle;

      expect(titleStyle, isNotNull);
      expect(titleStyle!.fontFamily, 'GolosText');
      expect(titleStyle.fontSize, 19);
      expect(titleStyle.fontWeight, FontWeight.w600);
      expect(titleStyle.letterSpacing, -0.2);
      expect(titleStyle.color, AppTheme.primaryTextColor);
    });

    testWidgets(
      'Scenario: AppBar использует GolosText и сохраняет контрастный цвет '
      'для стандартной и цветной шапки',
      (tester) async {
        final theme = AppTheme.light();

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(appBar: AppBar(title: const Text('Доски'))),
          ),
        );

        final defaultTitleStyle = DefaultTextStyle.of(
          tester.element(find.text('Доски')),
        ).style;
        expect(defaultTitleStyle.color, AppTheme.primaryTextColor);
        expect(defaultTitleStyle.fontFamily, 'GolosText');
        expect(defaultTitleStyle.fontSize, 19);
        expect(defaultTitleStyle.fontWeight, FontWeight.w600);
        expect(defaultTitleStyle.letterSpacing, -0.2);

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              appBar: AppBar(
                backgroundColor: const Color(0xFF0079BF),
                foregroundColor: Colors.white,
                titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
                  color: Colors.white,
                ),
                title: const Text('Синяя доска'),
              ),
            ),
          ),
        );

        final blueTitleStyle = DefaultTextStyle.of(
          tester.element(find.text('Синяя доска')),
        ).style;
        expect(blueTitleStyle.color, Colors.white);
        expect(blueTitleStyle.fontFamily, 'GolosText');
        expect(blueTitleStyle.fontSize, 19);
        expect(blueTitleStyle.fontWeight, FontWeight.w600);
        expect(blueTitleStyle.letterSpacing, -0.2);

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              appBar: AppBar(
                backgroundColor: const Color(0xFF4BBF6B),
                foregroundColor: Colors.black,
                titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
                  color: Colors.black,
                ),
                title: const Text('Лаймовая доска'),
              ),
            ),
          ),
        );

        final limeTitleStyle = DefaultTextStyle.of(
          tester.element(find.text('Лаймовая доска')),
        ).style;
        expect(limeTitleStyle.color, Colors.black);
        expect(limeTitleStyle.fontFamily, 'GolosText');
      },
    );

    testWidgets(
      'Scenario: Экран диагностики DatabaseFatalErrorApp использует тему '
      'AppTheme.light() с GolosText',
      (tester) async {
        await tester.pumpWidget(const DatabaseFatalErrorApp());

        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'GolosText');

        final headline = find.text(
          'Не удалось открыть данные. Файл базы не изменён.',
        );
        expect(headline, findsOneWidget);
        final style = DefaultTextStyle.of(tester.element(headline)).style;
        expect(style.fontFamily, 'GolosText');
        expect(style.fontSize, 14);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.color, const Color(0xFF181C20));
      },
    );

    test('Requirement: Встроенные шрифты и лицензия — static TTF assets and '
        'OFL-GolosText.txt exist and are declared in pubspec.yaml', () {
      const expectedAssets = <String>[
        'assets/fonts/GolosText-Regular.ttf',
        'assets/fonts/GolosText-Medium.ttf',
        'assets/fonts/GolosText-SemiBold.ttf',
        'assets/fonts/GolosText-Bold.ttf',
        'assets/fonts/OFL-GolosText.txt',
      ];
      for (final assetPath in expectedAssets) {
        final file = File(assetPath);
        expect(file.existsSync(), isTrue, reason: '$assetPath must exist');
        expect(
          file.lengthSync(),
          greaterThan(0),
          reason: '$assetPath must not be empty',
        );
      }

      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('family: GolosText'));
      expect(pubspec, contains('assets/fonts/OFL-GolosText.txt'));
      expect(pubspec, isNot(contains('google_fonts')));
    });
  });
}
