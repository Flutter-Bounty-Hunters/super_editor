import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_text_layout/experimental_flow.dart';
import 'support/reference_paragraph.dart';

const _style = TextStyle(
    fontFamily: 'RetainedRich', fontSize: 18, height: 1.5, color: Colors.black);

void main() {
  setUpAll(() async {
    await (FontLoader('RetainedRich')
          ..addFont(rootBundle
              .load('packages/flow_layout_test_fonts/Roboto-Regular.ttf')))
        .load();
  });

  testWidgets(
      'retained Unicode decorated text matches exhaustive geometry through resize and edits',
      (tester) async {
    final actual = FlowLayoutController(), reference = FlowLayoutController();
    var text = '“∀ n : ℕ, n + 0 = n” • α → β; e\u0301 😀 中文 office affinity ';
    var padding = const EdgeInsets.fromLTRB(3, 2, 7, 4);
    var style = _style;
    var owner = 'code';
    Future<RenderFlowParagraph> show(double width,
        {bool obstacle = false}) async {
      await tester.pumpWidget(MaterialApp(
          home: SingleChildScrollView(
              child: Column(children: [
        for (final exact in [false, true])
          SizedBox(
              width: width,
              child: DefaultTextStyle(
                  style: style,
                  child: ReferenceFlowParagraph(
                      key: ValueKey(exact),
                      exhaustive: exact,
                      controller: exact ? reference : actual,
                      style: style,
                      regions: RectangularFlowRegions(
                          obstacles: obstacle
                              ? [Rect.fromLTWH(width / 3, 0, width / 4, 70)]
                              : []),
                      children: [
                        const FlowText('Before • ', id: 'before'),
                        FlowDecoration(
                            id: 'outer',
                            padding: padding,
                            radius: 8,
                            child: FlowSequence(children: [
                              FlowText(text,
                                  id: owner,
                                  style: const TextStyle(
                                      fontStyle: FontStyle.italic)),
                              const FlowDecoration(
                                  id: 'inner',
                                  padding: EdgeInsets.symmetric(horizontal: 2),
                                  child: FlowText('nested code words',
                                      id: 'nested',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                            ])),
                        const FlowBox(
                            id: 'widget',
                            child: SizedBox(width: 42, height: 34)),
                        const FlowText(' after the chip with more words',
                            id: 'after'),
                      ]))),
      ]))));
      expect(tester.takeException(), isNull);
      _compare(actual.layout!, reference.layout!);
      return tester
          .renderObject<RenderFlowParagraph>(find.byKey(const ValueKey(false)));
    }

    var render = await show(380);
    final hits = render.debugTextWidthHits;
    for (final width in [320.0, 200.0, 120.0, 380.0]) {
      await show(width);
      await show(width, obstacle: true);
    }
    expect(render.debugTextWidthHits, greaterThan(hits));
    expect(render.debugRetainedBreakEntries, greaterThan(0));
    for (final at in [0, text.length ~/ 2, text.length]) {
      text = text.replaceRange(at, at, 'inserted ');
      await show(170);
    }
    padding = const EdgeInsets.fromLTRB(11, 6, 1, 0);
    owner = 'replacement-owner';
    await show(200);
    style = _style.copyWith(
        letterSpacing: -1, fontFeatures: const [FontFeature.disable('liga')]);
    await show(200);
    await tester.binding.handleSystemMessage({'type': 'fontsChange'});
    expect(render.debugTextWidthEntries, 0);
    expect(render.debugRetainedBreakEntries, 0);
    expect(render.debugRetainedGlyphEntries, 0);
    // Clearing guidance must not invalidate the published snapshot's resources.
    expect(
        actual.layout!.caretFor(FlowPosition(owner, text.length)), isNotNull);
    await tester.pump();
    _compare(actual.layout!, reference.layout!);
    await tester.pumpWidget(const SizedBox());
    expect(render.debugRetainedBreakEntries, 0);
    expect(render.debugRetainedGlyphEntries, 0);
    expect(render.debugRetainedBreakUnits, 0);
    expect(render.debugTextShapeLive, 0);
    actual.dispose();
    reference.dispose();
  });

  testWidgets('retained keys snapshot caller-owned style lists',
      (tester) async {
    final actual = FlowLayoutController(), reference = FlowLayoutController();
    final features = <FontFeature>[const FontFeature.enable('liga')];
    final fallback = <String>['serif'];
    final style =
        _style.copyWith(fontFeatures: features, fontFamilyFallback: fallback);
    Future<void> show() async {
      await tester.pumpWidget(MaterialApp(
          home: SingleChildScrollView(
              child: Column(children: [
        for (final exact in [false, true])
          SizedBox(
              width: 210,
              child: DefaultTextStyle(
                  style: style,
                  child: ReferenceFlowParagraph(
                      key: ValueKey(exact),
                      exhaustive: exact,
                      controller: exact ? reference : actual,
                      style: style,
                      children: const [
                        FlowDecoration(
                            id: 'decoration',
                            padding: EdgeInsets.all(3),
                            child: FlowText(
                                'office affinity “quotes” ffi fl glyph words ',
                                id: 'text'))
                      ]))),
      ]))));
      _compare(actual.layout!, reference.layout!);
    }

    await show();
    features[0] = const FontFeature.disable('liga');
    fallback[0] = 'monospace';
    await show();
    features[0] = const FontFeature.enable('liga');
    fallback[0] = 'serif';
    await show();
    await tester.pumpWidget(const SizedBox());
    actual.dispose();
    reference.dispose();
  });

  testWidgets('mutable Paint bypasses retained rich measurements and guidance',
      (tester) async {
    final controller = FlowLayoutController();
    final paint = Paint()..color = Colors.red;
    Future<void> show() => tester.pumpWidget(MaterialApp(
        home: SizedBox(
            width: 140,
            child: FlowParagraph(
                controller: controller,
                style: _style.copyWith(foreground: paint),
                children: const [
                  FlowDecoration(
                      padding: EdgeInsets.all(3),
                      child: FlowText('“styled” code with enough words to wrap',
                          id: 'text'))
                ]))));
    await show();
    final render =
        tester.renderObject<RenderFlowParagraph>(find.byType(FlowParagraph));
    expect(render.debugTextWidthEntries, 0);
    expect(render.debugRetainedBreakEntries, 0);
    expect(render.debugRetainedGlyphEntries, 0);
    paint.color = Colors.blue;
    await show();
    expect(render.debugTextWidthEntries, 0);
    expect(render.debugRetainedBreakEntries, 0);
    expect(render.debugRetainedGlyphEntries, 0);
    await tester.pumpWidget(const SizedBox());
    expect(render.debugTextShapeLive, 0);
    controller.dispose();
  });

  testWidgets(
      'retained guidance has bounded resources and releases them on detach',
      (tester) async {
    final controller = FlowLayoutController();
    final text = List.generate(100, (i) => 'word$i “text” ').join();
    await tester.pumpWidget(MaterialApp(
        home: SingleChildScrollView(
            child: SizedBox(
                width: 110,
                child: FlowParagraph(
                    controller: controller,
                    style: _style,
                    children: [
                      FlowDecoration(
                          padding: const EdgeInsets.all(3),
                          child: FlowText(text, id: 'text'))
                    ])))));
    final render =
        tester.renderObject<RenderFlowParagraph>(find.byType(FlowParagraph));
    expect(render.debugRetainedBreakEntries, inInclusiveRange(1, 64));
    expect(render.debugRetainedBreakUnits, lessThanOrEqualTo(65536));
    expect(render.debugRetainedGlyphEntries, inInclusiveRange(1, 128));
    expect(render.debugRetainedGlyphUnits, lessThanOrEqualTo(65536));
    expect(render.debugTextWidthEntries, lessThanOrEqualTo(4096));
    expect(render.debugTextWidthUnits, lessThanOrEqualTo(2097152));
    await tester.pumpWidget(const SizedBox());
    expect(render.debugRetainedBreakEntries, 0);
    expect(render.debugRetainedGlyphEntries, 0);
    expect(render.debugRetainedBreakUnits, 0);
    expect(render.debugTextShapeLive, 0);
    controller.dispose();
  });
}

void _compare(FlowLayoutSnapshot a, FlowLayoutSnapshot b) {
  expect(a.size, b.size);
  expect(a.lineRetries, b.lineRetries);
  expect(
      a.fragments
          .map((f) => (f.participant, f.range, f.bounds, f.line, f.baseline)),
      orderedEquals(b.fragments
          .map((f) => (f.participant, f.range, f.bounds, f.line, f.baseline))));
  expect(a.lines.map((l) => (l.top, l.height, l.baseline)),
      orderedEquals(b.lines.map((l) => (l.top, l.height, l.baseline))));
  for (final fragment in a.fragments.where((f) => f.range.isValid)) {
    for (final offset in [fragment.range.start, fragment.range.end]) {
      for (final affinity in TextAffinity.values) {
        final position =
            FlowPosition(fragment.participant, offset, affinity: affinity);
        expect(a.caretFor(position), b.caretFor(position));
      }
    }
    expect(
        a.boxesForSelection(FlowSelection(
            FlowPosition(fragment.participant, fragment.range.start),
            FlowPosition(fragment.participant, fragment.range.end))),
        b.boxesForSelection(FlowSelection(
            FlowPosition(fragment.participant, fragment.range.start),
            FlowPosition(fragment.participant, fragment.range.end))));
    expect(a.positionNearestTo(fragment.bounds.center),
        b.positionNearestTo(fragment.bounds.center));
  }
}
