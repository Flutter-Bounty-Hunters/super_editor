# Cache keys and edited width-model reuse

## Outcome

Two changes are implemented automatically in flow layout:

- Plain immutable text/style cache keys avoid repeatedly hashing complete Flutter
  span trees. Custom styles, mutable Paint, and list-valued styles retain the
  existing structural keys. Value equality, cache limits, font invalidation, and
  exact Flutter artifacts are preserved.
- Models for text of at least 256 characters can reuse unchanged prefix/suffix
  interaction sums after an edit. Only n-grams touching the changed region are
  remeasured. The previous model must have the same immutable style and at least
  75% common text. Calibration still checks the new whole run, ordinary segments,
  and neighboring segments. Failed reuse retries full preparation; existing
  exact fallback and near-fit/overflow guards remain. Smaller models use their
  existing full preparation path.

The model index only references keys retained by the existing bounded cache;
no participant owners or native painters are retained. Unchanged prefix sums
are copied and suffix sums shifted without retaining additional per-model
n-gram tables. Insertions, deletions, and replacements use the same mechanism.

## Native measurements

Same Apple M4, macOS/Flutter/Dart, v4 fixtures, viewport, and complete-paragraph
layout timer as the preceding checkpoint. Each launch used five warm-up cycles
and 30 samples per operation. CPU attribution tags were disabled. Tests and
builds did not run concurrently with measured layouts. The original baseline
and 20% allowance were unchanged.

Five before runs are compared with three cache-key-only runs and three final
runs. Table values are the median of run medians; P95s are aggregated separately
in the JSON summary. Samples from separate runs were not pooled. These are
sequential series, not a randomized paired study; small differences should not
be treated as precise universal speedups.

| Workload | Operation | Before median ms | Keys only ms | Final median ms | Observed reduction |
| --- | --- | ---: | ---: | ---: | ---: |
| test_boxes | initial | 3.071 | 2.925 | 2.733 | 11.0% |
| test_boxes | resize | 4.407 | 3.832 | 3.702 | 16.0% |
| test_boxes | edit_beginning | 3.964 | 3.376 | 3.273 | 17.4% |
| test_boxes | edit_middle | 3.989 | 3.376 | 3.134 | 21.4% |
| test_boxes | edit_end | 3.623 | 3.078 | 2.917 | 19.5% |
| long_prose | initial | 14.806 | 15.403 | 14.566 | 1.6% |
| long_prose | resize | 1.246 | 1.133 | 1.137 | 8.8% |
| long_prose | edit_beginning | 2.813 | 2.764 | 2.319 | 17.6% |
| long_prose | edit_middle | 2.790 | 2.683 | 2.268 | 18.7% |
| long_prose | edit_end | 2.657 | 2.546 | 2.121 | 20.2% |
The cache-key-only series improved box resize/edit medians by about 13–15%.
Final observed box resize/edit medians are 16–21% below the before series.
The box workload does not use edited numeric models; differences between its
later stages should not be attributed to model reuse. Prose edit medians are
about 18–20% below before, with final median-of-run P95s around 2.4–2.6 ms.

Nonrepeating prose and padded-code initial layout remain approximately 34.5 ms
and 35.3 ms. This work does not solve their initial-layout frame-budget cost.
Padded-code end-edit median-of-medians is about 6% higher (9.09 → 9.67 ms),
within the before series' 9.02–10.23 ms range. No improvement is claimed there;
its variation remains visible in the full table. Button initial/end timings
show larger reductions, but the before series includes a much faster outlier
for initial layout; those percentages are not stable universal estimates.

## Timing-gate status


- before: 9, 13, 11, 13, 13 failed checks per run.
- cache-keys: 7, 7, 7 failed checks per run.
- incremental: 3, 4, 3 failed checks per run.
- long-model-reuse: 2, 2, 1 failed checks per run.
The final gate still fails. Uninterrupted-prose initial median exceeds its
original limit in all three runs; box initial median exceeds its limit in two.
All remaining original limits pass in every final run, including box resize and
all prose-edit Median/P95 checks. No limit or baseline was relaxed or promoted.

## Conservative admission trial

