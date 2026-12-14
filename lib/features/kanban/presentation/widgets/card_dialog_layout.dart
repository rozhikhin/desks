import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Standard inset padding applied to card dialogs so narrow viewports keep
/// breathing room around the dialog surface.
const cardDialogInsetPadding = EdgeInsets.symmetric(
  horizontal: 16,
  vertical: 24,
);

/// Maximum width of a card dialog: half of the application window width for
/// standard desktop surfaces (`>= 640 px`), with a safe floor on very narrow
/// windows.
double cardDialogMaxWidth(BuildContext context) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  final halfWidth = screenWidth * 0.5;
  if (screenWidth >= 640) {
    return halfWidth;
  }
  return math.min(screenWidth - 32, math.max(halfWidth, 320));
}

/// Formatter denying newline characters in soft-wrapping single-line fields.
final TextInputFormatter singleLineNoNewlineFormatter =
    FilteringTextInputFormatter.deny(RegExp(r'[\r\n]'));

/// Handles a plain `Enter` key press (without modifier keys or active IME
/// composition) for soft-wrapping `TextField`s that use `maxLines > 1`
/// without inserting `\n`.
KeyEventResult handleSingleLineEnterKeyEvent(
  KeyEvent event, {
  required VoidCallback onEnter,
  TextEditingController? controller,
}) {
  if (event is! KeyDownEvent) {
    return KeyEventResult.ignored;
  }
  if (event.logicalKey != LogicalKeyboardKey.enter &&
      event.logicalKey != LogicalKeyboardKey.numpadEnter) {
    return KeyEventResult.ignored;
  }
  if (controller != null && controller.value.isComposingRangeValid) {
    return KeyEventResult.ignored;
  }
  final keyboard = HardwareKeyboard.instance;
  if (keyboard.isShiftPressed ||
      keyboard.isControlPressed ||
      keyboard.isAltPressed ||
      keyboard.isMetaPressed) {
    return KeyEventResult.ignored;
  }
  onEnter();
  return KeyEventResult.handled;
}
