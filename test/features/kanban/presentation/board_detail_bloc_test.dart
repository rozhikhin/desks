import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/board_detail_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_detail.dart';
import 'package:desks/features/kanban/domain/board_list.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/card_description.dart';
import 'package:desks/features/kanban/domain/card_title.dart';
import 'package:desks/features/kanban/domain/checklist_item.dart';
import 'package:desks/features/kanban/domain/checklist_item_title.dart';
import 'package:desks/features/kanban/domain/kanban_card.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/list_title.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:desks/features/kanban/presentation/bloc/board_detail_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);
const _boardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174000',
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
    registerFallbackValue(0);
  });

  setUp(() {
    _service = _MockBoardDetailService();
  });

  group('openspec/specs/kanban/lists.md — Requirement: Пустая доска', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'watchBoard отдаёт доску без колонок',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => bloc.add(
        const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
      ),
      expect: () => [BoardDetailState(isLoading: false, detail: _detail())],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardNotFound из watchBoard поднимает notFound',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => Stream.value(
                const Left<KanbanFailure, BoardDetail>(
                  KanbanFailure.boardNotFound(),
                ),
              ),
            );
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => bloc.add(
        const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
      ),
      expect: () => [
        const BoardDetailState(
          isLoading: false,
          notFound: true,
          loadFailure: KanbanFailure.boardNotFound(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'databaseFailure из watchBoard остаётся ошибкой загрузки',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => Stream.value(
                const Left<KanbanFailure, BoardDetail>(
                  KanbanFailure.databaseFailure(),
                ),
              ),
            );
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => bloc.add(
        const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
      ),
      expect: () => [
        const BoardDetailState(
          isLoading: false,
          loadFailure: KanbanFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторный started после завершения потока не подписывается снова',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.first;
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
      },
      expect: () => [BoardDetailState(isLoading: false, detail: _detail())],
      verify: (_) {
        verify(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'moveFailureCleared сбрасывает moveFailure и не эмитит при null',
      build: () => BoardDetailBloc(_service),
      seed: () => const BoardDetailState(
        isLoading: false,
        moveFailure: KanbanFailure.databaseFailure(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.moveFailureCleared())
          ..add(const BoardDetailEvent.moveFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardDeletedMarked поднимает boardDeleted и не эмитит повторно',
      build: () => BoardDetailBloc(_service),
      seed: () => const BoardDetailState(isLoading: false),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.boardDeletedMarked())
          ..add(const BoardDetailEvent.boardDeletedMarked());
      },
      expect: () => [
        const BoardDetailState(isLoading: false, boardDeleted: true),
      ],
    );
  });

  group('openspec/specs/kanban/lists.md — Requirement: Перестановка', () {
    const reorderToStart = BoardDetailEvent.orderActionRequested(
      BoardOrderAction.reorderLists(listId: _listC, targetIndex: 0),
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'sequential() — reorderLists и moveCard в одной очереди: '
      'второй вызов ждёт первый и видит новый порядок',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_queuedBoard())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        final gate = Completer<Either<KanbanFailure, Unit>>();
        var moveStarted = false;
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) => gate.future);
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async {
          moveStarted = true;
          return const Right(unit);
        });
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc
            ..add(reorderToStart)
            ..add(
              const BoardDetailEvent.orderActionRequested(
                BoardOrderAction.moveCard(
                  cardId: _cardA,
                  targetListId: _listC,
                  targetIndex: 0,
                ),
              ),
            );
          await Future<void>.delayed(Duration.zero);
          expect(moveStarted, isFalse);
          verify(
            () => _service.reorderLists(
              ownerId: _ownerId,
              boardId: _boardId,
              listId: _listC,
              targetIndex: 0,
            ),
          ).called(1);
          verifyNever(
            () => _service.moveCard(
              ownerId: any(named: 'ownerId'),
              boardId: any(named: 'boardId'),
              cardId: any(named: 'cardId'),
              targetListId: any(named: 'targetListId'),
              targetIndex: any(named: 'targetIndex'),
            ),
          );
          gate.complete(const Right(unit));
          for (var attempt = 0; attempt < 8 && !moveStarted; attempt++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(moveStarted, isTrue);
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!gate.isCompleted) {
            gate.complete(const Right(unit));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _queuedBoard()),
        BoardDetailState(isLoading: false, detail: _queuedReordered()),
        BoardDetailState(isLoading: false, detail: _queuedMoved()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Перенос в начало — оптимистичный порядок и targetIndex 0',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc.add(reorderToStart);
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
      ],
      verify: (_) {
        verify(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'watchBoard до finally подставляет позиции SQLite, '
      'если порядок совпал с оптимистичным',
      setUp: () {
        _boardEvents = StreamController<Either<KanbanFailure, BoardDetail>>();
        _reorderGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => _boardEvents.stream);
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) => _reorderGate.future);
      },
      tearDown: () => _boardEvents.close(),
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_threeLanes()));
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc.add(reorderToStart);
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_threeLanesConfirmed()));
          await Future<void>.delayed(Duration.zero);
          _reorderGate.complete(const Right(unit));
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!_reorderGate.isCompleted) {
            _reorderGate.complete(const Right(unit));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(isLoading: false, detail: _threeLanesConfirmed()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'устаревший watchBoard до finally не затирает оптимистичный порядок',
      setUp: () {
        _boardEvents = StreamController<Either<KanbanFailure, BoardDetail>>();
        _reorderGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => _boardEvents.stream);
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) => _reorderGate.future);
      },
      tearDown: () => _boardEvents.close(),
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_threeLanes()));
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc.add(reorderToStart);
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_threeLanes()));
          await Future<void>.delayed(Duration.zero);
          _reorderGate.complete(const Right(unit));
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!_reorderGate.isCompleted) {
            _reorderGate.complete(const Right(unit));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'параллельное изменение доски во время успешного DnD не отбрасывается',
      setUp: () {
        _boardEvents = StreamController<Either<KanbanFailure, BoardDetail>>();
        _reorderGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => _boardEvents.stream);
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) => _reorderGate.future);
      },
      tearDown: () => _boardEvents.close(),
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_threeLanes()));
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc.add(reorderToStart);
          await Future<void>.delayed(Duration.zero);
          // Concurrent mutation changed topology (e.g., removed listB).
          final concurrent = _threeLanes().copyWith(
            lists: [_threeLanes().lists.last, _threeLanes().lists.first],
          );
          _boardEvents.add(Right(concurrent));
          await Future<void>.delayed(Duration.zero);
          _reorderGate.complete(const Right(unit));
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!_reorderGate.isCompleted) {
            _reorderGate.complete(const Right(unit));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(
          isLoading: false,
          detail: _threeLanes().copyWith(
            lists: [_threeLanes().lists.last, _threeLanes().lists.first],
          ),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'откат неудачного DnD сохраняет параллельное обновление watchBoard',
      setUp: () {
        _boardEvents = StreamController<Either<KanbanFailure, BoardDetail>>();
        _reorderGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => _boardEvents.stream);
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) => _reorderGate.future);
      },
      tearDown: () => _boardEvents.close(),
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_threeLanes()));
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc.add(reorderToStart);
          await Future<void>.delayed(Duration.zero);
          final concurrent = _threeLanes().copyWith(
            lists: [_threeLanes().lists.first, _threeLanes().lists.last],
          );
          _boardEvents.add(Right(concurrent));
          await Future<void>.delayed(Duration.zero);
          _reorderGate.complete(const Left(KanbanFailure.databaseFailure()));
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!_reorderGate.isCompleted) {
            _reorderGate.complete(const Left(KanbanFailure.databaseFailure()));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(
          isLoading: false,
          detail: _threeLanes().copyWith(
            lists: [_threeLanes().lists.first, _threeLanes().lists.last],
          ),
          moveFailure: const KanbanFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'moveFailureCleared после сбоя перестановки очищает '
      'устаревший moveFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc.add(reorderToStart);
        await bloc.stream.firstWhere((state) => state.moveFailure != null);
        bloc.add(const BoardDetailEvent.moveFailureCleared());
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(
          isLoading: false,
          detail: _threeLanes(),
          moveFailure: const KanbanFailure.databaseFailure(),
        ),
        BoardDetailState(isLoading: false, detail: _threeLanes()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Отмена жеста или перенос на прежнее место — '
      'targetIndex == sourceIndex не вызывает reorderLists',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc.add(
          const BoardDetailEvent.orderActionRequested(
            BoardOrderAction.reorderLists(listId: _listA, targetIndex: 0),
          ),
        );
      },
      expect: () => [BoardDetailState(isLoading: false, detail: _threeLanes())],
      verify: (_) {
        verifyNever(
          () => _service.reorderLists(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'колонки нет в state.detail — reorderLists не вызывается',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc.add(
          const BoardDetailEvent.orderActionRequested(
            BoardOrderAction.reorderLists(listId: _missingId, targetIndex: 0),
          ),
        );
      },
      expect: () => [BoardDetailState(isLoading: false, detail: _threeLanes())],
      verify: (_) {
        verifyNever(
          () => _service.reorderLists(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            listId: any(named: 'listId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Отказ записи — databaseFailure откатывает порядок '
      'и сохраняет moveFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc.add(reorderToStart);
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(
          isLoading: false,
          detail: _threeLanes(),
          moveFailure: const KanbanFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторный databaseFailure reorderLists доставляется снова',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
        when(
          () => _service.reorderLists(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listC,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc
          ..add(reorderToStart)
          ..add(reorderToStart);
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _threeLanes()),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(
          isLoading: false,
          detail: _threeLanes(),
          moveFailure: const KanbanFailure.databaseFailure(),
        ),
        BoardDetailState(isLoading: false, detail: _threeLanesReordered()),
        BoardDetailState(
          isLoading: false,
          detail: _threeLanes(),
          moveFailure: const KanbanFailure.databaseFailure(),
        ),
      ],
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Перетаскивание', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'sequential() — два moveCard подряд: второй стартует после первого '
      'и опирается на обновлённый порядок',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_abcBoard())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        final gate = Completer<Either<KanbanFailure, Unit>>();
        var secondStarted = false;
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listA,
            targetIndex: 2,
          ),
        ).thenAnswer((_) => gate.future);
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardB,
            targetListId: _listA,
            targetIndex: 2,
          ),
        ).thenAnswer((_) async {
          secondStarted = true;
          return const Right(unit);
        });
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc
            ..add(
              const BoardDetailEvent.orderActionRequested(
                BoardOrderAction.moveCard(
                  cardId: _cardA,
                  targetListId: _listA,
                  targetIndex: 2,
                ),
              ),
            )
            ..add(
              const BoardDetailEvent.orderActionRequested(
                BoardOrderAction.moveCard(
                  cardId: _cardB,
                  targetListId: _listA,
                  targetIndex: 2,
                ),
              ),
            );
          await Future<void>.delayed(Duration.zero);
          expect(secondStarted, isFalse);
          verify(
            () => _service.moveCard(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardA,
              targetListId: _listA,
              targetIndex: 2,
            ),
          ).called(1);
          verifyNever(
            () => _service.moveCard(
              ownerId: _ownerId,
              boardId: _boardId,
              cardId: _cardB,
              targetListId: _listA,
              targetIndex: 2,
            ),
          );
          gate.complete(const Right(unit));
          for (var attempt = 0; attempt < 8 && !secondStarted; attempt++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(secondStarted, isTrue);
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!gate.isCompleted) {
            gate.complete(const Right(unit));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _abcBoard()),
        BoardDetailState(isLoading: false, detail: _abcMovedAToEnd()),
        BoardDetailState(isLoading: false, detail: _abcMovedBAfterUpdated()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Ниже внутри той же колонки — A между B и C, targetIndex 1',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_abcBoard())));
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listA,
            targetIndex: 1,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await bloc.stream.firstWhere((state) => state.detail != null);
        bloc.add(
          const BoardDetailEvent.orderActionRequested(
            BoardOrderAction.moveCard(
              cardId: _cardA,
              targetListId: _listA,
              targetIndex: 1,
            ),
          ),
        );
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _abcBoard()),
        BoardDetailState(isLoading: false, detail: _abcBetween()),
      ],
      verify: (_) {
        verify(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listA,
            targetIndex: 1,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'watchBoard до finally подставляет позицию и listId из SQLite, '
      'если порядок карточек совпал с оптимистичным',
      setUp: () {
        _boardEvents = StreamController<Either<KanbanFailure, BoardDetail>>();
        _reorderGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => _boardEvents.stream);
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 1,
          ),
        ).thenAnswer((_) => _reorderGate.future);
      },
      tearDown: () => _boardEvents.close(),
      build: () => BoardDetailBloc(_service),
      act: (bloc) async {
        try {
          bloc.add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_splitBoard()));
          await bloc.stream.firstWhere((state) => state.detail != null);
          bloc.add(
            const BoardDetailEvent.orderActionRequested(
              BoardOrderAction.moveCard(
                cardId: _cardA,
                targetListId: _listB,
                targetIndex: 1,
              ),
            ),
          );
          await Future<void>.delayed(Duration.zero);
          _boardEvents.add(Right(_splitConfirmed()));
          await Future<void>.delayed(Duration.zero);
          _reorderGate.complete(const Right(unit));
          await Future<void>.delayed(Duration.zero);
        } finally {
          if (!_reorderGate.isCompleted) {
            _reorderGate.complete(const Right(unit));
          }
        }
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _splitBoard()),
        BoardDetailState(isLoading: false, detail: _splitInserted(1)),
        BoardDetailState(isLoading: false, detail: _splitConfirmed()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: В другую колонку — в середину, targetIndex 1',
      setUp: () {
        _stubSplitMove(1);
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 1,
          ),
        ),
      ),
      expect: () => [
        BoardDetailState(isLoading: false, detail: _splitBoard()),
        BoardDetailState(isLoading: false, detail: _splitInserted(1)),
      ],
      verify: (_) {
        verify(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 1,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: В начало другой колонки — targetIndex 0',
      setUp: () {
        _stubSplitMove(0);
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 0,
          ),
        ),
      ),
      expect: () => [
        BoardDetailState(isLoading: false, detail: _splitBoard()),
        BoardDetailState(isLoading: false, detail: _splitInserted(0)),
      ],
      verify: (_) {
        verify(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 0,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Перенос в пустую колонку — targetIndex 0',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_emptyTargetBoard())));
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 0,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 0,
          ),
        ),
      ),
      expect: () => [
        BoardDetailState(isLoading: false, detail: _emptyTargetBoard()),
        BoardDetailState(isLoading: false, detail: _emptyTargetFilled()),
      ],
      verify: (_) {
        verify(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 0,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Перенос на прежнее место — та же колонка и '
      'targetIndex == sourceIndex, moveCard не вызывается',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_abcBoard())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _cardA,
            targetListId: _listA,
            targetIndex: 0,
          ),
        ),
      ),
      expect: () => [BoardDetailState(isLoading: false, detail: _abcBoard())],
      verify: (_) {
        verifyNever(
          () => _service.moveCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            targetListId: any(named: 'targetListId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'карточки нет в state.detail — moveCard не вызывается',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_abcBoard())));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _missingId,
            targetListId: _listA,
            targetIndex: 1,
          ),
        ),
      ),
      expect: () => [BoardDetailState(isLoading: false, detail: _abcBoard())],
      verify: (_) {
        verifyNever(
          () => _service.moveCard(
            ownerId: any(named: 'ownerId'),
            boardId: any(named: 'boardId'),
            cardId: any(named: 'cardId'),
            targetListId: any(named: 'targetListId'),
            targetIndex: any(named: 'targetIndex'),
          ),
        );
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Сбой транзакции — databaseFailure возвращает карточку '
      'и сохраняет moveFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_abcBoard())));
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listA,
            targetIndex: 1,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _cardA,
            targetListId: _listA,
            targetIndex: 1,
          ),
        ),
      ),
      expect: () => [
        BoardDetailState(isLoading: false, detail: _abcBoard()),
        BoardDetailState(isLoading: false, detail: _abcBetween()),
        BoardDetailState(
          isLoading: false,
          detail: _abcBoard(),
          moveFailure: const KanbanFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Колонка другой доски — listNotFound откатывает карточку '
      'в прежнюю колонку и позицию',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_splitBoard())));
        when(
          () => _service.moveCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 1,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => _openThen(
        bloc,
        const BoardDetailEvent.orderActionRequested(
          BoardOrderAction.moveCard(
            cardId: _cardA,
            targetListId: _listB,
            targetIndex: 1,
          ),
        ),
      ),
      expect: () => [
        BoardDetailState(isLoading: false, detail: _splitBoard()),
        BoardDetailState(isLoading: false, detail: _splitInserted(1)),
        BoardDetailState(
          isLoading: false,
          detail: _splitBoard(),
          moveFailure: const KanbanFailure.listNotFound(),
        ),
      ],
    );
  });

  group('openspec/specs/kanban/cards.md — чек-листы в BoardDetailBloc', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'обновление чек-листа из watchBoard сразу обновляет state.detail',
      setUp: () {
        final initial = _splitBoard();
        final cardWithChecklist = initial.lists.first.cards.single.copyWith(
          checklistItems: [
            ChecklistItem(
              id: _missingId,
              cardId: _cardA,
              title: ChecklistItemTitle.fromTrustedString('Пункт'),
              isCompleted: true,
              position: Position.fromTrustedDouble(1024),
            ),
          ],
        );
        final updated = initial.copyWith(
          lists: [
            initial.lists.first.copyWith(cards: [cardWithChecklist]),
            initial.lists[1],
          ],
        );
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => Stream<Either<KanbanFailure, BoardDetail>>.fromIterable([
                Right(initial),
                Right(updated),
              ]),
            );
      },
      build: () => BoardDetailBloc(_service),
      act: (bloc) => bloc.add(
        const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
      ),
      expect: () => [
        BoardDetailState(isLoading: false, detail: _splitBoard()),
        BoardDetailState(
          isLoading: false,
          detail: _splitBoard().copyWith(
            lists: [
              _splitBoard().lists.first.copyWith(
                cards: [
                  _splitBoard().lists.first.cards.single.copyWith(
                    checklistItems: [
                      ChecklistItem(
                        id: _missingId,
                        cardId: _cardA,
                        title: ChecklistItemTitle.fromTrustedString('Пункт'),
                        isCompleted: true,
                        position: Position.fromTrustedDouble(1024),
                      ),
                    ],
                  ),
                ],
              ),
              _splitBoard().lists[1],
            ],
          ),
        ),
      ],
    );
  });
}

