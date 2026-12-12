import 'dart:async';

import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/i_auth_repository.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _rawEmail = '  User@Example.com  ';
const _normalizedEmail = 'user@example.com';
const _rawPassword = '  Secret12';
const _userId = '550e8400-e29b-41d4-a716-446655440000';

void main() {
  late _MockAuthRepository repository;
  late AuthService service;

  setUpAll(() {
    registerFallbackValue(EmailAddress(_normalizedEmail));
    registerFallbackValue(Password(_rawPassword));
  });

  setUp(() {
    repository = _MockAuthRepository();
    service = AuthService(repository);
    when(
      () => repository.register(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => Right(_sampleUser()));
    when(
      () => repository.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => Right(_sampleUser()));
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Нормализация и проверка email', () {
    test('Scenario: Некорректный email — '
        'регистрация, репозиторий не вызывается', () async {
      final result = await service.register(
        email: 'user@example',
        password: '1234567',
        confirmPassword: 'other-pass',
      );

      expect(result, const Left<AuthFailure, User>(AuthFailure.invalidEmail()));
      verifyZeroInteractions(repository);
    });

    test('Scenario: Некорректный email — '
        'вход, репозиторий не вызывается', () async {
      final result = await service.login(
        email: 'user@example',
        password: '1234567',
      );

      expect(result, const Left<AuthFailure, User>(AuthFailure.invalidEmail()));
      verifyZeroInteractions(repository);
    });

    test('Scenario: Пробелы и регистр — '
        'проброс AuthFailure.emailAlreadyInUse', () async {
      when(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.emailAlreadyInUse()));

      final result = await service.register(
        email: _rawEmail,
        password: _rawPassword,
        confirmPassword: _rawPassword,
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.emailAlreadyInUse()),
      );
      verify(
        () => repository.register(
          email: EmailAddress(_rawEmail),
          password: Password(_rawPassword),
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Правила пароля', () {
    test('Scenario: Короткий или слишком длинный пароль — '
        'регистрация, короче 8, репозиторий не вызывается', () async {
      final result = await service.register(
        email: _normalizedEmail,
        password: '1234567',
        confirmPassword: '12345678',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidPassword()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Короткий или слишком длинный пароль — '
        'регистрация, длиннее 128, репозиторий не вызывается', () async {
      final result = await service.register(
        email: _normalizedEmail,
        password: 'a' * 129,
        confirmPassword: 'b' * 129,
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidPassword()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Короткий или слишком длинный пароль — '
        'вход, короче 8, репозиторий не вызывается', () async {
      final result = await service.login(
        email: _normalizedEmail,
        password: '1234567',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidPassword()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Короткий или слишком длинный пароль — '
        'вход, длиннее 128, репозиторий не вызывается', () async {
      final result = await service.login(
        email: _normalizedEmail,
        password: 'a' * 129,
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidPassword()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Повтор пароля не совпал — '
        'репозиторий не вызывается', () async {
      final result = await service.register(
        email: _normalizedEmail,
        password: 'Secret123!',
        confirmPassword: 'Secret123?',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.passwordMismatch()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Повтор пароля не совпал — '
        'отличие только крайним пробелом, репозиторий не вызывается', () async {
      const password = 'Secret123!';

      final trailing = await service.register(
        email: _normalizedEmail,
        password: password,
        confirmPassword: '$password ',
      );
      final leading = await service.register(
        email: _normalizedEmail,
        password: ' $password',
        confirmPassword: password,
      );

      expect(
        trailing,
        const Left<AuthFailure, User>(AuthFailure.passwordMismatch()),
      );
      expect(
        leading,
        const Left<AuthFailure, User>(AuthFailure.passwordMismatch()),
      );
      verifyZeroInteractions(repository);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    test('Scenario: Успешная регистрация — '
        'нормализованный email и исходный пароль', () async {
      final user = _sampleUser();
      final email = EmailAddress(_rawEmail);
      final password = Password(_rawPassword);
      when(() => repository.register(email: email, password: password))
          .thenAnswer((_) async => Right(user));

      final result = await service.register(
        email: _rawEmail,
        password: _rawPassword,
        confirmPassword: _rawPassword,
      );

      expect(email.getOrCrash(), _normalizedEmail);
      expect(password.getOrCrash(), _rawPassword);
      expect(result, Right<AuthFailure, User>(user));
      verify(() => repository.register(email: email, password: password))
          .called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Пользователь создан, но сессия не сохранена', () async {
      when(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async => const Left(AuthFailure.registrationSessionFailure()),
      );

      final result = await service.register(
        email: _normalizedEmail,
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.registrationSessionFailure()),
      );
      verify(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });

    test('Scenario: Дубликат email', () async {
      when(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.emailAlreadyInUse()));

      final result = await service.register(
        email: _normalizedEmail,
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.emailAlreadyInUse()),
      );
      verify(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });

    test('Requirement: Регистрация — '
        'проброс AuthFailure.databaseFailure', () async {
      when(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.databaseFailure()));

      final result = await service.register(
        email: _normalizedEmail,
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.databaseFailure()),
      );
      verify(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Вход', () {
    test('Scenario: Успешный вход — '
        'нормализованный email и исходный пароль', () async {
      final user = _sampleUser();
      final email = EmailAddress(_rawEmail);
      final password = Password(_rawPassword);
      when(() => repository.login(email: email, password: password))
          .thenAnswer((_) async => Right(user));

      final result = await service.login(
        email: _rawEmail,
        password: _rawPassword,
      );

      expect(email.getOrCrash(), _normalizedEmail);
      expect(password.getOrCrash(), _rawPassword);
      expect(result, Right<AuthFailure, User>(user));
      verify(() => repository.login(email: email, password: password))
          .called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Неверные учётные данные', () async {
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.invalidCredentials()));

      final result = await service.login(
        email: _normalizedEmail,
        password: 'Secret123!',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.invalidCredentials()),
      );
      verify(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });

    test('Scenario: Сессию не удалось сохранить', () async {
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.storageFailure()));

      final result = await service.login(
        email: _normalizedEmail,
        password: 'Secret123!',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.storageFailure()),
      );
      verify(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });

    test('Requirement: Вход — проброс AuthFailure.databaseFailure', () async {
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Left(AuthFailure.databaseFailure()));

      final result = await service.login(
        email: _normalizedEmail,
        password: 'Secret123!',
      );

      expect(
        result,
        const Left<AuthFailure, User>(AuthFailure.databaseFailure()),
      );
      verify(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).called(1);
    });
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Старт и автологин', () {
    test('Scenario: Сессия жива', () async {
      final user = _sampleUser();
      when(
        repository.getCurrentUser,
      ).thenAnswer((_) async => Right<AuthFailure, Option<User>>(Some(user)));

      final result = await service.getCurrentUser();

      expect(result, Right<AuthFailure, Option<User>>(Some(user)));
      verify(repository.getCurrentUser).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Ключа нет', () async {
      when(repository.getCurrentUser)
          .thenAnswer((_) async => const Right(None()));

      final result = await service.getCurrentUser();

      expect(result, const Right<AuthFailure, Option<User>>(None()));
      verify(repository.getCurrentUser).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Secure storage недоступно', () async {
      when(
        repository.getCurrentUser,
      ).thenAnswer((_) async => const Left(AuthFailure.storageReadFailure()));

      final result = await service.getCurrentUser();

      expect(
        result,
        const Left<AuthFailure, Option<User>>(AuthFailure.storageReadFailure()),
      );
      verify(repository.getCurrentUser).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Пользователь уже удалён из базы', () async {
      when(repository.getCurrentUser)
          .thenAnswer((_) async => const Right(None()));

      final result = await service.getCurrentUser();

      expect(result, const Right<AuthFailure, Option<User>>(None()));
      verify(repository.getCurrentUser).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Ошибка базы при проверке сессии', () async {
      when(repository.getCurrentUser)
          .thenAnswer((_) async => const Left(AuthFailure.databaseFailure()));

      final result = await service.getCurrentUser();

      expect(
        result,
        const Left<AuthFailure, Option<User>>(AuthFailure.databaseFailure()),
      );
      verify(repository.getCurrentUser).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Сбой удаления осиротевшего ключа', () async {
      when(repository.getCurrentUser)
          .thenAnswer((_) async => const Left(AuthFailure.storageFailure()));

      final result = await service.getCurrentUser();

      expect(
        result,
        const Left<AuthFailure, Option<User>>(AuthFailure.storageFailure()),
      );
      verify(repository.getCurrentUser).called(1);
      verifyNoMoreInteractions(repository);
    });
  });

  group('openspec/specs/auth/spec.md — Requirement: Выход', () {
    test('Scenario: Нажата кнопка «Выйти»', () async {
      when(repository.logout).thenAnswer((_) async => const Right(unit));

      final result = await service.logout();

      expect(result, const Right<AuthFailure, Unit>(unit));
      verify(repository.logout).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('Scenario: Сессию не удалось удалить', () async {
      when(repository.logout)
          .thenAnswer((_) async => const Left(AuthFailure.storageFailure()));

      final result = await service.logout();

      expect(
        result,
        const Left<AuthFailure, Unit>(AuthFailure.storageFailure()),
      );
      verify(repository.logout).called(1);
      verifyNoMoreInteractions(repository);
    });
  });

  group('session serialization and sessionChanges stream', () {
    test('serializes register/login/logout/getCurrentUser and emits SessionChanges', () async {
      final loginGate = Completer<Either<AuthFailure, User>>();
      final events = <String>[];
      final emitted = <SessionChange>[];
      final subscription = service.sessionChanges.listen(emitted.add);
      addTearDown(subscription.cancel);

      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) {
        events.add('login-start');
        return loginGate.future;
      });
      when(repository.logout).thenAnswer((_) async {
        events.add('logout');
        return const Right(unit);
      });
      when(repository.getCurrentUser).thenAnswer((_) async {
        events.add('restore');
        return const Right(None());
      });

      final loginFuture = service.login(
        email: _normalizedEmail,
        password: _rawPassword,
      );
      final logoutFuture = service.logout();
      final restoreFuture = service.getCurrentUser();

      await Future<void>.delayed(Duration.zero);
      expect(events, ['login-start']);

      loginGate.complete(Right(_sampleUser()));
      await Future.wait([loginFuture, logoutFuture, restoreFuture]);

      expect(events, ['login-start', 'logout', 'restore']);
      expect(emitted, [
        SessionChange.authenticated(_sampleUser()),
        const SessionChange.unauthenticated(),
      ]);
    });

    test(
      'emits registrationPersistenceFailed on RegistrationSessionFailure',
      () async {
        final emitted = <SessionChange>[];
        final subscription = service.sessionChanges.listen(emitted.add);
        addTearDown(subscription.cancel);

        when(
          () => repository.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer(
          (_) async => const Left(AuthFailure.registrationSessionFailure()),
        );

        final result = await service.register(
          email: _normalizedEmail,
          password: _rawPassword,
          confirmPassword: _rawPassword,
        );

        expect(
          result,
          const Left<AuthFailure, User>(
            AuthFailure.registrationSessionFailure(),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(emitted, [const SessionChange.registrationPersistenceFailed()]);
      },
    );

    test('dispose prevents late emissions cleanly without throwing', () async {
      final gate = Completer<Either<AuthFailure, User>>();
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => gate.future);

      final pending = service.login(
        email: _normalizedEmail,
        password: _rawPassword,
      );
      await Future<void>.delayed(Duration.zero);
      await service.dispose();
      gate.complete(Right(_sampleUser()));

      final result = await pending;
      expect(result, Right<AuthFailure, User>(_sampleUser()));
    });
  });
}

User _sampleUser() {
  return User(
    id: const UniqueId.fromTrustedString(_userId),
    email: EmailAddress.fromTrustedString(_normalizedEmail),
    createdAt: DateTime.utc(2026, 12, 5, 9),
  );
}

final class _MockAuthRepository extends Mock implements IAuthRepository;
