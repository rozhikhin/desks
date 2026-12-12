import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/cubit/login_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';

final _user = User(
  id: const UniqueId.fromTrustedString(_userId),
  email: EmailAddress.fromTrustedString('user@example.com'),
  createdAt: DateTime.utc(2026, 12, 5, 9),
);

void main() {
  late _MockAuthService service;
  late Completer<Either<AuthFailure, User>> loginGate;

  setUp(() {
    service = _MockAuthService();
    loginGate = Completer<Either<AuthFailure, User>>();
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Тексты форм и состояние отправки', () {
    blocTest<LoginFormCubit, LoginFormState>(
      'пустой email и пароль останавливаются до AuthService',
      build: () => LoginFormCubit(service),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const LoginFormState(
          emailError: 'Введите email',
          passwordError: 'Введите пароль',
        ),
      ],
      verify: (_) => verifyZeroInteractions(service),
    );

    blocTest<LoginFormCubit, LoginFormState>(
      'email из пробелов пустой, пароль без trim уходит в AuthService',
      setUp: () {
        when(
          () => service.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async => const Left(AuthFailure.invalidEmail()));
      },
      build: () => LoginFormCubit(service),
      seed: () => const LoginFormState(email: '   ', password: '   '),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const LoginFormState(
          email: '   ',
          password: '   ',
          emailError: 'Введите email',
        ),
      ],
      verify: (_) => verifyZeroInteractions(service),
    );

    blocTest<LoginFormCubit, LoginFormState>(
      'пароль из пробелов не пустой и уходит в AuthService без trim',
      setUp: () {
        when(() => service.login(email: 'user@example.com', password: '   '))
            .thenAnswer((_) async => const Left(AuthFailure.invalidPassword()));
      },
      build: () => LoginFormCubit(service),
      seed: () =>
          const LoginFormState(email: 'user@example.com', password: '   '),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const LoginFormState(
          email: 'user@example.com',
          password: '   ',
          isSubmitting: true,
        ),
        const LoginFormState(
          email: 'user@example.com',
          password: '   ',
          failure: AuthFailure.invalidPassword(),
        ),
      ],
      verify: (_) {
        verify(() => service.login(email: 'user@example.com', password: '   '))
            .called(1);
      },
    );

    blocTest<LoginFormCubit, LoginFormState>(
      'повторный submit во время загрузки игнорируется',
      setUp: () {
        when(
          () => service.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) => loginGate.future);
      },
      build: () => LoginFormCubit(service),
      seed: () => const LoginFormState(
        email: 'user@example.com',
        password: 'Secret123!',
      ),
      act: (cubit) async {
        final first = cubit.submit();
        final second = cubit.submit();
        loginGate.complete(Right(_user));
        await first;
        await second;
      },
      expect: () => [
        const LoginFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          isSubmitting: true,
        ),
        LoginFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          user: _user,
        ),
      ],
      verify: (_) {
        verify(
          () =>
              service.login(email: 'user@example.com', password: 'Secret123!'),
        ).called(1);
      },
    );

    blocTest<LoginFormCubit, LoginFormState>(
      'Scenario: Успешный вход — проброс User',
      setUp: () {
        when(
          () => service.login(
            email: '  User@Example.com  ',
            password: 'Secret123!',
          ),
        ).thenAnswer((_) async => Right(_user));
      },
      build: () => LoginFormCubit(service),
      seed: () => const LoginFormState(
        email: '  User@Example.com  ',
        password: 'Secret123!',
      ),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const LoginFormState(
          email: '  User@Example.com  ',
          password: 'Secret123!',
          isSubmitting: true,
        ),
        LoginFormState(
          email: '  User@Example.com  ',
          password: 'Secret123!',
          user: _user,
        ),
      ],
    );

    for (final failure in const <AuthFailure>[
      AuthFailure.invalidEmail(),
      AuthFailure.invalidPassword(),
      AuthFailure.invalidCredentials(),
      AuthFailure.storageFailure(),
      AuthFailure.databaseFailure(),
    ]) {
      blocTest<LoginFormCubit, LoginFormState>(
        'Scenario: Отображение ошибок — проброс $failure',
        setUp: () {
          when(
            () => service.login(
              email: any(named: 'email'),
              password: any(named: 'password'),
            ),
          ).thenAnswer((_) async => Left(failure));
        },
        build: () => LoginFormCubit(service),
        seed: () => const LoginFormState(
          email: 'user@example.com',
          password: 'Secret123!',
        ),
        act: (cubit) => cubit.submit(),
        expect: () => [
          const LoginFormState(
            email: 'user@example.com',
            password: 'Secret123!',
            isSubmitting: true,
          ),
          LoginFormState(
            email: 'user@example.com',
            password: 'Secret123!',
            failure: failure,
          ),
        ],
      );
    }

    test('toString masks password in initial state and copyWith', () {
      const secret = 'SensitivePass#99';
      const initial = LoginFormState(
        email: 'user@example.com',
        password: secret,
      );
      final copied = initial.copyWith(isSubmitting: true);

      expect(initial.toString(), isNot(contains(secret)));
      expect(copied.toString(), isNot(contains(secret)));
      expect(copied.toString(), contains('password: ***'));
    });
  });
}

final class _MockAuthService extends Mock implements AuthService;
