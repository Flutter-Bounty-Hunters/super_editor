import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html;
import 'package:performance/fixtures/rich_samples/catalog.dart';
import 'package:performance/fixtures/rich_samples/floating_document.dart';
import 'package:performance/fixtures/rich_samples/widgets.dart';
import 'package:performance/src/pretext/fixtures.dart';
import 'package:performance/src/pretext/paragraph.dart';
import 'package:performance/src/rich_samples.dart';
import 'package:super_text_layout/experimental_flow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<RichSample> samples;
  setUpAll(() async {
    samples = await RichSample.load();
    for (final font in [
      ('FlowBenchmark', 'Roboto-Regular.ttf'),
      ('FlowBenchmarkCode', 'FiraMono-Regular.ttf')
    ]) {
      await (FontLoader(font.$1)
            ..addFont(rootBundle.load('assets/fonts/${font.$2}')))
          .load();
    }
  });
  test(
      'gallery contains actual documents, full GPT conversations and public chat',
      () {
    expect(samples.map((s) => s.id), [
      'wikipedia-ada-portrait',
      'rfc9110-get',
      'wildchat-63',
      'wildchat-170',
      'zulip-docs-thread',
      'chatgpt-docs-review'
    ]);
    for (final sample in samples.where((s) => s.kind != 'chatgpt')) {
      expect(sample.source, startsWith('https://'));
      expect(
          File('assets/samples/authentic/${sample.data['capture']}')
              .existsSync(),
          isTrue);
    }
    final rfc = samples[1];
    expect(html.parseFragment(rfc.data['html'] as String).querySelectorAll('p'),
        hasLength(8));
    for (final sample in samples.where((s) => s.id.startsWith('wildchat'))) {
      final original = jsonDecode(
          File('assets/samples/authentic/${sample.data['capture']}')
              .readAsStringSync()) as Map;
      final messages = sample.messages;
      expect(messages.length, (original['conversation'] as List).length);
      for (var i = 0; i < messages.length; i++) {
        expect(messages[i]['markdown'], original['conversation'][i]['content']);
        expect(messages[i]['author'], original['conversation'][i]['role']);
      }
      expect(original.keys, isNot(contains('hashed_ip')));
    }
    expect(samples[4].messages.map((m) => m['id']),
        ['571712464', '571712677', '572369490']);
    expect(samples[4].messages.last['html'], contains('data-user-id="459227"'));
    expect(
        samples[4].messages.last['html'], contains('oOPaUD80jAN408-FB8cK1hK5'));
  });

  Future<void> show(WidgetTester tester, RichSample sample, double width,
      {ComparisonEngine engine = ComparisonEngine.flow}) async {
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
            body: SingleChildScrollView(
                child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                        width: width,
                        child: RichSampleBody(
                            key: ValueKey(sample.id),
                            sample: sample,
                            engine: engine)))))));
    await tester.pump();
  }

  testWidgets('all complete examples lay out at narrow and wide widths',
      (tester) async {
    for (final sample in samples) {
      for (final width in [320.0, 640.0, 900.0]) {
        await show(tester, sample, width);
        expect(tester.takeException(), isNull,
            reason: '${sample.id} at $width');
        final paragraphs =
            tester.widgetList<FlowParagraph>(find.byType(FlowParagraph));
        expect(paragraphs, isNotEmpty, reason: sample.id);
        for (final paragraph in paragraphs) {
          final layout = paragraph.controller.layout!;
          expect(layout.size.height.isFinite, isTrue);
          expect(layout.lines, isNotEmpty);
          expect(
              layout.fragments.every(
                  (f) => f.bounds.width.isFinite && f.bounds.height.isFinite),
              isTrue);
        }
      }
    }
  });

  testWidgets(
      'real infobox excludes article fragments across blocks and resize',
      (tester) async {
    final sample = samples.first;
    for (final width in [900.0, 640.0, 320.0, 820.0]) {
      await show(tester, sample, width);
      final document = find.byType(FloatingSourceDocument);
      final sidebar = find.byKey(const ValueKey('source-infobox'));
      final box = tester.getRect(sidebar);
      final origin = tester.getTopLeft(document);
      var rightOfOrigin = false;
      for (final element in find
          .descendant(of: document, matching: find.byType(FlowParagraph))
          .evaluate()) {
        // Metadata paragraphs are inside the obstacle, not body text.
        if (element.findAncestorWidgetOfExactType<SourceInfobox>() != null) {
          continue;
        }
        final paragraph = element.widget as FlowParagraph;
        final render = element.renderObject! as RenderBox;
        for (final fragment in paragraph.controller.layout!.fragments) {
          final rect = fragment.bounds.shift(render.localToGlobal(Offset.zero));
          if (rect.isEmpty) continue;
          expect(rect.overlaps(box.deflate(.1)), isFalse,
              reason: 'article intersects infobox at $width');
          if (rect.left > origin.dx + 100 && rect.top > box.bottom) {
            rightOfOrigin = true;
          }
        }
      }
      if (width < 640) {
        final firstBody = find
            .descendant(of: document, matching: find.byType(SourceBlockView))
            .evaluate()
            .firstWhere((e) =>
                e.findAncestorWidgetOfExactType<SourceInfobox>() == null);
        expect(
            (firstBody.renderObject! as RenderBox)
                .localToGlobal(Offset.zero)
                .dy,
            greaterThan(box.bottom));
      } else {
        expect(box.left, greaterThan(origin.dx));
        expect(rightOfOrigin, isTrue,
            reason: 'body regains width below the actual obstacle');
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('genuine mention is atomic and real attachments load locally',
      (tester) async {
    await show(tester, samples[4], 320);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mention-459227')), findsOneWidget);
    expect(find.byKey(const ValueKey('source-attachment')), findsOneWidget);
    expect(
        tester
            .widgetList<Image>(find.byType(Image))
            .every((image) => image.image is AssetImage),
        isTrue);
    final box = tester
        .element(find.byKey(const ValueKey('mention-459227')))
        .findAncestorWidgetOfExactType<FlowBox>()!;
    final paragraph = tester
        .element(find.byKey(const ValueKey('mention-459227')))
        .findAncestorWidgetOfExactType<FlowParagraph>()!;
    expect(paragraph.controller.layout!.fragmentsFor(box.id!), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ChatGPT thread keeps image, chips and flow content through resize',
      (tester) async {
    final sample = samples.last;
    expect(sample.sourceCase, contains('Authored'));
    expect(sample.messages, hasLength(6));
    for (final width in [320.0, 640.0, 900.0]) {
      await show(tester, sample, width);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('source-attachment')), findsOneWidget);
      expect(find.byType(FlowBox), findsAtLeastNWidgets(10));
      expect(find.byType(FlowDecoration), findsAtLeastNWidgets(20));
      expect(find.byType(InlineFraction), findsNWidgets(2));
      for (final element in find.byType(InlineFraction).evaluate()) {
        final box = element.findAncestorWidgetOfExactType<FlowBox>()!;
        final paragraph =
            element.findAncestorWidgetOfExactType<FlowParagraph>()!;
        final fragments = paragraph.controller.layout!.fragmentsFor(box.id!);
        expect(fragments, hasLength(1), reason: 'Fractions stay atomic');
        expect(fragments.single.bounds.height, greaterThan(28));
      }
      if (width == 320) {
        final wrapped = find
            .byType(FlowText)
            .evaluate()
            .where((e) => (e.widget as FlowText)
                .text
                .startsWith('simp only [List.map_map'))
            .any((e) {
          final text = e.widget as FlowText;
          final paragraph = e.findAncestorWidgetOfExactType<FlowParagraph>()!;
          return paragraph.controller.layout!
                  .fragmentsFor(text.id!)
                  .map((f) => f.line)
                  .toSet()
                  .length >
              1;
        });
        expect(wrapped, isTrue,
            reason: 'Long inline code must exercise fragmentation');
      }

      expect(find.byType(SourceCodeBlock), findsNWidgets(2));
      final bubbles = find.byKey(const ValueKey('bubble-docs-user-1'));
      expect(tester.getSize(bubbles).width, lessThan(width));
      final image = find.byKey(const ValueKey('image-docs-user-1'));
      final file = find.byKey(const ValueKey('file-docs-user-1'));
      expect(tester.getRect(image).bottom, lessThan(tester.getRect(file).top));
      expect(
          tester.getRect(file).bottom, lessThan(tester.getRect(bubbles).top));
      expect(tester.getRect(image).right,
          closeTo(tester.getRect(bubbles).right, .01));
      expect(find.descendant(of: bubbles, matching: find.byType(Image)),
          findsNothing);
      expect(
          find.descendant(
              of: bubbles, matching: find.byType(SourceReferenceChip)),
          findsNothing);
      expect(find.text('ChatGPT'), findsNothing);
      expect(find.byTooltip('Copy code'), findsNothing);
      expect(find.text('Copy code'), findsNWidgets(2));

      final text = tester
          .widgetList<FlowText>(find.byType(FlowText))
          .map((w) => w.text)
          .join();
      expect(text, contains('Handoff for Mina'));
      expect(text, contains('"accessibilityReview": "pending"'));
    }
    await tester.tap(find.text('mobile-review.md').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Goal: make a mathematical reference page'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('source code retains explicit lines and fenced formatting',
      (tester) async {
    final sample = samples[3];
    await show(tester, sample, 320);
    final blocks = [
      for (final m in sample.messages)
        ...sourceBlocks(m['markdown'] as String, markdown: true)
    ];
    final code =
        blocks.where((b) => b.isCode).map((b) => b.element.text).toList();
    expect(code, isNotEmpty);
    expect(
        tester
            .widgetList<SourceCodeBlock>(find.byType(SourceCodeBlock))
            .map((b) => b.text)
            .toList(),
        code);
    final texts =
        tester.widgetList<FlowText>(find.byType(FlowText)).map((t) => t.text);
    for (final line
        in code.expand((c) => c.split('\n')).where((line) => line.isNotEmpty)) {
      expect(texts, contains(line));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'both packages retain complete supported content and styles through resize',
      (tester) async {
    for (final sample in samples.where((s) => s.hasPretextAdapter)) {
      await show(tester, sample, 320);
      final sourceText = tester
          .widgetList<FlowText>(find.byType(FlowText))
          .map((t) => t.text)
          .join();
      for (final engine in [
        ComparisonEngine.flutterPretextCold,
        ComparisonEngine.pretextFlutterCold
      ]) {
        for (final width in [320.0, 640.0, 900.0, 360.0]) {
          await show(tester, sample, width, engine: engine);
          expect(tester.takeException(), isNull,
              reason: '${sample.id}, ${engine.id}, $width');
          expect(find.byKey(const ValueKey('rich-unsupported')), findsNothing);
          expect(find.byType(FlowParagraph), findsNothing,
              reason: 'No fallback to our layout under a Pretext label');
          final paragraphs = tester
              .widgetList<PretextParagraph>(find.byType(PretextParagraph))
              .toList();
          expect(paragraphs.map((p) => p.text).join(), sourceText);
          if (sample.kind == 'document') {
            expect(
                paragraphs
                    .expand((p) => p.styledRuns!)
                    .any((r) => r.style.fontWeight == FontWeight.bold),
                isTrue);
            expect(
                paragraphs
                    .expand((p) => p.styledRuns!)
                    .any((r) => r.style.decoration == TextDecoration.underline),
                isTrue);
          }
          final sidebar = find.byKey(const ValueKey('source-infobox'));
          for (final element in find.byType(PretextParagraph).evaluate()) {
            final render = element.renderObject! as RenderPretextParagraph;
            expect(render.lines, greaterThan(0));
            expect(render.extraWrappedLines, 0,
                reason: '${sample.id}, ${engine.id}, $width');
            expect(render.overflowingFragments, 0,
                reason: '${sample.id}, ${engine.id}, $width');
            if (sidebar.evaluate().isEmpty ||
                element.findAncestorWidgetOfExactType<SourceInfobox>() !=
                    null) {
              continue;
            }
            for (final rect in render.paintedLineBounds) {
              expect(
                  rect
                      .shift(render.localToGlobal(Offset.zero))
                      .overlaps(tester.getRect(sidebar).deflate(.1)),
                  isFalse);
            }
          }
        }
      }
    }
  });
  testWidgets(
      'cases missing inline adapters retain an explicit precise explanation',
      (tester) async {
    for (final engine in [
      ComparisonEngine.flutterPretextCold,
      ComparisonEngine.pretextFlutterCold
    ]) {
      for (final sample in samples.where((s) => !s.hasPretextAdapter)) {
        await show(tester, sample, 640, engine: engine);
        expect(find.byKey(const ValueKey('rich-unsupported')), findsOneWidget);
        expect(find.byType(FlowParagraph), findsNothing);
        expect(find.textContaining('removed or replaced'), findsOneWidget);
      }
    }
  });
  testWidgets('gallery controls fit a narrow screen and show source details',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const RichSamplesScreen()));
    await tester.runAsync(() async {
      await RichSample.load();
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rich-sample-picker')), findsOneWidget);
    expect(find.byType(FloatingSourceDocument), findsOneWidget);
    await tester.tap(find.byTooltip('Source and rendering details'));
    await tester.pumpAndSettle();
    expect(find.text(samples.first.sourceCase), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
