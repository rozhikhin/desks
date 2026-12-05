import 'package:flutter/material.dart';
import 'package:trello_clone/features/kanban/domain/kanban_failure.dart';

/// One palette entry from `openspec/specs/kanban/boards.md`.
final class BoardPaletteColor {
  /// [hex] is uppercase with a leading `#`. [label] is the Russian name.
  const new({required this.hex, required this.label, required this.color});

  /// Uppercase `#RRGGBB` stored on the board.
  final String hex;

  /// Russian caption shown on the color chip.
  final String label;

  /// [hex] as a fully opaque [Color].
  final Color color;
}

/// Palette order matches `BoardColor.palette` in `boards.md`.
const List<BoardPaletteColor> boardPalette = <BoardPaletteColor>[
  BoardPaletteColor(hex: '#0079BF', label: 'Синий', color: Color(0xFF0079BF)),
  BoardPaletteColor(
    hex: '#D29034',
    label: 'Оранжевый',
    color: Color(0xFFD29034),
  ),
  BoardPaletteColor(hex: '#519839', label: 'Зелёный', color: Color(0xFF519839)),
  BoardPaletteColor(hex: '#B04632', label: 'Красный', color: Color(0xFFB04632)),
  BoardPaletteColor(
    hex: '#89609E',
    label: 'Фиолетовый',
    color: Color(0xFF89609E),
  ),
  BoardPaletteColor(hex: '#CD5A91', label: 'Розовый', color: Color(0xFFCD5A91)),
  BoardPaletteColor(
    hex: '#4BBF6B',
    label: 'Лаймовый',
    color: Color(0xFF4BBF6B),
  ),
  BoardPaletteColor(hex: '#00AECC', label: 'Голубой', color: Color(0xFF00AECC)),
];

/// `#RRGGBB` to an opaque [Color].
Color colorFromBoardHex(String hex) {
  final rgb = int.parse(hex.substring(1), radix: 16);
  return Color(0xFF000000 | rgb);
}

/// Dark palette colors use white text. Light ones use black.
Color foregroundOnBoardColor(Color background) {
  final brightness = ThemeData.estimateBrightnessForColor(background);
  return brightness == Brightness.dark ? Colors.white : Colors.black;
}

/// Russian text for [failure], taken from the kanban spec tables.
///
/// Widgets call this function and do not keep their own copies of the
/// sentences. Exception messages are never parsed.
String mapKanbanFailureToMessage(KanbanFailure failure) {
  return switch (failure) {
    EmptyTitle() => 'Название не может быть пустым',
    TitleTooLong() => 'Название не может быть длиннее 100 символов',
    DescriptionTooLong() => 'Описание не может быть длиннее 2000 символов',
    InvalidColor() => 'Выберите цвет из палитры',
    BoardNotFound() => 'Доска не найдена',
    ListNotFound() => 'Колонка не найдена',
    CardNotFound() => 'Карточка не найдена',
    DatabaseFailure() => 'Не удалось сохранить изменения',
  };
}
