import 'package:desks/core/config/app_info.dart';
import 'package:desks/core/platform/desktop_platform_channel.dart';
import 'package:desks/features/settings/presentation/widgets/app_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

final class _MockUrlLauncher extends Mock implements IExternalUrlLauncher;

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group('openspec/specs/settings/spec.md — AppMenuButton & AboutAppDialog', () {
    Widget buildHarness({
      required bool showSettings,
      required IExternalUrlLauncher launcher,
      required GoRouter router,
    }) {
      return RepositoryProvider<IExternalUrlLauncher>.value(
        value: launcher,
        child: MaterialApp.router(routerConfig: router),
      );
    }

    testWidgets('Scenario: Открытие экрана настроек из меню; '
        'Scenario: Отображение актуальной версии программы', (tester) async {
      final launcher = _MockUrlLauncher();
      final router = GoRouter(
        initialLocation: '/boards',
        routes: [
          GoRoute(
            path: '/boards',
            builder: (_, _) => Scaffold(
              appBar: AppBar(
                title: const Text('Доски'),
                actions: const [AppMenuButton()],
              ),
            ),
          ),
          GoRoute(
            path: '/settings',
            builder: (_, _) => const Scaffold(body: Text('settings_screen')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildHarness(showSettings: true, launcher: launcher, router: router),
      );

      // Open menu and verify all 3 items.
      await tester.tap(find.byKey(const Key('app_menu_button')));
      await tester.pumpAndSettle();
      expect(find.text('Настройки'), findsOneWidget);
      expect(find.text('Документация'), findsOneWidget);
      expect(find.text('О программе'), findsOneWidget);

      // Tap "О программе" -> shows version and closes on Escape.
      await tester.tap(find.text('О программе'));
      await tester.pumpAndSettle();
      expect(find.text('О программе'), findsOneWidget);
      expect(find.text(AppInfo.appName), findsOneWidget);
      expect(find.text('Версия ${AppInfo.version}'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Версия ${AppInfo.version}'), findsNothing);

      // Tap "Настройки" -> navigates to /settings.
      await tester.tap(find.byKey(const Key('app_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Настройки'));
      await tester.pumpAndSettle();
      expect(find.text('settings_screen'), findsOneWidget);
    });

    testWidgets('Scenario: Гостевые экраны не показывают пункт «Настройки»', (
      tester,
    ) async {
      final launcher = _MockUrlLauncher();
      final router = GoRouter(
        initialLocation: '/login',
        routes: [
          GoRoute(
            path: '/login',
            builder: (_, _) => const Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: AppMenuButton(showSettings: false),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        buildHarness(showSettings: false, launcher: launcher, router: router),
      );

      await tester.tap(find.byKey(const Key('app_menu_button')));
      await tester.pumpAndSettle();
      expect(find.text('Настройки'), findsNothing);
      expect(find.text('Документация'), findsOneWidget);
      expect(find.text('О программе'), findsOneWidget);
    });

    testWidgets(
      'Scenario: Успешное открытие документации и Ошибка открытия браузера',
      (tester) async {
        final launcher = _MockUrlLauncher();
        when(() => launcher.openUrl(any())).thenAnswer((_) async => true);
        final router = GoRouter(
          initialLocation: '/boards',
          routes: [
            GoRoute(
              path: '/boards',
              builder: (_, _) =>
                  Scaffold(appBar: AppBar(actions: const [AppMenuButton()])),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildHarness(showSettings: true, launcher: launcher, router: router),
        );

        await tester.tap(find.byKey(const Key('app_menu_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Документация'));
        await tester.pumpAndSettle();

        verify(() => launcher.openUrl(AppInfo.documentationUri)).called(1);
        expect(find.text('Не удалось открыть документацию'), findsNothing);

        // Now simulate launch failure -> fallback dialog with selectable URL.
        when(() => launcher.openUrl(any())).thenAnswer((_) async => false);
        await tester.tap(find.byKey(const Key('app_menu_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Документация'));
        await tester.pumpAndSettle();

        expect(find.text('Не удалось открыть документацию'), findsOneWidget);
        expect(find.text(AppInfo.documentationUrl), findsOneWidget);

        await tester.tap(find.text('Закрыть'));
        await tester.pumpAndSettle();
        expect(find.text('Не удалось открыть документацию'), findsNothing);
      },
    );
  });
}
