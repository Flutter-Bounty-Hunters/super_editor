import "dart:async";
import "dart:convert";

import "package:flutter/services.dart";
import "package:flutter/widgets.dart";
import "package:super_clipboard/super_clipboard.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_clipboard/src/document_copy.dart";
import "package:super_editor_clipboard/src/editor_paste.dart";
import "package:super_editor_clipboard/src/logging.dart";
import "package:super_editor_clipboard/src/plugin/ios/super_editor_clipboard_ios_plugin.dart";

/// Pastes rich text from the system clipboard when the user presses CMD+V on
/// Mac, or CTRL+V on Windows/Linux.
///
/// This method expects to find rich text on the system clipboard as HTML, which
/// is then converted to Markdown, and then converted to a [Document].
ExecutionInstruction pasteRichTextOnCmdCtrlV({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (!HardwareKeyboard.instance.isMetaPressed && !HardwareKeyboard.instance.isControlPressed) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.keyV) {
    return ExecutionInstruction.continueExecution;
  }

  // Cmd/Ctrl+V detected - Paste content from native clipboard.
  unawaited(pasteIntoEditorFromNativeClipboard(editContext.editor));

  return ExecutionInstruction.haltExecution;
}

/// A [SuperEditorIosControlsController] which adds a custom implementation when the user
/// presses "paste" on the native iOS popover toolbar.
///
/// As of writing, Jan 2026, Flutter directly implements what happens when the user presses "paste" on
/// the native iOS popover toolbar. The Flutter implementation only pastes plain text, which prevents
/// pasting images or HTML or Markdown.
///
/// This controller uses the [SuperEditorClipboardIosPlugin] to intercept calls to "paste"
/// before they reach Flutter, and redirects those calls to this controller. This controller
/// then uses `super_clipboard` to inspect what's being pasted, and then take the appropriate
/// [Editor] action.
///
/// It also intercepts "copy" and "cut" on the native iOS popover toolbar, which Flutter
/// implements by copying the plain text of the IME, and instead copies the selection
/// as rich text with a plain text fallback. Override [onUserRequestedCopy] and
/// [onUserRequestedCut] to copy differently.
class SuperEditorIosControlsControllerWithNativePaste extends SuperEditorIosControlsController
    implements CustomPasteDelegate, CustomCopyDelegate {
  SuperEditorIosControlsControllerWithNativePaste({
    required this.editor,
    required this.documentLayoutResolver,
    CustomPasteDataInserter? customPasteDataInserter,
    Map<SimpleFileFormat, FutureOr<bool> Function(Editor, ClipboardReader)> customFileInserters = const {},
    Map<SimpleValueFormat<Object>, FutureOr<bool> Function(Editor, ClipboardReader)> customValueInserters = const {},
    Set<String> ignoredHtmlTags = RichTextPaste.defaultIgnoredHtmlTags,
    super.useIosSelectionHeuristics = true,
    super.handleColor,
    super.floatingCursorController,
    super.magnifierBuilder,
    super.createOverlayControlsClipper,
  })  : _customFileInserters = customFileInserters,
        _customValueInserters = customValueInserters,
        _customPasteDataInserter = customPasteDataInserter,
        _ignoredHtmlTags = ignoredHtmlTags {
    shouldShowToolbar.addListener(_onToolbarVisibilityChange);
  }

  @override
  void dispose() {
    // In case we enabled custom native paste, disable it on disposal.
    if (SuperEditorClipboardIosPlugin.isPasteOwner(this)) {
      SECLog.pasteIOS.fine("SuperEditorIosControlsControllerWithNativePaste is releasing paste");
    }
    SuperEditorClipboardIosPlugin.disableCustomPaste(this);
    SuperEditorClipboardIosPlugin.disableCustomCopy(this);
    SuperEditorClipboardIosPlugin.releasePasteOwnership(this);

    shouldShowToolbar.removeListener(_onToolbarVisibilityChange);
    super.dispose();
  }

  final CustomPasteDataInserter? _customPasteDataInserter;
  final Map<SimpleFileFormat, CustomPasteDataInserter> _customFileInserters;
  final Map<SimpleValueFormat, CustomPasteDataInserter> _customValueInserters;
  final Set<String> _ignoredHtmlTags;

  @protected
  final Editor editor;

  @protected
  final DocumentLayoutResolver documentLayoutResolver;

  @override
  DocumentFloatingToolbarBuilder? get toolbarBuilder => (context, mobileToolbarKey, focalPoint) {
        if (editor.composer.selection == null) {
          return const SizedBox();
        }

        return iOSSystemPopoverEditorToolbarWithFallbackBuilder(
          context,
          mobileToolbarKey,
          focalPoint,
          CommonEditorOperations(
            document: editor.document,
            editor: editor,
            composer: editor.composer,
            documentLayoutResolver: documentLayoutResolver,
          ),
          SuperEditorIosControlsScope.rootOf(context),
        );
      };

  void _onToolbarVisibilityChange() {
    if (shouldShowToolbar.value) {
      // The native iOS toolbar is visible.
      SECLog.pasteIOS.fine("SuperEditorIosControlsControllerWithNativePaste is taking over paste on toolbar show");
      SuperEditorClipboardIosPlugin.takePasteOwnership(this);
      SuperEditorClipboardIosPlugin.enableCustomPaste(this, this);
      SuperEditorClipboardIosPlugin.enableCustomCopy(this, this);
    } else {
      // The native iOS toolbar is no longer visible.
      SECLog.pasteIOS.fine("SuperEditorIosControlsControllerWithNativePaste is releasing paste on toolbar hide");
      SuperEditorClipboardIosPlugin.releasePasteOwnership(this);
    }
  }

  @override
  Future<void> onUserRequestedPaste() async {
    SECLog.pasteIOS.fine("User requested to paste - pasting from super_clipboard");
    await pasteIntoEditorFromNativeClipboard(
      editor,
      customInserter: _customPasteDataInserter,
      customFileInserters: _customFileInserters,
      customValueInserters: _customValueInserters,
      ignoredHtmlTags: _ignoredHtmlTags,
    );
  }

  @override
  Future<void> onUserRequestedCopy() async {
    SECLog.pasteIOS.fine("User requested to copy - copying as rich text");
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return;
    }

    await editor.document.copyAsRichTextWithPlainTextFallback(selection: selection);
  }

  @override
  Future<void> onUserRequestedCut() async {
    SECLog.pasteIOS.fine("User requested to cut - copying as rich text and deleting the selection");
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return;
    }

    // The copy serializes the selection before it returns, so the selection can be
    // deleted while the clipboard is written.
    final copy = editor.document.copyAsRichTextWithPlainTextFallback(selection: selection);
    CommonEditorOperations(
      document: editor.document,
      editor: editor,
      composer: editor.composer,
      documentLayoutResolver: documentLayoutResolver,
    ).deleteSelection(TextAffinity.downstream);
    await copy;
  }
}

