import "dart:async";
import "package:flutter/services.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_clipboard/src/document_copy.dart";

/// [SuperMessage] shortcut to copy the selected content within the document
/// as rich text, on Mac.
final DocumentKeyboardAction copyMessageAsRichTextWhenCmdCIsPressedOnMac = createDocumentShortcut(
  ({required DocumentContext documentContext, required KeyEvent keyEvent}) {
    if (documentContext.composer.selection == null) {
      return ExecutionInstruction.continueExecution;
    }
    if (documentContext.composer.selection!.isCollapsed) {
      // Nothing to copy, but we technically handled the task.
      return ExecutionInstruction.haltExecution;
    }

    unawaited(documentContext.document.copyAsRichTextWithPlainTextFallback(
      selection: documentContext.composer.selection,
    ));

    return ExecutionInstruction.haltExecution;
  },
  keyPressedOrReleased: LogicalKeyboardKey.keyC,
  isCmdPressed: true,
  platforms: {TargetPlatform.macOS, TargetPlatform.iOS},
);

/// [SuperMessage] shortcut to copy the selected content within the document
/// as rich text, on Windows and Linux.
final DocumentKeyboardAction copyMessageAsRichTextWhenCtrlCIsPressedOnWindowsAndLinux = createDocumentShortcut(
  ({required DocumentContext documentContext, required KeyEvent keyEvent}) {
    if (documentContext.composer.selection == null) {
      return ExecutionInstruction.continueExecution;
    }
    if (documentContext.composer.selection!.isCollapsed) {
      // Nothing to copy, but we technically handled the task.
      return ExecutionInstruction.haltExecution;
    }

    unawaited(documentContext.document.copyAsRichTextWithPlainTextFallback(
      selection: documentContext.composer.selection,
    ));

    return ExecutionInstruction.haltExecution;
  },
  keyPressedOrReleased: LogicalKeyboardKey.keyC,
  isCtlPressed: true,
  platforms: {
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.fuchsia,
    TargetPlatform.android,
  },
);
