import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_text_layout/experimental_flow.dart';

import 'support/reference_paragraph.dart';

void main() {
  setUpAll(() async {
    // Chrome uses Flutter test fonts; native tests load both fixture fonts.
    if (kIsWeb) return;
    for (final font in [
      ('EditRoboto', 'Roboto-Regular.ttf'),
      ('EditMono', 'FiraMono-Regular.ttf')
    ]) {
      await (FontLoader(font.$1)
            ..addFont(
                rootBundle.load('packages/flow_layout_test_fonts/${font.$2}')))
          .load();
    }
  });

  const base =
      TextStyle(fontFamily: 'EditRoboto', fontSize: 20, color: Colors.black);
  final text =
      List.generate(24, (i) => 'alpha beta gamma delta item $i epsilon zeta. ')
          .join();

  testWidgets(
      'edited models preserve exact wrapping and interaction across insert delete and replace',
      (tester) async {
    for (final style in [
      base,
      base.copyWith(fontFamily: 'EditMono'),
      base.copyWith(letterSpacing: .7, wordSpacing: 2)
    ]) {
      final middle = text.length ~/ 2;
      final edits = [
        'changed$text',
        text.replaceRange(middle, middle, 'changed'),
        '${text}changed',
        text.replaceRange(middle, middle + 7, ''),
        text.replaceRange(middle, middle + 12, 'changed'),
        text.replaceRange(
            20, text.length - 20, 'a large unrelated replacement'),
      ];
      for (var edit = 0; edit < edits.length; edit++) {
        final normal = FlowLayoutController(), exact = FlowLayoutController();
        Future<void> show(String value, double width,
                {bool reference = false}) =>
            tester.pumpWidget(MaterialApp(
              home: DefaultTextStyle(
                  style: style,
                  child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final exhaustive in [false, if (reference) true])
                            SizedBox(
                                width: width,
                                child: ReferenceFlowParagraph(
                                  key: ValueKey(exhaustive),
                                  exhaustive: exhaustive,
                                  controller: exhaustive ? exact : normal,
                                  style: style,
                                  children: [FlowText(value, id: 'text')],
                                )),
                        ]),
                  )),
            ));
        await show(text, 600);
        await show(text, 320);
        for (final width in [320.0, 180.0, 600.0]) {
          await show(edits[edit], width, reference: true);
          _compare(normal.layout!, exact.layout!, edits[edit].length);
        }
        final render = tester.renderObject<RenderFlowParagraph>(
            find.byKey(const ValueKey(false)));
        if (edit < 5) {
          expect(render.debugCompactIncrementalBuilds, greaterThan(0));
        }
        expect(render.debugCompactUnits, lessThanOrEqualTo(65536));
        await tester.pumpWidget(const SizedBox.shrink());
        normal.dispose();
        exact.dispose();
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'style changes and font invalidation keep edited cache results exact',
      (tester) async {
    final normal = FlowLayoutController(), exact = FlowLayoutController();
    var value = text;
    Future<void> show(TextStyle style) => tester.pumpWidget(MaterialApp(
          home: DefaultTextStyle(
              style: style,
              child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final exhaustive in [false, true])
                        SizedBox(
                            width: 230,
                            child: ReferenceFlowParagraph(
                              key: ValueKey(exhaustive),
                              exhaustive: exhaustive,
                              controller: exhaustive ? exact : normal,
                              style: style,
                              children: [FlowText(value, id: 'text')],
                            )),
                    ]),
              )),
        ));
    for (final style in [
      base,
      base.copyWith(fontFamilyFallback: ['EditMono']),
      base.copyWith(fontFeatures: [const ui.FontFeature.disable('liga')]),
      base.copyWith(
          shadows: [const Shadow(color: Colors.blue, offset: Offset(1, 1))]),
      base.copyWith(inherit: false),
      base.copyWith(letterSpacing: -1),
      base.copyWith(foreground: Paint()..color = Colors.green),
      base,
    ]) {
      await show(style);
      value = '${value}changed';
      await show(style);
      _compare(normal.layout!, exact.layout!, value.length);
    }
    final render = tester
        .renderObject<RenderFlowParagraph>(find.byKey(const ValueKey(false)));
    final before = render.debugCompactIncrementalBuilds;
    await tester.binding.handleSystemMessage({'type': 'fontsChange'});
    value = '${value}changed';
    await show(base);
    expect(render.debugCompactIncrementalBuilds, before);
    _compare(normal.layout!, exact.layout!, value.length);
    await tester.pumpWidget(const SizedBox.shrink());
    normal.dispose();
    exact.dispose();
    expect(tester.takeException(), isNull);
  });
}

void _compare(FlowLayoutSnapshot a, FlowLayoutSnapshot b, int length) {
  expect(a.size, b.size);
  expect(
      a.fragments.map((f) => (f.range, f.bounds, f.line, f.baseline)),
      orderedEquals(
          b.fragments.map((f) => (f.range, f.bounds, f.line, f.baseline))));
  for (final fragment in a.fragmentsFor('text')) {
    for (final offset in [fragment.range.start, fragment.range.end]) {
      expect(a.caretFor(FlowPosition('text', offset)),
          b.caretFor(FlowPosition('text', offset)));
    }
    expect(a.positionNearestTo(fragment.bounds.center),
        b.positionNearestTo(fragment.bounds.center));
  }
  final selection = FlowSelection(
      const FlowPosition('text', 0), FlowPosition('text', length));
  expect(a.boxesForSelection(selection), b.boxesForSelection(selection));
}