late _MockBoardDetailService _service;
late StreamController<Either<KanbanFailure, BoardDetail>> _boardEvents;
late Completer<Either<KanbanFailure, Unit>> _reorderGate;

Board _board() {
  return Board(
    id: _boardId,
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString('Работа'),
    color: BoardColor.fromTrustedString('#0079BF'),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 5, 12),
  );
}

BoardDetail _detail() {
  return BoardDetail(board: _board(), lists: const []);
}

final class _MockBoardDetailService extends Mock implements BoardDetailService;

const _listA = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174011',
);
const _listB = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174012',
);
const _listC = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174013',
);
const _cardA = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174021',
);
const _cardB = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174022',
);
const _cardC = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174023',
);
const _missingId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174099',
);

BoardListWithCards _lane({
  required UniqueId id,
  required String title,
  required double position,
  List<KanbanCard> cards = const [],
}) {
  return BoardListWithCards(
    list: BoardList(
      id: id,
      boardId: _boardId,
      title: ListTitle.fromTrustedString(title),
      position: Position.fromTrustedDouble(position),
    ),
    cards: cards,
  );
}

KanbanCard _task({
  required UniqueId id,
  required UniqueId listId,
  required String title,
  required double position,
}) {
  return KanbanCard(
    id: id,
    listId: listId,
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(''),
    position: Position.fromTrustedDouble(position),
    createdAt: DateTime.utc(2026, 12, 5, 12),
  );
}

