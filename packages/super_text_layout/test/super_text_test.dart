import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_text_layout/super_text_layout.dart";

import "test_tools.dart";

void main() {
  group("Super Text >", () {
    testWidgets("renders text and layers in a single frame", (tester) async {
      var didBuildLayerBeneath = false;
      var didBuildLayerAbove = false;

      await tester.pumpWidget(
        buildTestScaffold(
          child: SuperText(
            key: superTextKey,
            richText: threeLineTextSpan,
            layerBeneathBuilder: (context, TextLayout textLayout) {
              didBuildLayerBeneath = true;

              return Stack(
                children: [
                  TextLayoutSelectionHighlight(
                    textLayout: textLayout,
                    style: _primaryHighlightStyle,
                    selection: const TextSelection(baseOffset: 11, extentOffset: 21),
                  ),
                ],
              );
            },
            layerAboveBuilder: (context, TextLayout textLayout) {
              didBuildLayerAbove = true;

              return Stack(
                children: [
                  TextLayoutCaret(
                    textLayout: textLayout,
                    style: _primaryCaretStyle,
                    position: const TextPosition(offset: 21),
                  ),
                ],
              );
            },
          ),
        ),
      );

      expect(didBuildLayerBeneath, isTrue);
      expect(didBuildLayerAbove, isTrue);
    });

    testWidgets("doesn't rebuild text layout when text stays the same", (tester) async {
      var layerAboveBuildCount = 0;
      var highlightBuildCount = 0;
      var layerBeneathBuildCount = 0;
      var caretBuildCount = 0;

      final userSelection = ValueNotifier<UserSelection?>(
        const UserSelection(
          highlightStyle: _primaryHighlightStyle,
          caretStyle: _primaryCaretStyle,
          blinkCaret: false,
          selection: TextSelection.collapsed(offset: 0),
        ),
      );

      await tester.pumpWidget(
        buildTestScaffold(
          child: SuperTextAnalytics(
            trackBuilds: true,
            child: SuperText(
              key: superTextKey,
              richText: threeLineTextSpan,
              layerBeneathBuilder: (context, TextLayout textLayout) {
                layerBeneathBuildCount += 1;

                return ValueListenableBuilder<UserSelection?>(
                  valueListenable: userSelection,
                  builder: (context, value, child) {
                    caretBuildCount += 1;

                    return Stack(
                      children: [
                        TextLayoutSelectionHighlight(
                          textLayout: textLayout,
                          style: _primaryHighlightStyle,
                          selection: const TextSelection(baseOffset: 11, extentOffset: 21),
                        ),
                      ],
                    );
                  },
                );
              },
              layerAboveBuilder: (context, TextLayout textLayout) {
                layerAboveBuildCount += 1;

                return ValueListenableBuilder<UserSelection?>(
                  valueListenable: userSelection,
                  builder: (context, value, child) {
                    highlightBuildCount += 1;

                    return Stack(
                      children: [
                        TextLayoutCaret(
                          textLayout: textLayout,
                          style: _primaryCaretStyle,
                          position: const TextPosition(offset: 21),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      );

      // Ensure that the SuperText has built exactly 1 time to start off.
      final superTextState1 = (find.byKey(superTextKey).evaluate().first as StatefulElement).state as SuperTextState;
      expect(superTextState1.textBuildCount, 1);
      expect(layerBeneathBuildCount, 1);
      expect(highlightBuildCount, 1);
      expect(layerAboveBuildCount, 1);
      expect(caretBuildCount, 1);

      // Change the user selection, which will rebuild the SuperTextWithSelection
      // using the new selection value.
      userSelection.value = userSelection.value!.copyWith(
        selection: const TextSelection(baseOffset: 0, extentOffset: 4),
      );

      // Let the widget tree rebuild however it needs to become stable again.
      await tester.pumpAndSettle();

      // Ensure that the text within SuperText didn't rebuild since the last check.
      final superTextState2 = (find.byKey(superTextKey).evaluate().first as StatefulElement).state as SuperTextState;
      // We need to make sure the State objects remained the same because if the
      // original State object was replaced with a new one then the build count
      // will still read `1`, despite two builds taking place.
      expect(superTextState2, superTextState1);
      expect(superTextState2.textBuildCount, 1);

      // Ensure that the highlight and caret sub-trees were rebuilt when the
      // the selection changed, but the layer builders DIDN'T run again (because
      // the layer builders should only run when SuperText tells them to).
      expect(layerBeneathBuildCount, 1);
      expect(highlightBuildCount, 2);
      expect(layerAboveBuildCount, 1);
      expect(caretBuildCount, 2);
    });

    testWidgets("provides access to a TextLayout", (tester) async {
      await tester.pumpWidget(
        buildTestScaffold(
          child: SuperText(
            key: superTextKey,
            richText: threeLineTextSpan,
          ),
        ),
      );

      final state = superTextKey.currentState;
      expect(state, isA<ProseTextBlock>());

      final textBlock = state! as ProseTextBlock;
      expect(textBlock.textLayout, isA<TextLayout>());
    });

    group("selection highlight >", () {
      testWidgets("covers the text in LTR", (tester) async {
        await _pumpSuperTextWithSelectionHighlight(tester, TextDirection.ltr);

        expect(
          tester.getRect(find.byType(TextLayoutSelectionHighlight)),
          tester.getRect(find.byKey(superTextKey)),
        );
      });

      testWidgets("covers the text in RTL", (tester) async {
        await _pumpSuperTextWithSelectionHighlight(tester, TextDirection.rtl);

        expect(
          tester.getRect(find.byType(TextLayoutSelectionHighlight)),
          tester.getRect(find.byKey(superTextKey)),
        );
      });
    });

    group("text layout >", () {
      // TODO: getOffsetAtPosition()
      // TODO: getLineHeightAtPosition()
      // TODO: getOffsetForCaret()
      // TODO: getHeightForCaret()
      // TODO: getBoxesForSelection()
      // TODO: getCharacterBox()
      // TODO: getPositionInFirstLineAtX()
      // TODO: getPositionInLastLineAtX()
      // TODO: getWordSelectionAt()
      // TODO: expandSelection()
      // TODO: isTextAtOffset
      // TODO: getSelectionInRect()

      group("calculates line count >", () {
        testWidgets("for empty text", (tester) async {
          await _pumpEmptyText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          expect(textLayout.getLineCount(), 0);
        });

        testWidgets("for one line of text", (tester) async {
          await tester.pumpWidget(
            _buildScaffold(
              child: SuperText(
                key: _textKey,
                richText: _oneLineSpan,
              ),
            ),
          );

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          expect(textLayout.getLineCount(), 1);
        });

        testWidgets("for three lines of text", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          expect(textLayout.getLineCount(), 3);
        });
      });

      group("empty text sizing >", () {
        testWidgets("empty text is as tall as one line of text", (tester) async {
          await _pumpEmptyText(tester);
          final emptyHeight = _textHeight(tester);

          await _pumpSingleCharacterText(tester);

          expect(emptyHeight, _textHeight(tester));
        });

        testWidgets("empty text is as tall as one line of scaled text", (tester) async {
          // Empty text has no glyphs, so its height comes from a stand-in
          // character (the Flutter #155620 workaround in performLayout). That
          // stand-in has to be measured with the same scaler as the real
          // paragraph, or an empty line keeps its unscaled height while every
          // non-empty line around it grows.
          const textScaler = TextScaler.linear(2.0);

          await _pumpEmptyText(tester, textScaler: textScaler);
          final emptyHeight = _textHeight(tester);

          await _pumpSingleCharacterText(tester, textScaler: textScaler);

          expect(emptyHeight, _textHeight(tester));
        });

        testWidgets("empty text grows taller as the text scaler grows", (tester) async {
          await _pumpEmptyText(tester, textScaler: TextScaler.noScaling);
          final unscaledHeight = _textHeight(tester);

          await _pumpEmptyText(tester, textScaler: const TextScaler.linear(2.0));

          expect(_textHeight(tester), greaterThan(unscaledHeight));
        });

        testWidgets("empty text uses the ambient text scaler when none is given", (tester) async {
          await _pumpEmptyText(tester);
          final unscaledHeight = _textHeight(tester);

          tester.platformDispatcher.textScaleFactorTestValue = 2.0;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pumpEmptyText(tester);

          expect(_textHeight(tester), greaterThan(unscaledHeight));
        });
      });

      group("finds precise >", () {
        testWidgets("character when text is empty", (tester) async {
          await _pumpEmptyText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          expect(textLayout.getPositionAtOffset(Offset.zero), null);
        });

        testWidgets("character when offset is outside of text", (tester) async {
          await _pumpEmptyText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          expect(textLayout.getPositionAtOffset(const Offset(-50, 0)), null);
        });

        testWidgets("characters in first line", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          final firstLineEstimatedMiddle = textBox.size.height / 6;
          expect(
            textLayout.getPositionAtOffset(Offset(1, firstLineEstimatedMiddle)),
            const TextPosition(offset: 0),
          );

          expect(
            textLayout.getPositionAtOffset(Offset(textBox.size.width / 2, firstLineEstimatedMiddle)),
            const TextPosition(offset: 24, affinity: TextAffinity.downstream),
          );

          expect(
            // Note: an offset == textBox width is considered "outside" the text
            textLayout.getPositionAtOffset(Offset(textBox.size.width - 1, firstLineEstimatedMiddle)),
            const TextPosition(offset: 47, affinity: TextAffinity.upstream),
          );
        });

        testWidgets("characters in second line", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          final secondLineEstimatedMiddle = (textBox.size.height / 6) * 3;
          expect(
            textLayout.getPositionAtOffset(Offset(1, secondLineEstimatedMiddle)),
            const TextPosition(offset: 48),
          );

          expect(
            textLayout.getPositionAtOffset(Offset(textBox.size.width / 2, secondLineEstimatedMiddle)),
            const TextPosition(offset: 71, affinity: TextAffinity.downstream),
          );

          expect(
            // Note: an offset == textBox width is considered "outside" the text
            textLayout.getPositionAtOffset(Offset(textBox.size.width - 1, secondLineEstimatedMiddle)),
            const TextPosition(offset: 93, affinity: TextAffinity.upstream),
          );
        });

        testWidgets("characters in third line", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          final thirdLineEstimatedMiddle = (textBox.size.height / 6) * 5;
          expect(
            textLayout.getPositionAtOffset(Offset(1, thirdLineEstimatedMiddle)),
            const TextPosition(offset: 94),
          );

          expect(
            textLayout.getPositionAtOffset(Offset(textBox.size.width / 2, thirdLineEstimatedMiddle)),
            const TextPosition(offset: 116, affinity: TextAffinity.upstream),
          );

          expect(
            // Note: an offset == textBox width is considered "outside" the text
            textLayout.getPositionAtOffset(Offset(textBox.size.width - 1, thirdLineEstimatedMiddle)),
            const TextPosition(offset: 130, affinity: TextAffinity.upstream),
          );
        });
      });

      group("finds nearest >", () {
        testWidgets("TextPosition on the left side", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          final firstLineEstimatedMiddle = textBox.size.height / 6;
          expect(
            textLayout.getPositionNearestToOffset(Offset(0, firstLineEstimatedMiddle)),
            const TextPosition(offset: 0),
          );

          final secondLineEstimatedMiddle = (textBox.size.height / 6) * 3;
          expect(
            textLayout.getPositionNearestToOffset(Offset(0, secondLineEstimatedMiddle)),
            const TextPosition(offset: 48),
          );

          final thirdLineEstimatedMiddle = (textBox.size.height / 6) * 5;
          expect(
            textLayout.getPositionNearestToOffset(Offset(0, thirdLineEstimatedMiddle)),
            const TextPosition(offset: 94),
          );
        });

        testWidgets("TextPosition on the right side", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          final firstLineEstimatedMiddle = textBox.size.height / 6;
          expect(
            textLayout.getPositionNearestToOffset(Offset(800, firstLineEstimatedMiddle)),
            const TextPosition(offset: 47, affinity: TextAffinity.upstream),
          );

          final secondLineEstimatedMiddle = (textBox.size.height / 6) * 3;
          expect(
            textLayout.getPositionNearestToOffset(Offset(800, secondLineEstimatedMiddle)),
            const TextPosition(offset: 93, affinity: TextAffinity.upstream),
          );

          final thirdLineEstimatedMiddle = (textBox.size.height / 6) * 5;
          expect(
            textLayout.getPositionNearestToOffset(Offset(800, thirdLineEstimatedMiddle)),
            const TextPosition(offset: 130, affinity: TextAffinity.upstream),
          );
        });

        testWidgets("TextPosition on the top side", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          expect(
            textLayout.getPositionNearestToOffset(const Offset(0, -50)),
            const TextPosition(offset: 0),
          );

          expect(
            textLayout.getPositionNearestToOffset(Offset(textBox.size.width / 2, -50)),
            const TextPosition(offset: 24, affinity: TextAffinity.downstream),
          );

          expect(
            textLayout.getPositionNearestToOffset(Offset(textBox.size.width, -50)),
            const TextPosition(offset: 47, affinity: TextAffinity.upstream),
          );
        });

        testWidgets("TextPosition on the bottom side", (tester) async {
          await _pumpThreeLinePlainText(tester);

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final textBox = _textKey.currentContext!.findRenderObject()! as RenderBox;

          expect(
            textLayout.getPositionNearestToOffset(Offset(0, textBox.size.height + 50)),
            const TextPosition(offset: 94),
          );

          expect(
            textLayout.getPositionNearestToOffset(Offset(textBox.size.width / 2, textBox.size.height + 50)),
            const TextPosition(offset: 116, affinity: TextAffinity.upstream),
          );

          expect(
            textLayout.getPositionNearestToOffset(Offset(textBox.size.width, textBox.size.height + 50)),
            const TextPosition(offset: 130, affinity: TextAffinity.upstream),
          );
        });
      });

      testWidgets("finds the beginning of lines", (tester) async {
        await _pumpThreeLinePlainText(tester);
        final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;

        // Line 1
        expect(
          textLayout.getPositionAtStartOfLine(const TextPosition(offset: 5)),
          const TextPosition(offset: 0),
        );

        // Line 2
        expect(
          textLayout.getPositionAtStartOfLine(const TextPosition(offset: 55)),
          const TextPosition(offset: 48),
        );

        // Line 3
        expect(
          textLayout.getPositionAtStartOfLine(const TextPosition(offset: 100)),
          const TextPosition(offset: 94),
        );
      });

      testWidgets("finds the end of lines", (tester) async {
        await _pumpThreeLinePlainText(tester);
        final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;

        // Line 1
        expect(
          textLayout.getPositionAtEndOfLine(const TextPosition(offset: 5)),
          const TextPosition(offset: 47, affinity: TextAffinity.upstream),
        );

        // Line 2
        expect(
          textLayout.getPositionAtEndOfLine(const TextPosition(offset: 55)),
          const TextPosition(offset: 93, affinity: TextAffinity.upstream),
        );

        // Line 3
        expect(
          textLayout.getPositionAtEndOfLine(const TextPosition(offset: 100)),
          const TextPosition(offset: 130, affinity: TextAffinity.upstream),
        );
      });

      group("moves a line >", () {
        group("up >", () {
          testWidgets("from the first line", (tester) async {
            await _pumpThreeLinePlainText(tester);

            final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
            expect(textLayout.getPositionOneLineUp(const TextPosition(offset: 5)), null);
          });

          testWidgets("from the last line", (tester) async {
            await _pumpThreeLinePlainText(tester);

            final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
            expect(
              textLayout.getPositionOneLineUp(const TextPosition(offset: 100)),
              const TextPosition(offset: 55, affinity: TextAffinity.upstream),
            );
          });
        });

        group("down >", () {
          testWidgets("from the last line", (tester) async {
            await _pumpThreeLinePlainText(tester);

            final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
            expect(textLayout.getPositionOneLineDown(const TextPosition(offset: 100)), null);
          });

          testWidgets("from the first line", (tester) async {
            await _pumpThreeLinePlainText(tester);

            final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
            expect(
              textLayout.getPositionOneLineDown(const TextPosition(offset: 5)),
              const TextPosition(offset: 53, affinity: TextAffinity.upstream),
            );
          });
        });
      });

      group("caret metrics >", () {
        testWidgets("aligns end-of-text downstream caret with larger inline child span", (tester) async {
          const text = "Huge Display";
          await tester.pumpWidget(
            _buildScaffold(
              child: SuperText(
                key: _textKey,
                richText: const TextSpan(
                  style: TextStyle(
                    color: Color(0xFF000000),
                    fontFamily: "Roboto",
                    fontSize: 13,
                  ),
                  children: [
                    TextSpan(
                      text: text,
                      style: TextStyle(fontSize: 32.5),
                    ),
                  ],
                ),
              ),
            ),
          );

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          const endPosition = TextPosition(offset: text.length);
          final lastCharBox = textLayout.getCharacterBox(const TextPosition(offset: text.length - 1))!;
          final positionOffset = textLayout.getOffsetAtPosition(endPosition);
          final caretOffset = textLayout.getOffsetForCaret(endPosition);
          final caretHeight = textLayout.getHeightForCaret(endPosition);

          expect(positionOffset.dy, closeTo(lastCharBox.top, 0.5));
          expect(caretOffset.dy, closeTo(lastCharBox.top, 0.5));
          expect(positionOffset.dx, closeTo(lastCharBox.right, 0.5));
          expect(caretOffset.dx, closeTo(lastCharBox.right, 0.5));
          expect(caretHeight, isNotNull);
          expect(caretHeight, closeTo(lastCharBox.toRect().height, 1.0));
        });

        testWidgets("keeps end-of-text downstream caret on trailing empty line after newline", (tester) async {
          const text = "First line\n";
          await tester.pumpWidget(
            _buildScaffold(
              child: SuperText(
                key: _textKey,
                richText: const TextSpan(
                  text: text,
                  style: _testTextStyle,
                ),
              ),
            ),
          );

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final firstLineOffset = textLayout.getOffsetForCaret(const TextPosition(offset: 0));
          final trailingLineOffset = textLayout.getOffsetForCaret(const TextPosition(offset: text.length));

          expect(trailingLineOffset.dx, closeTo(0.0, 0.5));
          expect(trailingLineOffset.dy, greaterThan(firstLineOffset.dy));
        });

        testWidgets("preserves native downstream caret metrics when fontSize is uniform", (tester) async {
          const text = "Drag me";
          const richText = TextSpan(
            text: "",
            style: TextStyle(
              color: Color(0xFF000000),
              fontFamily: "Roboto",
              fontSize: 24,
              height: 1.2,
            ),
            children: [
              TextSpan(
                text: text,
                style: TextStyle(
                  color: Color(0xFF000000),
                  fontFamily: "Roboto",
                  fontSize: 24,
                  height: 1.2,
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            _buildScaffold(
              child: SuperText(
                key: _textKey,
                richText: richText,
              ),
            ),
          );

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final renderParagraph = tester.renderObject<RenderLayoutAwareParagraph>(
            find.byType(LayoutAwareRichText),
          );
          const endPosition = TextPosition(offset: text.length);

          expect(
            textLayout.getOffsetForCaret(endPosition),
            renderParagraph.getOffsetForCaret(endPosition, Rect.zero),
          );
          expect(
            textLayout.getHeightForCaret(endPosition),
            renderParagraph.getFullHeightForCaret(endPosition),
          );
        });

        testWidgets("preserves native downstream caret metrics when text ends with a WidgetSpan", (tester) async {
          final richText = TextSpan(
            text: "",
            style: const TextStyle(
              color: Color(0xFF000000),
              fontFamily: "Roboto",
              fontSize: 20,
            ),
            children: [
              const TextSpan(text: "Hello"),
              WidgetSpan(
                alignment: PlaceholderAlignment.belowBaseline,
                baseline: TextBaseline.alphabetic,
                child: Container(width: 24, height: 40, color: const Color(0xFF000000)),
              ),
            ],
          );

          await tester.pumpWidget(
            _buildScaffold(
              child: SuperText(
                key: _textKey,
                richText: richText,
              ),
            ),
          );

          final textLayout = RenderSuperTextLayout.textLayoutFrom(_textKey)!;
          final renderParagraph = tester.renderObject<RenderLayoutAwareParagraph>(
            find.byType(LayoutAwareRichText),
          );
          // 5 chars ("Hello") + 1 placeholder char for WidgetSpan = 6.
          const endPosition = TextPosition(offset: 6);

          expect(
            textLayout.getOffsetForCaret(endPosition),
            renderParagraph.getOffsetForCaret(endPosition, Rect.zero),
          );
          expect(
            textLayout.getHeightForCaret(endPosition),
            renderParagraph.getFullHeightForCaret(endPosition),
          );
        });
      });
    });
  });
}

Future<void> _pumpThreeLinePlainText(WidgetTester tester) async {
  await tester.pumpWidget(
    _buildScaffold(
      child: SuperText(
        key: _textKey,
        richText: _threeLineSpan,
      ),
    ),
  );
}

Future<void> _pumpEmptyText(WidgetTester tester, {TextScaler? textScaler}) async {
  await tester.pumpWidget(
    _buildScaffold(
      child: SuperText(
        key: _textKey,
        richText: const TextSpan(text: "", style: _testTextStyle),
        textScaler: textScaler,
      ),
    ),
  );
}

Future<void> _pumpSingleCharacterText(WidgetTester tester, {TextScaler? textScaler}) async {
  await tester.pumpWidget(
    _buildScaffold(
      child: SuperText(
        key: _textKey,
        richText: _singleCharacterSpan,
        textScaler: textScaler,
      ),
    ),
  );
}

double _textHeight(WidgetTester tester) => tester.renderObject<RenderBox>(find.byKey(_textKey)).size.height;

final GlobalKey<State<StatefulWidget>> _textKey = GlobalKey(debugLabel: "super_text");

const _threeLineSpan = TextSpan(
  text: "This is some text. It is explicitly laid out in\n" // Line indices: 0 -> 47/48 (upstream/downstream)
      "multiple lines so that we don't need to guess\n" // Line indices: 48 ->  93/94 (upstream/downstream)
      "where the layout forces a line break", // Line indices: 94 -> 130
  style: _testTextStyle,
);

const _oneLineSpan = TextSpan(
  text: "This is some text. It is explicitly laid out in", // Line indices: 0 -> 46/47 (upstream/downstream)
  style: _testTextStyle,
);

const _singleCharacterSpan = TextSpan(
  text: "a",
  style: _testTextStyle,
);

const _testTextStyle = TextStyle(
  color: Color(0xFF000000),
  fontFamily: "Roboto",
  fontSize: 20,
);

const _primaryCaretStyle = CaretStyle(
  width: 2.0,
  color: Colors.black,
);
const _primaryHighlightStyle = SelectionHighlightStyle(
  color: defaultSelectionColor,
);

Widget _buildScaffold({
  required Widget child,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: child,
      ),
    ),
  );
}

/// Pumps a [SuperText] with the given [textDirection], displaying a selection
/// highlight beneath the text, inside a non-positioned [Stack], which is how
/// apps typically compose text layers.
Future<void> _pumpSuperTextWithSelectionHighlight(WidgetTester tester, TextDirection textDirection) async {
  await tester.pumpWidget(
    buildTestScaffold(
      child: Directionality(
        textDirection: textDirection,
        child: SuperText(
          key: superTextKey,
          richText: const TextSpan(text: "مرحبا بالعالم", style: _testTextStyle),
          textDirection: textDirection,
          layerBeneathBuilder: (context, textLayout) {
            return Stack(
              children: [
                TextLayoutSelectionHighlight(
                  textLayout: textLayout,
                  style: _primaryHighlightStyle,
                  selection: const TextSelection(baseOffset: 0, extentOffset: 5),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
