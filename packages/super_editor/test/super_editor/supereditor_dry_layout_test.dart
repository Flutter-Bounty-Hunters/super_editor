import "package:flutter/rendering.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_editor/src/default_editor/layout_single_column/super_editor_dry_layout.dart";

void main() {
  group("Dry-layout viewport cache extent", () {
    final cases = [
      (
        name: "defaults to the render viewport cache extent",
        legacyExtent: null,
        legacyStyle: CacheExtentStyle.pixel,
        modernExtent: null,
        expected: null,
      ),
      (
        name: "preserves legacy pixel cache extents",
        legacyExtent: 120.0,
        legacyStyle: CacheExtentStyle.pixel,
        modernExtent: null,
        expected: const ScrollCacheExtent.pixels(120),
      ),
      (
        name: "preserves legacy viewport cache extents",
        legacyExtent: 1.5,
        legacyStyle: CacheExtentStyle.viewport,
        modernExtent: null,
        expected: const ScrollCacheExtent.viewport(1.5),
      ),
      (
        name: "prioritizes the modern cache extent over legacy settings",
        legacyExtent: 1.5,
        legacyStyle: CacheExtentStyle.viewport,
        modernExtent: const ScrollCacheExtent.pixels(320),
        expected: const ScrollCacheExtent.pixels(320),
      ),
    ];

    for (final configuration in cases) {
      testWidgets(configuration.name, (tester) async {
        // Follow the active SDK's default; stable and master can use different
        // cache distances and units.
        final defaultViewport = RenderViewport(
          crossAxisDirection: AxisDirection.right,
          offset: ViewportOffset.zero(),
        );
        final defaultCacheExtent = defaultViewport.scrollCacheExtent;
        defaultViewport.dispose();

        await tester.pumpWidget(_buildDryLayoutViewport(configuration));
        final viewport = tester.renderObject<RenderViewportWithDryLayout>(
          find.byType(ViewportWithDryLayout),
        );
        expect(
          viewport.scrollCacheExtent,
          configuration.expected ?? defaultCacheExtent,
        );

        // Exercise updates on the same render object as well as initial creation.
        await tester.pumpWidget(_buildDryLayoutViewport(configuration, reset: true));
        expect(
          tester.renderObject(find.byType(ViewportWithDryLayout)),
          same(viewport),
        );
        expect(viewport.scrollCacheExtent, defaultCacheExtent);

        await tester.pumpWidget(_buildDryLayoutViewport(configuration));
        expect(
          viewport.scrollCacheExtent,
          configuration.expected ?? defaultCacheExtent,
        );
      });
    }
  });
}

Widget _buildDryLayoutViewport(
  ({
    String name,
    double? legacyExtent,
    CacheExtentStyle legacyStyle,
    ScrollCacheExtent? modernExtent,
    ScrollCacheExtent? expected,
  }) configuration, {
  bool reset = false,
}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: ViewportWithDryLayout(
        offset: ViewportOffset.zero(),
        cacheExtent: reset ? null : configuration.legacyExtent,
        cacheExtentStyle: reset ? CacheExtentStyle.pixel : configuration.legacyStyle,
        scrollCacheExtent: reset ? null : configuration.modernExtent,
        slivers: const [SliverToBoxAdapter(child: SizedBox(height: 1000))],
      ),
    );
