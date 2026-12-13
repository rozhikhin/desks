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

  setUp(() {
    service = _MockBoardsService();
  });

  group('openspec/specs/kanban/boards.md — Requirement: Список досок', () {
    blocTest<BoardsBloc, BoardsState>(
      'watchBoards отдаёт доски в порядке потока',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => Stream.value(Right([_board('Новая'), _board('Старая')])),
        );
      },
      build: () => BoardsBloc(service),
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
      build: () => BoardsBloc(service),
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
      build: () => BoardsBloc(service),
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
      build: () => BoardsBloc(service),
      act: (bloc) => bloc.add(const BoardsEvent.started(_ownerId)),
      expect: () => [
        const BoardsState(
          isLoading: false,
          loadFailure: KanbanFailure.databaseFailure(),
        ),
      ],
    );
  });
}

Board _board(
  String title, {
  String colorHex = '#0079BF',
  double position = 1024,
}) {
  return Board(
    id: UniqueId.fromTrustedString(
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
