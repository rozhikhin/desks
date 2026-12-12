import 'dart:async';

import 'package:desks/core/router/app_router.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/i_auth_repository.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_flow.dart';

const _sessionSaved =
    'Аккаунт создан, но сессия не сохранена. Войдите с теми же данными.';

void main() {
  group('openspec/specs/auth/spec.md — '
      'Requirement: Тексты форм и состояние отправки', () {
    testWidgets('подписи полей, кнопка «Войти» и ссылка «Создать аккаунт»', (
      tester,
    ) async {
      final flow = AuthFlow();
      addTearDown(flow.dispose);
      await flow.pump(tester);

      expect(fieldLabeled('Email'), findsOneWidget);
      expect(fieldLabeled('Пароль'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Войти'), findsOneWidget);
      expect(
        find.widgetWithText(TextButton, 'Создать аккаунт'),
        findsOneWidget,
      );
      expect(find.text('Восстановить пароль'), findsNothing);
      expect(find.text('Сменить пароль'), findsNothing);
      expect(find.text('Удалить аккаунт'), findsNothing);
      expectNoMaxLength(tester);
    });

    testWidgets('пустая отправка не вызывает AuthService', (tester) async {
      final flow = AuthFlow();
      addTearDown(flow.dispose);
      await flow.pump(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();

      expect(find.text('Введите email'), findsOneWidget);
      expect(find.text('Введите пароль'), findsOneWidget);
      verifyNever(
        () => flow.service.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    testWidgets(
      'email из пробелов пустой, пароль из пробелов уходит в AuthService',
      (tester) async {
        final flow = AuthFlow();
        addTearDown(flow.dispose);
        when(() => flow.service.login(email: '   ', password: 'secret'))
            .thenAnswer((_) async => const Left(AuthFailure.invalidEmail()));
        when(
          () => flow.service.login(email: 'user@example.com', password: '   '),
        ).thenAnswer((_) async => const Left(AuthFailure.invalidPassword()));
        await flow.pump(tester);

        await tester.enterText(fieldLabeled('Email'), '   ');
        await tester.enterText(fieldLabeled('Пароль'), 'secret');
        await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
        await tester.pump();

        expect(find.text('Введите email'), findsOneWidget);
        verifyNever(
          () => flow.service.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );

        await tester.enterText(fieldLabeled('Email'), 'user@example.com');
        await tester.enterText(fieldLabeled('Пароль'), '   ');
        await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
        await tester.pump();
        await tester.pump();

        verify(
          () => flow.service.login(email: 'user@example.com', password: '   '),
        ).called(1);
        expect(find.text('Введите пароль'), findsNothing);
        expect(
          find.text('Пароль должен быть от 8 до 128 символов'),
          findsOneWidget,
        );
      },
    );

    testWidgets('кнопка и Enter игнорируются, пока вход не завершился', (
      tester,
    ) async {
      final flow = AuthFlow();
      addTearDown(flow.dispose);
      final gate = Completer<Either<AuthFailure, User>>();
      when(
        () => flow.service.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => gate.future);
      await flow.pump(tester);
      await _fillLogin(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(
        tester.widget<TextButton>(find.byType(TextButton)).onPressed,
        isNull,
      );

      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.showKeyboard(fieldLabeled('Пароль'));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      verify(
        () => flow.service.login(
          email: 'user@example.com',
          password: 'Secret123!',
        ),
      ).called(1);

      gate.complete(const Left(AuthFailure.invalidCredentials()));
      await tester.pump();
      await tester.pump();

      expect(find.text('Неверный email или пароль'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Войти'), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(LoginPage))).uri.path,
        '/login',
      );
    });

    testWidgets('Enter (next) в поле Email не отправляет форму досрочно', (
      tester,
    ) async {
      final flow = AuthFlow();
      addTearDown(flow.dispose);
      await flow.pump(tester);

      await tester.enterText(fieldLabeled('Email'), 'user@example.com');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      expect(find.text('Введите пароль'), findsNothing);
      verifyNever(
        () => flow.service.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    for (final entry in <AuthFailure, String>{
      const AuthFailure.invalidEmail(): 'Введите корректный email',
      const AuthFailure.invalidPassword():
          'Пароль должен быть от 8 до 128 символов',
      const AuthFailure.invalidCredentials(): 'Неверный email или пароль',
      const AuthFailure.storageFailure():
          'Не удалось изменить сохранённую сессию',
      const AuthFailure.databaseFailure():
          'Не удалось выполнить операцию с данными',
    }.entries) {
      testWidgets('Scenario: Отображение ошибок — форма ${entry.key}', (
        tester,
      ) async {
        final flow = AuthFlow();
        addTearDown(flow.dispose);
        when(
          () => flow.service.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await flow.pump(tester);
        await _fillLogin(tester);

        await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
        await tester.pump();
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(flow.bloc.state, const AuthState.unauthenticated());
      });
    }
  });

  group('openspec/specs/auth/spec.md — Requirement: Вход', () {
    testWidgets('Scenario: Успешный вход — роутер открывает /boards', (
      tester,
    ) async {
      final flow = AuthFlow();
      addTearDown(flow.dispose);
      when(
        () => flow.service.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async {
        final user = sampleAuthUser();
        flow.sessionChanges.add(SessionChange.authenticated(user));
        return Right(user);
      });
      await flow.pump(tester);
      await _fillLogin(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.byType(BoardsPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(BoardsPage))).uri.path,
        '/boards',
      );
      expect(flow.bloc.state, AuthState.authenticated(sampleAuthUser()));
    });

    testWidgets('Scenario: Сессию не удалось сохранить — остаёмся на /login', (
      tester,
    ) async {
      final flow = AuthFlow();
      addTearDown(flow.dispose);
      when(
        () => flow.service.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.storageFailure()));
      await flow.pump(tester);
      await _fillLogin(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Не удалось изменить сохранённую сессию'),
        findsOneWidget,
      );
      expect(find.byType(LoginPage), findsOneWidget);
      expect(flow.bloc.state, const AuthState.unauthenticated());
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Старт и автологин', () {
    for (final entry in <AuthFailure, String>{
      const AuthFailure.storageReadFailure(): 'Не удалось восстановить сессию',
      const AuthFailure.databaseFailure():
          'Не удалось выполнить операцию с данными',
      const AuthFailure.storageFailure():
          'Не удалось изменить сохранённую сессию',
    }.entries) {
      testWidgets('Scenario: Отображение ошибок — сессия ${entry.key}', (
        tester,
      ) async {
        final flow = AuthFlow(
          state: AuthState.unauthenticated(failure: entry.key),
        );
        addTearDown(flow.dispose);
        await flow.pump(tester);

        expect(find.text(entry.value), findsOneWidget);
        expect(find.byType(LoginPage), findsOneWidget);
      });
    }
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    testWidgets('Scenario: Пользователь создан, но сессия не сохранена — '
        'сообщение очищается при новой попытке входа и при переходе '
        'на /register', (tester) async {
      final flow = AuthFlow(
        state: const AuthState.unauthenticated(
          failure: AuthFailure.registrationSessionFailure(),
        ),
      );
      addTearDown(flow.dispose);
      await flow.pump(tester);

      expect(find.text(_sessionSaved), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();
      await tester.pump();

      expect(find.text(_sessionSaved), findsNothing);
      expect(find.text('Введите email'), findsOneWidget);
      expect(flow.bloc.state, const AuthState.unauthenticated());

      flow.bloc.emit(
        const AuthState.unauthenticated(
          failure: AuthFailure.registrationSessionFailure(),
        ),
      );
      await tester.pump();
      expect(find.text(_sessionSaved), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Создать аккаунт'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.text(_sessionSaved), findsNothing);
      expect(flow.bloc.state, const AuthState.unauthenticated());

      await tester.tap(find.widgetWithText(TextButton, 'Уже есть аккаунт'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(_sessionSaved), findsNothing);
    });

    testWidgets('Scenario: Завершение входа после закрытия формы — '
        'размонтирование LoginPage не теряет авторизацию в AuthBloc', (
      tester,
    ) async {
      registerFallbackValue(EmailAddress('user@example.com'));
      registerFallbackValue(Password('Secret123!'));
      final repository = _MockAuthRepository();
      final authService = AuthService(repository);
      final authBloc = AuthBloc(authService)
        ..emit(const AuthState.unauthenticated());
      final gate = Completer<Either<AuthFailure, User>>();
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => gate.future);

      addTearDown(() async {
        await authBloc.close();
        await authService.dispose();
      });

      await tester.pumpWidget(
        RepositoryProvider<AuthService>.value(
          value: authService,
          child: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: const MaterialApp(home: LoginPage()),
          ),
        ),
      );
      await _fillLogin(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();

      // Unmount LoginPage while AuthService.login is still awaiting.
      await tester.pumpWidget(
        RepositoryProvider<AuthService>.value(
          value: authService,
          child: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: const MaterialApp(home: Scaffold(body: Text('Other'))),
          ),
        ),
      );
      expect(find.byType(LoginPage), findsNothing);

      gate.complete(Right(sampleAuthUser()));
      await tester.pump();

      expect(authBloc.state, AuthState.authenticated(sampleAuthUser()));
      verify(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });
  });
}

Future<void> _fillLogin(WidgetTester tester) async {
  await tester.enterText(fieldLabeled('Email'), 'user@example.com');
  await tester.enterText(fieldLabeled('Пароль'), 'Secret123!');
}

final class _MockAuthRepository extends Mock implements IAuthRepository;