BoardDetail _threeLanes() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(id: _listA, title: 'Первая', position: 1024),
      _lane(id: _listB, title: 'Вторая', position: 2048),
      _lane(id: _listC, title: 'Третья', position: 3072),
    ],
  );
}

BoardDetail _threeLanesReordered() {
  final lists = _threeLanes().lists;
  return _threeLanes().copyWith(lists: [lists[2], lists[0], lists[1]]);
}

BoardDetail _threeLanesConfirmed() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(id: _listC, title: 'Третья', position: 512),
      _lane(id: _listA, title: 'Первая', position: 1024),
      _lane(id: _listB, title: 'Вторая', position: 2048),
    ],
  );
}

BoardDetail _queuedBoard() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(
        id: _listA,
        title: 'A',
        position: 1024,
        cards: [
          _task(id: _cardA, listId: _listA, title: 'Карточка', position: 1024),
        ],
      ),
      _lane(id: _listB, title: 'B', position: 2048),
      _lane(id: _listC, title: 'C', position: 3072),
    ],
  );
}

BoardDetail _queuedReordered() {
  final lists = _queuedBoard().lists;
  return _queuedBoard().copyWith(lists: [lists[2], lists[0], lists[1]]);
}

BoardDetail _queuedMoved() {
  final lists = _queuedBoard().lists;
  final card = lists[0].cards.single.copyWith(listId: _listC);
  return _queuedBoard().copyWith(
    lists: [
      lists[2].copyWith(cards: [card]),
      lists[0].copyWith(cards: const []),
      lists[1],
    ],
  );
}

