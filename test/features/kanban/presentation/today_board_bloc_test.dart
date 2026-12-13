import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_bloc.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_event.dart';
import 'package:desks/features/kanban/presentation/bloc/today_board_state.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

final class _MockTodayBoardService extends Mock implements TodayBoardService;

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);

final _board = Board(
  id: const UniqueId.fromTrustedString('123e4567-e89b-42d3-a456-426614174010'),
  ownerId: _ownerId,
  title: BoardTitle.fromTrustedString('Работа'),
  color: BoardColor.fromTrustedString('#0079BF'),
  position: Position.fromTrustedDouble(1024),
  createdAt: DateTime.utc(2026, 12, 13),
);

void main() {
  group('openspec/specs/kanban/boards.md — TodayBoardBloc', () {
    late _MockTodayBoardService todayService;
    late _MockUserPreferencesService preferencesService;

    setUp(() {
      todayService = _MockTodayBoardService();
      preferencesService = _MockUserPreferencesService();
    });

    blocTest<TodayBoardBloc, TodayBoardState>(
      'Scenario: Проекция задач «В работе» — отдаёт TodayBoard при включённой '
      'настройке и реактивно обновляется',
      setUp: () {
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) =>
              Stream.value(const Right(UserPreferences(showTodayBoard: true))),
        );
        when(() => todayService.watchTodayBoard(_ownerId)).thenAnswer(
          (_) => Stream.fromIterable([
            const Right(TodayBoard(columns: [])),
            Right(
              TodayBoard(
                columns: [TodayBoardColumn(board: _board, cards: const [])],
              ),
            ),
          ]),
        );
      },
      build: () => TodayBoardBloc(todayService, preferencesService),
      act: (bloc) => bloc.add(const TodayBoardEvent.started(_ownerId)),
      expect: () => [
        const TodayBoardState(isLoading: false, board: TodayBoard(columns: [])),
        TodayBoardState(
          isLoading: false,
          board: TodayBoard(
            columns: [TodayBoardColumn(board: _board, cards: const [])],
          ),
        ),
      ],
    );

    blocTest<TodayBoardBloc, TodayBoardState>(
      'Scenario: Прямой переход на /boards/today при выключенной настройке — '
      'выставляет isDisabled: true',
      setUp: () {
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) => Stream.value(const Right(UserPreferences.defaults)),
        );
        when(() => todayService.watchTodayBoard(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, TodayBoard>>.empty(),
        );
      },
      build: () => TodayBoardBloc(todayService, preferencesService),
      act: (bloc) => bloc.add(const TodayBoardEvent.started(_ownerId)),
      expect: () => [const TodayBoardState(isLoading: false, isDisabled: true)],
    );

    blocTest<TodayBoardBloc, TodayBoardState>(
      'databaseFailure из watchTodayBoard сохраняется при включённой настройке',
      setUp: () {
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) =>
              Stream.value(const Right(UserPreferences(showTodayBoard: true))),
        );
        when(() => todayService.watchTodayBoard(_ownerId)).thenAnswer(
          (_) => Stream.value(const Left(KanbanFailure.databaseFailure())),
        );
      },
      build: () => TodayBoardBloc(todayService, preferencesService),
      act: (bloc) => bloc.add(const TodayBoardEvent.started(_ownerId)),
      expect: () => [
        const TodayBoardState(
          isLoading: false,
          loadFailure: KanbanFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<TodayBoardBloc, TodayBoardState>(
      'ошибка настроек сохраняет isDisabled, выставляет preferencesFailure и '
      'очищается при восстановлении потока',
      setUp: () {
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) => Stream.fromIterable([
            const Left(SettingsFailure.databaseFailure()),
            const Right(UserPreferences(showTodayBoard: true)),
          ]),
        );
        when(
          () => todayService.watchTodayBoard(_ownerId),
        ).thenAnswer((_) => Stream.value(const Right(TodayBoard(columns: []))));
      },
      build: () => TodayBoardBloc(todayService, preferencesService),
      act: (bloc) => bloc.add(const TodayBoardEvent.started(_ownerId)),
      expect: () => [
        const TodayBoardState(
          isLoading: false,
          board: TodayBoard(columns: []),
          preferencesFailure: SettingsFailure.databaseFailure(),
        ),
        const TodayBoardState(isLoading: false, board: TodayBoard(columns: [])),
      ],
    );

    blocTest<TodayBoardBloc, TodayBoardState>(
      'ошибка настроек до загрузки доски сразу снимает загрузку без редиректа',
      setUp: () {
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) => Stream.value(const Left(SettingsFailure.databaseFailure())),
        );
        when(() => todayService.watchTodayBoard(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, TodayBoard>>.empty(),
        );
      },
      build: () => TodayBoardBloc(todayService, preferencesService),
      act: (bloc) => bloc.add(const TodayBoardEvent.started(_ownerId)),
      expect: () => [
        const TodayBoardState(
          isLoading: false,
          preferencesFailure: SettingsFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<TodayBoardBloc, TodayBoardState>(
      'ошибка настроек после загрузки доски не меняет isDisabled и сохраняет '
      'доску',
      setUp: () {
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) => Stream.fromIterable([
            const Right(UserPreferences(showTodayBoard: true)),
            const Left(SettingsFailure.databaseFailure()),
          ]),
        );
        when(() => todayService.watchTodayBoard(_ownerId)).thenAnswer(
          (_) => Stream.value(
            Right(
              TodayBoard(
                columns: [TodayBoardColumn(board: _board, cards: const [])],
              ),
            ),
          ),
        );
      },
      build: () => TodayBoardBloc(todayService, preferencesService),
      act: (bloc) => bloc.add(const TodayBoardEvent.started(_ownerId)),
      expect: () => [
        TodayBoardState(
          isLoading: false,
          board: TodayBoard(
            columns: [TodayBoardColumn(board: _board, cards: const [])],
          ),
        ),
        TodayBoardState(
          isLoading: false,
          board: TodayBoard(
            columns: [TodayBoardColumn(board: _board, cards: const [])],
          ),
          preferencesFailure: const SettingsFailure.databaseFailure(),
        ),
      ],
    );
  });
}
