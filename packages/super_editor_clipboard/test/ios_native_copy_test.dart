import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";
import "package:super_editor_clipboard/src/plugin/ios/super_editor_clipboard_ios_plugin.dart";
import "package:super_editor_clipboard/src/super_editor_paste.dart";
import "package:super_keyboard/super_keyboard_test.dart";

void main() {
  group("Copy > iOS > native >", () {
    testWidgetsOnIos("takes control of native copy and cut while the toolbar is shown", (tester) async {
      // Simulate fake keyboard expand/collapse because this impacts decisions to
      // show the popover toolbar on iOS.
      TestSuperKeyboard.install(id: "editor", vsync: tester);

      var enableCustomCopyCount = 0;
      var disableCustomCopyCount = 0;

      // Intercept plugin messages from the Dart side of our plugin to the iOS side.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SuperEditorClipboardIosPlugin.methodChannel,
          (MethodCall methodCall) async {
        if (methodCall.method == SuperEditorClipboardIosPlugin.messageToPlatformEnableCustomCopy) {
          enableCustomCopyCount += 1;
        } else if (methodCall.method == SuperEditorClipboardIosPlugin.messageToPlatformDisableCustomCopy) {
          disableCustomCopyCount += 1;
        }

        // Flutter channels are expected to always return something.
        return null;
      });

      final editor = _createEditor();
      await _pumpScaffold(tester, editor, (documentLayoutResolver) {
        return SuperEditorIosControlsControllerWithNativePaste(
          editor: editor,
          documentLayoutResolver: documentLayoutResolver,
        );
      });

      // Ensure that the editor hasn't enabled custom copy, yet.
      expect(enableCustomCopyCount, 0);
      expect(disableCustomCopyCount, 0);

      // Double tap to select a word, which shows the toolbar.
      await tester.doubleTapInParagraph("1", 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Ensure that the editor has enabled custom copy, now that the toolbar is visible.
      expect(enableCustomCopyCount, 1);
      expect(disableCustomCopyCount, 0);

      // Tap elsewhere to collapse the selection and hide the toolbar.
      await tester.placeCaretInParagraph("1", 8);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Ensure that the editor disabled custom copy, now that the toolbar is gone.
      expect(enableCustomCopyCount, 1);
      expect(disableCustomCopyCount, 1);

      // Remove the fake software keyboard before the test ends, so that its ticker is disposed.
      TestSuperKeyboard.forceUninstall();
    });

    testWidgetsOnIos("sends the toolbar's copy and cut to the controller", (tester) async {
      TestSuperKeyboard.install(id: "editor", vsync: tester);

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SuperEditorClipboardIosPlugin.methodChannel,
        (_) async => null,
      );

      final editor = _createEditor();
      late final _RecordingControlsController controller;
      await _pumpScaffold(tester, editor, (documentLayoutResolver) {
        return controller = _RecordingControlsController(
          editor: editor,
          documentLayoutResolver: documentLayoutResolver,
        );
      });

      // Double tap to select a word, which shows the toolbar.
      await tester.doubleTapInParagraph("1", 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Simulate the user pressing "copy", and then "cut", on the native toolbar.
      await _sendFromPlatform(tester, SuperEditorClipboardIosPlugin.messageFromPlatformCopy);
      await _sendFromPlatform(tester, SuperEditorClipboardIosPlugin.messageFromPlatformCut);

      expect(controller.requests, ["copy", "cut"]);

      // Remove the fake software keyboard before the test ends, so that its ticker is disposed.
      TestSuperKeyboard.forceUninstall();
    });
  });
}

MutableDocument _createDocument() => MutableDocument(
      nodes: [
        ParagraphNode(id: "1", text: AttributedText("Hello world")),
      ],
    );

Editor _createEditor() => createDefaultDocumentEditor(document: _createDocument());

Future<void> _pumpScaffold(
  WidgetTester tester,
  Editor editor,
  SuperEditorIosControlsController Function(DocumentLayoutResolver documentLayoutResolver) createController,
) async {
  final documentLayoutKey = GlobalKey(debugLabel: "test_document-layout");
  final controller = createController(() => documentLayoutKey.currentState! as DocumentLayout);
  addTearDown(controller.dispose);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SuperEditorIosControlsScope(
          controller: controller,
          child: SuperEditor(
            editor: editor,
            documentLayoutKey: documentLayoutKey,
          ),
        ),
      ),
    ),
  );
}

Future<void> _sendFromPlatform(WidgetTester tester, String method) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SuperEditorClipboardIosPlugin.methodChannel.name,
    SuperEditorClipboardIosPlugin.methodChannel.codec.encodeMethodCall(MethodCall(method)),
    (_) {},
  );
  await tester.pump();
}

class _RecordingControlsController extends SuperEditorIosControlsControllerWithNativePaste {
  _RecordingControlsController({
    required super.editor,
    required super.documentLayoutResolver,
  });

  final requests = <String>[];

  @override
  Future<void> onUserRequestedCopy() async => requests.add("copy");

  @override
  Future<void> onUserRequestedCut() async => requests.add("cut");
}