BoardDetail _abcBoard() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(
        id: _listA,
        title: 'Сделать',
        position: 1024,
        cards: [
          _task(id: _cardA, listId: _listA, title: 'A', position: 1024),
          _task(id: _cardB, listId: _listA, title: 'B', position: 2048),
          _task(id: _cardC, listId: _listA, title: 'C', position: 3072),
        ],
      ),
    ],
  );
}

BoardDetail _abcBetween() {
  final column = _abcBoard().lists.single;
  final cards = column.cards;
  return _abcBoard().copyWith(
    lists: [
      column.copyWith(cards: [cards[1], cards[0], cards[2]]),
    ],
  );
}

BoardDetail _abcMovedAToEnd() {
  final column = _abcBoard().lists.single;
  final cards = column.cards;
  return _abcBoard().copyWith(
    lists: [
      column.copyWith(cards: [cards[1], cards[2], cards[0]]),
    ],
  );
}

BoardDetail _abcMovedBAfterUpdated() {
  final column = _abcMovedAToEnd().lists.single;
  final cards = column.cards;
  return _abcBoard().copyWith(
    lists: [
      _abcBoard().lists.single.copyWith(cards: [cards[1], cards[2], cards[0]]),
    ],
  );
}

BoardDetail _splitBoard() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(
        id: _listA,
        title: 'Первая',
        position: 1024,
        cards: [_task(id: _cardA, listId: _listA, title: 'A', position: 1024)],
      ),
      _lane(
        id: _listB,
        title: 'Вторая',
        position: 2048,
        cards: [
          _task(id: _cardB, listId: _listB, title: 'B', position: 1024),
          _task(id: _cardC, listId: _listB, title: 'C', position: 2048),
        ],
      ),
    ],
  );
}

