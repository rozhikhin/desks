import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/database/database_fatal_error_app.dart';

void main() {
  testWidgets('openspec/project.md — Надёжность данных: '
      'экран «Не удалось открыть данные. Файл базы не изменён.» '
      'на русской локали без GoRouter', (tester) async {
    await tester.pumpWidget(const DatabaseFatalErrorApp());

    const message = 'Не удалось открыть данные. Файл базы не изменён.';
    expect(find.text(message), findsOneWidget);

    final context = tester.element(find.text(message));
    expect(Localizations.localeOf(context), const Locale('ru'));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Отмена');

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Доски');
    expect(app.locale, const Locale('ru'));
    expect(app.routerConfig, isNull);
    expect(
      app.localizationsDelegates,
      contains(GlobalMaterialLocalizations.delegate),
    );
    expect(find.byType(InheritedGoRouter), findsNothing);
  });
}
