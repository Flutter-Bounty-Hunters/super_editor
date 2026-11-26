// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:super_text_layout/experimental_flow.dart';
import '../../fixtures/profile_fixture_data.dart';
import 'fixtures.dart';
import 'paragraph.dart';

const comparisonSamples =
    int.fromEnvironment('PRETEXT_COMPARISON_SAMPLES', defaultValue: 30);
Future<Map<String, Object>> runPretextComparison() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kProfileMode) throw StateError('Native profile mode is required');
  const asset = String.fromEnvironment('FLOW_BENCHMARK_FONT_ASSET',
      defaultValue: 'assets/fonts/Roboto-Regular.ttf');
  for (final pair in [
    ('FlowBenchmark', asset),
    (
      'FlowBenchmarkCode',
      asset.replaceFirst('Roboto-Regular.ttf', 'FiraMono-Regular.ttf')
    )
  ]) {
    await (FontLoader(pair.$1)..addFont(rootBundle.load(pair.$2))).load();
  }
  final complete = Completer<Map<String, Object>>();
  runApp(MaterialApp(
      home: _Comparison(
          onComplete: complete.complete, onError: complete.completeError)));
  return complete.future;
}

class _Comparison extends StatefulWidget {
  const _Comparison({required this.onComplete, required this.onError});
  final void Function(Map<String, Object>) onComplete;
  final void Function(Object, StackTrace) onError;
  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
  final controller = FlowLayoutController();
  final paragraphKey = GlobalKey();
  ComparisonEngine engine = ComparisonEngine.flow;
  ComparisonFixture fixture = comparisonFixtures.first;
  ProfileEdit? edit;
  double width = 600;
  bool visible = false;
  bool validateContent = false;
  String get text => fixture.textFor(edit);
  Future<void> frame(VoidCallback change) async {
    setState(change);
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<Map<String, Object>> measure(String phase, VoidCallback change) async {
    final old = paragraphKey.currentContext?.findRenderObject();
    final oldCalls = old is RenderPretextParagraph
        ? old.calls
        : old is TimedComparisonRenderFlow
            ? old.calls
            : 0;
    await frame(() {
      change();
      if (validateContent) {
        print(
            'PRETEXT_PROGRESS ${engine.id} ${fixture.id} phase=$phase width=$width edit=${edit?.name}');
      }
    });
    final render = paragraphKey.currentContext!.findRenderObject()!;
    late Map<String, Object> sample;
    late int calls;
    if (render is RenderPretextParagraph) {
      calls = render.calls;
      sample = {
        'fullLayoutUs': render.elapsedUs,
        'prepareUs': render.prepareUs,
        'breakUs': render.breakUs,
        'artifactUs': render.artifactUs,
        'lines': render.lines,
        'fragments': render.fragments,
        'extraWrappedLines': render.extraWrappedLines,
        'overflowingFragments': render.overflowingFragments
      };
      // Validate during the first warmup, avoiding validation allocations between timed layouts.
      if (validateContent &&
          render.lineTexts.join().replaceAll(RegExp(r'\s'), '') !=
              text.replaceAll(RegExp(r'\s'), '')) {
        throw StateError(
            '${engine.id}/${fixture.id}: lost or duplicated content');
      }
    } else {
      final flow = render as TimedComparisonRenderFlow;
      calls = flow.calls;
      final layout = controller.layout!;
      sample = {
        'fullLayoutUs': flow.elapsedUs,
        'lines': layout.lines.length,
        'fragments': layout.fragments.length,
        'heightRetries': layout.lineRetries
      };
      if (validateContent) {
        final covered = layout.fragments
            .where((f) => f.participant == 'comparison-text')
            .fold<int>(0,
                (n, fragment) => n + fragment.range.end - fragment.range.start);
        if (covered != text.length) {
          throw StateError('Flow text coverage differs');
        }
      }
    }
    if ((render as RenderBox).size.width != width) {
      throw StateError('Requested width $width was not applied');
    }
    final count = calls - (identical(old, render) ? oldCalls : 0);
    if (count != 1) throw StateError('Expected one layout, got $count');
    return sample;
  }

  Future<Map<String, Map<String, Object>>> cycle() async {
    final results = <String, Map<String, Object>>{};
    for (final insertion in ProfileEdit.values) {
      await frame(() => visible = false);
      final initial = await measure('initial', () {
        visible = true;
        width = 600;
        edit = null;
      });
      final resize = await measure('resize', () => width = 320);
      if (insertion == ProfileEdit.beginning) {
        results['initial'] = initial;
        results['resize'] = resize;
      }
      results[insertion.phase] =
          await measure(insertion.phase, () => edit = insertion);
    }
    return results;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => run());
  }

