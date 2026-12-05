import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trello_clone/features/auth/presentation/pages/splash_page.dart';

void main() {
  group('openspec/specs/auth/spec.md — Requirement: Старт и автологин', () {
    testWidgets('Scenario: Проверка ещё не закончилась — индикатор ожидания', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: SplashPage()));

      expect(find.byType(SplashPage), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  });
}
