import "package:flutter/services.dart";
import "package:super_editor/src/core/edit_context.dart";
import "package:super_editor/src/infrastructure/keyboard.dart";
import "package:super_editor/src/infrastructure/platforms/platform.dart";

/// Undoes the most recent change within the [Editor].
ExecutionInstruction undoWhenCmdZOrCtrlZIsPressed({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (!editContext.editor.isHistoryEnabled) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.keyZ ||
      !keyEvent.isPrimaryShortcutKeyPressed ||
      HardwareKeyboard.instance.isShiftPressed ||
      HardwareKeyboard.instance.isAltPressed) {
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.undo();

  return ExecutionInstruction.haltExecution;
}

/// Redoes the most recently undone change within the [Editor] when Cmd+Shift+Z
/// (Apple) or Ctrl+Shift+Z (non-Apple) is pressed.
ExecutionInstruction redoWhenCmdShiftZOrCtrlShiftZIsPressed({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (!editContext.editor.isHistoryEnabled) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.keyZ ||
      !keyEvent.isPrimaryShortcutKeyPressed ||
      !HardwareKeyboard.instance.isShiftPressed ||
      HardwareKeyboard.instance.isAltPressed) {
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.redo();

  return ExecutionInstruction.haltExecution;
}

/// Redoes the most recently undone change within the [Editor] when Ctrl+Y is
/// pressed on non-Apple platforms.
ExecutionInstruction redoWhenCtrlYIsPressed({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (CurrentPlatform.isApple || !editContext.editor.isHistoryEnabled) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.keyY ||
      !HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isShiftPressed ||
      HardwareKeyboard.instance.isAltPressed ||
      HardwareKeyboard.instance.isMetaPressed) {
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.redo();

  return ExecutionInstruction.haltExecution;
}