typedef CustomPasteDataInserter = FutureOr<bool> Function(Editor editor, ClipboardReader clipboardReader);

/// Reads the native OS clipboard and pastes the content into the given [editor] at the
/// current selection.
///
/// If the [editor] has no selection, this method does nothing.
///
/// The supported clipboard data types is determined by the implementation of this method, and
/// available [EditRequest]s in the Super Editor API. I.e., there are probably a number of
/// unsupported content types. This implementation will evolve over time.
///
/// To take an arbitrary custom action, such as handling a custom data type, provide
/// a [customInserter].
///
/// To take custom actions when pasting known file types, provide desired [customFileInserters].
///
/// To take custom actions when pasting known value types (HTML, URL's, plain text),
/// provide desired [customValueInserters].
///
/// In the case that HTML is found on the clipboard, [ignoredHtmlTags] specifies any HTML
/// tags that should be completely ignored when deserializing the HTML to a [Document].
/// For example, it is probably never desirable to extract the text from a `<style>` tag
/// or `<script>` tag.
Future<void> pasteIntoEditorFromNativeClipboard(
  Editor editor, {
  CustomPasteDataInserter? customInserter,
  Map<SimpleFileFormat, CustomPasteDataInserter>? customFileInserters,
  Map<SimpleValueFormat, CustomPasteDataInserter>? customValueInserters,
  Set<String> ignoredHtmlTags = RichTextPaste.defaultIgnoredHtmlTags,
  SystemClipboard? testClipboard,
}) async {
  SECLog.paste.fine("Pasting from native clipboard");
  if (editor.composer.selection == null) {
    SECLog.paste.fine(" - no selection");
    return;
  }

  final clipboard = testClipboard ?? SystemClipboard.instance;
  if (clipboard == null) {
    SECLog.paste.fine(" - no clipboard");
    return;
  }

  final reader = await clipboard.read();
  var didPaste = false;

  // Try to read and paste a custom data type, if the app provided an inserter.
  if (customInserter != null) {
    didPaste = await customInserter(editor, reader);
  }
  if (didPaste) {
    SECLog.paste.fine(" - pasted using custom inserter");
    return;
  }

  // Try to paste any custom file type.
  if (customFileInserters != null) {
    for (final entry in customFileInserters.entries) {
      didPaste = await entry.value.call(editor, reader);
      if (didPaste) {
        SECLog.paste.fine(" - pasted custom file (${entry.key})");
        return;
      }
    }
  }

  // Try to paste a bitmap image.
  didPaste = await _maybePasteImage(editor, reader);
  if (didPaste) {
    SECLog.paste.fine(" - pasted an image");
    return;
  }

  // Try to paste rich text (via HTML).
  if (customValueInserters?[Formats.htmlText] != null) {
    didPaste = await customValueInserters![Formats.htmlText]!.call(editor, reader);
    if (didPaste) {
      SECLog.paste.fine(" - pasted custom HTML");
      return;
    }
  }

  didPaste = await _maybePasteHtml(editor, reader, ignoredHtmlTags);
  if (didPaste) {
    SECLog.paste.fine(" - pasted HTML");
    return;
  }

  // Try to paste rich text (via Markdown).
  if (customFileInserters?[Formats.md] != null) {
    didPaste = await customFileInserters![Formats.md]!.call(editor, reader);
    if (didPaste) {
      SECLog.paste.fine(" - pasted custom Markdown");
      return;
    }
  }

  didPaste = await _maybePasteMarkdown(editor, reader);
  if (didPaste) {
    SECLog.paste.fine(" - pasted Markdown");
    return;
  }

  // Try to paste any custom value type, before we default to plain text.
  if (customValueInserters != null) {
    for (final entry in customValueInserters.entries) {
      didPaste = await entry.value.call(editor, reader);
      if (didPaste) {
        SECLog.paste.fine(" - pasted custom value type (${entry.key})");
        return;
      }
    }
  }

  // Try to paste a standalone URL.
  didPaste = await _maybePasteUrl(editor, reader);
  if (didPaste) {
    SECLog.paste.fine(" - pasted a URL");
    return;
  }

  // Fall back to plain text.
  if (customValueInserters?[Formats.plainText] != null) {
    didPaste = await customValueInserters![Formats.plainText]!.call(editor, reader);
    if (didPaste) {
      SECLog.paste.fine(" - pasted custom plain text");
      return;
    }
  }

  SECLog.paste.fine(" - pasting plain text");
  await _pastePlainText(editor, reader);
}

