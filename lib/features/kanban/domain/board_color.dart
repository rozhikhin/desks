import 'package:desks/core/domain/value_failure.dart';
import 'package:desks/core/domain/value_object.dart';
import 'package:fpdart/fpdart.dart';

/// Color from the fixed uppercase palette in `openspec/specs/kanban/boards.md`.
///
/// Shared by boards, columns, and cards. Anything outside [palette], including
/// a different case or a missing `#`, is [ValueFailure.invalidValue].
/// [defaultHex] is the create-board dialog default.
final class BoardColor extends ValueObject<String> {
  /// Accepts [input] only when it is one of [palette].
  factory(String input) {
    if (palette.contains(input)) {
      return BoardColor._(Right(input));
    }

    return BoardColor._(Left(ValueFailure.invalidValue(failedValue: input)));
  }

  /// Wraps [value] already read from SQLite, without checking it again.
  factory fromTrustedString(String value) => BoardColor._(Right(value));

  const new _(this.value);

  /// Color selected when the create-board dialog opens.
  static const defaultHex = '#0079BF';

  /// Red palette color used for the system «Сегодня» board.
  static const redHex = '#B04632';

  /// Palette order used by the create-board dialog.
  static const palette = <String>[
    defaultHex,
    '#D29034',
    '#519839',
    redHex,
    '#89609E',
    '#CD5A91',
    '#4BBF6B',
    '#00AECC',
  ];

  @override
  final Either<ValueFailure, String> value;
}