BoardDetail _splitConfirmed() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(id: _listA, title: 'Первая', position: 1024),
      _lane(
        id: _listB,
        title: 'Вторая',
        position: 2048,
        cards: [
          _task(id: _cardB, listId: _listB, title: 'B', position: 1024),
          _task(id: _cardA, listId: _listB, title: 'A', position: 1536),
          _task(id: _cardC, listId: _listB, title: 'C', position: 2048),
        ],
      ),
    ],
  );
}

BoardDetail _splitInserted(int targetIndex) {
  final lists = _splitBoard().lists;
  final card = lists[0].cards.single.copyWith(listId: _listB);
  final target = [...lists[1].cards]..insert(targetIndex, card);
  return _splitBoard().copyWith(
    lists: [
      lists[0].copyWith(cards: const []),
      lists[1].copyWith(cards: target),
    ],
  );
}

BoardDetail _emptyTargetBoard() {
  return BoardDetail(
    board: _board(),
    lists: [
      _lane(
        id: _listA,
        title: 'Первая',
        position: 1024,
        cards: [_task(id: _cardA, listId: _listA, title: 'A', position: 1024)],
      ),
      _lane(id: _listB, title: 'Пустая', position: 2048),
    ],
  );
}

BoardDetail _emptyTargetFilled() {
  final lists = _emptyTargetBoard().lists;
  return _emptyTargetBoard().copyWith(
    lists: [
      lists[0].copyWith(cards: const []),
      lists[1].copyWith(
        cards: [lists[0].cards.single.copyWith(listId: _listB)],
      ),
    ],
  );
}

Future<void> _openThen(BoardDetailBloc bloc, BoardDetailEvent event) async {
  bloc.add(
    const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
  );
  await bloc.stream.firstWhere((state) => state.detail != null);
  bloc.add(event);
}

void _stubSplitMove(int targetIndex) {
  when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
      .thenAnswer((_) => Stream.value(Right(_splitBoard())));
  when(
    () => _service.moveCard(
      ownerId: _ownerId,
      boardId: _boardId,
      cardId: _cardA,
      targetListId: _listB,
      targetIndex: targetIndex,
    ),
  ).thenAnswer((_) async => const Right(unit));
}
