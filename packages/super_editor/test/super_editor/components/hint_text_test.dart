import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart" show Colors;
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("Super Editor > components > hint text >", () {
    testWidgetsOnArbitraryDesktop("displays inline widgets", (tester) async {
      await tester
          .createDocument()
          .withCustomContent(MutableDocument(
            nodes: [
              ParagraphNode(
                  id: "1",
                  text: AttributedText("Hello to ", null, {
                    9: "fake_mention",
                  }))
            ],
          ))
          .withComponentBuilders([
            const HintComponentBuilder.plainText(
              "Hello",
              hintTextStyle: TextStyle(),
            ),
            ...defaultComponentBuilders,
          ])
          .useStylesheet(defaultStylesheet.copyWith(
            inlineWidgetBuilders: _inlineWidgetBuilders,
          ))
          .pump();

      // Ensure that we really are using the hint text component.
      expect(find.byType(TextWithHintComponent), findsOne);

      final richText = SuperEditorInspector.findRichTextInParagraph("1");
      expect(richText.children, isNotNull);

      // Verify that we show the text in the node.
      expect(richText.children!.first, isA<TextSpan>());
      expect((richText.children!.first as TextSpan).text, "Hello to ");

      // Verify that we built the inline widget for the place holder in the node.
      expect(richText.children!.last, isA<WidgetSpan>());
      expect((richText.children!.last as WidgetSpan).child, isA<_FakeInlineWidget>());
    });

    testWidgetsOnArbitraryDesktop("allows customizing when the hint should be displayed", (tester) async {
      // By default, the hint component shows the hint text only when there is a single node in the document.
      // Here, we customize that behavior to show the hint text even if there are multiple nodes,
      // as long as the first node is empty.
      await tester
          .createDocument()
          .withCustomContent(MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText(""),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText("A paragraph"),
              ),
            ],
          ))
          .withAddedComponents(
        [
          HintComponentBuilder.plainText(
            "This is a hint",
            hintTextStyle: const TextStyle(),
            shouldShowHint: (document, node) => document.getNodeIndexById(node.id) == 0 && node.text.isEmpty,
          ),
        ],
      ).pump();

      // Ensure that the hint text is being displayed for the empty paragraph.
      expect(find.text("This is a hint", findRichText: true), findsOne);
    });

    testWidgetsOnArbitraryDesktop("allows customizing the hint's textStyle", (tester) async {
      await tester //
          .createDocument()
          .withSingleEmptyParagraph()
          .withAddedComponents(
        [
          const HintComponentBuilder.plainText(
            "This is a hint",
            hintTextStyle: TextStyle(color: Colors.red),
          ),
        ],
      ).pump();

      // Ensure that the hint text is being displayed for the empty paragraph with a red color.
      final hintFinder = find.text("This is a hint", findRichText: true);
      expect(hintFinder, findsOne);
      final widget = hintFinder.evaluate().first.widget;
      expect(widget, isA<RichText>());
      expect(
          (widget as RichText) //
              .text
              .getSpanForPosition(const TextPosition(offset: 0))
              ?.style
              ?.color,
          Colors.red);
    });

    testWidgetsOnArbitraryDesktop("allows customizing the hint's textStyle with a hintStyleBuilder", (tester) async {
      await tester //
          .createDocument()
          .withSingleEmptyParagraph()
          .withAddedComponents(
        [
          HintComponentBuilder.plainText(
            "This is a hint",
            hintStyleBuilder: (context, attributions, baseStyle) => const TextStyle(color: Colors.red),
          ),
        ],
      ).pump();

      // Ensure that the hint text is being displayed for the empty paragraph with a red color.
      final hintFinder = find.text("This is a hint", findRichText: true);
      expect(hintFinder, findsOne);
      final widget = hintFinder.evaluate().first.widget;
      expect(widget, isA<RichText>());
      expect(
          (widget as RichText) //
              .text
              .getSpanForPosition(const TextPosition(offset: 0))
              ?.style
              ?.color,
          Colors.red);
    });

    testWidgetsOnArbitraryDesktop("honors the default text styles", (tester) async {
      await tester //
          .createDocument()
          .withSingleEmptyParagraph()
          .withAddedComponents(
        [
          HintComponentBuilder.richText(
            AttributedText(
              "This is a hint",
              // The word "hint" has italics.
              AttributedSpans(
                attributions: [
                  const SpanMarker(attribution: italicsAttribution, offset: 10, markerType: SpanMarkerType.start),
                  const SpanMarker(attribution: italicsAttribution, offset: 13, markerType: SpanMarkerType.end),
                ],
              ),
            ),
            hintTextStyle: const TextStyle(),
          ),
        ],
      ).pump();

      // Ensure that the hint text is being displayed for the empty paragraph and only the word
      // "hint" has italics.
      final hintFinder = find.text("This is a hint", findRichText: true);
      expect(hintFinder, findsOne);
      final widget = hintFinder.evaluate().first.widget;
      expect(widget, isA<RichText>());
      expect(
          (widget as RichText) //
              .text
              .getSpanForPosition(const TextPosition(offset: 0))
              ?.style
              ?.fontStyle,
          isNull);
      expect(
          widget.text //
              .getSpanForPosition(const TextPosition(offset: 10))
              ?.style
              ?.fontStyle,
          FontStyle.italic);
    });

    testWidgetsOnArbitraryDesktop("displays the hint with the style of the node's block type", (tester) async {
      await tester
          .createDocument()
          .withCustomContent(_emptyHeaderAboveHeader())
          .withAddedComponents(
        [
          HintComponentBuilder.plainText(
            "This is a hint",
            hintTextStyle: const TextStyle(color: Colors.red),
            shouldShowHint: (document, node) => document.getNodeIndexById(node.id) == 0,
          ),
        ],
      ).pump();

      // Ensure that the hint is styled as a header, with the hint's color on top.
      final hintStyle = _styleOfRichText("This is a hint");
      final headerStyle = _styleOfRichText("A header");
      expect(hintStyle.color, Colors.red);
      expect(hintStyle.fontSize, headerStyle.fontSize);
      expect(hintStyle.fontWeight, headerStyle.fontWeight);
    });

    testWidgetsOnArbitraryDesktop("gives the hintStyleBuilder the node's block type and content style", (tester) async {
      late Set<Attribution> hintAttributions;
      late TextStyle hintBaseStyle;

      await tester
          .createDocument()
          .withCustomContent(_emptyHeaderAboveHeader())
          .withAddedComponents(
        [
          HintComponentBuilder.plainText(
            "This is a hint",
            hintStyleBuilder: (context, attributions, baseStyle) {
              hintAttributions = attributions;
              hintBaseStyle = baseStyle;
              return baseStyle.copyWith(color: Colors.red);
            },
            shouldShowHint: (document, node) => document.getNodeIndexById(node.id) == 0,
          ),
        ],
      ).pump();

      // Ensure that the builder received the header's block type, and the header's style.
      expect(hintAttributions, contains(header1Attribution));
      final headerStyle = _styleOfRichText("A header");
      expect(hintBaseStyle.fontSize, headerStyle.fontSize);
      expect(hintBaseStyle.fontWeight, headerStyle.fontWeight);

      // Ensure that the hint uses the style that the builder returned.
      expect(_styleOfRichText("This is a hint").color, Colors.red);
    });

    testWidgetsOnArbitraryDesktop("still supports the deprecated constructor", (tester) async {
      await tester //
          .createDocument()
          .withSingleEmptyParagraph()
          .withAddedComponents(
        [
          // ignore: deprecated_member_use_from_same_package
          const HintComponentBuilder("This is a hint", _deprecatedHintStyleBuilder),
        ],
      ).pump();

      expect(_styleOfRichText("This is a hint").color, Colors.red);
    });
  });
}