Future<bool> _maybePasteImage(Editor editor, ClipboardReader reader) async {
  for (final bitmapFormat in _supportedBitmapImageFormats) {
    if (reader.canProvide(bitmapFormat)) {
      // We can read this bitmap type. Read it, and insert it.
      reader.getFile(bitmapFormat, (file) async {
        // Read the bitmap image data.
        final imageData = await file.readAll();

        // Decode the image so that we can get the size. The size is important because it's what
        // facilitates auto-scrolling to the bottom of an image that exceeds the current viewport
        // height.
        final image = await decodeImageFromList(imageData);

        // Insert the bitmap image into the Document.
        editor.execute([
          InsertNodeAtCaretRequest(
            node: BitmapImageNode(
              id: Editor.createNodeId(),
              imageData: imageData,
              expectedBitmapSize: ExpectedSize(image.width, image.height),
            ),
          ),
        ]);
      });

      return true;
    }
  }

  return false;
}

const List<SimpleFileFormat> _supportedBitmapImageFormats = [
  Formats.png,
  Formats.jpeg,
  Formats.heic,
  Formats.gif,
  Formats.bmp,
  Formats.webp,
];

Future<bool> _maybePasteHtml(
  Editor editor,
  ClipboardReader reader, [
  Set<String> ignoredHtmlTags = RichTextPaste.defaultIgnoredHtmlTags,
]) async {
  for (final item in reader.items) {
    if (!item.canProvide(Formats.htmlText)) {
      continue;
    }

    final html = await item.readValue(Formats.htmlText);
    if (html != null) {
      editor.pasteHtml(editor, html, ignoredTags: ignoredHtmlTags);
      return true;
    }
  }

  return false;
}

