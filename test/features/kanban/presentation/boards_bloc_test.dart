import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/boards_state.dart';

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);
const _boardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174010',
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

  group('openspec/specs/kanban/boards.md — Requirement: Создание', () {
    blocTest<BoardsBloc, BoardsState>(
      'Scenario: Успешное создание — nonce растёт, отправка завершена',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.createBoard(
            ownerId: _ownerId,
            title: 'Работа',
            colorHex: '#519839',
          ),
        ).thenAnswer((_) async => Right(_board('Работа', colorHex: '#519839')));
      },
      build: () => BoardsBloc(service),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(
            const BoardsEvent.createBoardRequested(
              title: 'Работа',
              colorHex: '#519839',
            ),
          );
      },
      expect: () => [
        const BoardsState(isSubmitting: true),
        const BoardsState(createdNonce: 1),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'Scenario: Пустое название — submitFailure, диалог не закрывается',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.createBoard(
            ownerId: _ownerId,
            title: '   ',
            colorHex: '#0079BF',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
      },
      build: () => BoardsBloc(service),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(
            const BoardsEvent.createBoardRequested(
              title: '   ',
              colorHex: '#0079BF',
            ),
          );
      },
      expect: () => [
        const BoardsState(isSubmitting: true),
        const BoardsState(submitFailure: KanbanFailure.emptyTitle()),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'повторное создание во время запроса игнорируется',
      setUp: () {
        _gate = Completer<Either<KanbanFailure, Board>>();
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.createBoard(
            ownerId: _ownerId,
            title: any(named: 'title'),
            colorHex: any(named: 'colorHex'),
          ),
        ).thenAnswer((_) => _gate.future);
      },
      build: () => BoardsBloc(service),
      act: (bloc) async {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(
            const BoardsEvent.createBoardRequested(
              title: 'Работа',
              colorHex: '#519839',
            ),
          )
          ..add(
            const BoardsEvent.createBoardRequested(
              title: 'Другое',
              colorHex: '#0079BF',
            ),
          );
        await Future<void>.delayed(Duration.zero);
        _gate.complete(Right(_board('Работа', colorHex: '#519839')));
      },
      expect: () => [
        const BoardsState(isSubmitting: true),
        const BoardsState(createdNonce: 1),
      ],
      verify: (_) {
        verify(
          () => service.createBoard(
            ownerId: _ownerId,
            title: 'Работа',
            colorHex: '#519839',
          ),
        ).called(1);
        verifyNever(
          () => service.createBoard(
            ownerId: _ownerId,
            title: 'Другое',
            colorHex: '#0079BF',
          ),
        );
      },
    );

    blocTest<BoardsBloc, BoardsState>(
      'обновление watchBoards не сбрасывает активную отправку',
      setUp: () {
        _boards = StreamController<Either<KanbanFailure, List<Board>>>();
        _gate = Completer<Either<KanbanFailure, Board>>();
        when(() => service.watchBoards(_ownerId))
            .thenAnswer((_) => _boards.stream);
        when(
          () => service.createBoard(
            ownerId: _ownerId,
            title: any(named: 'title'),
            colorHex: any(named: 'colorHex'),
          ),
        ).thenAnswer((_) => _gate.future);
      },
      tearDown: () => _boards.close(),
      build: () => BoardsBloc(service),
      act: (bloc) async {
        bloc.add(const BoardsEvent.started(_ownerId));
        await Future<void>.delayed(Duration.zero);
        _boards.add(const Right<KanbanFailure, List<Board>>([]));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const BoardsEvent.createBoardRequested(
            title: 'Работа',
            colorHex: '#519839',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        _boards.add(Right([_board('Работа', colorHex: '#519839')]));
        await Future<void>.delayed(Duration.zero);
        _gate.complete(const Left(KanbanFailure.emptyTitle()));
      },
      expect: () => [
        const BoardsState(isLoading: false),
        const BoardsState(isLoading: false, isSubmitting: true),
        BoardsState(
          isLoading: false,
          isSubmitting: true,
          boards: [_board('Работа', colorHex: '#519839')],
        ),
        BoardsState(
          isLoading: false,
          boards: [_board('Работа', colorHex: '#519839')],
          submitFailure: const KanbanFailure.emptyTitle(),
        ),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'submitFailureCleared очищает ошибку диалога и не эмитит при null',
      build: () => BoardsBloc(service),
      seed: () => const BoardsState(
        isLoading: false,
        submitFailure: KanbanFailure.emptyTitle(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.submitFailureCleared())
          ..add(const BoardsEvent.submitFailureCleared());
      },
      expect: () => [const BoardsState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Переименование', () {
    blocTest<BoardsBloc, BoardsState>(
      'Scenario: Успешное переименование — renamedNonce растёт',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Дом',
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardsBloc(service),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(
            const BoardsEvent.renameBoardRequested(
              boardId: _boardId,
              title: 'Дом',
            ),
          );
      },
      expect: () => [
        const BoardsState(isRenaming: true),
        const BoardsState(renamedNonce: 1),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'Scenario: Пустое название — renameFailure, диалог не закрывается',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: '   ',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
      },
      build: () => BoardsBloc(service),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(
            const BoardsEvent.renameBoardRequested(
              boardId: _boardId,
              title: '   ',
            ),
          );
      },
      expect: () => [
        const BoardsState(isRenaming: true),
        const BoardsState(renameFailure: KanbanFailure.emptyTitle()),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'повторное переименование во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.renameBoard(
            ownerId: _ownerId,
            boardId: any(named: 'boardId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardsBloc(service),
      act: (bloc) async {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(
            const BoardsEvent.renameBoardRequested(
              boardId: _boardId,
              title: 'Дом',
            ),
          )
          ..add(
            const BoardsEvent.renameBoardRequested(
              boardId: _boardId,
              title: 'Лишнее',
            ),
          );
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardsState(isRenaming: true),
        const BoardsState(renamedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => service.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Дом',
          ),
        ).called(1);
        verifyNever(
          () => service.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Лишнее',
          ),
        );
      },
    );

    blocTest<BoardsBloc, BoardsState>(
      'обновление watchBoards не сбрасывает активное переименование',
      setUp: () {
        _boards = StreamController<Either<KanbanFailure, List<Board>>>();
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => service.watchBoards(_ownerId))
            .thenAnswer((_) => _boards.stream);
        when(
          () => service.renameBoard(
            ownerId: _ownerId,
            boardId: any(named: 'boardId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      tearDown: () => _boards.close(),
      build: () => BoardsBloc(service),
      act: (bloc) async {
        bloc.add(const BoardsEvent.started(_ownerId));
        await Future<void>.delayed(Duration.zero);
        _boards.add(Right([_board('Новая')]));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const BoardsEvent.renameBoardRequested(
            boardId: _boardId,
            title: 'Дом',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        _boards.add(Right([_board('Дом')]));
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Left(KanbanFailure.boardNotFound()));
      },
      expect: () => [
        BoardsState(isLoading: false, boards: [_board('Новая')]),
        BoardsState(
          isLoading: false,
          isRenaming: true,
          boards: [_board('Новая')],
        ),
        BoardsState(
          isLoading: false,
          isRenaming: true,
          boards: [_board('Дом')],
        ),
        BoardsState(
          isLoading: false,
          boards: [_board('Дом')],
          renameFailure: const KanbanFailure.boardNotFound(),
        ),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'renameFailureCleared очищает ошибку переименования и не эмитит при null',
      build: () => BoardsBloc(service),
      seed: () => const BoardsState(
        isLoading: false,
        renameFailure: KanbanFailure.titleTooLong(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.renameFailureCleared())
          ..add(const BoardsEvent.renameFailureCleared());
      },
      expect: () => [const BoardsState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    blocTest<BoardsBloc, BoardsState>(
      'Scenario: Подтверждение — deletedNonce растёт',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(() => service.deleteBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardsBloc(service),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(const BoardsEvent.deleteBoardRequested(boardId: _boardId));
      },
      expect: () => [
        const BoardsState(isDeleting: true),
        const BoardsState(deletedNonce: 1),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'ошибка deleteBoard сохраняется в deleteFailure',
      setUp: () {
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardsBloc(service),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(const BoardsEvent.deleteBoardRequested(boardId: _boardId));
      },
      expect: () => [
        const BoardsState(isDeleting: true),
        const BoardsState(deleteFailure: KanbanFailure.databaseFailure()),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'повторное удаление во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => service.watchBoards(_ownerId)).thenAnswer(
          (_) => const Stream<Either<KanbanFailure, List<Board>>>.empty(),
        );
        when(
          () => service.deleteBoard(
            ownerId: _ownerId,
            boardId: any(named: 'boardId'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardsBloc(service),
      act: (bloc) async {
        bloc
          ..add(const BoardsEvent.started(_ownerId))
          ..add(const BoardsEvent.deleteBoardRequested(boardId: _boardId))
          ..add(const BoardsEvent.deleteBoardRequested(boardId: _boardId));
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardsState(isDeleting: true),
        const BoardsState(deletedNonce: 1),
      ],
      verify: (_) {
        verify(() => service.deleteBoard(ownerId: _ownerId, boardId: _boardId))
            .called(1);
      },
    );

    blocTest<BoardsBloc, BoardsState>(
      'обновление watchBoards не сбрасывает активное удаление',
      setUp: () {
        _boards = StreamController<Either<KanbanFailure, List<Board>>>();
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => service.watchBoards(_ownerId))
            .thenAnswer((_) => _boards.stream);
        when(
          () => service.deleteBoard(
            ownerId: _ownerId,
            boardId: any(named: 'boardId'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      tearDown: () => _boards.close(),
      build: () => BoardsBloc(service),
      act: (bloc) async {
        bloc.add(const BoardsEvent.started(_ownerId));
        await Future<void>.delayed(Duration.zero);
        _boards.add(Right([_board('Новая')]));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BoardsEvent.deleteBoardRequested(boardId: _boardId));
        await Future<void>.delayed(Duration.zero);
        _boards.add(const Right<KanbanFailure, List<Board>>([]));
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Left(KanbanFailure.boardNotFound()));
      },
      expect: () => [
        BoardsState(isLoading: false, boards: [_board('Новая')]),
        BoardsState(
          isLoading: false,
          isDeleting: true,
          boards: [_board('Новая')],
        ),
        const BoardsState(isLoading: false, isDeleting: true),
        const BoardsState(
          isLoading: false,
          deleteFailure: KanbanFailure.boardNotFound(),
        ),
      ],
    );

    blocTest<BoardsBloc, BoardsState>(
      'deleteFailureCleared очищает ошибку удаления и не эмитит при null',
      build: () => BoardsBloc(service),
      seed: () => const BoardsState(
        isLoading: false,
        deleteFailure: KanbanFailure.databaseFailure(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardsEvent.deleteFailureCleared())
          ..add(const BoardsEvent.deleteFailureCleared());
      },
      expect: () => [const BoardsState(isLoading: false)],
    );
  });
}

Completer<Either<KanbanFailure, Board>> _gate =
    Completer<Either<KanbanFailure, Board>>();
Completer<Either<KanbanFailure, Unit>> _unitGate =
    Completer<Either<KanbanFailure, Unit>>();

late StreamController<Either<KanbanFailure, List<Board>>> _boards;

Board _board(String title, {String colorHex = '#0079BF'}) {
  return Board(
    id: UniqueId.fromTrustedString(
      title == 'Новая'
          ? '123e4567-e89b-42d3-a456-426614174010'
          : '123e4567-e89b-42d3-a456-426614174011',
    ),
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString(title),
    color: BoardColor.fromTrustedString(colorHex),
    createdAt: title == 'Старая'
        ? DateTime.utc(2026, 12, 5, 8)
        : DateTime.utc(2026, 12, 5, 12),
  );
}

final class _MockBoardsService extends Mock implements BoardsService;
