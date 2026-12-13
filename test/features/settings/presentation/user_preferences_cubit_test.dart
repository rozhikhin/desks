import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:desks/features/settings/presentation/cubit/user_preferences_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;

const _userId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);

void main() {
  group('openspec/specs/settings/spec.md — UserPreferencesCubit', () {
    late _MockUserPreferencesService service;

    setUp(() {
      service = _MockUserPreferencesService();
    });

    blocTest<UserPreferencesCubit, UserPreferencesState>(
      'Scenario: Настройка «Формировать список Сегодня» по умолчанию выключена',
      setUp: () {
        when(() => service.watchPreferences(_userId)).thenAnswer(
          (_) => Stream.value(const Right(UserPreferences.defaults)),
        );
      },
      build: () =>
          UserPreferencesCubit(preferencesService: service, userId: _userId),
      act: (cubit) => cubit.start(),
      expect: () => [const UserPreferencesState(isLoading: false)],
    );

    blocTest<UserPreferencesCubit, UserPreferencesState>(
      'Scenario: Независимое включение — сохраняет и игнорирует повторный '
      'вызов пока идёт запись',
      setUp: () {
        final gate = Completer<Either<SettingsFailure, Unit>>();
        when(() => service.watchPreferences(_userId)).thenAnswer(
          (_) => Stream.value(const Right(UserPreferences.defaults)),
        );
        when(() => service.setShowTodayBoard(userId: _userId, enabled: true))
            .thenAnswer((_) => gate.future);
        Future<void>.delayed(
          const Duration(milliseconds: 20),
          () => gate.complete(const Right(unit)),
        );
      },
      build: () =>
          UserPreferencesCubit(preferencesService: service, userId: _userId),
      act: (cubit) async {
        cubit.start();
        await cubit.stream.first;
        unawaited(cubit.toggleShowTodayBoard(true));
        unawaited(cubit.toggleShowTodayBoard(false));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      },
      expect: () => [
        const UserPreferencesState(isLoading: false),
        const UserPreferencesState(
          isLoading: false,
          showTodayBoard: true,
          isSaving: true,
        ),
        const UserPreferencesState(isLoading: false, showTodayBoard: true),
      ],
      verify: (_) {
        verify(() => service.setShowTodayBoard(userId: _userId, enabled: true))
            .called(1);
        verifyNever(
          () => service.setShowTodayBoard(userId: _userId, enabled: false),
        );
      },
    );

    blocTest<UserPreferencesCubit, UserPreferencesState>(
      'Scenario: Отказ БД — откатывает переключатель и возвращает '
      'SettingsFailure.databaseFailure',
      setUp: () {
        when(() => service.watchPreferences(_userId)).thenAnswer(
          (_) => Stream.value(const Right(UserPreferences.defaults)),
        );
        when(() => service.setShowTodayBoard(userId: _userId, enabled: true))
            .thenAnswer(
              (_) async => const Left(SettingsFailure.databaseFailure()),
            );
      },
      build: () =>
          UserPreferencesCubit(preferencesService: service, userId: _userId),
      act: (cubit) async {
        cubit.start();
        await cubit.stream.first;
        await cubit.toggleShowTodayBoard(true);
      },
      expect: () => [
        const UserPreferencesState(isLoading: false),
        const UserPreferencesState(
          isLoading: false,
          showTodayBoard: true,
          isSaving: true,
        ),
        const UserPreferencesState(
          isLoading: false,
          failure: SettingsFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<UserPreferencesCubit, UserPreferencesState>(
      'игнорирует события потока со старым значением пока идёт сохранение',
      setUp: () {
        final controller =
            StreamController<Either<SettingsFailure, UserPreferences>>();
        final gate = Completer<Either<SettingsFailure, Unit>>();
        when(() => service.watchPreferences(_userId))
            .thenAnswer((_) => controller.stream);
        when(() => service.setShowTodayBoard(userId: _userId, enabled: true))
            .thenAnswer((_) => gate.future);

        Future<void>.delayed(Duration.zero, () async {
          controller.add(const Right(UserPreferences.defaults));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          // Stale snapshot arrives while isSaving == true.
          controller.add(const Right(UserPreferences.defaults));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          gate.complete(const Right(unit));
          await Future<void>.delayed(const Duration(milliseconds: 10));
          controller.add(const Right(UserPreferences(showTodayBoard: true)));
          await controller.close();
        });
      },
      build: () =>
          UserPreferencesCubit(preferencesService: service, userId: _userId),
      act: (cubit) async {
        cubit.start();
        await cubit.stream.first;
        await cubit.toggleShowTodayBoard(true);
        await Future<void>.delayed(const Duration(milliseconds: 40));
      },
      expect: () => [
        const UserPreferencesState(isLoading: false),
        const UserPreferencesState(
          isLoading: false,
          showTodayBoard: true,
          isSaving: true,
        ),
        const UserPreferencesState(isLoading: false, showTodayBoard: true),
      ],
    );
  });
}