Future<bool> _maybePasteMarkdown(Editor editor, ClipboardReader reader) async {
  for (final item in reader.items) {
    if (!item.canProvide(Formats.md)) {
      continue;
    }

    final completer = Completer<bool>();

    final progress = item.getFile(
      Formats.md,
      (file) async {
        final data = await file.readAll();
        final markdown = utf8.decode(data);

        if (markdown.isNotEmpty) {
          editor.pasteMarkdown(editor, markdown);
          completer.complete(true);
        } else {
          completer.complete(false);
        }
      },
      onError: (_) {
        completer.complete(false);
      },
    );
    if (progress == null) {
      // For some reason we couldn't get access to the file.
      continue;
    }

    return await completer.future;
  }

  return false;
}

Future<bool> _maybePasteUrl(Editor editor, ClipboardReader reader) async {
  final selection = editor.composer.selection;
  if (selection == null) {
    return false;
  }

  for (final item in reader.items) {
    if (!item.canProvide(Formats.uri)) {
      continue;
    }

    final url = await item.readValue(Formats.uri);
    if (url != null) {
      editor.execute([
        if (!selection.isCollapsed) //
          const DeleteSelectionRequest(TextAffinity.downstream),
        PasteEditorRequest(
          content: url.uri.toString(),
          pastePosition: selection.normalize(editor.document).start,
        ),
      ]);

      return true;
    }
  }

  return false;
}

Future<void> _pastePlainText(Editor editor, ClipboardReader reader) async {
  final selection = editor.composer.selection;
  if (selection == null) {
    return;
  }

  for (final item in reader.items) {
    if (!item.canProvide(Formats.plainText)) {
      continue;
    }

    final text = await item.readValue(Formats.plainText);
    if (text == null) {
      continue;
    }

    SECLog.paste.fine(" - found reader with plain text: '$text'");

    DocumentPosition? pastePosition = selection.extent;

    if (!selection.isCollapsed) {
      pastePosition = CommonEditorOperations.getDocumentPositionAfterExpandedDeletion(
        document: editor.document,
        selection: editor.composer.selection!,
      );

      if (pastePosition == null) {
        // There are no deletable nodes in the selection. Do nothing.
        return;
      }

      // Delete the selected content.
      editor.execute([
        DeleteContentRequest(documentRange: editor.composer.selection!),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(position: pastePosition),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
      ]);
    }

    // Paste clipboard text.
    editor.execute([
      PasteEditorRequest(
        content: text,
        pastePosition: pastePosition,
      ),
    ]);

    return;
  }

  SECLog.paste.fine(" - Tried to paste plain text but didn't find any");
}