  Future<void> run() async {
    try {
      final rows = <Map<String, Object>>[];
      const reverse = bool.fromEnvironment('PRETEXT_COMPARISON_REVERSE');
      final engines = reverse
          ? comparisonEnginesForBuild.reversed
          : comparisonEnginesForBuild;
      for (final implementation in engines) {
        for (final scenario in comparisonFixturesForBuild) {
          if (!includeComparisonCase(implementation, scenario)) continue;
          print('PRETEXT_PROGRESS ${implementation.id} ${scenario.id} start');
          await frame(() {
            visible = false;
            engine = implementation;
            fixture = scenario;
          });
          if (engine != ComparisonEngine.flow) clearComparisonWidths(engine);
          for (var i = 0; i < 5; i++) {
            validateContent = i == 0;
            await cycle();
            print('PRETEXT_PROGRESS ${engine.id} ${fixture.id} warmup $i');
          }
          validateContent = false;
          final raw = {
            for (final op in profilePhases) op: <Map<String, Object>>[]
          };
          for (var i = 0; i < comparisonSamples; i++) {
            final sample = await cycle();
            print('PRETEXT_PROGRESS ${engine.id} ${fixture.id} sample $i');
            for (final op in profilePhases) {
              raw[op]!.add(sample[op]!);
            }
          }
          rows.add({
            ...fixture.metadata,
            'engine': engine.id,
            'widthCache': engine == ComparisonEngine.flow
                ? 'paragraph-scoped, fresh paragraph per edit history'
                : engine.coldWidths
                    ? 'clear global widths on each fresh paragraph; retain across resize/edit'
                    : 'retain process-global widths across warmups and samples',
            'samples': raw,
            'summary': {
              for (final op in profilePhases)
                op: {
                  for (final field in [
                    'fullLayoutUs',
                    if (engine != ComparisonEngine.flow) ...[
                      'prepareUs',
                      'breakUs',
                      'artifactUs'
                    ]
                  ])
                    field: comparisonStats(raw[op]!, field),
                }
            }
          });
        }
      }
      final result = <String, Object>{
        'schemaVersion': 1,
        'comparisonVersion': 1,
        'fixtureVersion': profileFixtureVersion,
        'platform': 'macOS',
        'mode': 'profile',
        'packages': {
          'flutter_pretext': '1.1.0',
          'dart_pretext': '1.1.1',
          'pretext_flutter': '0.0.1'
        },
        'recordedAtUtc': DateTime.now().toUtc().toIso8601String(),
        'warmupCycles': 5,
        'samplesPerPhase': comparisonSamples,
        'widths': [600, 320],
        'viewport': [800, 600],
        'reverseEngineOrder': reverse,
        'editSetup': profileEditSetup,
        'scope':
            'RenderBox.performLayout: prepare if changed, break/materialize lines, shape retained TextPainter artifacts, dispose previous artifacts. Excludes widget build, paint/raster and frame scheduling. Flow also produces its usual interaction snapshot; adapters do not reproduce all Flow features.',
        'unmeasured': [
          for (final e in comparisonEnginesForBuild)
            for (final f in comparisonFixturesForBuild)
              if (!includeComparisonCase(e, f))
                {
                  ...f.metadata,
                  'engine': e.id,
                  'status': 'not_measured',
                  'reason':
                      'This continuous 10k Flow control exceeded the isolated 3-second watchdog during its first warm-up cycle. Run it alone with --engine flow --fixture <name>; no median was obtained.'
                }
        ],
        'scenarios': rows
      };
      await frame(() => visible = false);
      widget.onComplete(result);
    } catch (error, stack) {
      widget.onError(error, stack);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SingleChildScrollView(
          child: visible
              ? SizedBox(
                  width: width,
                  child: engine == ComparisonEngine.flow
                      ? TimedComparisonFlow(
                          key: paragraphKey,
                          controller: controller,
                          style: fixture.style,
                          regions: RectangularFlowRegions(
                              obstacles: fixture.obstacles),
                          children: [
                              DefaultTextStyle(
                                  style: fixture.style,
                                  child: FlowText(text, id: 'comparison-text'))
                            ])
                      : PretextParagraph(
                          key: paragraphKey,
                          engine: engine,
                          text: text,
                          style: fixture.style,
                          obstacles: fixture.obstacles))
              : Text('${engine.label} · ${fixture.id}')));
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

Map<String, num> comparisonStats(
    List<Map<String, Object>> samples, String field) {
  final values = samples.map((s) => s[field]! as int).toList()..sort();
  final mid = values.length ~/ 2;
  return {
    'min': values.first,
    'median':
        values.length.isOdd ? values[mid] : (values[mid - 1] + values[mid]) / 2,
    'p95': values[math.max(0, (values.length * .95).ceil() - 1)],
    'max': values.last
  };
}

class TimedComparisonFlow extends FlowParagraph {
  const TimedComparisonFlow(
      {super.key,
      required super.controller,
      required super.style,
      required super.regions,
      required super.children});
  @override
  RenderFlowParagraph createRenderObject(BuildContext context) =>
      TimedComparisonRenderFlow(controller, regions!, style);
}

class TimedComparisonRenderFlow extends RenderFlowParagraph {
  TimedComparisonRenderFlow(FlowLayoutController controller,
      FlowRegionProvider regions, TextStyle style)
      : super(controller, regions, style, null, null);
  int elapsedUs = 0, calls = 0;
  @override
  void performLayout() {
    final watch = Stopwatch()..start();
    try {
      super.performLayout();
    } finally {
      elapsedUs = watch.elapsedMicroseconds;
      calls++;
    }
  }
}
