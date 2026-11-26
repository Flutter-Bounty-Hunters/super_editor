import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:performance/fixtures/rich_samples/catalog.dart';
import 'package:performance/fixtures/rich_samples/widgets.dart';
import 'package:performance/src/rich_samples.dart';
import 'package:super_text_layout/experimental_flow.dart';

void main() {
  testWidgets('attribute custom shaping work in the actual conversation',
      (tester) async {
    for (final font in [
      ('FlowBenchmark', 'Roboto-Regular.ttf'),
      ('FlowBenchmarkCode', 'FiraMono-Regular.ttf')
    ]) {
      await (FontLoader(font.$1)
            ..addFont(rootBundle.load('assets/fonts/${font.$2}')))
          .load();
    }
    final sample = (await RichSample.load())
        .singleWhere((s) => s.id == 'chatgpt-docs-review');
    final rows = <Map<String, Object>>[];
    final prior = <RenderFlowParagraph, List<int>>{};
    for (final width in [950.0, 900.0, 600.0, 320.0]) {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                          width: width,
                          child: RichSampleBody(sample: sample)))))));
      expect(tester.takeException(), isNull);
      final paragraphs = <Map<String, Object>>[];
      var index = 0;
      for (final element in find.byType(FlowParagraph).evaluate()) {
        final r = element.renderObject! as RenderFlowParagraph;
        final p = element.widget as FlowParagraph;
        final old = prior[r] ?? [0, 0, 0];
        final source =
            element.findAncestorWidgetOfExactType<SourceBlockView>()?.block;
        final text = source?.element.text ?? '';
        final composedText = find
            .descendant(of: find.byWidget(p), matching: find.byType(FlowText))
            .evaluate()
            .map((e) => (e.widget as FlowText).text)
            .join();
        paragraphs.add({
          'index': index++,
          'text': text,
          'composedText': composedText,
          'native': r.debugUsesNativeParagraph,
          'shapes': r.debugTextShapeBuilds,
          'shapeHits': r.debugTextShapeHits,
          'compactBuilds': r.debugCompactBuilds - old[0],
          'compactRejections': r.debugCompactRejections - old[1],
          'binarySearches': r.debugCompactBinarySearches - old[2],
          'heightRetries': p.controller.layout!.lineRetries,
          'outsideLatin1': composedText.runes
              .where((r) =>
                  !(r >= 32 && r <= 126 || r >= 0xa1 && r <= 0xff && r != 0xad))
              .toSet()
              .map((r) => 'U+${r.toRadixString(16)} ${String.fromCharCode(r)}')
              .toList(),
        });
        prior[r] = [
          r.debugCompactBuilds,
          r.debugCompactRejections,
          r.debugCompactBinarySearches
        ];
      }
      rows.add({'width': width, 'paragraphs': paragraphs});
    }
    final path = Platform.environment['CHATGPT_DIAGNOSTICS_OUTPUT'];
    if (path != null) {
      await tester.runAsync(() => File(path).writeAsString(
              const JsonEncoder.withIndent('  ').convert({
            'mode': 'debug counters only; no timing comparison',
            'widths': rows
          })));
    }
    expect(rows.last['paragraphs'], isNotEmpty);
  });
}
