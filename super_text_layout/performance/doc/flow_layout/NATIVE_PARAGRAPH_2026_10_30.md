# Native paragraph route

Ordinary text-only paragraphs in a known rectangular region now use one retained
Flutter `TextPainter`. Width changes call its layout API, without preparing our
numeric width model or searching candidate line endings. The choice is automatic;
there is no new application-facing switch.

Mixed styles, links, non-ASCII punctuation, combining sequences, emoji, font
features/variations and negative spacing can use this route. The snapshot maps
native boxes and positions back to the original participant IDs and UTF-16
ranges. Carets, selection boxes, hit testing and externally painted layers still
use the existing APIs. Text participants never paint selection themselves.

## Preserved flow cases

Obstacles, custom region providers, actual inline boxes, custom participants and
explicit fragmentable decorations retain the flow composer. Native WidgetSpan
bridging is not part of this change. Existing required/blank-line semantics,
protected no-break overflow, tabs and discretionary hyphens also retain their
established flow behavior.

Native paragraphs deliberately use Flutter's wrapping and line metrics. They
are checked against native Flutter geometry, rather than required to reproduce
the custom composer's independently shaped fragments. Existing compact/exhaustive
regressions keep exercising that composer through a test-only helper.

## Measurements

The original HTTP GET fixture is unchanged. Native macOS profile mode, three
warmup layouts, then 30 distinct resize widths from 900px to 697px. The metric sums
all nine paragraph layout durations and excludes build, paint and vsync waiting.
Flow reports snapshot composition through geometry construction; subsequent
fragment publication and snapshot replacement are outside that timer. Pretext
reports its render layout timer. These are layout-stage observations, not full
frame times or a claim about relative package ranking.

| Route | First layout (single observation) | Resize median | Resize p95 |
| --- | ---: | ---: | ---: |
| Original exact fallback | 58.54ms | 57.68ms | 64.70ms |
| Compact, Latin-1 fix | 81.31–85.62ms | 1.58–2.14ms | 2.69–2.80ms |
| Native paragraph, finalized confirmation | 1.95ms | 0.988ms | 1.315ms |

First-layout figures are individual observations, not distributions. A preliminary
native run measured 2.12ms first layout and 0.587/0.647ms resize median/p95; it is
retained as a development measurement from before painter lifetime refinements.
The table uses the finalized confirmation run, whose source snapshot is archived. The raw
native runs are `benchmark_results/http-get-native-2026-10-30.json` and
`benchmark_results/http-get-native-confirm-2026-10-30.json`; the earlier
runs and source snapshots remain separate. New general benchmark runs identify
this implementation as `native-paragraph-v1`; historical dashboard results and
budgets have not been replaced or retagged.

Reproduce from `performance/`:

```sh
FLOW_BENCHMARK_OUTPUT=build/profile/http-get-native.json flutter drive \
  --profile -d macos --driver=test_driver/profile_driver.dart \
  --target=integration_test/http_get_resize_test.dart
```

The test asserts that every Flow paragraph in this fixture actually selects the
native route, and records first-layout warmups as well as resize samples.

## Validation

`test/flow_layout/native_paragraph_test.dart` compares native sizing, fragments,
carets, selection boxes and hit tests with Flutter across styles, scripts and
widths. It covers fractional/empty line heights, edits, ownership changes,
transitions between routes, font invalidation and disposal. The full flow suite
continues to exercise custom participants, decorators, widgets, protected breaks,
blank-line caret behavior, compact fitting and caches. Real gallery content and
published-package comparisons are also checked.
