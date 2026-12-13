import 'package:desks/features/kanban/domain/board_color.dart';
import 'package:desks/features/kanban/domain/today_board.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('openspec/specs/kanban/boards.md — TodayBoardRules', () {
    test('defines fixed title, red color, and case-insensitive Cyrillic '
        'matching for «В работе»', () {
      expect(TodayBoardRules.boardTitle, 'Сегодня');
      expect(TodayBoardRules.boardColorHex, BoardColor.redHex);
      expect(TodayBoardRules.boardColorHex, '#B04632');
      expect(TodayBoardRules.inProgressListTitle, 'В работе');

      expect(TodayBoardRules.isInProgressListTitle('В работе'), isTrue);
      expect(TodayBoardRules.isInProgressListTitle('в работе'), isTrue);
      expect(TodayBoardRules.isInProgressListTitle('В РАБОТЕ'), isTrue);
      expect(TodayBoardRules.isInProgressListTitle('  В Работе  '), isTrue);

      expect(TodayBoardRules.isInProgressListTitle('Сделать'), isFalse);
      expect(
        TodayBoardRules.isInProgressListTitle('В работе сегодня'),
        isFalse,
      );
      expect(TodayBoardRules.isInProgressListTitle(''), isFalse);
      expect(TodayBoardRules.isInProgressListTitle('   '), isFalse);
    });

    test('TodayBoard.isEmpty reflects columns presence', () {
      expect(const TodayBoard(columns: []).isEmpty, isTrue);
    });
  });
}
