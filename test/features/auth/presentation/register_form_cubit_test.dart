import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/cubit/register_form_cubit.dart';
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
  late Completer<Either<AuthFailure, User>> registerGate;

  setUp(() {
    service = _MockAuthService();
    registerGate = Completer<Either<AuthFailure, User>>();
  });

  group('openspec/specs/auth/spec.md — '
      'Requirement: Тексты форм и состояние отправки', () {
    blocTest<RegisterFormCubit, RegisterFormState>(
      'пустые email, пароль и повтор останавливаются до AuthService',
      build: () => RegisterFormCubit(service),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const RegisterFormState(
          emailError: 'Введите email',
          passwordError: 'Введите пароль',
          confirmPasswordError: 'Повторите пароль',
        ),
      ],
      verify: (_) => verifyZeroInteractions(service),
    );

    blocTest<RegisterFormCubit, RegisterFormState>(
      'email из пробелов пустой и не вызывает AuthService',
      build: () => RegisterFormCubit(service),
      seed: () => const RegisterFormState(
        email: '   ',
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      ),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const RegisterFormState(
          email: '   ',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
          emailError: 'Введите email',
        ),
      ],
      verify: (_) => verifyZeroInteractions(service),
    );

    blocTest<RegisterFormCubit, RegisterFormState>(
      'пароль и повтор из пробелов не пустые и уходят в AuthService',
      setUp: () {
        when(
          () => service.register(
            email: 'user@example.com',
            password: '   ',
            confirmPassword: '   ',
          ),
        ).thenAnswer((_) async => const Left(AuthFailure.invalidPassword()));
      },
      build: () => RegisterFormCubit(service),
      seed: () => const RegisterFormState(
        email: 'user@example.com',
        password: '   ',
        confirmPassword: '   ',
      ),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const RegisterFormState(
          email: 'user@example.com',
          password: '   ',
          confirmPassword: '   ',
          isSubmitting: true,
        ),
        const RegisterFormState(
          email: 'user@example.com',
          password: '   ',
          confirmPassword: '   ',
          failure: AuthFailure.invalidPassword(),
        ),
      ],
      verify: (_) {
        verify(
          () => service.register(
            email: 'user@example.com',
            password: '   ',
            confirmPassword: '   ',
          ),
        ).called(1);
      },
    );

    blocTest<RegisterFormCubit, RegisterFormState>(
      'пустой повтор пароля без trim блокирует AuthService',
      build: () => RegisterFormCubit(service),
      seed: () => const RegisterFormState(
        email: 'user@example.com',
        password: 'Secret123!',
      ),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const RegisterFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          confirmPasswordError: 'Повторите пароль',
        ),
      ],
      verify: (_) => verifyZeroInteractions(service),
    );

    blocTest<RegisterFormCubit, RegisterFormState>(
      'повторный submit во время загрузки игнорируется',
      setUp: () {
        when(
          () => service.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
            confirmPassword: any(named: 'confirmPassword'),
          ),
        ).thenAnswer((_) => registerGate.future);
      },
      build: () => RegisterFormCubit(service),
      seed: () => const RegisterFormState(
        email: 'user@example.com',
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      ),
      act: (cubit) async {
        final first = cubit.submit();
        final second = cubit.submit();
        registerGate.complete(Right(_user));
        await first;
        await second;
      },
      expect: () => [
        const RegisterFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
          isSubmitting: true,
        ),
        RegisterFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
          user: _user,
        ),
      ],
      verify: (_) {
        verify(
          () => service.register(
            email: 'user@example.com',
            password: 'Secret123!',
            confirmPassword: 'Secret123!',
          ),
        ).called(1);
      },
    );

    blocTest<RegisterFormCubit, RegisterFormState>(
      'Scenario: Успешная регистрация — проброс User',
      setUp: () {
        when(
          () => service.register(
            email: any(named: 'email'),
            password: any(named: 'password'),
            confirmPassword: any(named: 'confirmPassword'),
          ),
        ).thenAnswer((_) async => Right(_user));
      },
      build: () => RegisterFormCubit(service),
      seed: () => const RegisterFormState(
        email: 'user@example.com',
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      ),
      act: (cubit) => cubit.submit(),
      expect: () => [
        const RegisterFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
          isSubmitting: true,
        ),
        RegisterFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
          user: _user,
        ),
      ],
    );

    for (final failure in const <AuthFailure>[
      AuthFailure.invalidEmail(),
      AuthFailure.invalidPassword(),
      AuthFailure.passwordMismatch(),
      AuthFailure.emailAlreadyInUse(),
      AuthFailure.registrationSessionFailure(),
      AuthFailure.databaseFailure(),
    ]) {
      blocTest<RegisterFormCubit, RegisterFormState>(
        'Scenario: Отображение ошибок — проброс $failure',
        setUp: () {
          when(
            () => service.register(
              email: any(named: 'email'),
              password: any(named: 'password'),
              confirmPassword: any(named: 'confirmPassword'),
            ),
          ).thenAnswer((_) async => Left(failure));
        },
        build: () => RegisterFormCubit(service),
        seed: () => const RegisterFormState(
          email: 'user@example.com',
          password: 'Secret123!',
          confirmPassword: 'Secret123!',
        ),
        act: (cubit) => cubit.submit(),
        expect: () => [
          const RegisterFormState(
            email: 'user@example.com',
            password: 'Secret123!',
            confirmPassword: 'Secret123!',
            isSubmitting: true,
          ),
          RegisterFormState(
            email: 'user@example.com',
            password: 'Secret123!',
            confirmPassword: 'Secret123!',
            failure: failure,
          ),
        ],
      );
    }

    test('toString masks password and confirmPassword', () {
      const secret = 'TopSecretPass#42';
      const confirmSecret = 'MismatchSecret#43';
      const initial = RegisterFormState(
        email: 'user@example.com',
        password: secret,
        confirmPassword: confirmSecret,
      );
      final copied = initial.copyWith(isSubmitting: true);

      expect(initial.toString(), isNot(contains(secret)));
      expect(initial.toString(), isNot(contains(confirmSecret)));
      expect(copied.toString(), isNot(contains(secret)));
      expect(copied.toString(), isNot(contains(confirmSecret)));
      expect(copied.toString(), contains('password: ***'));
      expect(copied.toString(), contains('confirmPassword: ***'));
    });
  });
}

final class _MockAuthService extends Mock implements AuthService;
