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
    testWidgets('подписи полей, кнопка «Зарегистрироваться» и ссылка '
        '«Уже есть аккаунт»', (tester) async {
      final flow = AuthFlow(location: '/register');
      addTearDown(flow.dispose);
      await flow.pump(tester);

      expect(fieldLabeled('Email'), findsOneWidget);
      expect(fieldLabeled('Пароль'), findsOneWidget);
      expect(fieldLabeled('Повторите пароль'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Зарегистрироваться'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextButton, 'Уже есть аккаунт'),
        findsOneWidget,
      );
      expect(find.text('Восстановить пароль'), findsNothing);
      expect(find.text('Сменить пароль'), findsNothing);
      expect(find.text('Удалить аккаунт'), findsNothing);
      expectNoMaxLength(tester);
    });

    testWidgets('пустая отправка не вызывает AuthService', (tester) async {
      final flow = AuthFlow(location: '/register');
      addTearDown(flow.dispose);
      await flow.pump(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Зарегистрироваться'));
      await tester.pump();

      expect(find.text('Введите email'), findsOneWidget);
      expect(find.text('Введите пароль'), findsOneWidget);
      expect(find.text('Повторите пароль'), findsNWidgets(2));
      verifyNever(
        () => flow.service.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          confirmPassword: any(named: 'confirmPassword'),
        ),
      );
    });

    testWidgets('email из пробелов пустой, пароль и повтор из пробелов уходят '
        'в AuthService', (tester) async {
      final flow = AuthFlow(location: '/register');
      addTearDown(flow.dispose);
      when(
        () => flow.service.register(
          email: 'user@example.com',
          password: '   ',
          confirmPassword: '   ',
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.invalidPassword()));
      await flow.pump(tester);

      await tester.enterText(fieldLabeled('Email'), '   ');
      await tester.enterText(fieldLabeled('Пароль'), '   ');
      await tester.enterText(fieldLabeled('Повторите пароль'), '   ');
      await tester.tap(find.widgetWithText(FilledButton, 'Зарегистрироваться'));
      await tester.pump();

      expect(find.text('Введите email'), findsOneWidget);
      verifyNever(
        () => flow.service.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          confirmPassword: any(named: 'confirmPassword'),
        ),
      );

      await tester.enterText(fieldLabeled('Email'), 'user@example.com');
      await tester.tap(find.widgetWithText(FilledButton, 'Зарегистрироваться'));
      await tester.pump();
      await tester.pump();

      verify(
        () => flow.service.register(
          email: 'user@example.com',
          password: '   ',
          confirmPassword: '   ',
        ),
      ).called(1);
      expect(find.text('Введите пароль'), findsNothing);
      expect(find.text('Повторите пароль'), findsOneWidget);
      expect(
        find.text('Пароль должен быть от 8 до 128 символов'),
        findsOneWidget,
      );
    });

    testWidgets(
      'кнопка и Enter игнорируются, пока регистрация не завершилась',
      (tester) async {
        final flow = AuthFlow(location: '/register');
        addTearDown(flow.dispose);
        final gate = Completer<Either<AuthFailure, User>>();
        when(
          () => flow.service.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
            confirmPassword: any(named: 'confirmPassword'),
          ),
        ).thenAnswer((_) => gate.future);
        await flow.pump(tester);
        await _fillRegister(tester);

        await tester.tap(
          find.widgetWithText(FilledButton, 'Зарегистрироваться'),
        );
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
        await tester.showKeyboard(fieldLabeled('Повторите пароль'));
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        verify(
          () => flow.service.register(
            email: 'user@example.com',
            password: 'Secret123!',
            confirmPassword: 'Secret123!',
          ),
        ).called(1);

        gate.complete(const Left(AuthFailure.emailAlreadyInUse()));
        await tester.pump();
        await tester.pump();

        expect(find.text('Этот email уже зарегистрирован'), findsOneWidget);
        expect(
          find.widgetWithText(FilledButton, 'Зарегистрироваться'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Enter (next) в полях Email и Пароль не отправляет форму досрочно',
      (tester) async {
        final flow = AuthFlow(location: '/register');
        addTearDown(flow.dispose);
        await flow.pump(tester);

        await tester.enterText(fieldLabeled('Email'), 'user@example.com');
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        await tester.enterText(fieldLabeled('Пароль'), 'Secret123!');
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();

        expect(find.text('Введите пароль'), findsNothing);
        verifyNever(
          () => flow.service.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
            confirmPassword: any(named: 'confirmPassword'),
          ),
        );
      },
    );

    for (final entry in <AuthFailure, String>{
      const AuthFailure.invalidEmail(): 'Введите корректный email',
      const AuthFailure.invalidPassword():
          'Пароль должен быть от 8 до 128 символов',
      const AuthFailure.passwordMismatch(): 'Пароли не совпадают',
      const AuthFailure.emailAlreadyInUse(): 'Этот email уже зарегистрирован',
      const AuthFailure.databaseFailure():
          'Не удалось выполнить операцию с данными',
    }.entries) {
      testWidgets('Scenario: Отображение ошибок — форма ${entry.key}', (
        tester,
      ) async {
        final flow = AuthFlow(location: '/register');
        addTearDown(flow.dispose);
        when(
          () => flow.service.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
            confirmPassword: any(named: 'confirmPassword'),
          ),
        ).thenAnswer((_) async => Left(entry.key));
        await flow.pump(tester);
        await _fillRegister(tester);

        await tester.tap(
          find.widgetWithText(FilledButton, 'Зарегистрироваться'),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.byType(RegisterPage), findsOneWidget);
      });
    }
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    testWidgets('Scenario: Успешная регистрация — роутер открывает /boards', (
      tester,
    ) async {
      final flow = AuthFlow(location: '/register');
      addTearDown(flow.dispose);
      when(
        () => flow.service.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          confirmPassword: any(named: 'confirmPassword'),
        ),
      ).thenAnswer((_) async {
        final user = sampleAuthUser();
        flow.sessionChanges.add(SessionChange.authenticated(user));
        return Right(user);
      });
      await flow.pump(tester);
      await _fillRegister(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Зарегистрироваться'));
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

    testWidgets('Scenario: Пользователь создан, но сессия не сохранена — '
        'переход на /login с пояснением', (tester) async {
      final flow = AuthFlow(location: '/register');
      addTearDown(flow.dispose);
      when(
        () => flow.service.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          confirmPassword: any(named: 'confirmPassword'),
        ),
      ).thenAnswer((_) async {
        flow.sessionChanges.add(
          const SessionChange.registrationPersistenceFailed(),
        );
        return const Left(AuthFailure.registrationSessionFailure());
      });
      await flow.pump(tester);
      await _fillRegister(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Зарегистрироваться'));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(_sessionSaved), findsOneWidget);
      expect(
        flow.bloc.state,
        const AuthState.unauthenticated(
          failure: AuthFailure.registrationSessionFailure(),
        ),
      );
      expect(
        GoRouterState.of(tester.element(find.byType(LoginPage))).uri.path,
        '/login',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pump();
      await tester.pump();

      expect(find.text(_sessionSaved), findsNothing);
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
    });

    testWidgets(
      'Scenario: Сбой сохранения сессии после закрытия формы регистрации — '
      'размонтирование RegisterPage всё равно обновляет AuthBloc',
      (tester) async {
        registerFallbackValue(EmailAddress('user@example.com'));
        registerFallbackValue(Password('Secret123!'));
        final repository = _MockAuthRepository();
        final authService = AuthService(repository);
        final authBloc = AuthBloc(authService)
          ..emit(const AuthState.unauthenticated());
        final gate = Completer<Either<AuthFailure, User>>();
        when(
          () => repository.register(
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
              child: const MaterialApp(home: RegisterPage()),
            ),
          ),
        );
        await _fillRegister(tester);
        await tester.tap(
          find.widgetWithText(FilledButton, 'Зарегистрироваться'),
        );
        await tester.pump();

        // Unmount RegisterPage while AuthService.register is still awaiting.
        await tester.pumpWidget(
          RepositoryProvider<AuthService>.value(
            value: authService,
            child: BlocProvider<AuthBloc>.value(
              value: authBloc,
              child: const MaterialApp(home: Scaffold(body: Text('Other'))),
            ),
          ),
        );
        expect(find.byType(RegisterPage), findsNothing);

        gate.complete(const Left(AuthFailure.registrationSessionFailure()));
        await tester.pump();

        expect(
          authBloc.state,
          const AuthState.unauthenticated(
            failure: AuthFailure.registrationSessionFailure(),
          ),
        );
        verify(
          () => repository.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).called(1);
      },
    );
  });
}

Future<void> _fillRegister(WidgetTester tester) async {
  await tester.enterText(fieldLabeled('Email'), 'user@example.com');
  await tester.enterText(fieldLabeled('Пароль'), 'Secret123!');
  await tester.enterText(fieldLabeled('Повторите пароль'), 'Secret123!');
}

final class _MockAuthRepository extends Mock implements IAuthRepository;
