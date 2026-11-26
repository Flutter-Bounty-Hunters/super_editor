import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:performance/fixtures/profile_fixture_data.dart';
import 'package:performance/fixtures/profile_fixture_widgets.dart';
import 'package:super_text_layout/experimental_flow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('FlowBenchmark')
          ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf')))
        .load();
  });
  testWidgets('record layout work for repeated text and edits', (tester) async {
    final rows = <Map<String, Object>>[];
    final recorded =
        jsonDecode(File('assets/metrics/current.json').readAsStringSync());
    for (final scenario in ['test_boxes', 'long_prose']) {
      for (final edit in ProfileEdit.values) {
        final controller = FlowLayoutController();
        final key = GlobalKey();
        final style = TextStyle(
            fontFamily: 'FlowBenchmark',
            fontSize: (profileFixtureMetadata[scenario]!['fontSize']! as int)
                .toDouble(),
            color: Colors.black);
        Future<Map<String, int>> show(
            double width, ProfileEdit? insertion) async {
          await tester.pumpWidget(MaterialApp(
              home: SingleChildScrollView(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: width,
                  child: DefaultTextStyle(
                      style: style,
                      child: FlowParagraph(
                          key: key,
                          controller: controller,
                          style: style,
                          children:
                              buildProfileFixture(scenario, edit: insertion)))),
            ]),
          )));
          final render =
              key.currentContext!.findRenderObject()! as RenderFlowParagraph;
          return {
            'models': render.debugCompactBuilds,
            'modelEntries': render.debugCompactEntries,
            'rejections': render.debugCompactRejections,
            'shapeBuilds': render.debugTextShapeBuilds,
            'shapeHits': render.debugTextShapeHits,
            'shapePeakEntries': render.debugTextShapePeakEntries,
            'numericWidthEntries': render.debugCompactMeasurementEntries,
            'choiceHits': render.debugTextChoiceHits,
            'widthHits': render.debugTextWidthHits,
            'analysisBuilds': render.debugTextAnalysisBuilds,
            'lines': controller.layout!.lines.length,
            'fragments': controller.layout!.fragments.length,
          };
        }

        await tester.pumpWidget(const SizedBox.shrink());
        final initial = await show(600, null);
        final resize = await show(320, null);
        final updated = await show(320, edit);
        final native = (recorded['scenarios'] as List)
            .singleWhere((s) => s['name'] == scenario)['firstObserved'];
        for (final pair in [
          (initial, 'initial'),
          (resize, 'resize'),
          (updated, edit.phase)
        ]) {
          expect(pair.$1['lines'], native[pair.$2]['lines']);
          expect(pair.$1['fragments'], native[pair.$2]['fragments']);
        }
        rows.add({
          'scenario': scenario,
          'edit': edit.phase,
          'initial': initial,
          'resize': resize,
          'updated': updated
        });
        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
      }
    }
    final output = File('build/profile/layout-work-study.json');
    output.parent.createSync(recursive: true);
    output.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(rows)}\n');
    expect(tester.takeException(), isNull);
  });
}
