import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:performance/fixtures/rich_samples/catalog.dart';
import 'package:performance/fixtures/rich_samples/widgets.dart';
import 'package:performance/src/rich_samples.dart';
import 'package:super_text_layout/experimental_flow.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('profile actual ChatGPT conversation resizing', (tester) async {
    expect(kProfileMode, isTrue);
    await binding.setSurfaceSize(const Size(1200, 900));
    for (final font in [
      ('FlowBenchmark', 'Roboto-Regular.ttf'),
      ('FlowBenchmarkCode', 'FiraMono-Regular.ttf'),
      ('DashboardSans', 'Roboto-Regular.ttf')
    ]) {
      await (FontLoader(font.$1)
            ..addFont(rootBundle.load('assets/fonts/${font.$2}')))
          .load();
    }
    final sample = (await tester.runAsync(RichSample.load))!
        .singleWhere((s) => s.id == 'chatgpt-docs-review');
    final probeKey = GlobalKey();
    final raw = <Map<String, Object>>[];
    final start = Completer<void>();
    bool ready = false, done = false;
    Map<String, Object>? result;
    const wait = bool.fromEnvironment('CHATGPT_WAIT_FOR_PROFILER');
    if (wait) {
      developer.registerExtension(
          'ext.flowBenchmark.status',
          (_, __) async => developer.ServiceExtensionResponse.result(
              jsonEncode({'ready': ready, 'done': done, 'result': result})));
      developer.registerExtension('ext.flowBenchmark.start', (_, __) async {
        if (!start.isCompleted) start.complete();
        return developer.ServiceExtensionResponse.result('{}');
      });
    }
    Future<Map<String, Object>> frame(double width) async {
      final prior = <RenderFlowParagraph, List<int>>{};
      for (final element in find.byType(FlowParagraph).evaluate()) {
        final r = element.renderObject! as RenderFlowParagraph;
        prior[r] = [
          r.debugCompactBuilds,
          r.debugCompactRejections,
          r.debugCompactBinarySearches,
          r.debugTextWidthHits
        ];
      }
      final begin = developer.Timeline.now;
      final pump = Stopwatch()..start();
      await tester.pumpWidget(MaterialApp(
          theme: ThemeData(
              brightness: Brightness.dark, fontFamily: 'DashboardSans'),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                          width: width,
                          child: _Probe(
                              key: probeKey,
                              child: RichSampleBody(sample: sample))))))));
      pump.stop();
      final end = developer.Timeline.now;
      expect(tester.takeException(), isNull);
      final root = probeKey.currentContext!.findRenderObject()! as _RenderProbe;
      final paragraphs = <Map<String, Object>>[];
      var index = 0;
      for (final element in find.byType(FlowParagraph).evaluate()) {
        final widget = element.widget as FlowParagraph;
        final r = element.renderObject! as RenderFlowParagraph;
        final layout = widget.controller.layout!;
        final old = prior[r] ?? [0, 0, 0, 0];
        final source =
            element.findAncestorWidgetOfExactType<SourceBlockView>()?.block;
        final text = source?.element.text ?? '';
        paragraphs.add({
          'index': index++,
          'text': text,
          'codeBlock': source?.isCode ?? false,
          'native': r.debugUsesNativeParagraph,
          'layoutUs': layout.layoutDuration.inMicroseconds,
          'lines': layout.lines.length,
          'fragments': layout.fragments.length,
          'heightRetries': layout.lineRetries,
          'shapeBuilds': r.debugTextShapeBuilds,
          'shapeHits': r.debugTextShapeHits,
          'compactBuilds': r.debugCompactBuilds - old[0],
          'compactRejections': r.debugCompactRejections - old[1],
          'binarySearches': r.debugCompactBinarySearches - old[2],
          'widthHits': r.debugTextWidthHits - old[3],
        });
      }
      final row = <String, Object>{
        'width': width,
        'pumpUs': pump.elapsedMicroseconds,
        'fullLayoutUs': root.elapsedUs,
        'compositionUs':
            paragraphs.fold<int>(0, (n, p) => n + (p['layoutUs'] as int)),
        'paragraphs': paragraphs,
        'layoutStartMicros': begin,
        'layoutEndMicros': end
      };
      debugPrint(
          'CHATGPT_RESIZE_PROGRESS width=$width layoutUs=${root.elapsedUs} compositionUs=${row['compositionUs']} pumpUs=${pump.elapsedMicroseconds}');
      return row;
    }

    final warmups = <Map<String, Object>>[];
    for (final width in [950.0, 930.0, 910.0]) {
      warmups.add(await frame(width));
    }
    if (wait) {
      ready = true;
      debugPrint('CHATGPT_PROFILE_READY');
      await tester
          .runAsync(() => start.future.timeout(const Duration(seconds: 60)));
    }
    for (var i = 0; i < 24; i++) {
      // Never repeat widths; all retained paragraph owners survive the resize.
      raw.add(await frame(900.0 - i * 25));
    }
    result = {
      'benchmark': 'chatgpt-docs-resize',
      'flowImplementation': 'native-paragraph-retained-rich-v1',
      'mode': 'native-profile',
      'assertionCountersEnabled': false,
      'fixture': sample.id,
      'warmups': warmups,
      'samples': raw,
      'measurement':
          'root render layout includes child layout and snapshot publication; per-paragraph composition excludes snapshot replacement and commit; pump includes build/layout/paint but not presentation latency',
      'scenarios': [
        {
          'name': sample.id,
          'samples': {'resize': raw}
        }
      ]
    };
    binding.reportData = result;
    done = true;
    if (wait) {
      await tester
          .runAsync(() => Future<void>.delayed(const Duration(seconds: 5)));
    }
    await tester.pumpWidget(const SizedBox.shrink());
  }, timeout: const Timeout(Duration(minutes: 3)));
}

class _Probe extends SingleChildRenderObjectWidget {
  const _Probe({super.key, required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderProbe();
}

class _RenderProbe extends RenderProxyBox {
  int elapsedUs = 0;
  @override
  void performLayout() {
    final watch = Stopwatch()..start();
    super.performLayout();
    elapsedUs = watch.elapsedMicroseconds;
  }
}