/// A document with an empty header, which can display a hint, above a header with text,
/// whose style the hint's style can be compared to.
MutableDocument _emptyHeaderAboveHeader() {
  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: "1",
        text: AttributedText(),
        metadata: const {"blockType": header1Attribution},
      ),
      ParagraphNode(
        id: "2",
        text: AttributedText("A header"),
        metadata: const {"blockType": header1Attribution},
      ),
    ],
  );
}

/// Returns the style of the first character of the rich text that displays [text].
TextStyle _styleOfRichText(String text) {
  final richText = find.text(text, findRichText: true).evaluate().single.widget as RichText;
  return richText.text.getSpanForPosition(const TextPosition(offset: 0))!.style!;
}

TextStyle _deprecatedHintStyleBuilder(BuildContext context) => const TextStyle(color: Colors.red);

const InlineWidgetBuilderChain _inlineWidgetBuilders = [
  _buildFakeInlineWidget,
];

Widget? _buildFakeInlineWidget(BuildContext context, TextStyle style, Object placeholder) {
  if (placeholder is! String || placeholder != "fake_mention") {
    return null;
  }

  return const _FakeInlineWidget();
}

class _FakeInlineWidget extends StatelessWidget {
  const _FakeInlineWidget();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      color: Colors.red,
    );
  }
}
