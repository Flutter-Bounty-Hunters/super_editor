import 'package:flutter/material.dart';
import 'package:super_text_layout/experimental_flow.dart';
import '../../fixtures/profile_fixture_data.dart';
import 'fixtures.dart';
import 'paragraph.dart';
import '../rich_samples.dart';

void runPretextDemo() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xff58cfa3),
        fontFamily: 'DashboardSans'),
    home: const PretextDemo()));

class PretextDemo extends StatefulWidget {
  const PretextDemo({super.key});
  @override
  State<PretextDemo> createState() => _PretextDemoState();
}

class _PretextDemoState extends State<PretextDemo> {
  ComparisonEngine engine = ComparisonEngine.flow;
  ComparisonFixture fixture =
      comparisonFixtures.firstWhere((f) => f.exactOriginal);
  ProfileEdit? edit;
  double width = 600;
  final controller = FlowLayoutController();
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Pretext comparison'), actions: [
        TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const RichSamplesScreen())),
            child: const Text('Real-world samples'))
      ]),
      body: Padding(
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 20, runSpacing: 8, children: [
              DropdownButton<ComparisonEngine>(
                  key: const ValueKey('comparison-engine-picker'),
                  value: engine,
                  items: [
                    for (final e in [
                      ComparisonEngine.flow,
                      ComparisonEngine.flutterPretextCold,
                      ComparisonEngine.pretextFlutterCold
                    ])
                      DropdownMenuItem(
                          value: e,
                          child: Text(e.label.replaceAll(' · cold widths', '')))
                  ],
                  onChanged: (e) => setState(() => engine = e!)),
              DropdownButton<ComparisonFixture>(
                  key: const ValueKey('comparison-fixture-picker'),
                  value: fixture,
                  items: [
                    for (final f in comparisonFixtures)
                      DropdownMenuItem(value: f, child: Text(f.id))
                  ],
                  onChanged: (f) => setState(() {
                        fixture = f!;
                        edit = null;
                      })),
            ]),
            Text(fixture.exactOriginal
                ? 'Original plain-prose fixture · ${fixture.text.length} characters'
                : 'Text-only control · ${fixture.text.length} characters · excludes inline widgets and decorations'),
            Row(children: [
              Text('Width ${width.round()}'),
              Expanded(
                  child: Slider(
                      value: width,
                      min: 160,
                      max: 900,
                      onChanged: (v) => setState(() => width = v)))
            ]),
            Wrap(spacing: 8, children: [
              for (final e in ProfileEdit.values)
                OutlinedButton(
                    onPressed: () => setState(() => edit = e),
                    child: Text('Edit ${e.name}')),
              TextButton(
                  onPressed: () => setState(() => edit = null),
                  child: const Text('Reset'))
            ]),
            const SizedBox(height: 16),
            Expanded(
                child: SingleChildScrollView(
                    child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                            width: width,
                            child: CustomPaint(
                                painter: _Obstacles(fixture.obstacles),
                                child: engine == ComparisonEngine.flow &&
                                        fixture.requiresGuardedFlow
                                    ? const Padding(
                                        padding: EdgeInsets.all(20),
                                        child: Text(
                                            'Flow preview is unavailable for this case while we investigate its long layout time. Choose a Pretext implementation to preview it.'))
                                    : engine == ComparisonEngine.flow
                                        ? FlowParagraph(
                                            key: ValueKey((fixture.id, engine)),
                                            controller: controller,
                                            style: fixture.style,
                                            regions: RectangularFlowRegions(
                                                obstacles: fixture.obstacles),
                                            children: [
                                                DefaultTextStyle(
                                                    style: fixture.style,
                                                    child: FlowText(
                                                        fixture.textFor(edit),
                                                        id: 'comparison-text'))
                                              ])
                                        : PretextParagraph(
                                            key: ValueKey((fixture.id, engine)),
                                            engine: engine,
                                            text: fixture.textFor(edit),
                                            style: fixture.style,
                                            obstacles: fixture.obstacles)))))),
          ])));
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class _Obstacles extends CustomPainter {
  const _Obstacles(this.rects);
  final List<Rect> rects;
  @override
  void paint(Canvas canvas, Size size) {
    for (final rect in rects) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          Paint()..color = const Color(0xff263e37));
    }
  }

  @override
  bool shouldRepaint(_Obstacles oldDelegate) => oldDelegate.rects != rects;
}
