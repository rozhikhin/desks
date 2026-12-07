import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trello_clone/core/domain/unique_id.dart';
import 'package:trello_clone/features/kanban/application/board_detail_service.dart';
import 'package:trello_clone/features/kanban/application/boards_service.dart';
import 'package:trello_clone/features/kanban/domain/board.dart';
import 'package:trello_clone/features/kanban/domain/board_color.dart';
import 'package:trello_clone/features/kanban/domain/board_detail.dart';
import 'package:trello_clone/features/kanban/domain/board_list.dart';
import 'package:trello_clone/features/kanban/domain/board_title.dart';
import 'package:trello_clone/features/kanban/domain/card_description.dart';
import 'package:trello_clone/features/kanban/domain/card_title.dart';
import 'package:trello_clone/features/kanban/domain/kanban_card.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';
import 'package:trello_clone/features/kanban/domain/list_title.dart';
import 'package:trello_clone/features/kanban/domain/position.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_bloc.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_event.dart';
import 'package:trello_clone/features/kanban/presentation/bloc/board_detail_state.dart';

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);
const _boardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174000',
);
const _listId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174001',
);
const _cardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174002',
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UniqueId.fromTrustedString('00000000-0000-4000-8000-000000000000'),
    );
    registerFallbackValue(0);
  });

  late _MockBoardsService boardsService;

  setUp(() {
    _service = _MockBoardDetailService();
    boardsService = _MockBoardsService();
  });

  group('openspec/specs/kanban/lists.md — Requirement: Пустая доска', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'watchBoard отдаёт доску без колонок',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
      },
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Первая колонка — успех увеличивает listCreatedNonce',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Сделать',
          ),
        ).thenAnswer((_) async => Right(_column(title: 'Сделать')));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.createListRequested(title: 'Сделать'));
      },
      expect: () => [
        const BoardDetailState(isSubmittingList: true),
        const BoardDetailState(listCreatedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'пустое название — listFailure, notFound не поднимается',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: '   ',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.createListRequested(title: '   '));
      },
      expect: () => [
        const BoardDetailState(isSubmittingList: true),
        const BoardDetailState(listFailure: KanbanFailure.emptyTitle()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardNotFound из createList остаётся ошибкой диалога',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
        when(
          () => _service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Сделать',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BoardDetailEvent.createListRequested(title: 'Сделать'));
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _detail()),
        BoardDetailState(
          isLoading: false,
          detail: _detail(),
          isSubmittingList: true,
        ),
        BoardDetailState(
          isLoading: false,
          detail: _detail(),
          listFailure: const KanbanFailure.boardNotFound(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное создание колонки во время запроса игнорируется',
      setUp: () {
        _listGate = Completer<Either<KanbanFailure, BoardList>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _listGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.createListRequested(title: 'Сделать'))
          ..add(const BoardDetailEvent.createListRequested(title: 'Лишнее'));
        await Future<void>.delayed(Duration.zero);
        _listGate.complete(Right(_column(title: 'Сделать')));
      },
      expect: () => [
        const BoardDetailState(isSubmittingList: true),
        const BoardDetailState(listCreatedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => _service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Сделать',
          ),
        ).called(1);
        verifyNever(
          () => _service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Лишнее',
          ),
        );
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'listFailureCleared очищает ошибку колонки и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        listFailure: KanbanFailure.emptyTitle(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.listFailureCleared())
          ..add(const BoardDetailEvent.listFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Создание', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Первая карточка колонки — успех увеличивает cardCreatedNonce',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'Позвонить',
            description: '',
          ),
        ).thenAnswer((_) async => Right(_card(title: 'Позвонить')));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.createCardRequested(
              listId: _listId,
              title: 'Позвонить',
              description: '',
            ),
          );
      },
      expect: () => [
        const BoardDetailState(isSubmittingCard: true),
        const BoardDetailState(cardCreatedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Длинное описание — cardFailure, колонка не теряется',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
        when(
          () => _service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'Позвонить',
            description: any(named: 'description'),
          ),
        ).thenAnswer(
          (_) async => const Left(KanbanFailure.descriptionTooLong()),
        );
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          BoardDetailEvent.createCardRequested(
            listId: _listId,
            title: 'Позвонить',
            description: 'а' * 2001,
          ),
        );
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _detail()),
        BoardDetailState(
          isLoading: false,
          detail: _detail(),
          isSubmittingCard: true,
        ),
        BoardDetailState(
          isLoading: false,
          detail: _detail(),
          cardFailure: const KanbanFailure.descriptionTooLong(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'listNotFound из createCard остаётся ошибкой диалога',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'Позвонить',
            description: '',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.createCardRequested(
              listId: _listId,
              title: 'Позвонить',
              description: '',
            ),
          );
      },
      expect: () => [
        const BoardDetailState(isSubmittingCard: true),
        const BoardDetailState(cardFailure: KanbanFailure.listNotFound()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное создание карточки во время запроса игнорируется',
      setUp: () {
        _cardGate = Completer<Either<KanbanFailure, KanbanCard>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: any(named: 'listId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) => _cardGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.createCardRequested(
              listId: _listId,
              title: 'Позвонить',
              description: '',
            ),
          )
          ..add(
            const BoardDetailEvent.createCardRequested(
              listId: _listId,
              title: 'Ещё',
              description: 'текст',
            ),
          );
        await Future<void>.delayed(Duration.zero);
        _cardGate.complete(Right(_card(title: 'Позвонить')));
      },
      expect: () => [
        const BoardDetailState(isSubmittingCard: true),
        const BoardDetailState(cardCreatedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => _service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'Позвонить',
            description: '',
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'cardFailureCleared очищает ошибку карточки и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        cardFailure: KanbanFailure.descriptionTooLong(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.cardFailureCleared())
          ..add(const BoardDetailEvent.cardFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Переименование', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Успешное переименование — boardRenamedNonce растёт',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Дом',
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.renameBoardRequested(title: 'Дом'));
      },
      expect: () => [
        const BoardDetailState(isRenamingBoard: true),
        const BoardDetailState(boardRenamedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardNotFound из renameBoard остаётся в boardRenameFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
        when(
          () => boardsService.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Дом',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc.add(
          const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BoardDetailEvent.renameBoardRequested(title: 'Дом'));
      },
      expect: () => [
        BoardDetailState(isLoading: false, detail: _detail()),
        BoardDetailState(
          isLoading: false,
          detail: _detail(),
          isRenamingBoard: true,
        ),
        BoardDetailState(
          isLoading: false,
          detail: _detail(),
          boardRenameFailure: const KanbanFailure.boardNotFound(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное переименование доски во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.renameBoardRequested(title: 'Дом'))
          ..add(const BoardDetailEvent.renameBoardRequested(title: 'Лишнее'));
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardDetailState(isRenamingBoard: true),
        const BoardDetailState(boardRenamedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => boardsService.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Дом',
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardRenameFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        boardRenameFailure: KanbanFailure.emptyTitle(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.boardRenameFailureCleared())
          ..add(const BoardDetailEvent.boardRenameFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Подтверждение — boardDeleted поднимается для перехода на /boards',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteBoardRequested());
      },
      expect: () => [
        const BoardDetailState(isDeletingBoard: true),
        const BoardDetailState(boardDeleted: true),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'ошибка deleteBoard остаётся в boardDeleteFailure без boardDeleted',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteBoardRequested());
      },
      expect: () => [
        const BoardDetailState(isDeletingBoard: true),
        const BoardDetailState(
          boardDeleteFailure: KanbanFailure.databaseFailure(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное удаление доски во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteBoardRequested())
          ..add(const BoardDetailEvent.deleteBoardRequested());
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardDetailState(isDeletingBoard: true),
        const BoardDetailState(boardDeleted: true),
      ],
      verify: (_) {
        verify(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardDeleteFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        boardDeleteFailure: KanbanFailure.databaseFailure(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.boardDeleteFailureCleared())
          ..add(const BoardDetailEvent.boardDeleteFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/lists.md — Requirement: Переименование', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Успешное переименование — listRenamedNonce растёт',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'В работе',
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.renameListRequested(
              listId: _listId,
              title: 'В работе',
            ),
          );
      },
      expect: () => [
        const BoardDetailState(isRenamingList: true),
        const BoardDetailState(listRenamedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Колонка другой доски — listNotFound в listRenameFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'В работе',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.renameListRequested(
              listId: _listId,
              title: 'В работе',
            ),
          );
      },
      expect: () => [
        const BoardDetailState(isRenamingList: true),
        const BoardDetailState(listRenameFailure: KanbanFailure.listNotFound()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное переименование колонки во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: any(named: 'listId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.renameListRequested(
              listId: _listId,
              title: 'В работе',
            ),
          )
          ..add(
            const BoardDetailEvent.renameListRequested(
              listId: _listId,
              title: 'Лишнее',
            ),
          );
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardDetailState(isRenamingList: true),
        const BoardDetailState(listRenamedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => _service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'В работе',
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'listRenameFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        listRenameFailure: KanbanFailure.emptyTitle(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.listRenameFailureCleared())
          ..add(const BoardDetailEvent.listRenameFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/lists.md — Requirement: Удаление', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Подтверждение удаляет карточки — listDeletedNonce растёт',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteListRequested(listId: _listId));
      },
      expect: () => [
        const BoardDetailState(isDeletingList: true),
        const BoardDetailState(listDeletedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'ошибка deleteList сохраняется в listDeleteFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteListRequested(listId: _listId));
      },
      expect: () => [
        const BoardDetailState(isDeletingList: true),
        const BoardDetailState(listDeleteFailure: KanbanFailure.listNotFound()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное удаление колонки во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: any(named: 'listId'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteListRequested(listId: _listId))
          ..add(const BoardDetailEvent.deleteListRequested(listId: _listId));
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardDetailState(isDeletingList: true),
        const BoardDetailState(listDeletedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => _service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'listDeleteFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        listDeleteFailure: KanbanFailure.databaseFailure(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.listDeleteFailureCleared())
          ..add(const BoardDetailEvent.listDeleteFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Редактирование', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Успешное сохранение — cardUpdatedNonce растёт',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.updateCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            title: 'Позвонить клиенту',
            description: 'До пятницы',
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.updateCardRequested(
              cardId: _cardId,
              title: 'Позвонить клиенту',
              description: 'До пятницы',
            ),
          );
      },
      expect: () => [
        const BoardDetailState(isUpdatingCard: true),
        const BoardDetailState(cardUpdatedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Длинное описание — cardUpdateFailure, '
      'диалог остаётся открытым',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.updateCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            title: 'Позвонить',
            description: any(named: 'description'),
          ),
        ).thenAnswer(
          (_) async => const Left(KanbanFailure.descriptionTooLong()),
        );
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            BoardDetailEvent.updateCardRequested(
              cardId: _cardId,
              title: 'Позвонить',
              description: 'а' * 2001,
            ),
          );
      },
      expect: () => [
        const BoardDetailState(isUpdatingCard: true),
        const BoardDetailState(
          cardUpdateFailure: KanbanFailure.descriptionTooLong(),
        ),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное сохранение карточки во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.updateCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(
            const BoardDetailEvent.updateCardRequested(
              cardId: _cardId,
              title: 'Позвонить клиенту',
              description: 'До пятницы',
            ),
          )
          ..add(
            const BoardDetailEvent.updateCardRequested(
              cardId: _cardId,
              title: 'Лишнее',
              description: '',
            ),
          );
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardDetailState(isUpdatingCard: true),
        const BoardDetailState(cardUpdatedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => _service.updateCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            title: 'Позвонить клиенту',
            description: 'До пятницы',
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'cardUpdateFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        cardUpdateFailure: KanbanFailure.cardNotFound(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.cardUpdateFailureCleared())
          ..add(const BoardDetailEvent.cardUpdateFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
    );
  });

  group('openspec/specs/kanban/cards.md — Requirement: Удаление', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Подтверждение — cardDeletedNonce растёт',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteCardRequested(cardId: _cardId));
      },
      expect: () => [
        const BoardDetailState(isDeletingCard: true),
        const BoardDetailState(cardDeletedNonce: 1),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'cardNotFound из deleteCard остаётся в cardDeleteFailure',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.cardNotFound()));
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteCardRequested(cardId: _cardId));
      },
      expect: () => [
        const BoardDetailState(isDeletingCard: true),
        const BoardDetailState(cardDeleteFailure: KanbanFailure.cardNotFound()),
      ],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'повторное удаление карточки во время запроса игнорируется',
      setUp: () {
        _unitGate = Completer<Either<KanbanFailure, Unit>>();
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => _service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: any(named: 'cardId'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(_service, boardsService),
      act: (bloc) async {
        bloc
          ..add(
            const BoardDetailEvent.started(
              ownerId: _ownerId,
              boardId: _boardId,
            ),
          )
          ..add(const BoardDetailEvent.deleteCardRequested(cardId: _cardId))
          ..add(const BoardDetailEvent.deleteCardRequested(cardId: _cardId));
        await Future<void>.delayed(Duration.zero);
        _unitGate.complete(const Right(unit));
      },
      expect: () => [
        const BoardDetailState(isDeletingCard: true),
        const BoardDetailState(cardDeletedNonce: 1),
      ],
      verify: (_) {
        verify(
          () => _service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'cardDeleteFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(_service, boardsService),
      seed: () => const BoardDetailState(
        isLoading: false,
        cardDeleteFailure: KanbanFailure.databaseFailure(),
      ),
      act: (bloc) {
        bloc
          ..add(const BoardDetailEvent.cardDeleteFailureCleared())
          ..add(const BoardDetailEvent.cardDeleteFailureCleared());
      },
      expect: () => [const BoardDetailState(isLoading: false)],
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      'Scenario: Отмена жеста или перенос на прежнее место — '
      'targetIndex == sourceIndex не вызывает reorderLists',
      setUp: () {
        when(() => _service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_threeLanes())));
      },
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
      build: () => BoardDetailBloc(_service, boardsService),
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
}

late _MockBoardDetailService _service;
late StreamController<Either<KanbanFailure, BoardDetail>> _boardEvents;
late Completer<Either<KanbanFailure, Unit>> _reorderGate;
late Completer<Either<KanbanFailure, BoardList>> _listGate;
late Completer<Either<KanbanFailure, KanbanCard>> _cardGate;
late Completer<Either<KanbanFailure, Unit>> _unitGate;

Board _board() {
  return Board(
    id: _boardId,
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString('Работа'),
    color: BoardColor.fromTrustedString('#0079BF'),
    createdAt: DateTime.utc(2026, 12, 5, 12),
  );
}

BoardDetail _detail() {
  return BoardDetail(board: _board(), lists: const []);
}

BoardList _column({required String title}) {
  return BoardList(
    id: _listId,
    boardId: _boardId,
    title: ListTitle.fromTrustedString(title),
    position: Position.fromTrustedDouble(1024),
  );
}

KanbanCard _card({required String title}) {
  return KanbanCard(
    id: const UniqueId.fromTrustedString(
      '123e4567-e89b-42d3-a456-426614174002',
    ),
    listId: _listId,
    title: CardTitle.fromTrustedString(title),
    description: CardDescription.fromTrustedString(''),
    position: Position.fromTrustedDouble(1024),
    createdAt: DateTime.utc(2026, 12, 5, 12, 1),
  );
}

final class _MockBoardDetailService extends Mock implements BoardDetailService;

final class _MockBoardsService extends Mock implements BoardsService;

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
