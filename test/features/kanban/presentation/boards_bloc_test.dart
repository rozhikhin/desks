import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_bloc.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_event.dart';
import 'package:desks/features/kanban/presentation/bloc/boards_state.dart';
import 'package:desks/features/settings/application/user_preferences_service.dart';
import 'package:desks/features/settings/domain/settings_failure.dart';
import 'package:desks/features/settings/domain/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
  });

  late _MockBoardsService service;
  late _MockUserPreferencesService preferencesService;

  setUp(() {
    service = _MockBoardsService();
    preferencesService = _MockUserPreferencesService();
    when(() => preferencesService.watchPreferences(any()))
        .thenAnswer((_) => Stream.value(const Right(UserPreferences.defaults)));
  });

  group('openspec/specs/kanban/boards.md — Requirement: Список досок', () {
    blocTest<BoardsBloc, BoardsState>(
      'watchBoards отдаёт доски в порядке потока',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => Stream.value(Right([_board('Новая'), _board('Старая')])),
        );
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) => bloc.add(const BoardsEvent.started(_ownerId)),
      expect: () => [
        BoardsState(
          isLoading: false,
          boards: [_board('Новая'), _board('Старая')],
        ),
      ],
      verify: (_) {
        verify(() => service.watchBoards(_ownerId)).called(1);
      },
    );

    blocTest<BoardsBloc, BoardsState>(
      'повторный started после завершения потока не подписывается снова',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => Stream.value(const Right<KanbanFailure, List<Board>>([])),
        );
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) async {
        bloc.add(const BoardsEvent.started(_ownerId));
        await bloc.stream.first;
        bloc.add(const BoardsEvent.started(_ownerId));
      },
      expect: () => [const BoardsState(isLoading: false)],
      verify: (_) {
        verify(() => service.watchBoards(_ownerId)).called(1);
      },
    );

    blocTest<BoardsBloc, BoardsState>(
      'Scenario: Пустой список — Right([]) снимает загрузку',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => Stream.value(const Right<KanbanFailure, List<Board>>([])),
        );
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) => bloc.add(const BoardsEvent.started(_ownerId)),
      expect: () => [const BoardsState(isLoading: false)],
    );

    blocTest<BoardsBloc, BoardsState>(
      'databaseFailure из watchBoards сохраняется для экрана',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => Stream.value(
            const Left<KanbanFailure, List<Board>>(
              KanbanFailure.databaseFailure(),
            ),
          ),
        );
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) => bloc.add(const BoardsEvent.started(_ownerId)),
      expect: () => [
        const BoardsState(
          isLoading: false,
          loadFailure: KanbanFailure.databaseFailure(),
        ),
      ],
    );
  });

  group(
    'openspec/specs/kanban/boards.md — Requirement: Перестановка досок',
    () {
      blocTest<BoardsBloc, BoardsState>(
        'Scenario: Перенос доски в начало сетки — оптимистично обновляет и '
        'вызывает reorderBoards',
        setUp: () {
          when(() => service.watchBoards(_ownerId)).thenAnswer(
            (_) => Stream.value(
              Right([
                _board('A', id: _boardA, position: 1024),
                _board('B', id: _boardB, position: 2048),
                _board('C', id: _boardC, position: 3072),
              ]),
            ),
          );
          when(
            () => service.reorderBoards(
              ownerId: _ownerId,
              boardId: _boardC,
              targetIndex: 0,
            ),
          ).thenAnswer((_) async => const Right(unit));
        },
        build: () => BoardsBloc(service, preferencesService),
        act: (bloc) async {
          bloc.add(const BoardsEvent.started(_ownerId));
          await bloc.stream.first;
          bloc.add(
            const BoardsEvent.reorderRequested(
              boardId: _boardC,
              targetIndex: 0,
            ),
          );
        },
        expect: () => [
          BoardsState(
            isLoading: false,
            boards: [
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
              _board('C', id: _boardC, position: 3072),
            ],
          ),
          BoardsState(
            isLoading: false,
            boards: [
              _board('C', id: _boardC, position: 3072),
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ],
          ),
        ],
        verify: (_) {
          verify(
            () => service.reorderBoards(
              ownerId: _ownerId,
              boardId: _boardC,
              targetIndex: 0,
            ),
          ).called(1);
        },
      );

      blocTest<BoardsBloc, BoardsState>(
        'sequential(): вторая перестановка ждёт завершения первой и использует '
        'обновлённый порядок',
        setUp: () {
          final firstGate = Completer<Either<KanbanFailure, Unit>>();
          when(() => service.watchBoards(_ownerId)).thenAnswer(
            (_) => Stream.value(
              Right([
                _board('A', id: _boardA, position: 1024),
                _board('B', id: _boardB, position: 2048),
                _board('C', id: _boardC, position: 3072),
              ]),
            ),
          );
          when(
            () => service.reorderBoards(
              ownerId: _ownerId,
              boardId: _boardC,
              targetIndex: 0,
            ),
          ).thenAnswer((_) => firstGate.future);
          when(
            () => service.reorderBoards(
              ownerId: _ownerId,
              boardId: _boardB,
              targetIndex: 0,
            ),
          ).thenAnswer((_) async => const Right(unit));
          Future<void>.delayed(const Duration(milliseconds: 20), () {
            firstGate.complete(const Right(unit));
          });
        },
        build: () => BoardsBloc(service, preferencesService),
        act: (bloc) async {
          bloc.add(const BoardsEvent.started(_ownerId));
          await bloc.stream.first;
          bloc
            ..add(
              const BoardsEvent.reorderRequested(
                boardId: _boardC,
                targetIndex: 0,
              ),
            )
            ..add(
              const BoardsEvent.reorderRequested(
                boardId: _boardB,
                targetIndex: 0,
              ),
            );
          await Future<void>.delayed(const Duration(milliseconds: 60));
        },
        expect: () => [
          BoardsState(
            isLoading: false,
            boards: [
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
              _board('C', id: _boardC, position: 3072),
            ],
          ),
          BoardsState(
            isLoading: false,
            boards: [
              _board('C', id: _boardC, position: 3072),
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ],
          ),
          BoardsState(
            isLoading: false,
            boards: [
              _board('B', id: _boardB, position: 2048),
              _board('C', id: _boardC, position: 3072),
              _board('A', id: _boardA, position: 1024),
            ],
          ),
        ],
      );

      blocTest<BoardsBloc, BoardsState>(
        'Scenario: Отказ записи при перестановке доски — откатывает порядок и '
        'ставит databaseFailure, затем очищается через reorderFailureCleared',
        setUp: () {
          when(() => service.watchBoards(_ownerId)).thenAnswer(
            (_) => Stream.value(
              Right([
                _board('A', id: _boardA, position: 1024),
                _board('B', id: _boardB, position: 2048),
              ]),
            ),
          );
          when(
            () => service.reorderBoards(
              ownerId: _ownerId,
              boardId: _boardB,
              targetIndex: 0,
            ),
          ).thenAnswer(
            (_) async => const Left(KanbanFailure.databaseFailure()),
          );
        },
        build: () => BoardsBloc(service, preferencesService),
        act: (bloc) async {
          bloc.add(const BoardsEvent.started(_ownerId));
          await bloc.stream.first;
          bloc.add(
            const BoardsEvent.reorderRequested(
              boardId: _boardB,
              targetIndex: 0,
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 20));
          bloc.add(const BoardsEvent.reorderFailureCleared());
        },
        expect: () => [
          BoardsState(
            isLoading: false,
            boards: [
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ],
          ),
          BoardsState(
            isLoading: false,
            boards: [
              _board('B', id: _boardB, position: 2048),
              _board('A', id: _boardA, position: 1024),
            ],
          ),
          BoardsState(
            isLoading: false,
            boards: [
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ],
            reorderFailure: const KanbanFailure.databaseFailure(),
          ),
          BoardsState(
            isLoading: false,
            boards: [
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ],
          ),
        ],
      );

      blocTest<BoardsBloc, BoardsState>(
        'Scenario: Перенос на прежнее место — no-op без вызова reorderBoards',
        setUp: () {
          when(() => service.watchBoards(_ownerId)).thenAnswer(
            (_) => Stream.value(
              Right([
                _board('A', id: _boardA, position: 1024),
                _board('B', id: _boardB, position: 2048),
              ]),
            ),
          );
        },
        build: () => BoardsBloc(service, preferencesService),
        act: (bloc) async {
          bloc.add(const BoardsEvent.started(_ownerId));
          await bloc.stream.first;
          bloc.add(
            const BoardsEvent.reorderRequested(
              boardId: _boardA,
              targetIndex: 0,
            ),
          );
        },
        expect: () => [
          BoardsState(
            isLoading: false,
            boards: [
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ],
          ),
        ],
        verify: (_) {
          verifyNever(
            () => service.reorderBoards(
              ownerId: any(named: 'ownerId'),
              boardId: any(named: 'boardId'),
              targetIndex: any(named: 'targetIndex'),
            ),
          );
        },
      );
    },
  );

  group('openspec/specs/kanban/boards.md — Виртуальная доска «Сегодня»', () {
    blocTest<BoardsBloc, BoardsState>(
      'реактивно обновляет showTodayBoard из watchPreferences',
      setUp: () {
        when(() => service.watchBoards(_ownerId))
            .thenAnswer((_) => Stream.value(Right([_board('A', id: _boardA)])));
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) => Stream.fromIterable([
            const Right(UserPreferences.defaults),
            const Right(UserPreferences(showTodayBoard: true)),
          ]),
        );
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) => bloc.add(const BoardsEvent.started(_ownerId)),
      expect: () => [
        BoardsState(isLoading: false, boards: [_board('A', id: _boardA)]),
        BoardsState(
          isLoading: false,
          boards: [_board('A', id: _boardA)],
          showTodayBoard: true,
        ),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'ошибка watchPreferences выставляет preferencesFailure, не блокирует '
      'загрузку досок и очищается при восстановлении',
      setUp: () {
        when(() => service.watchBoards(_ownerId))
            .thenAnswer((_) => Stream.value(Right([_board('A', id: _boardA)])));
        when(() => preferencesService.watchPreferences(_ownerId)).thenAnswer(
          (_) => Stream.fromIterable([
            const Left(SettingsFailure.databaseFailure()),
            const Right(UserPreferences(showTodayBoard: true)),
          ]),
        );
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) => bloc.add(const BoardsEvent.started(_ownerId)),
      expect: () => [
        BoardsState(
          isLoading: false,
          boards: [_board('A', id: _boardA)],
          preferencesFailure: const SettingsFailure.databaseFailure(),
        ),
        BoardsState(
          isLoading: false,
          boards: [_board('A', id: _boardA)],
          showTodayBoard: true,
        ),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'переключение showTodayBoard после перестановки сохраняет новый порядок',
      setUp: () {
        final boardsCtrl =
            StreamController<Either<KanbanFailure, List<Board>>>.broadcast();
        final prefsCtrl =
            StreamController<
              Either<SettingsFailure, UserPreferences>
            >.broadcast();
        final reorderGate = Completer<Either<KanbanFailure, Unit>>();

        when(() => service.watchBoards(_ownerId))
            .thenAnswer((_) => boardsCtrl.stream);
        when(() => preferencesService.watchPreferences(_ownerId))
            .thenAnswer((_) => prefsCtrl.stream);
        when(
          () => service.reorderBoards(
            ownerId: _ownerId,
            boardId: _boardB,
            targetIndex: 0,
          ),
        ).thenAnswer((_) => reorderGate.future);

        Future<void>.delayed(Duration.zero, () async {
          boardsCtrl.add(
            Right([
              _board('A', id: _boardA, position: 1024),
              _board('B', id: _boardB, position: 2048),
            ]),
          );
          prefsCtrl.add(const Right(UserPreferences.defaults));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          // Drift emits the updated order while reorderBoards is in flight.
          boardsCtrl.add(
            Right([
              _board('B', id: _boardB, position: 512),
              _board('A', id: _boardA, position: 1024),
            ]),
          );
          await Future<void>.delayed(const Duration(milliseconds: 10));
          reorderGate.complete(const Right(unit));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          prefsCtrl.add(const Right(UserPreferences(showTodayBoard: true)));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await boardsCtrl.close();
          await prefsCtrl.close();
        });
      },
      build: () => BoardsBloc(service, preferencesService),
      act: (bloc) async {
        bloc.add(const BoardsEvent.started(_ownerId));
        await bloc.stream.first;
        bloc.add(
          const BoardsEvent.reorderRequested(boardId: _boardB, targetIndex: 0),
        );
        await Future<void>.delayed(const Duration(milliseconds: 80));
      },
      expect: () => [
        BoardsState(
          isLoading: false,
          boards: [
            _board('A', id: _boardA, position: 1024),
            _board('B', id: _boardB, position: 2048),
          ],
        ),
        BoardsState(
          isLoading: false,
          boards: [
            _board('B', id: _boardB, position: 2048),
            _board('A', id: _boardA, position: 1024),
          ],
        ),
        BoardsState(
          isLoading: false,
          boards: [
            _board('B', id: _boardB, position: 512),
            _board('A', id: _boardA, position: 1024),
          ],
        ),
        BoardsState(
          isLoading: false,
          boards: [
            _board('B', id: _boardB, position: 512),
            _board('A', id: _boardA, position: 1024),
          ],
          showTodayBoard: true,
        ),
      ],
    );
  });
}

const _boardA = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174010',
);
const _boardB = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174011',
);
const _boardC = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174012',
);

Board _board(
  String title, {
  UniqueId? id,
  String colorHex = '#0079BF',
  double position = 1024,
}) {
  return Board(
    id:
        id ??
        UniqueId.fromTrustedString(
          title == 'Новая'
              ? '123e4567-e89b-42d3-a456-426614174010'
              : '123e4567-e89b-42d3-a456-426614174011',
        ),
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString(title),
    color: BoardColor.fromTrustedString(colorHex),
    position: Position.fromTrustedDouble(position),
    createdAt: title == 'Старая'
        ? DateTime.utc(2026, 12, 5, 8)
        : DateTime.utc(2026, 12, 5, 12),
  );
}

final class _MockBoardsService extends Mock implements BoardsService;

final class _MockUserPreferencesService extends Mock
    implements UserPreferencesService;
