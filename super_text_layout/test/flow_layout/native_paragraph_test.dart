import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_text_layout/experimental_flow.dart';

typedef _Span = (String, String, TextStyle);
const _base = TextStyle(
    fontFamily: 'NativeFlow', fontSize: 16, height: 1.5, color: Colors.black);

Future<RenderFlowParagraph> _show(WidgetTester tester,
    FlowLayoutController controller, List<_Span> spans, double width,
    {FlowRegionProvider? regions,
    List<Widget>? children,
    TextStyle paragraphStyle = _base}) async {
  await tester.pumpWidget(MaterialApp(
      home: DefaultTextStyle(
          style: paragraphStyle,
          child: SingleChildScrollView(
              child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                      width: width,
                      child: FlowParagraph(
                          controller: controller,
                          regions: regions,
                          style: paragraphStyle,
                          children: children ??
                              [
                                for (final s in spans)
                                  FlowText(s.$2, id: s.$1, style: s.$3)
                              ])))))));
  expect(tester.takeException(), isNull);
  return tester.renderObject<RenderFlowParagraph>(find.byType(FlowParagraph));
}

TextPainter _oracle(List<_Span> spans, double width) => TextPainter(
    text: TextSpan(
        style: _base,
        children: [for (final s in spans) TextSpan(text: s.$2, style: s.$3)]),
    textDirection: TextDirection.ltr,
    strutStyle: StrutStyle.fromTextStyle(_base))
  ..layout(maxWidth: width);

