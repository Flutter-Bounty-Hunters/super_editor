import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:super_text_layout/experimental_flow.dart';
import 'package:performance/fixtures/rich_samples/catalog.dart';
import 'package:performance/src/pretext/fixtures.dart';
import 'package:performance/src/pretext/paragraph.dart';
import 'package:performance/src/rich_samples.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('original HTTP GET document continuously changing widths',
      (tester) async {
    expect(kProfileMode, isTrue,
        reason: 'Run this measurement in native profile mode');
    await binding.setSurfaceSize(const Size(1200, 900));
    await (FontLoader('FlowBenchmark')
          ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf')))
        .load();
    final samples = await tester.runAsync(RichSample.load);
    final sample = samples!.singleWhere((s) => s.id == 'rfc9110-get');
    final results = <Map<String, Object>>[];
    for (final engine in [
      ComparisonEngine.flow,
      ComparisonEngine.flutterPretextCold,
      ComparisonEngine.pretextFlutterCold
    ]) {
      final timings = <int>[];
      final raw = <Map<String, Object>>[];
      final warmups = <Map<String, Object>>[];
      for (final width in [
        950.0,
        930.0,
        910.0,
        for (var i = 0; i < 30; i++) 900.0 - i * 7
      ]) {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                            width: width,
                            child: RichSampleBody(
                                key: ValueKey(engine),
                                sample: sample,
                                engine: engine)))))));
        expect(tester.takeException(), isNull);
        final flow = tester
            .widgetList<FlowParagraph>(find.byType(FlowParagraph))
            .toList();
        final pretext = tester
            .renderObjectList<RenderPretextParagraph>(
                find.byType(PretextParagraph))
            .toList();
        final elapsed = engine == ComparisonEngine.flow
            ? flow.fold(
                0,
                (sum, paragraph) =>
                    sum +
                    paragraph.controller.layout!.layoutDuration.inMicroseconds)
            : pretext.fold(0, (sum, paragraph) => sum + paragraph.elapsedUs);
        if (engine == ComparisonEngine.flow) {
          expect(
              tester
                  .renderObjectList<RenderFlowParagraph>(
                      find.byType(FlowParagraph))
                  .every((r) => r.debugUsesNativeParagraph),
              isTrue);
        }
        if (width > 900) warmups.add({'width': width, 'layoutUs': elapsed});
        if (width <= 900) {
          timings.add(elapsed);
          raw.add({'width': width, 'layoutUs': elapsed});
        }
        // The outer driver can monitor progress without polling the UI thread.
        debugPrint(
            'HTTP_GET_PROGRESS ${engine.id} width=$width layoutUs=$elapsed');
      }
      final ordered = [...timings]..sort();
      results.add({
        'engine': engine.id,
        'samples': raw,
        'warmups': warmups,
        'medianUs': (ordered[14] + ordered[15]) / 2,
        'p95Us': ordered[
            math.min(ordered.length - 1, (ordered.length * .95).ceil() - 1)]
      });
    }
    binding.reportData = {
      'benchmark': 'http-get-resize',
      'flowImplementation': 'native-paragraph-v1',
      'mode': 'profile',
      'source': sample.source,
      'contentChanged': false,
      'measurement':
          'sum of paragraph layout time; excludes widget build, paint and vsync wait',
      'warmupWidths': [950, 930, 910],
      'engines': results
    };
    await tester.pumpWidget(const SizedBox.shrink());
  }, timeout: const Timeout(Duration(minutes: 2)));
}
