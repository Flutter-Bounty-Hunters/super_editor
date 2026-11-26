import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_text_layout/experimental_flow.dart';
import 'support/reference_paragraph.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('LatinFit')
          ..addFont(rootBundle
              .load('packages/flow_layout_test_fonts/Roboto-Regular.ttf')))
        .load();
  });
  testWidgets(
      'styled Latin-1 text retains exact geometry without exhaustive resize shaping',
      (tester) async {
    final fast = FlowLayoutController(), exact = FlowLayoutController();
    const style = TextStyle(
        fontFamily: 'LatinFit', fontSize: 16, height: 1.5, color: Colors.black);
    for (final suffix in ['¶', '©', 'é', 'ñ', 'ø', 'ÿ']) {
      for (final width in [320.0, 267.0, 213.0, 399.0]) {
        await tester.pumpWidget(MaterialApp(
            home: SingleChildScrollView(
                child: Column(children: [
          for (final reference in [false, true])
            SizedBox(
                width: width,
                child: ReferenceFlowParagraph(
                    key: ValueKey(reference),
                    exhaustive: reference,
                    controller: reference ? exact : fast,
                    style: style,
                    children: [
                      const FlowText(
                          'The GET method requests transfer of a current ',
                          id: 'intro',
                          style: style),
                      FlowText('selected representation',
                          id: 'link',
                          style: style.copyWith(
                              color: Colors.blue,
                              decoration: TextDecoration.underline)),
                      const FlowText(
                          ' for the target resource. A successful response reflects the quality of sameness identified by the target URI. Applications that produce a URI for each important resource can benefit from performance optimizations while enabling their reuse by other applications, creating a network effect that promotes further expansion of the Web.',
                          id: 'body',
                          style: style),
                      FlowText(suffix,
                          id: 'marker',
                          style: style.copyWith(
                              color: Colors.blue,
                              decoration: TextDecoration.underline)),
                    ])),
        ]))));
        expect(tester.takeException(), isNull);
        final actual = fast.layout!, expected = exact.layout!;
        expect(actual.size, expected.size);
        expect(
            actual.fragments.map(
                (f) => (f.participant, f.range, f.bounds, f.line, f.baseline)),
            orderedEquals(expected.fragments.map((f) =>
                (f.participant, f.range, f.bounds, f.line, f.baseline))));
        expect(actual.fragmentsFor('marker'), isNotEmpty);
        for (final f in actual.fragments) {
          for (final offset in [f.range.start, f.range.end]) {
            final position = FlowPosition(f.participant, offset);
            expect(actual.caretFor(position), expected.caretFor(position));
          }
          expect(actual.positionNearestTo(f.bounds.center),
              expected.positionNearestTo(f.bounds.center));
        }
        const selection =
            FlowSelection(FlowPosition('intro', 4), FlowPosition('marker', 1));
        expect(actual.boxesForSelection(selection),
            expected.boxesForSelection(selection));
        final render = tester.renderObject<RenderFlowParagraph>(
            find.byKey(const ValueKey(false)));
        final reference = tester.renderObject<RenderFlowParagraph>(
            find.byKey(const ValueKey(true)));
        expect(render.debugCompactRejections, greaterThan(0));
        expect(render.debugTextShapeBuilds,
            lessThan(reference.debugTextShapeBuilds / 4));
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    fast.dispose();
    exact.dispose();
  });
}
