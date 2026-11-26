import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:performance/src/pretext/benchmark.dart';
import 'package:performance/src/pretext/fixtures.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('published Pretext packages versus matched Flow text fixtures',
      (tester) async {
    expect(kProfileMode, isTrue);
    expect(const bool.fromEnvironment('FLOW_PROFILE_LAYOUT'), isFalse);
    expect(const bool.fromEnvironment('FLOW_BENCHMARK_WAIT_FOR_PROFILER'),
        isFalse);
    await binding.setSurfaceSize(const Size(800, 600));
    addTearDown(() => binding.setSurfaceSize(null));
    final result = await tester.runAsync(runPretextComparison);
    binding.reportData = {'benchmark': result};
    expect(
        (result!['scenarios']! as List).length,
        [
          for (final e in comparisonEnginesForBuild)
            for (final f in comparisonFixturesForBuild)
              if (includeComparisonCase(e, f)) 1
        ].length);
    await tester.pumpWidget(const SizedBox.shrink());
  }, timeout: const Timeout(Duration(minutes: 9)));
}
