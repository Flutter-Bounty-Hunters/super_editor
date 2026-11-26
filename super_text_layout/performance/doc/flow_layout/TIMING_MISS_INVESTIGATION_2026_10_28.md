# Recurring timing misses: investigation

## Findings

Repeated-box layout and uninterrupted-prose edits have different dominant costs.
No layout implementation changes were made during this investigation. The
original baseline, limits, and dashboard snapshot remain unchanged.

1. **Repeated boxes: exact fragment creation and cache-key work.** The existing
   admission rule already bypasses numeric width models for short repeated text.
   The shape and break-decision caches are being used; this is not a wholesale
   failure to share repeated text. However, their keys repeatedly hash structured
   Flutter text spans and styles. In the 30-cycle capture, 75 of 375 selected
   layout samples (20%) include `TextStyle.hashCode`; 161 (43%) include
   `_TextShapeCache.acquire`, and 82 (22%) include `_TextShape.build`. These are
   overlapping inclusive stack counts, not percentages to add together or exact
   elapsed-time attribution.
2. **Prose edits: whole-model reconstruction.** Resize uses the cached numeric
   model. Each seven-character insertion creates a distinct whole-text model key,
   reconstructs the three-character interaction tables/prefix sums, and calibrates
   the new model. Cached small widths are reused, but rebuilding still traverses
   the entire edited string and performs cache lookups. This happens for beginning,
   middle, and end edits. Model preparation accounts for roughly 54–62% of sampled
   edit CPU; exact fragment creation takes much of the remainder. Initial layout
   spends about 96% of its sampled work preparing the first model.
3. **GC contributes to some box tails, but is not the whole explanation.** A
   separate ten-cycle box capture retains complete GC timeline coverage. The
   slowest captured resize and edits overlap approximately 0.66–0.98 ms of recorded
   GC events on the layout thread. Overlap is not a precise pause measurement and
   must not be subtracted from layout time. The slowest prose edits in their
   capture have no recorded layout-thread GC overlap.

## Deterministic work study

`test/layout_work_study_test.dart` uses the real version-4 fixture widgets and
fonts. It checks the line/fragment counts against the native recorded cases,
then records debug work counters. It does not treat debug timing as native timing
or assert that the current amount of work must remain unchanged.

| Case | Operation | Native shapes built | Shape cache hits | Peak shape-cache entries | Models built so far | Numeric width entries |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| test_boxes | initial | 35 | 307 | 35 | 0 | 0 |
| test_boxes | resize | 65 | 437 | 65 | 0 | 0 |
| test_boxes | updated | 43 | 385 | 11 | 0 | 0 |
| long_prose | initial | 16 | 0 | 0 | 1 | 656 |
| long_prose | resize | 31 | 0 | 0 | 1 | 656 |
| long_prose | updated | 31 | 0 | 0 | 2 | 663 |

The box cache peaks below its 256-entry capacity for these cases, so increasing
that capacity is not the first remedy. Shape build/hit counters describe one
layout; model counters are cumulative across initial, resize, and edit history.
In the beginning-edit prose case, retained numeric-width entries rise only from
656 to 663 while model builds rise from one to two: most widths are already
known, but model construction still revisits the whole string.
The saved work report includes all three edit positions.

## Native CPU captures

Standard Flutter macOS profile settings, a 1,000 µs sample period, five warm-up
cycles, and one workload per capture. Normal CPU tags were enabled only for
attribution. These single-workload, instrumented captures are separate from the
five-run uninstrumented timing checkpoint and do not establish timing gains.

| Workload | Operation | Sampled layout CPU | Numeric model samples | Exact fragment samples | Layouts without a CPU sample |
| --- | --- | ---: | ---: | ---: | ---: |

| test_boxes | initial | 62 | 0 | 44 | 0 |
| test_boxes | resize | 91 | 0 | 62 | 0 |
| test_boxes | edit_beginning | 74 | 0 | 48 | 0 |
| test_boxes | edit_middle | 79 | 0 | 50 | 0 |
| test_boxes | edit_end | 69 | 0 | 26 | 0 |
| long_prose | initial | 313 | 299 | 11 | 0 |
| long_prose | resize | 23 | 0 | 18 | 7 |
| long_prose | edit_beginning | 56 | 30 | 23 | 0 |
| long_prose | edit_middle | 53 | 30 | 16 | 0 |
| long_prose | edit_end | 47 | 29 | 16 | 0 |
All 150 selected box layouts received CPU samples. All prose initial/edit layouts
received samples; seven of the 30 short prose resizes received no CPU sample, so
resize attribution is especially coarse. Thirty-cycle box timeline retention
covers only the final 11 layouts per operation; the separate ten-cycle GC capture
covers all 50 selected layouts. No profiler buffer sizes or VM sampling flags were
changed. A preliminary GC capture overlapping a headless test was excluded; the
retained ten-cycle capture ran after that test completed.

## Recommended next change

Start with cheaper immutable cache keys for short plain text: intern/snapshot
styles once, cache their hashes, and key shape/width/decision lookups by the
necessary immutable text/style inputs. Retain value equality, mutable-Paint
bypasses, cache bounds, font invalidation, and exact accepted artifacts. Validate
with the current geometry/interaction suite and paired native runs before
claiming a gain.

Then investigate reusing unchanged width-model data around an edit rather than
performing thousands of n-gram cache lookups and rebuilding every interaction
from scratch. Preserve calibration, conservative rejection margins, exact
near-fit checks, and support for all three edit positions.

These captures explain current work and identify concrete optimization targets.
They do **not** prove why an older baseline was faster: the earlier result does
not include matching component profiles or a reconstructable source snapshot for
a paired historical control. Persistent limit misses remain open until a measured
change resolves them; no limit has been widened.

## Reproduce

From `performance/`, record the deterministic work report:

```sh
flutter test test/layout_work_study_test.dart
```

For a CPU capture, use the disposable native host described in
[profile testing](PROFILE_TESTING.md). From that host, run:

```sh
flutter run --profile -d macos --no-pub \
  --dart-define=FLOW_BENCHMARK_FONT_ASSET=packages/performance/assets/fonts/Roboto-Regular.ttf \
  --dart-define=FLOW_PROFILE_LAYOUT=true \
  --dart-define=FLOW_CPU_SCENARIO=test_boxes \
  --dart-define=FLOW_BENCHMARK_SAMPLES=30 \
  --dart-define=FLOW_BENCHMARK_WAIT_FOR_PROFILER=true > /tmp/flow-cpu.log 2>&1
```

From `performance/`, attach and summarize:

```sh
dart lib/main_capture_cpu_profile.dart /tmp/flow-cpu.log build/profile/capture.json
dart lib/main_summarize_cpu_profile.dart build/profile/capture.json build/profile/summary.json
```

Use `long_prose` for the prose study and ten samples for the short GC-coverage
study. Stop the native app after collection. Avoid concurrent tests/builds during
captures. Raw VM traces remain in ignored `build/profile/investigate-*.json`.

## Retained evidence

- [Five-run timing checkpoint](REPEATABILITY_2026_10_28.md)
- [Boxes CPU summary](../../benchmark_results/investigation-boxes-cpu-2026-10-28.json)
- [Prose CPU summary](../../benchmark_results/investigation-prose-cpu-2026-10-28.json)
- [Boxes complete-coverage GC summary](../../benchmark_results/investigation-boxes-gc-2026-10-28.json)
- [Debug work counts](../../benchmark_results/investigation-layout-work-2026-10-28.json)
- [Inclusive hashing evidence](../../benchmark_results/investigation-2026-10-28-findings.json)

