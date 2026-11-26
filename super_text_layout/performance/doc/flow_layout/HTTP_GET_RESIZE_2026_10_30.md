# HTTP GET resize lag

The real RFC 9110 section was taking about 58ms of layout work on each width
change in native profile mode. Each body paragraph ends with the source's `¶`
link. The compact fitting admission check only accepted printable ASCII, so that
one character disabled it for the entire paragraph. The fallback repeatedly
shaped long candidate ranges instead of rejecting oversized ranges numerically.

The check now admits graphic Latin-1 as well as printable ASCII. This includes
paragraph marks and precomposed accented Latin letters, but excludes soft
hyphens, nonbreaking spaces, controls, combining marks, surrogate pairs and other
scripts. Existing style restrictions, font calibration, exact accepted-range
measurement and fallback behavior remain. No source text or styling was removed.

## Native profile results

Each run uses the actual gallery document, three warmup widths, then 30 distinct
widths from 900px to 697px. Values sum the nine paragraph layout durations;
widget build, painting and vsync waits are excluded. They are not browser timings.

| Renderer | Before median / p95 | After median / p95 | Confirmation median / p95 |
| --- | --- | --- | --- |
| Super Text Layout | 57.68 / 64.70 ms | 1.58 / 2.69 ms | 2.14 / 2.80 ms |
| flutter_pretext | 1.41 / 2.13 ms | 2.09 / 2.59 ms | 2.04 / 2.95 ms |
| pretext_flutter | 1.84 / 2.21 ms | 2.14 / 3.12 ms | 1.56 / 3.69 ms |

The resize improvement is about 27–36x. The two confirmation runs show normal
variation; these results do not establish an ordering among the three renderers.

There is a tradeoff: numeric preparation moves work into initial layout. Single
first-layout observations for Super Text Layout were 58.5ms before and 81.3–85.6ms
after. Those are not sampled medians. First layout remains expensive and needs a
separate optimization; this change addresses continuous resizing.

Debug diagnostics support the explanation: at 820px the original document built
1,056 exact text shapes before the fix and 34 afterward. These are operation
counts, not profile timings. The paragraph mark remains rendered.

## Reproduce

From `performance/`:

```sh
FLOW_BENCHMARK_OUTPUT=build/profile/http-get-resize.json flutter drive \
  --profile -d macos --driver=test_driver/profile_driver.dart \
  --target=integration_test/http_get_resize_test.dart
```

The integration test runs the real content for all three engines, retains their
paragraph state across widths, and records each sample. Cold-width engine labels
refer to initial preparation; resizing reuses the prepared data.

Raw runs, a machine/source manifest and before/after source archives are in
`benchmark_results/http-get-resize-*2026-10-30*`. The manifest verifies the catalog
bytes were unchanged. Existing dashboard snapshots have not been replaced by this
new scenario.

`test/flow_layout/latin_text_fitting_test.dart` compares layout, fragment ranges,
caret positions, hit testing and selection boxes with exhaustive fitting across
styles and widths. It also checks that unnecessary shaping stays reduced. The
existing compact, padded, Unicode-break and real-content gallery suites cover
fallbacks and interactions.
