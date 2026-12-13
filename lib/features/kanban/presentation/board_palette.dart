import 'package:flutter/material.dart';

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

const Color _defaultBoardColor = Color(0xFF0079BF);
final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// `#RRGGBB` to an opaque [Color], falling back to default blue on bad input.
Color colorFromBoardHex(String hex) {
  if (!_hexColorPattern.hasMatch(hex)) {
    return _defaultBoardColor;
  }
  final rgb = int.tryParse(hex.substring(1), radix: 16);
  if (rgb == null) {
    return _defaultBoardColor;
  }
  return Color(0xFF000000 | rgb);
}

/// Dark palette colors use white text. Light ones use black.
Color foregroundOnBoardColor(Color background) {
  final brightness = ThemeData.estimateBrightnessForColor(background);
  return brightness == Brightness.dark ? Colors.white : Colors.black;
}

/// Column container background for [colorHex] (`null` uses default surface).
Color columnSurfaceColor(ColorScheme colorScheme, String? colorHex) {
  if (colorHex == null) {
    return colorScheme.surfaceContainerHighest;
  }
  return Color.alphaBlend(
    colorFromBoardHex(colorHex).withValues(alpha: 0.14),
    colorScheme.surface,
  );
}

/// Card background tint for [colorHex] (`null` uses the theme default).
Color? cardSurfaceColor(ColorScheme colorScheme, String? colorHex) {
  if (colorHex == null) {
    return null;
  }
  return Color.alphaBlend(
    colorFromBoardHex(colorHex).withValues(alpha: 0.20),
    colorScheme.surface,
  );
}

/// Card border color for a colored card.
Color cardBorderColor(String colorHex) {
  return colorFromBoardHex(colorHex).withValues(alpha: 0.45);
}
