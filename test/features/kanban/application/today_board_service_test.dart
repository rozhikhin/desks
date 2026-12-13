import 'package:desks/core/domain/unique_id.dart';
import 'package:desks/features/kanban/application/today_board_service.dart';
import 'package:desks/features/kanban/domain/i_kanban_repository.dart';
import 'package:desks/features/kanban/domain/kanban_failure.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

final class _MockKanbanRepository extends Mock implements IKanbanRepository;

const _ownerId = UniqueId.fromTrustedString(
  '11111111-1111-4111-8111-111111111111',
);

void main() {
  group('openspec/specs/use_cases.md — TodayBoardService', () {
    test('forwards watchTodayBoard to repository', () async {
      final repository = _MockKanbanRepository();
      final service = TodayBoardService(repository);
      const today = TodayBoard(columns: []);
      when(() => repository.watchTodayBoard(_ownerId))
          .thenAnswer((_) => Stream.value(const Right(today)));

      expect(
        await service.watchTodayBoard(_ownerId).first,
        const Right<KanbanFailure, TodayBoard>(today),
      );
      verify(() => repository.watchTodayBoard(_ownerId)).called(1);
    });
  });
}
