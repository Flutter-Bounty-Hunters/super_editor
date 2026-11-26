import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_text_layout/experimental_flow.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('EmptyLineCode')
          ..addFont(rootBundle
              .load('packages/flow_layout_test_fonts/FiraMono-Regular.ttf')))
        .load();
  });
  testWidgets('blank code lines keep valid metrics at fractional line heights',
      (tester) async {
    final controller = FlowLayoutController();
    const text = 'using Autodesk;\n\nclass Drawing {}\n';
    for (final size in [13.0, 15.0, 17.0]) {
      final style =
          TextStyle(fontFamily: 'EmptyLineCode', fontSize: size, height: 1.5);
      await tester.pumpWidget(MaterialApp(
          home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                  width: 500,
                  child: FlowParagraph(
                      controller: controller,
                      style: style,
                      children: [FlowText(text, id: 'code', style: style)])))));
      expect(tester.takeException(), isNull);
      final layout = controller.layout!;
      expect(layout.lines.length, greaterThan(2));
      final fragments = layout.fragmentsFor('code');
      expect(fragments.first.range.start, 0);
      // Fragment ranges describe visible text, excluding the final control.
      expect(fragments.last.range.end, text.length - 1);
      for (final line in layout.lines) {
        expect(line.height, greaterThan(0));
        expect(
            line.baseline, inInclusiveRange(line.top, line.top + line.height));
      }
      final blank = layout.lines[1];
      final position =
          layout.positionNearestTo(Offset(0, blank.top + blank.height / 2))!;
      final caret = layout.caretFor(position)!;
      expect(caret.top, inInclusiveRange(blank.top, blank.top + blank.height));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}
