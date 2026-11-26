import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:performance/fixtures/profile_fixture_data.dart';
import 'package:performance/src/pretext/fixtures.dart';
import 'package:performance/src/pretext/paragraph.dart';
import 'package:performance/src/pretext/demo.dart';

void main() {
  setUpAll(() async {
    for (final pair in [
      ('FlowBenchmark', 'Roboto-Regular.ttf'),
      ('FlowBenchmarkCode', 'FiraMono-Regular.ttf')
    ]) {
      await (FontLoader(pair.$1)
            ..addFont(rootBundle.load('assets/fonts/${pair.$2}')))
          .load();
    }
  });
  test('fixtures retain original strings and independently located edits', () {
    expect(comparisonFixtures.where((f) => f.exactOriginal).map((f) => f.id),
        ['long_prose']);
    for (final fixture in comparisonFixtures) {
      expect(fixture.text.length, fixture.exactOriginal ? 1000 : 10000);
      for (final edit in ProfileEdit.values) {
        final location = profileEditLocation(fixture.original, edit);
        final offset = profileFixtureChunks[fixture.original]!
                .take(location.chunk)
                .fold<int>(0, (n, t) => n + t.length) +
            location.offset;
        expect(fixture.textFor(edit),
            fixture.text.replaceRange(offset, offset, profileEditText));
      }
    }
  });
  test('only isolated Flow timeout controls are excluded from combined runs',
      () {
    final excluded = [
      for (final e in comparisonEnginesForBuild)
        for (final f in comparisonFixturesForBuild)
          if (!includeComparisonCase(e, f)) '${e.id}/${f.id}'
    ];
    expect(excluded,
        ['flow/demo_buttons_text_only', 'flow/decorated_code_text_only']);
  });
  testWidgets('demo prevents stalled Flow controls from running interactively',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const PretextDemo()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('comparison-fixture-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('decorated_code_text_only').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Flow preview is unavailable'), findsOneWidget);
    expect(find.byType(PretextParagraph), findsNothing);
    expect(tester.takeException(), isNull);
  });
  for (final engine
      in ComparisonEngine.values.where((e) => e != ComparisonEngine.flow)) {
    testWidgets(
        '${engine.id} preserves content through resize and all edit locations',
        (tester) async {
      for (final fixture in comparisonFixtures) {
        final key = GlobalKey();
        Future<RenderPretextParagraph> show(
            double width, ProfileEdit? edit) async {
          await tester.pumpWidget(MaterialApp(
              home: SingleChildScrollView(
                  child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                          width: width,
                          child: PretextParagraph(
                              key: key,
                              engine: engine,
                              text: fixture.textFor(edit),
                              style: fixture.style,
                              obstacles: fixture.obstacles))))));
          final render =
              key.currentContext!.findRenderObject()! as RenderPretextParagraph;
          expect(render.lineTexts.join().replaceAll(RegExp(r'\s'), ''),
              fixture.textFor(edit).replaceAll(RegExp(r'\s'), ''));
          expect(render.lines, greaterThan(0));
          expect(render.size.height.isFinite, isTrue);
          expect(tester.takeException(), isNull);
          return render;
        }

        await show(600, null);
        final resize = await show(320, null);
        expect(resize.prepareUs, 0,
            reason: 'Resize must reuse the prepared package result');
        for (final edit in ProfileEdit.values) {
          await show(320, edit);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
