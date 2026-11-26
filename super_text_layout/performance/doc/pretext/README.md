# Published Pretext comparison

This comparison uses the published packages `flutter_pretext` 1.1.0 (with
`dart_pretext` 1.1.1) and `pretext_flutter` 0.0.1. Dependencies are pinned in the
performance project only. The package implementation is unchanged. The
comparison requires Dart 3.11 or newer, matching the pinned `flutter_pretext`
package’s SDK requirement.

## Run the demos

From `performance/`:

```sh
flutter run -t lib/main_pretext_comparison.dart
```

Choose an implementation and fixture, change width, or insert the same seven
characters at the beginning, middle or end. The demo blocks the two Flow controls
that stalled in native probes; they can be run separately under the CLI watchdog.

Only `long_prose` is an original fixture with all its features intact. The other
four controls retain the exact original character strings and edit offsets,
but remove inline widgets; code additionally removes nested decorations and
style-owner boundaries. They are explicitly named `*_text_only`. Their times
must not be compared directly with the original widget/decorated dashboard rows.

Neither published port exposes our arbitrary inline-widget fragmentation or
nested padded-decoration protocol. The comparison does not fake those features.

## Native profile measurements

```sh
dart run lib/main_pretext_profile_macos.dart \
  --output build/profile/pretext-comparison.json
```

Use `--flutter /path/to/flutter/bin/flutter` when needed. The runner creates a
disposable macOS host, executes a real Flutter profile integration test, exports
raw samples and stops the app. A reusable host may be supplied with
`--host-directory /tmp/pretext-comparison-host`. Existing Flow baseline limits
remain unchanged; the comparison records timings and correctness diagnostics,
not a new regression baseline.

The protocol uses the same bundled fonts, 800×600 logical viewport, widths
600 then 320, five warm-up cycles, thirty measured cycles, and independent
beginning/middle/end edit histories as the existing benchmark. Each edit starts
with a fresh paragraph at 600, resizes to 320, then inserts seven characters.
Run three separate launches; use `--reverse` on the middle launch to check engine
order effects. Results remain sequential unpaired measurements, not randomized
statistical conclusions.

## What is timed

Every implementation is timed inside `RenderBox.performLayout`. Pretext adapters
include changed-text preparation, line selection/materialization, creation of
retained Flutter `TextPainter` artifacts and disposal of previous artifacts.
They draw those retained artifacts during paint. Widget build, canvas painting,
rasterization and frame scheduling are outside the timer, matching the existing
Flow layout timer. The Flow control also produces its usual interaction snapshot;
these adapters do not reproduce all of that functionality.

The published `flutter_pretext` flow widget performs line selection and shaping
inside paint. Timing only its render-box layout would omit the expensive work.
The comparison therefore uses its public preparation/cursor APIs with an explicit
render-ready adapter; these are library-comparison timings, not stock widget
frame timings. `pretext_flutter` provides cursor APIs rather than a stock widget.
Both use the same region provider and obstacle geometry as the Flow control.

Stage timers reuse one stopwatch; stage totals are diagnostic and do not include
all common work (for example, default line metrics). Full layout time is the
comparison metric. Content validation runs during the first warm-up, not between
measured layouts. Every requested layout must run once at its requested width.

## Cache policies

Both ports use process-global width caches. Flow caches are paragraph scoped.
Report both policies rather than hiding that difference:

- **Cold widths:** clear package width caches on each fresh paragraph; retain
  widths across its resize and edit. The reset is included in initial timing.
  Flutter's font engine is already warmed; this is not process startup.
- **Warm widths:** retain package width caches through warm-ups and samples.
  This includes widths seen in prior edited paragraphs and is a different cache
  lifetime from Flow's current design.

`pretext_flutter` exposes public `clearCache()`. The pinned `flutter_pretext`
core does not re-export its reset, so only cold-cache control imports
`dart_pretext/src/measurement.dart`. Measurement and layout use public Flutter
package APIs; no dependency source is patched.

## Progress and stall protection

A watchdog in the separate CLI process stops the native app after ten seconds
without cycle progress. It remains responsive when the Flutter UI isolate is
blocked. Compilation does not count toward this progress timeout. Override with
`--stall-seconds` (2–60). Every first warm-up also logs individual layout phases.
Timeouts produce explicit diagnostic JSON and a nonzero exit; they are not
completed timing samples or medians. The app process is matched to its exact
disposable-host executable path before cleanup.

Two continuous 10,000-character Flow controls timed out during initial layout at
600 pixels under isolated three-second probes: `demo_buttons_text_only` and
`decorated_code_text_only`. Combined trials retain them as unmeasured cases.
Their original dashboard fixtures split text around 100 widgets; the controls
remove those widgets and combine text into one run, so the original 35 ms
measurements are not evidence that these controls should take the same time.

To reproduce either diagnostic safely:

```sh
dart run lib/main_pretext_profile_macos.dart \
  --engine flow --fixture decorated_code_text_only \
  --samples 1 --stall-seconds 3 \
  --output build/profile/flow-code-timeout.json
```

`--include-large-flow` includes these controls in a combined run with the same
watchdog. Use isolated probes to avoid losing other results on an abort.

## Output and validity

JSON records all samples, median/P95, package/SDK/host metadata, cache policy,
line counts and fragment counts. Pretext diagnostics count fragments that Flutter
wraps onto extra lines or reports as wider than the available interval. First
warm-up validation checks preservation of every non-whitespace character through
resize and each edit. This does not establish identical whitespace semantics or
full Unicode conformance of the ports. For the original prose fixture, the
observed narrow-width line counts already differ: Flow 31, both ports 30.

Source: [flutter_pretext](https://pub.dev/packages/flutter_pretext),
[pretext_flutter](https://pub.dev/packages/pretext_flutter).
