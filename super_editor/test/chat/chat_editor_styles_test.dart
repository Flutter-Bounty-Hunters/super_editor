import "package:material_ui/material_ui.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("Chat > SuperChatEditor > styles >", () {
    testWidgetsOnArbitraryDesktop("uses the default selection styles", (tester) async {
      await _pumpScaffold(tester);
      await _selectAWord(tester);

      expect(_selectionColor(tester), defaultSelectionStyle.selectionColor);
    });

    testWidgetsOnArbitraryDesktop("applies the given selection styles", (tester) async {
      const selectionColor = Color(0xFFFF0000);
      await _pumpScaffold(tester, selectionStyle: const SelectionStyles(selectionColor: selectionColor));
      await _selectAWord(tester);

      expect(_selectionColor(tester), selectionColor);
    });

    testWidgetsOnArbitraryDesktop("applies new selection styles when they change", (tester) async {
      final editor = _createEditor();
      final pageController = MessagePageController();
      await _pumpScaffold(tester, editor: editor, pageController: pageController);
      await _selectAWord(tester);

      const newSelectionColor = Color(0xFFFF0000);
      await _pumpScaffold(
        tester,
        editor: editor,
        pageController: pageController,
        selectionStyle: const SelectionStyles(selectionColor: newSelectionColor),
      );

      expect(_selectionColor(tester), newSelectionColor);
    });

    testWidgetsOnArbitraryDesktop("applies the given custom style phases", (tester) async {
      const textColor = Color(0xFFFF0000);
      await _pumpScaffold(tester, customStylePhases: [_TextColorStylePhase(textColor)]);

      expect(_textColor(tester), textColor);
    });
  });
}

Future<void> _selectAWord(WidgetTester tester) async {
  await tester.doubleTapInParagraph("1", 5);
  await tester.pump();
}

Color _selectionColor(WidgetTester tester) => tester.widget<TextComponent>(find.byType(TextComponent)).selectionColor;

Color? _textColor(WidgetTester tester) =>
    tester.widget<TextComponent>(find.byType(TextComponent)).textStyleBuilder({}).color;

Editor _createEditor() => createDefaultDocumentEditor(
      document: MutableDocument(
        nodes: [
          ParagraphNode(id: "1", text: AttributedText("This is a chat message.")),
        ],
      ),
    );

Future<void> _pumpScaffold(
  WidgetTester tester, {
  Editor? editor,
  MessagePageController? pageController,
  SelectionStyles? selectionStyle,
  List<SingleColumnLayoutStylePhase> customStylePhases = const [],
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SuperChatEditor(
          editor: editor ?? _createEditor(),
          pageController: pageController ?? MessagePageController(),
          selectionStyle: selectionStyle,
          customStylePhases: customStylePhases,
        ),
      ),
    ),
  );
}

/// A style phase that sets the color of every text component's text.
class _TextColorStylePhase extends SingleColumnLayoutStylePhase {
  _TextColorStylePhase(this.color);

  final Color color;

  @override
  SingleColumnLayoutViewModel style(Document document, SingleColumnLayoutViewModel viewModel) {
    return SingleColumnLayoutViewModel(
      padding: viewModel.padding,
      componentViewModels: [
        for (final componentViewModel in viewModel.componentViewModels)
          if (componentViewModel is TextComponentViewModel)
            (componentViewModel.copy() as TextComponentViewModel)
              ..textStyleBuilder = (attributions) => TextStyle(color: color)
          else
            componentViewModel,
      ],
    );
  }
}
