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
  });

  late _MockBoardDetailService service;
  late _MockBoardsService boardsService;

  setUp(() {
    service = _MockBoardDetailService();
    boardsService = _MockBoardsService();
  });

  group('openspec/specs/kanban/lists.md — Requirement: Пустая доска', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'watchBoard отдаёт доску без колонок',
      setUp: () {
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
      },
      build: () => BoardDetailBloc(service, boardsService),
      act: (bloc) => bloc.add(
        const BoardDetailEvent.started(ownerId: _ownerId, boardId: _boardId),
      ),
      expect: () => [BoardDetailState(isLoading: false, detail: _detail())],
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'boardNotFound из watchBoard поднимает notFound',
      setUp: () {
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => Stream.value(
                const Left<KanbanFailure, BoardDetail>(
                  KanbanFailure.boardNotFound(),
                ),
              ),
            );
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => Stream.value(
                const Left<KanbanFailure, BoardDetail>(
                  KanbanFailure.databaseFailure(),
                ),
              ),
            );
      },
      build: () => BoardDetailBloc(service, boardsService),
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
  });

  group('openspec/specs/kanban/lists.md — Requirement: Создание', () {
    blocTest<BoardDetailBloc, BoardDetailState>(
      'Scenario: Первая колонка — успех увеличивает listCreatedNonce',
      setUp: () {
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Сделать',
          ),
        ).thenAnswer((_) async => Right(_column(title: 'Сделать')));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: '   ',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.emptyTitle()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
        when(
          () => service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Сделать',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _listGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
          () => service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Сделать',
          ),
        ).called(1);
        verifyNever(
          () => service.createList(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Лишнее',
          ),
        );
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'listFailureCleared очищает ошибку колонки и не эмитит при null',
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'Позвонить',
            description: '',
          ),
        ).thenAnswer((_) async => Right(_card(title: 'Позвонить')));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
        when(
          () => service.createCard(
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'Позвонить',
            description: '',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.createCard(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: any(named: 'listId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) => _cardGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
          () => service.createCard(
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) => Stream.value(Right(_detail())));
        when(
          () => boardsService.renameBoard(
            ownerId: _ownerId,
            boardId: _boardId,
            title: 'Дом',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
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
      build: () => BoardDetailBloc(service, boardsService),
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => boardsService.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'В работе',
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
            title: 'В работе',
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.renameList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: any(named: 'listId'),
            title: any(named: 'title'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
          () => service.renameList(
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.listNotFound()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: any(named: 'listId'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
          () => service.deleteList(
            ownerId: _ownerId,
            boardId: _boardId,
            listId: _listId,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'listDeleteFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.updateCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
            title: 'Позвонить клиенту',
            description: 'До пятницы',
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.updateCard(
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.updateCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: any(named: 'cardId'),
            title: any(named: 'title'),
            description: any(named: 'description'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
          () => service.updateCard(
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
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).thenAnswer((_) async => const Right(unit));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.cardNotFound()));
      },
      build: () => BoardDetailBloc(service, boardsService),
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
        when(() => service.watchBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer(
              (_) => const Stream<Either<KanbanFailure, BoardDetail>>.empty(),
            );
        when(
          () => service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: any(named: 'cardId'),
          ),
        ).thenAnswer((_) => _unitGate.future);
      },
      build: () => BoardDetailBloc(service, boardsService),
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
          () => service.deleteCard(
            ownerId: _ownerId,
            boardId: _boardId,
            cardId: _cardId,
          ),
        ).called(1);
      },
    );

    blocTest<BoardDetailBloc, BoardDetailState>(
      'cardDeleteFailureCleared очищает ошибку и не эмитит при null',
      build: () => BoardDetailBloc(service, boardsService),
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
}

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