The first model-reuse trial admitted short chunks as well. It improved prose
edits, but did not establish a benefit for short padded chunks and included
slower padded end-edit timings in two runs. The final policy restricts edit
indexing and reuse to longer models. The trial is retained as `incremental` in
the raw artifacts and summary; it is not the final implementation. This is
conservative admission, not proof that the trial caused the timing variation.

## Feature and correctness checks

- All 114 package tests pass, including the full Unicode corpus, real widgets,
  decorations, changing widths, emergency breaks, cache bounds/resource disposal,
  carets, hit testing, and external selection boxes.
- New differential cases compare edited output against a fresh exhaustive
  paragraph for beginning/middle/end insertions, deletion, replacement, large
  unrelated edits, font/spacing/style changes, mutable Paint, and font invalidation.
  Native tests use Roboto and Fira Mono; Chrome uses Flutter test fonts.
- All 12 Chrome checks pass with the final long-model admission policy.
- All 92 performance-project tests pass. Analysis is clean.


Every sampled line/fragment/height-retry count set matches the original baseline across all stages.
## Reproduce and source identity

From `performance/`, run three separate launches with distinct output names:

```sh
dart run lib/main_profile_macos.dart \
  --baseline assets/metrics/baseline.json \
  --host-directory /tmp/flow-optimization-host \
  --output build/profile/final-run-1.json
```

Final results identify `compact-incremental-v1` (or
`compact-incremental-linear-v1` for the sequential diagnostic control).
Compatible original budgets retain their existing workload/host/SDK checks.
Dashboard assets now use the later [initial width-preparation checkpoint](INITIAL_WIDTH_PREPARATION_2026_10_29.md), including its fresh CPU captures. The timing results in this report remain historical measurements of the cache-key/edit-reuse changes.

The [base source revision](../../benchmark_results/optimization-2026-10-28-source-revision.json)
and source overlays make the measured variants reconstructable in a disposable
checkout. Archives have paths relative to `super_text_layout/`. Extract the
chosen archive only in that disposable checkout, then restore dependencies.
The cache-key source overlay was reconstructed from the base revision and
verified byte-for-byte against its measured source hash manifest. Final/trial
source overlays were captured directly before their measurement series. Source,
fixture, font, and baseline hashes were verified unchanged after each series.

- [All 50 checks, run ranges, and per-run values](../../benchmark_results/optimization-2026-10-28-summary.json)
- [Before repeatability checkpoint](REPEATABILITY_2026_10_28.md)
- [Cache-key source overlay](../../benchmark_results/optimization-cache-keys-2026-10-28-source.tar.gz)
- [Initial reuse-trial source overlay](../../benchmark_results/optimization-incremental-2026-10-28-source.tar.gz)
- [Final source overlay](../../benchmark_results/optimization-long-model-reuse-2026-10-28-source.tar.gz)


### cache-keys

- [Input hashes](../../benchmark_results/optimization-cache-keys-2026-10-28-inputs.sha256)
- [Run 1](../../benchmark_results/optimization-cache-keys-2026-10-28-run-1.json)
- [Run 2](../../benchmark_results/optimization-cache-keys-2026-10-28-run-2.json)
- [Run 3](../../benchmark_results/optimization-cache-keys-2026-10-28-run-3.json)

### incremental

- [Input hashes](../../benchmark_results/optimization-incremental-2026-10-28-inputs.sha256)
- [Run 1](../../benchmark_results/optimization-incremental-2026-10-28-run-1.json)
- [Run 2](../../benchmark_results/optimization-incremental-2026-10-28-run-2.json)
- [Run 3](../../benchmark_results/optimization-incremental-2026-10-28-run-3.json)

### long-model-reuse

- [Input hashes](../../benchmark_results/optimization-long-model-reuse-2026-10-28-inputs.sha256)
- [Run 1](../../benchmark_results/optimization-long-model-reuse-2026-10-28-run-1.json)
- [Run 2](../../benchmark_results/optimization-long-model-reuse-2026-10-28-run-2.json)
- [Run 3](../../benchmark_results/optimization-long-model-reuse-2026-10-28-run-3.json)