void main() {
  setUpAll(() async {
    await (FontLoader('NativeFlow')
          ..addFont(rootBundle
              .load('packages/flow_layout_test_fonts/Roboto-Regular.ttf')))
        .load();
  });
  testWidgets(
      'native text and interaction geometry match Flutter across styles scripts and widths',
      (tester) async {
    final controller = FlowLayoutController();
    for (final text in [
      'ordinary words office affinity AVATAR To and a long final sentence with ¶',
      '“Łódź” isn’t ASCII — café cafe\u0301 and Ελληνικά Русский текст.',
      '中文排版（标点）测试。👩‍👩‍👧‍👦 👨🏽‍💻 🇯🇵 and final words',
      'abc العربية 123 (مرحبا) xyz and more text for wrapping',
      '',
    ]) {
      final spans = <_Span>[
        ('first', 'Before ', _base),
        (
          'text',
          text,
          _base.copyWith(
              color: Colors.blue, decoration: TextDecoration.underline)
        ),
        ('empty', '', _base),
        (
          'last',
          ' after the content.',
          _base.copyWith(fontSize: 21, fontWeight: FontWeight.bold)
        ),
      ];
      for (final width in [320.0, 160.0, 75.0, 240.0]) {
        final render = await _show(tester, controller, spans, width);
        expect(render.debugUsesNativeParagraph, isTrue);
        expect(render.debugCompactBuilds, 0);
        expect(render.debugTextAnalysisBuilds, 0);
        final painter = _oracle(spans, width);
        final layout = controller.layout!;
        expect(layout.size.height, painter.height);
        expect(layout.lines.length, painter.computeLineMetrics().length);
        var global = 0;
        for (final span in spans) {
          final selection = FlowSelection(
              FlowPosition(span.$1, 0), FlowPosition(span.$1, span.$2.length));
          expect(
              layout.boxesForSelection(selection),
              painter
                  .getBoxesForSelection(TextSelection(
                      baseOffset: global,
                      extentOffset: global + span.$2.length))
                  .map((b) => b.toRect())
                  .toList());
          expect(layout.fragmentsFor(span.$1), isNotEmpty);
          final fragments = layout.fragmentsFor(span.$1);
          for (var offset = 0; offset < span.$2.length; offset++) {
            expect(
                fragments.any(
                    (f) => f.range.start <= offset && offset < f.range.end),
                isTrue,
                reason: 'Missing fragment range for ${span.$1}: $offset');
          }

          for (var offset = 0; offset <= span.$2.length; offset++) {
            for (final affinity in TextAffinity.values) {
              final position =
                  TextPosition(offset: global + offset, affinity: affinity);
              final prototype =
                  Rect.fromLTWH(0, 0, 1, painter.preferredLineHeight);
              final caret = painter.getOffsetForCaret(position, prototype) &
                  Size(1, painter.getFullHeightForCaret(position, prototype));
              expect(
                  layout.caretFor(
                      FlowPosition(span.$1, offset, affinity: affinity)),
                  caret);
            }
          }
          global += span.$2.length;
        }
        for (final line in layout.lines) {
          for (final x in [0.0, width / 2, width + 50]) {
            final point = Offset(x, line.top + line.height / 2);
            final expected = painter.getPositionForOffset(point);
            final position = layout.positionNearestTo(point)!;
            var rank = 0;
            for (final span in spans) {
              if (span.$1 == position.participant) break;
              rank += span.$2.length;
            }
            expect(rank + position.offset, expected.offset);
            expect(position.affinity, expected.affinity);
          }
        }
        painter.dispose();
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets(
      'native text includes empty paragraphs and styles that need no approximation',
      (tester) async {
    final controller = FlowLayoutController();
    for (final style in [
      _base,
      _base.copyWith(letterSpacing: -2),
      _base.copyWith(fontFeatures: const [ui.FontFeature.disable('liga')]),
      _base.copyWith(fontVariations: const [ui.FontVariation('wght', 500)]),
      _base.copyWith(foreground: Paint()..color = Colors.red),
    ]) {
      for (final text in ['', 'office affinity Wi WiWi final words']) {
        final render =
            await _show(tester, controller, [('text', text, style)], 180);
        expect(render.debugUsesNativeParagraph, isTrue);
        expect(controller.layout!.caretFor(const FlowPosition('text', 0)),
            isNotNull);
        expect(controller.layout!.positionNearestTo(Offset.zero)!.participant,
            'text');
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets(
      'fractional native line heights match Flutter for nonempty and empty text',
      (tester) async {
    final controller = FlowLayoutController();
    for (final size in [13.0, 15.0, 17.0]) {
      final style = _base.copyWith(fontSize: size);
      for (final text in ['', 'ordinary text with fractional line height']) {
        final render = await _show(
            tester, controller, [('text', text, style)], 180,
            paragraphStyle: style);
        expect(render.debugUsesNativeParagraph, isTrue);
        final painter = TextPainter(
            text: TextSpan(
                style: style, children: [TextSpan(text: text, style: style)]),
            textDirection: TextDirection.ltr,
            strutStyle: StrutStyle.fromTextStyle(style))
          ..layout(maxWidth: 180);
        expect(controller.layout!.size.height, painter.height);
        painter.dispose();
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets(
      'edits owner changes region transitions and disposal keep current native geometry',
      (tester) async {
    final controller = FlowLayoutController();
    var render = await _show(
        tester, controller, [('old', 'before ordinary text', _base)], 180);
    expect(render.debugNativeParagraphAlive, isTrue);
    await _show(
        tester,
        controller,
        [
          (
            'new',
            'edited ordinary text and more words',
            _base.copyWith(fontSize: 22)
          )
        ],
        160);
    expect(controller.layout!.fragmentsFor('old'), isEmpty);
    expect(controller.layout!.fragmentsFor('new'), isNotEmpty);
    expect(
        controller.layout!.caretFor(const FlowPosition('new', 4)), isNotNull);
    await _show(tester, controller,
        [('new', 'edited ordinary text and more words', _base)], 160,
        regions: RectangularFlowRegions(
            obstacles: const [Rect.fromLTWH(60, 0, 30, 40)]));
    expect(render.debugUsesNativeParagraph, isFalse);
    await _show(tester, controller,
        [('last', 'native layout restored after flow', _base)], 240);
    expect(render.debugUsesNativeParagraph, isTrue);
    expect(controller.layout!.fragmentsFor('new'), isEmpty);
    expect(controller.layout!.fragmentsFor('last'), isNotEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(render.debugNativeParagraphAlive, isFalse);
    controller.dispose();
  });

  testWidgets(
      'obstacles decorations boxes controls and custom regions retain flow layout',
      (tester) async {
    final controller = FlowLayoutController();
    for (final text in [
      'first\nsecond',
      'one\u00a0two',
      'soft\u00adhyphen',
      'tab\tfield',
      'a\u2060b'
    ]) {
      final render =
          await _show(tester, controller, [('text', text, _base)], 100);
      expect(render.debugUsesNativeParagraph, isFalse);
    }
    for (final regions in [
      RectangularFlowRegions(obstacles: const [Rect.fromLTWH(50, 0, 30, 40)]),
      _CustomRegions()
    ]) {
      final render = await _show(tester, controller,
          [('text', 'ordinary words after the obstacle', _base)], 180,
          regions: regions);
      expect(render.debugUsesNativeParagraph, isFalse);
    }
    for (final children in <List<Widget>>[
      [
        const FlowText('ordinary words'),
        const FlowBox(child: SizedBox(width: 20, height: 20))
      ],
      [const FlowDecoration(child: FlowText('decorated ordinary words'))],
    ]) {
      final render =
          await _show(tester, controller, [], 180, children: children);
      expect(render.debugUsesNativeParagraph, isFalse);
    }
    final render = await _show(
        tester, controller, [('text', 'ordinary words', _base)], 180);
    expect(render.debugUsesNativeParagraph, isTrue);
    await tester.binding.handleSystemMessage({'type': 'fontsChange'});
    expect(
        controller.layout!.caretFor(const FlowPosition('text', 4)), isNotNull);
    await tester.pump();
    expect(render.debugUsesNativeParagraph, isTrue);
    expect(
        controller.layout!.caretFor(const FlowPosition('text', 4)), isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}

class _CustomRegions extends FlowRegionProvider {
  @override
  FlowLineSpace spaceFor(
          {required double top,
          required double height,
          required double width}) =>
      FlowLineSpace([Rect.fromLTWH(0, top, width, height)]);
}
