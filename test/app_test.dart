import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/app.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/di/injection.dart';
import 'package:trello_clone/core/router/app_router.dart';
import 'package:trello_clone/features/auth/infrastructure/session_storage.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_state.dart';

void main() {
  setUp(() async {
    await sl.reset();
    configureDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      sessionStorage: _MemorySessionStorage(),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('TrelloApp renders Russian splash titled Доски', (tester) async {
    await tester.pumpWidget(const TrelloApp());

    expect(find.byType(SplashPage), findsOneWidget);
    expect(sl<AuthBloc>().state, const AuthState.unknown());

    final context = tester.element(find.byType(SplashPage));
    expect(GoRouterState.of(context).uri.path, '/splash');
    expect(Localizations.localeOf(context), const Locale('ru'));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Отмена');

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Доски');
    expect(app.locale, const Locale('ru'));
    expect(
      app.localizationsDelegates,
      contains(GlobalMaterialLocalizations.delegate),
    );
  });
}

final class _MemorySessionStorage implements ISessionStorage {
  String? _userId;

  @override
  Future<void> deleteCurrentUserId() async {
    _userId = null;
  }

  @override
  Future<String?> readCurrentUserId() async => _userId;

  @override
  Future<void> writeCurrentUserId(String userId) async {
    _userId = userId;
  }
}
