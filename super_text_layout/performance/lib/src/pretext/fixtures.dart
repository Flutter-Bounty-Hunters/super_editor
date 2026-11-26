import 'package:flutter/painting.dart';
import '../../fixtures/profile_fixture_data.dart';
import '../../fixtures/profile_fixture_widgets.dart' show profileObstacle;

enum ComparisonEngine {
  flow('flow', 'Super Text Layout', false, false),
  flutterPretextCold(
      'flutter_pretext_cold', 'flutter_pretext · cold widths', true, false),
  flutterPretextWarm(
      'flutter_pretext_warm', 'flutter_pretext · warm widths', false, false),
  pretextFlutterCold(
      'pretext_flutter_cold', 'pretext_flutter · cold widths', true, true),
  pretextFlutterWarm(
      'pretext_flutter_warm', 'pretext_flutter · warm widths', false, true);

  const ComparisonEngine(
      this.id, this.label, this.coldWidths, this.usesPretextFlutter);
  final String id, label;
  final bool coldWidths, usesPretextFlutter;
}

class ComparisonFixture {
  const ComparisonFixture(this.original);
  final String original;
  String get id =>
      original == 'long_prose' ? original : '${original}_text_only';
  String get text => profileFixtureChunks[original]!.join();
  bool get requiresGuardedFlow =>
      original == 'demo_buttons' || original == 'decorated_code';
  bool get exactOriginal => original == 'long_prose';
  TextStyle get style => TextStyle(
      fontFamily:
          original == 'decorated_code' ? 'FlowBenchmarkCode' : 'FlowBenchmark',
      fontSize:
          (profileFixtureMetadata[original]!['fontSize']! as int).toDouble(),
      color: const Color(0xffdedee5));
  List<Rect> get obstacles =>
      profileFixtureMetadata[original]!['obstacle'] == true
          ? [profileObstacle]
          : const [];
  String textFor(ProfileEdit? edit) => edit == null
      ? text
      : [
          for (var i = 0; i < profileFixtureChunks[original]!.length; i++)
            profileChunkText(original, i, edit),
        ].join();
  Map<String, Object> get metadata => {
        'name': id,
        'originalScenario': original,
        'textCharacters': text.length,
        'exactOriginal': exactOriginal,
        'inlineWidgets': 0,
        'decorations': 0,
        'fontSize': style.fontSize!,
        'fontFamily': style.fontFamily!,
        'obstacle': obstacles.isNotEmpty,
        'omittedFeatures': exactOriginal
            ? <String>[]
            : [
                '100 inline widgets',
                if (original == 'demo_buttons') 'interactive buttons',
                if (original == 'decorated_code') ...[
                  '200 decorations',
                  'mixed styled owners'
                ],
              ],
      };
}

final comparisonFixtures = [
  for (final name in profileFixtureMetadata.keys) ComparisonFixture(name)
];

const selectedComparisonEngine =
    String.fromEnvironment('PRETEXT_COMPARISON_ENGINE', defaultValue: 'all');
const selectedComparisonFixture =
    String.fromEnvironment('PRETEXT_COMPARISON_FIXTURE', defaultValue: 'all');
const includeLargeFlow = bool.fromEnvironment('PRETEXT_COMPARISON_LARGE_FLOW');
List<ComparisonEngine> get comparisonEnginesForBuild => ComparisonEngine.values
    .where((e) =>
        selectedComparisonEngine == 'all' || e.id == selectedComparisonEngine)
    .toList();
List<ComparisonFixture> get comparisonFixturesForBuild => comparisonFixtures
    .where((f) =>
        selectedComparisonFixture == 'all' || f.id == selectedComparisonFixture)
    .toList();
bool includeComparisonCase(
        ComparisonEngine engine, ComparisonFixture fixture) =>
    engine != ComparisonEngine.flow ||
    !fixture.requiresGuardedFlow ||
    includeLargeFlow ||
    selectedComparisonFixture != 'all';
