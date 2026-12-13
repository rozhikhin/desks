import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/boards_service.dart';
import 'package:desks/features/kanban/domain/board.dart';
import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/board_title.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/position.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

const _ownerId = UniqueId.fromTrustedString(
  '550e8400-e29b-41d4-a716-446655440000',
);

void main() {
  late _MockKanbanRepository repository;
  late BoardsService service;

  setUpAll(() {
    registerFallbackValue(BoardTitle.fromTrustedString('fallback'));
    registerFallbackValue(BoardColor.fromTrustedString('#0079BF'));
  });

  setUp(() {
    repository = _MockKanbanRepository();
    service = BoardsService(repository);
  });

  group('openspec/specs/kanban/boards.md — Requirement: Список досок', () {
    test('watchBoards делегирует поток репозитория', () async {
      final boards = [_board(title: 'Работа')];
      final stream = Stream<Either<KanbanFailure, List<Board>>>.value(
        Right(boards),
      );
      when(() => repository.watchBoards(_ownerId)).thenAnswer((_) => stream);

      expect(service.watchBoards(_ownerId), same(stream));

      expect(await stream.first, Right<KanbanFailure, List<Board>>(boards));
      verify(() => repository.watchBoards(_ownerId)).called(1);
      verifyNoMoreInteractions(repository);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Название', () {
    test(
      'Scenario: Пустое название — пробелы, репозиторий не вызывается',
      () async {
        final result = await service.createBoard(
          ownerId: _ownerId,
          title: '   ',
          colorHex: '#FFFFFF',
        );

        expect(
          result,
          const Left<KanbanFailure, Board>(KanbanFailure.emptyTitle()),
        );
        verifyZeroInteractions(repository);
      },
    );

    test('Scenario: Пустое название — пустая строка, '
        'репозиторий не вызывается', () async {
      final result = await service.createBoard(
        ownerId: _ownerId,
        title: '',
        colorHex: '#0079BF',
      );

      expect(
        result,
        const Left<KanbanFailure, Board>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Слишком длинное название — '
        'длиннее 100 после trim, репозиторий не вызывается', () async {
      final result = await service.createBoard(
        ownerId: _ownerId,
        title: '  ${'а' * 101}  ',
        colorHex: '#0079BF',
      );

      expect(
        result,
        const Left<KanbanFailure, Board>(KanbanFailure.titleTooLong()),
      );
      verifyZeroInteractions(repository);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Цвет', () {
    test(
      'Scenario: Цвет вне палитры — #FFFFFF, репозиторий не вызывается',
      () async {
        final result = await service.createBoard(
          ownerId: _ownerId,
          title: 'Работа',
          colorHex: '#FFFFFF',
        );

        expect(
          result,
          const Left<KanbanFailure, Board>(KanbanFailure.invalidColor()),
        );
        verifyZeroInteractions(repository);
      },
    );

    test('Scenario: Цвет вне палитры — нижний регистр, '
        'репозиторий не вызывается', () async {
      final result = await service.createBoard(
        ownerId: _ownerId,
        title: 'Работа',
        colorHex: '#0079bf',
      );

      expect(
        result,
        const Left<KanbanFailure, Board>(KanbanFailure.invalidColor()),
      );
      verifyZeroInteractions(repository);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Создание', () {
    test('Scenario: Успешное создание — «Работа» и «Зелёный»', () async {
      final board = _board(title: 'Работа', colorHex: '#519839');
      when(
        () => repository.createBoard(
          ownerId: _ownerId,
          title: any(named: 'title'),
          color: any(named: 'color'),
        ),
      ).thenAnswer((_) async => Right(board));

      final result = await service.createBoard(
        ownerId: _ownerId,
        title: '  Работа  ',
        colorHex: '#519839',
      );

      expect(result, Right<KanbanFailure, Board>(board));
      final captured = verify(
        () => repository.createBoard(
          ownerId: _ownerId,
          title: captureAny(named: 'title'),
          color: captureAny(named: 'color'),
        ),
      ).captured;
      expect((captured[0] as BoardTitle).getOrCrash(), 'Работа');
      expect((captured[1] as BoardColor).getOrCrash(), '#519839');
      verifyNoMoreInteractions(repository);
    });

    test('название из 100 символов доходит до репозитория', () async {
      final title = 'а' * 100;
      final board = _board(title: title);
      when(
        () => repository.createBoard(
          ownerId: _ownerId,
          title: any(named: 'title'),
          color: any(named: 'color'),
        ),
      ).thenAnswer((_) async => Right(board));

      final result = await service.createBoard(
        ownerId: _ownerId,
        title: title,
        colorHex: '#0079BF',
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => repository.createBoard(
          ownerId: _ownerId,
          title: captureAny(named: 'title'),
          color: captureAny(named: 'color'),
        ),
      ).captured;
      expect((captured[0] as BoardTitle).getOrCrash(), title);
      expect((captured[1] as BoardColor).getOrCrash(), '#0079BF');
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Тексты ошибок', () {
    test('databaseFailure пробрасывается из репозитория', () async {
      when(
        () => repository.createBoard(
          ownerId: _ownerId,
          title: any(named: 'title'),
          color: any(named: 'color'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.createBoard(
        ownerId: _ownerId,
        title: 'Работа',
        colorHex: '#0079BF',
      );

      expect(
        result,
        const Left<KanbanFailure, Board>(KanbanFailure.databaseFailure()),
      );
      verify(
        () => repository.createBoard(
          ownerId: _ownerId,
          title: any(named: 'title'),
          color: any(named: 'color'),
        ),
      ).called(1);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Название', () {
    test('Scenario: Пустое название — переименование, пробелы, '
        'репозиторий не вызывается', () async {
      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '   ',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Пустое название — переименование, пустая строка, '
        'репозиторий не вызывается', () async {
      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.emptyTitle()),
      );
      verifyZeroInteractions(repository);
    });

    test('Scenario: Слишком длинное название — переименование, '
        'репозиторий не вызывается', () async {
      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '  ${'а' * 101}  ',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.titleTooLong()),
      );
      verifyZeroInteractions(repository);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Переименование', () {
    test('Scenario: Успешное переименование — trim делегируется', () async {
      when(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '  Дом  ',
      );

      expect(result, const Right<KanbanFailure, Unit>(unit));
      final captured = verify(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: captureAny(named: 'title'),
        ),
      ).captured;
      expect((captured.single as BoardTitle).getOrCrash(), 'Дом');
      verifyNoMoreInteractions(repository);
    });

    test('название из 100 символов доходит до репозитория', () async {
      final title = 'а' * 100;
      when(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Right(unit));

      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: '  $title  ',
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: captureAny(named: 'title'),
        ),
      ).captured;
      expect((captured.single as BoardTitle).getOrCrash(), title);
    });

    test('boardNotFound пробрасывается из репозитория', () async {
      when(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: 'Дом',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
      verify(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).called(1);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Изменение цвета', () {
    test(
      'Scenario: Успешная смена цвета — валидный цвет делегируется',
      () async {
        when(
          () => repository.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            color: any(named: 'color'),
          ),
        ).thenAnswer((_) async => const Right(unit));

        final result = await service.updateBoardColor(
          ownerId: _ownerId,
          boardId: _boardId,
          colorHex: '#89609E',
        );

        expect(result, const Right<KanbanFailure, Unit>(unit));
        final captured = verify(
          () => repository.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            color: captureAny(named: 'color'),
          ),
        ).captured;
        expect((captured.single as BoardColor).getOrCrash(), '#89609E');
        verifyNoMoreInteractions(repository);
      },
    );

    for (final badColor in const <String>['#FFFFFF', '#0079bf', '']) {
      test(
        'Scenario: Цвет вне палитры ($badColor) — репозиторий не вызывается',
        () async {
          final result = await service.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            colorHex: badColor,
          );

          expect(
            result,
            const Left<KanbanFailure, Unit>(KanbanFailure.invalidColor()),
          );
          verifyZeroInteractions(repository);
        },
      );
    }

    test(
      'boardNotFound и databaseFailure пробрасываются из репозитория',
      () async {
        when(
          () => repository.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            color: any(named: 'color'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

        expect(
          await service.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            colorHex: '#519839',
          ),
          const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
        );

        when(
          () => repository.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            color: any(named: 'color'),
          ),
        ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

        expect(
          await service.updateBoardColor(
            ownerId: _ownerId,
            boardId: _boardId,
            colorHex: '#519839',
          ),
          const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
        );
      },
    );
  });

  group('openspec/specs/kanban/boards.md — Requirement: Удаление', () {
    test(
      'Scenario: Подтверждение — deleteBoard делегирует репозиторию',
      () async {
        when(() => repository.deleteBoard(ownerId: _ownerId, boardId: _boardId))
            .thenAnswer((_) async => const Right(unit));

        final result = await service.deleteBoard(
          ownerId: _ownerId,
          boardId: _boardId,
        );

        expect(result, const Right<KanbanFailure, Unit>(unit));
        verify(
          () => repository.deleteBoard(ownerId: _ownerId, boardId: _boardId),
        ).called(1);
        verifyNoMoreInteractions(repository);
      },
    );

    test('boardNotFound пробрасывается из репозитория', () async {
      when(() => repository.deleteBoard(ownerId: _ownerId, boardId: _boardId))
          .thenAnswer((_) async => const Left(KanbanFailure.boardNotFound()));

      final result = await service.deleteBoard(
        ownerId: _ownerId,
        boardId: _boardId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.boardNotFound()),
      );
      verify(() => repository.deleteBoard(ownerId: _ownerId, boardId: _boardId))
          .called(1);
    });
  });

  group('openspec/specs/kanban/boards.md — Requirement: Тексты ошибок', () {
    test('renameBoard пробрасывает databaseFailure', () async {
      when(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.renameBoard(
        ownerId: _ownerId,
        boardId: _boardId,
        title: 'Дом',
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
      verify(
        () => repository.renameBoard(
          ownerId: _ownerId,
          boardId: _boardId,
          title: any(named: 'title'),
        ),
      ).called(1);
    });

    test('deleteBoard пробрасывает databaseFailure', () async {
      when(() => repository.deleteBoard(ownerId: _ownerId, boardId: _boardId))
          .thenAnswer((_) async => const Left(KanbanFailure.databaseFailure()));

      final result = await service.deleteBoard(
        ownerId: _ownerId,
        boardId: _boardId,
      );

      expect(
        result,
        const Left<KanbanFailure, Unit>(KanbanFailure.databaseFailure()),
      );
      verify(() => repository.deleteBoard(ownerId: _ownerId, boardId: _boardId))
          .called(1);
    });
  });

  group(
    'openspec/specs/kanban/boards.md — Requirement: Перестановка досок',
    () {
      test('reorderBoards делегирует перестановку в репозиторий', () async {
        when(
          () => repository.reorderBoards(
            ownerId: _ownerId,
            boardId: _boardId,
            targetIndex: 2,
          ),
        ).thenAnswer((_) async => const Right(unit));

        final result = await service.reorderBoards(
          ownerId: _ownerId,
          boardId: _boardId,
          targetIndex: 2,
        );

        expect(result, const Right<KanbanFailure, Unit>(unit));
        verify(
          () => repository.reorderBoards(
            ownerId: _ownerId,
            boardId: _boardId,
            targetIndex: 2,
          ),
        ).called(1);
        verifyNoMoreInteractions(repository);
      });

      test(
        'reorderBoards пробрасывает boardNotFound и databaseFailure',
        () async {
          for (final failure in const <KanbanFailure>[
            KanbanFailure.boardNotFound(),
            KanbanFailure.databaseFailure(),
          ]) {
            when(
              () => repository.reorderBoards(
                ownerId: _ownerId,
                boardId: _boardId,
                targetIndex: 0,
              ),
            ).thenAnswer((_) async => Left(failure));

            final result = await service.reorderBoards(
              ownerId: _ownerId,
              boardId: _boardId,
              targetIndex: 0,
            );

            expect(result, Left<KanbanFailure, Unit>(failure));
          }
        },
      );
    },
  );
}

const _boardId = UniqueId.fromTrustedString(
  '123e4567-e89b-42d3-a456-426614174000',
);

Board _board({
  required String title,
  String colorHex = '#0079BF',
  double position = 1024,
}) {
  return Board(
    id: _boardId,
    ownerId: _ownerId,
    title: BoardTitle.fromTrustedString(title),
    color: BoardColor.fromTrustedString(colorHex),
    position: Position.fromTrustedDouble(position),
    createdAt: DateTime.utc(2026, 12, 5, 12),
  );
}

final class _MockKanbanRepository extends Mock implements IKanbanRepository;
