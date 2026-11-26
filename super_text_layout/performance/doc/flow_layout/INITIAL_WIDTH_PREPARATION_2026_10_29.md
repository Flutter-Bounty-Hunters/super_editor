# Initial width-preparation checkpoint — October 29, 2026

## Outcome

This work does **not** establish a substantial initial-layout speedup. Nonrepeating
prose and padded code remain around 34 ms, above the 60 FPS frame budget. The
retained change simplifies Unicode letter-pair analysis; long-prose edits measure
about 7–8% faster. Cache-key and alternative width-API trials were rejected.
No whole-suite speedup or clean performance-gate pass is claimed.

## Profiles and retained change

Fresh native macOS CPU captures use five warm-up cycles and ten measured cycles
per workload. All ten initial layouts in each before/after capture received CPU
samples. These shares are statistical CPU evidence, not component stopwatch times.

| Initial layout | Model preparation before → after | Source preparation before → after |
| --- | ---: | ---: |
| Nonrepeating prose | 173/257 (67.3%) → 168/221 (76.0%) | 35/257 (13.6%) → 14/221 (6.3%) |
| Padded code | 153/248 (61.7%) → 107/196 (54.6%) | 34/248 (13.7%) → 24/196 (12.2%) |

Model preparation still dominates. Its construction and calibration include
many small exact width measurements; changing the width API alone did not
improve the ordinary timing results. Later edits mostly spend CPU in exact
fragment artifacts instead.

Unicode LB28 always disallows breaks between two AL/HL letters. The retained
shortcut handles that result before evaluating irrelevant LB11–27 rules and
lookbehind scans. Earlier mandatory/combining decisions and regional-indicator
accounting are preserved. There is no new application setting.

Text measurement, calibration coverage, rejection margins, caching, memory
limits, accepted fragment rendering, widgets, decorations, carets, hit testing
and external selection boxes retain their existing paths. All cache-key,
eviction-policy and direct-width-API trials were reverted. The final benchmark
identity is `compact-letter-pairs-v1` (or `compact-letter-pairs-linear-v1` for the
sequential diagnostic control); original compatible baselines remain enforced.

## Repeated ordinary timing

Three fresh unchanged launches precede three retained-change launches, with the
same host/SDK, v4 fixtures, five warm-ups and thirty samples per operation. No
other tests, builds or CPU captures run concurrently with timed layouts. Values
below are medians of three run medians, and separately medians of three run P95s;
samples are not pooled. These are sequential unpaired runs, not randomized trials.
Initial layout creates a fresh paragraph and its caches in a warmed process.

| Workload / operation | Median before → after (ms) | P95 before → after (ms) |
| --- | ---: | ---: |
| unique_prose / initial | 34.274 → 33.764 | 36.693 → 35.386 |
| decorated_code / initial | 34.634 → 34.094 | 36.776 → 36.551 |
| long_prose / edit_beginning | 2.324 → 2.155 | 2.566 → 2.371 |
| long_prose / edit_middle | 2.244 → 2.094 | 2.506 → 2.238 |
| long_prose / edit_end | 2.103 → 1.942 | 2.339 → 2.176 |

The initial median differences are only 1.5–1.6%, too small to treat as a reliable
solution to the frame-budget problem. Some aggregate medians are slower: box
resize +7.3%, box end edit +6.6%, and padded-code middle edit +11.5%. Their
run ranges overlap the unchanged runs, but the measurements do not rule out
regressions; these remain follow-up checks rather than being dismissed as noise.

Original 50-check failure counts are **2, 2, 4 before** and **2, 2, 1 after**.
Long-prose initial median fails in every retained-change run; box initial median
fails in two. No limits were widened or baselines reset. Every sampled
line/fragment/height-retry count set matches across the before/final runs.
The [full summary](../../benchmark_results/initial-width-preparation-2026-10-29-summary.json)
contains all 25 operations, per-run medians/P95s, failures and rejected trials.

## Rejected trials

- Integer keys plus insertion-order eviction reduced initial layout but slowed
  padded-code resize consistently (`initial-after-2026-10-29-run-*`).
- Retaining access-order eviction for longer widths did not remove that tradeoff
  (`initial-final-2026-10-29-run-*`; despite its name, this is an intermediate trial).
- Integer keys with original eviction were also rejected
  (`initial-keys-only-2026-10-29-run-*`).
- Using Flutter intrinsic paragraphs for all plain numeric widths yielded
  negligible initial gains (`initial-plain-intrinsic-2026-10-29-run-*`).

Preliminary `optimization-numeric-keys-2026-10-28-run-*` files were actually
recorded on October 29; their embedded timestamps identify the capture date.
All these trial measurements are retained; none is the shipped implementation.

## Validation and dashboard

All 114 package tests pass, including font/style/spacing, exact geometry,
fragmentation, editing, interaction, memory/resource lifecycle and fallback
coverage. An explicit conformance run also passes all 16,672 Unicode cases.
All 92 performance-project tests and 12 Chrome checks pass; package and
performance analysis are clean.

The dashboard uses the latest completed retained-change run (run 3), not the
three-run aggregate. Its one historical regression is separate from its three
operations exceeding the 60 FPS budget: both large initial layouts and
long-prose initial P95. CPU bars use new separate ten-cycle captures for prose
and padded code; other workloads explicitly have no current CPU capture.

## Reproduce and source identity

From `performance/` on the recorded machine and SDK, repeat with distinct outputs:

```sh
dart run lib/main_profile_macos.dart \
  --baseline assets/metrics/baseline.json \
  --output build/profile/initial-width-run-1.json
```

Before and retained-change source overlays and SHA-256 manifests are under
`benchmark_results/initial-before-2026-10-29-*` and
`initial-letter-pairs-2026-10-29-*`. The overlay archives have package-root-relative
paths; extract only in disposable checkouts based on the existing
[base revision](../../benchmark_results/optimization-2026-10-28-source-revision.json).
Trial archives identify intermediate sources. Source/fixture/font/baseline hashes
were checked after each measurement series.

See [CPU capture instructions](PADDED_LAYOUT_HOTSPOTS.md#reproduce), using
`FLOW_CPU_SCENARIO=unique_prose` and `decorated_code` separately. Before/after
summaries are `benchmark_results/initial-{unique,code}-{before,after}-cpu-2026-10-29.json`.
Raw captures stay in ignored `build/profile/`; ordinary timing JSON is versioned.
