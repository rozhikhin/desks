import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/auth/application/auth_service.dart';
import 'package:desks/features/auth/domain/auth_failure.dart';
import 'package:desks/features/auth/domain/email_address.dart';
import 'package:desks/features/auth/domain/i_auth_repository.dart';
import 'package:desks/features/auth/domain/password.dart';
import 'package:desks/features/auth/domain/user.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:desks/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _userId = '550e8400-e29b-41d4-a716-446655440000';
const _otherUserId = '660e8400-e29b-41d4-a716-446655440001';

final _user = User(
  id: const UniqueId.fromTrustedString(_userId),
  email: EmailAddress.fromTrustedString('user@example.com'),
  createdAt: DateTime.utc(2026, 12, 5, 9),
);

final _otherUser = User(
  id: const UniqueId.fromTrustedString(_otherUserId),
  email: EmailAddress.fromTrustedString('other@example.com'),
  createdAt: DateTime.utc(2026, 12, 5, 10),
);

void main() {
  late _MockAuthService service;
  late StreamController<SessionChange> sessionChanges;
  late Completer<Either<AuthFailure, Unit>> logoutGate;

  setUp(() {
    service = _MockAuthService();
    sessionChanges = StreamController<SessionChange>.broadcast();
    when(() => service.sessionChanges).thenAnswer((_) => sessionChanges.stream);
    logoutGate = Completer<Either<AuthFailure, Unit>>();
  });

  tearDown(() async {
    await sessionChanges.close();
  });

  group('openspec/specs/auth/spec.md — Requirement: Старт и автологин', () {
    test('конструктор не вызывает getCurrentUser', () {
      AuthBloc(service);
      verifyNever(() => service.getCurrentUser());
    });

    blocTest<AuthBloc, AuthState>(
      'Scenario: Сессия жива — Right(Some(user)) -> authenticated',
      setUp: () {
        when(() => service.getCurrentUser())
            .thenAnswer((_) async => Right(Some(_user)));
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      expect: () => [AuthState.authenticated(_user)],
      verify: (_) {
        verify(() => service.getCurrentUser()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Ключа нет — Right(None()) -> unauthenticated',
      setUp: () {
        when(() => service.getCurrentUser())
            .thenAnswer((_) async => const Right(None()));
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Пользователь уже удалён из базы — '
      'Right(None()) -> unauthenticated',
      setUp: () {
        when(() => service.getCurrentUser())
            .thenAnswer((_) async => const Right(None()));
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Secure storage недоступно — '
      'Left(storageReadFailure) -> unauthenticated',
      setUp: () {
        when(
          () => service.getCurrentUser(),
        ).thenAnswer((_) async => const Left(AuthFailure.storageReadFailure()));
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      expect: () => [
        const AuthState.unauthenticated(
          failure: AuthFailure.storageReadFailure(),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Ошибка базы при проверке сессии — '
      'Left(databaseFailure) -> unauthenticated',
      setUp: () {
        when(() => service.getCurrentUser())
            .thenAnswer((_) async => const Left(AuthFailure.databaseFailure()));
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      expect: () => [
        const AuthState.unauthenticated(failure: AuthFailure.databaseFailure()),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Сбой удаления осиротевшего ключа — '
      'Left(storageFailure) -> unauthenticated',
      setUp: () {
        when(() => service.getCurrentUser())
            .thenAnswer((_) async => const Left(AuthFailure.storageFailure()));
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      expect: () => [
        const AuthState.unauthenticated(failure: AuthFailure.storageFailure()),
      ],
    );
  });

  group('openspec/specs/auth/spec.md — Requirement: Вход', () {
    blocTest<AuthBloc, AuthState>(
      'Scenario: Успешный вход — signedIn переводит в authenticated',
      build: () => AuthBloc(service),
      seed: () => const AuthState.unauthenticated(),
      act: (bloc) => bloc.add(AuthEvent.signedIn(_user)),
      expect: () => [AuthState.authenticated(_user)],
      verify: (_) {
        verify(() => service.sessionChanges).called(1);
        verifyNoMoreInteractions(service);
      },
    );
  });

  group('openspec/specs/auth/spec.md — Requirement: Регистрация', () {
    blocTest<AuthBloc, AuthState>(
      'Scenario: Успешная регистрация — signedIn переводит в authenticated',
      build: () => AuthBloc(service),
      seed: () => const AuthState.unauthenticated(),
      act: (bloc) => bloc.add(AuthEvent.signedIn(_user)),
      expect: () => [AuthState.authenticated(_user)],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Пользователь создан, но сессия не сохранена — '
      'registrationSessionFailed',
      build: () => AuthBloc(service),
      seed: () => const AuthState.unauthenticated(),
      act: (bloc) => bloc.add(const AuthEvent.registrationSessionFailed()),
      expect: () => [
        const AuthState.unauthenticated(
          failure: AuthFailure.registrationSessionFailure(),
        ),
      ],
      verify: (_) {
        verify(() => service.sessionChanges).called(1);
        verifyNoMoreInteractions(service);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Пользователь создан, но сессия не сохранена — '
      'failureCleared очищает transient failure',
      build: () => AuthBloc(service),
      seed: () => const AuthState.unauthenticated(
        failure: AuthFailure.registrationSessionFailure(),
      ),
      act: (bloc) => bloc.add(const AuthEvent.failureCleared()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Пользователь создан, но сессия не сохранена — '
      'failureCleared без ошибки не эмитит состояние',
      build: () => AuthBloc(service),
      seed: () => const AuthState.unauthenticated(),
      act: (bloc) => bloc.add(const AuthEvent.failureCleared()),
      expect: () => <AuthState>[],
    );
  });

  group('openspec/specs/auth/spec.md — Requirement: Выход', () {
    blocTest<AuthBloc, AuthState>(
      'Scenario: Нажата кнопка «Выйти» — '
      'isLoggingOut, затем unauthenticated',
      setUp: () {
        when(() => service.logout()).thenAnswer((_) async {
          sessionChanges.add(const SessionChange.unauthenticated());
          return const Right(unit);
        });
      },
      build: () => AuthBloc(service),
      seed: () => AuthState.authenticated(_user),
      act: (bloc) => bloc.add(const AuthEvent.logoutRequested()),
      expect: () => [
        AuthState.authenticated(_user, isLoggingOut: true),
        const AuthState.unauthenticated(),
      ],
      verify: (_) {
        verify(() => service.logout()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Сессию не удалось удалить — '
      'isLoggingOut: true, failure: null, затем storageFailure',
      setUp: () {
        when(() => service.logout())
            .thenAnswer((_) async => const Left(AuthFailure.storageFailure()));
      },
      build: () => AuthBloc(service),
      seed: () => AuthState.authenticated(_user),
      act: (bloc) => bloc.add(const AuthEvent.logoutRequested()),
      expect: () => [
        AuthState.authenticated(_user, isLoggingOut: true),
        AuthState.authenticated(
          _user,
          failure: const AuthFailure.storageFailure(),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Сессию не удалось удалить — '
      'повторный сбой снова доставляет ошибку',
      setUp: () {
        when(() => service.logout())
            .thenAnswer((_) async => const Left(AuthFailure.storageFailure()));
      },
      build: () => AuthBloc(service),
      seed: () => AuthState.authenticated(
        _user,
        failure: const AuthFailure.storageFailure(),
      ),
      act: (bloc) => bloc.add(const AuthEvent.logoutRequested()),
      expect: () => [
        AuthState.authenticated(_user, isLoggingOut: true),
        AuthState.authenticated(
          _user,
          failure: const AuthFailure.storageFailure(),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Сессию не удалось удалить — '
      'повторный logout во время isLoggingOut игнорируется',
      setUp: () {
        when(() => service.logout()).thenAnswer((_) => logoutGate.future);
      },
      build: () => AuthBloc(service),
      seed: () => AuthState.authenticated(_user),
      act: (bloc) async {
        bloc.add(const AuthEvent.logoutRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthEvent.logoutRequested());
        logoutGate.complete(const Left(AuthFailure.storageFailure()));
      },
      expect: () => [
        AuthState.authenticated(_user, isLoggingOut: true),
        AuthState.authenticated(
          _user,
          failure: const AuthFailure.storageFailure(),
        ),
      ],
      verify: (_) {
        verify(() => service.logout()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'Scenario: Сессию не удалось удалить — '
      'failureCleared очищает failure и сохраняет сессию',
      build: () => AuthBloc(service),
      seed: () => AuthState.authenticated(
        _user,
        failure: const AuthFailure.storageFailure(),
      ),
      act: (bloc) => bloc.add(const AuthEvent.failureCleared()),
      expect: () => [AuthState.authenticated(_user)],
      verify: (_) => verifyNever(() => service.logout()),
    );

    blocTest<AuthBloc, AuthState>(
      'Requirement: Выход — logout из unauthenticated игнорируется',
      build: () => AuthBloc(service),
      seed: () => const AuthState.unauthenticated(),
      act: (bloc) => bloc.add(const AuthEvent.logoutRequested()),
      expect: () => <AuthState>[],
      verify: (_) => verifyNever(() => service.logout()),
    );
  });

  group('sessionChanges stream ownership', () {
    blocTest<AuthBloc, AuthState>(
      'реактивно реагирует на sessionChanges: authenticated, '
      'unauthenticated и registrationPersistenceFailed',
      build: () => AuthBloc(service),
      act: (_) async {
        sessionChanges.add(SessionChange.authenticated(_user));
        await Future<void>.delayed(Duration.zero);
        sessionChanges.add(const SessionChange.unauthenticated());
        await Future<void>.delayed(Duration.zero);
        sessionChanges.add(const SessionChange.registrationPersistenceFailed());
      },
      expect: () => [
        AuthState.authenticated(_user),
        const AuthState.unauthenticated(),
        const AuthState.unauthenticated(
          failure: AuthFailure.registrationSessionFailure(),
        ),
      ],
    );

    test('отменяет подписку на sessionChanges при close()', () async {
      final bloc = AuthBloc(service);
      await bloc.close();

      sessionChanges.add(SessionChange.authenticated(_user));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, const AuthState.unknown());
    });

    blocTest<AuthBloc, AuthState>(
      'позднее завершение AuthStarted не перезаписывает новую сессию',
      setUp: () {
        final startedGate = Completer<Either<AuthFailure, Option<User>>>();
        when(() => service.getCurrentUser()).thenAnswer((_) async {
          final result = await startedGate.future;
          return result;
        });
        unawaited(
          Future<void>.delayed(Duration.zero)
              .then((_) {
                sessionChanges.add(SessionChange.authenticated(_user));
                return Future<void>.delayed(Duration.zero);
              })
              .then((_) {
                startedGate.complete(const Right(None()));
              }),
        );
      },
      build: () => AuthBloc(service),
      act: (bloc) => bloc.add(const AuthEvent.started()),
      wait: const Duration(milliseconds: 20),
      expect: () => [AuthState.authenticated(_user)],
    );

    test('реальный AuthService при logoutRequested переводит в unauthenticated '
        'один раз через sessionChanges', () async {
      final repository = _MockAuthRepository();
      when(repository.logout).thenAnswer((_) async => const Right(unit));
      final realService = AuthService(repository);
      final bloc = AuthBloc(realService)..emit(AuthState.authenticated(_user));
      final emitted = <AuthState>[];
      final sub = bloc.stream.listen(emitted.add);
      addTearDown(() async {
        await sub.cancel();
        await bloc.close();
        await realService.dispose();
      });

      bloc.add(const AuthEvent.logoutRequested());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(emitted, [
        AuthState.authenticated(_user, isLoggingOut: true),
        const AuthState.unauthenticated(),
      ]);
      verify(repository.logout).called(1);
    });

    test('ошибка logoutRequested не перезаписывает новую сессию другого '
        'пользователя устаревшим user', () async {
      registerFallbackValue(EmailAddress('other@example.com'));
      registerFallbackValue(Password('Secret123!'));
      final repository = _MockAuthRepository();
      final loginGate = Completer<Either<AuthFailure, User>>();
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => loginGate.future);
      when(repository.logout)
          .thenAnswer((_) async => const Left(AuthFailure.storageFailure()));

      final realService = AuthService(repository);
      final bloc = AuthBloc(realService)..emit(AuthState.authenticated(_user));
      addTearDown(() async {
        await bloc.close();
        await realService.dispose();
      });

      final loginFuture = realService.login(
        email: 'other@example.com',
        password: 'Secret123!',
      );
      bloc.add(const AuthEvent.logoutRequested());
      await Future<void>.delayed(Duration.zero);

      loginGate.complete(Right(_otherUser));
      await loginFuture;
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(bloc.state, AuthState.authenticated(_otherUser));
    });

    blocTest<AuthBloc, AuthState>(
      'ошибка logoutRequested не воскрешает сессию после unauthenticated',
      setUp: () {
        when(() => service.logout()).thenAnswer((_) => logoutGate.future);
      },
      build: () => AuthBloc(service),
      seed: () => AuthState.authenticated(_user),
      act: (bloc) async {
        bloc.add(const AuthEvent.logoutRequested());
        await Future<void>.delayed(Duration.zero);
        sessionChanges.add(const SessionChange.unauthenticated());
        await Future<void>.delayed(Duration.zero);
        logoutGate.complete(const Left(AuthFailure.storageFailure()));
      },
      wait: const Duration(milliseconds: 10),
      expect: () => [
        AuthState.authenticated(_user, isLoggingOut: true),
        const AuthState.unauthenticated(),
      ],
    );
  });
}

final class _MockAuthService extends Mock implements AuthService;

final class _MockAuthRepository extends Mock implements IAuthRepository;
