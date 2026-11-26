# Native profile repeatability checkpoint

Five independent native macOS profile launches; five warm-up cycles and 30 samples per operation per launch. All 50 limits per run use the unchanged saved baseline plus 20%. The flow-layout source, fixture v4, automatic fitting, SDK, host, viewport, and timing scope stayed unchanged across runs. CPU instrumentation was disabled.

Failed checks per run: 9, 13, 11, 13, 13.

## Findings and next action

- No run passed the complete gate. Failures per run were 9, 13, 11, 13, and 13.
- 7 checks exceeded their limits in all five runs; 6 more exceeded them intermittently. The other 37 checks passed all five runs.
- Of the original five failures, long-prose beginning-edit and end-edit P95 fail 5/5 runs. Button initial-layout median and long-prose middle-edit P95 fail 4/5. Long-prose resize P95 passes 5/5 and is not currently reproduced.
- Additional repeatable misses include inline-box initial, resize, middle-edit, and end-edit medians, plus long-prose middle-edit median. These cannot be dismissed as a single unlucky timing run.
- Recurrence establishes a consistent gap against the saved limits; it does not prove a particular source change caused that gap. The original baseline was one earlier capture, and the current source differs from it. A matched control would be needed for causal attribution.
- Keep the original baseline and allowance unchanged. Use these five current captures as the pre-change comparison set for the next optimization, while continuing to report failures against the original limits. Investigate repeated-box fitting/cache behavior and prose edit costs before declaring a clean timing gate.

## Environment and source consistency

CPU: Apple M4; architecture: arm64; macOS: 26.4; Flutter: 3.47.7; Dart: 3.13.5.

Capture range: 2026-10-29T02:27:48.728381Z to 2026-10-29T02:32:27.794652Z. All runs used `compact-intrinsic-v1`. The runner accepted the unchanged baseline's hardware, OS, SDK, fixture, sample-count, viewport, and measurement-scope checks. A source/font/fixture/baseline hash manifest was recorded before the series and verified afterward without changes. No CPU attribution capture or other tests/builds ran concurrently with the measured layouts. The two existing demo servers remained idle; no user applications were closed.

This series records 3,750 measured operation results (five runs × five workloads × five operations × 30 samples), in addition to unrecorded setup and warm-up layouts. All five native test failures were budget assertions with complete result data, not missing results or application crashes. The detailed correctness checks passed before each budget assertion.

## Previously reported failures

| Check | Limit ms | Previous ms | Repeat values ms (runs 1–5) | Failed runs |
| --- | ---: | ---: | --- | ---: |
| demo_buttons.initial median | 7.507 | 8.307 | 7.901, 7.623, 5.136, 7.854, 7.671 | 4/5 |
| long_prose.resize p95 | 1.607 | 2.053 | 1.334, 1.370, 1.343, 1.355, 1.372 | 0/5 |
| long_prose.edit_beginning p95 | 2.914 | 3.081 | 2.996, 3.048, 2.974, 3.147, 3.402 | 5/5 |
| long_prose.edit_middle p95 | 3.022 | 3.663 | 2.970, 3.074, 3.123, 3.196, 3.283 | 4/5 |
| long_prose.edit_end p95 | 2.737 | 3.632 | 2.769, 2.954, 2.828, 2.953, 2.889 | 5/5 |

## Additional failures

| Check | Limit ms | Previous ms | Repeat values ms (runs 1–5) | Failed runs |
| --- | ---: | ---: | --- | ---: |
| test_boxes.initial median | 2.684 | 2.110 | 3.066, 3.071, 2.948, 3.129, 3.465 | 5/5 |
| test_boxes.resize median | 3.781 | 3.198 | 4.407, 4.447, 3.886, 4.194, 4.774 | 5/5 |
| test_boxes.edit_beginning median | 3.820 | 2.776 | 3.993, 3.964, 3.529, 3.830, 4.194 | 4/5 |
| test_boxes.edit_middle median | 3.667 | 2.978 | 3.680, 3.989, 3.957, 4.013, 4.253 | 5/5 |
| test_boxes.edit_end median | 3.245 | 2.688 | 3.623, 3.697, 3.594, 3.600, 3.984 | 5/5 |
| long_prose.initial median | 12.848 | 12.076 | 12.505, 14.498, 14.956, 15.297, 14.806 | 4/5 |
| long_prose.edit_beginning median | 2.729 | 2.310 | 2.707, 2.821, 2.793, 2.813, 2.868 | 4/5 |
| long_prose.edit_middle median | 2.648 | 2.233 | 2.689, 2.779, 2.796, 2.790, 2.803 | 5/5 |
| long_prose.edit_end median | 2.575 | 2.179 | 2.559, 2.633, 2.657, 2.659, 2.695 | 4/5 |

## All current timings

| Check | Limit ms | Previous ms | Repeat values ms (runs 1–5) | Failed runs |
| --- | ---: | ---: | --- | ---: |
| test_boxes.initial median | 2.684 | 2.110 | 3.066, 3.071, 2.948, 3.129, 3.465 | 5/5 |
| test_boxes.initial p95 | 5.873 | 4.903 | 4.302, 3.506, 3.541, 5.117, 5.146 | 0/5 |
| test_boxes.resize median | 3.781 | 3.198 | 4.407, 4.447, 3.886, 4.194, 4.774 | 5/5 |
| test_boxes.resize p95 | 5.899 | 5.152 | 5.434, 4.870, 5.025, 5.368, 5.807 | 0/5 |
| test_boxes.edit_beginning median | 3.820 | 2.776 | 3.993, 3.964, 3.529, 3.830, 4.194 | 4/5 |
| test_boxes.edit_beginning p95 | 5.584 | 3.846 | 4.832, 4.612, 4.541, 4.720, 4.715 | 0/5 |
| test_boxes.edit_middle median | 3.667 | 2.978 | 3.680, 3.989, 3.957, 4.013, 4.253 | 5/5 |
| test_boxes.edit_middle p95 | 6.124 | 4.978 | 4.674, 4.518, 4.239, 4.903, 4.834 | 0/5 |
| test_boxes.edit_end median | 3.245 | 2.688 | 3.623, 3.697, 3.594, 3.600, 3.984 | 5/5 |
| test_boxes.edit_end p95 | 7.152 | 4.145 | 4.445, 4.391, 4.145, 4.182, 4.618 | 0/5 |
| demo_buttons.initial median | 7.507 | 8.307 | 7.901, 7.623, 5.136, 7.854, 7.671 | 4/5 |
| demo_buttons.initial p95 | 14.280 | 11.629 | 9.355, 9.798, 7.799, 9.107, 9.161 | 0/5 |
| demo_buttons.resize median | 7.371 | 6.434 | 5.613, 5.476, 5.444, 5.408, 5.300 | 0/5 |
| demo_buttons.resize p95 | 11.032 | 8.053 | 7.422, 6.612, 6.645, 6.643, 6.458 | 0/5 |
| demo_buttons.edit_beginning median | 3.324 | 3.065 | 2.402, 2.368, 2.374, 2.428, 2.384 | 0/5 |
| demo_buttons.edit_beginning p95 | 6.670 | 5.354 | 2.665, 2.593, 2.591, 2.695, 2.526 | 0/5 |
| demo_buttons.edit_middle median | 5.272 | 3.358 | 3.115, 2.986, 2.929, 3.023, 3.007 | 0/5 |
| demo_buttons.edit_middle p95 | 7.375 | 6.550 | 4.622, 4.644, 3.184, 4.756, 5.359 | 0/5 |
| demo_buttons.edit_end median | 4.864 | 2.576 | 3.498, 2.809, 2.263, 3.390, 3.438 | 0/5 |
| demo_buttons.edit_end p95 | 6.289 | 5.753 | 4.133, 4.012, 2.437, 3.978, 4.015 | 0/5 |
| long_prose.initial median | 12.848 | 12.076 | 12.505, 14.498, 14.956, 15.297, 14.806 | 4/5 |
| long_prose.initial p95 | 16.957 | 14.766 | 15.444, 16.068, 15.912, 16.253, 16.390 | 0/5 |
| long_prose.resize median | 1.400 | 1.123 | 1.246, 1.233, 1.252, 1.246, 1.246 | 0/5 |
| long_prose.resize p95 | 1.607 | 2.053 | 1.334, 1.370, 1.343, 1.355, 1.372 | 0/5 |
| long_prose.edit_beginning median | 2.729 | 2.310 | 2.707, 2.821, 2.793, 2.813, 2.868 | 4/5 |
| long_prose.edit_beginning p95 | 2.914 | 3.081 | 2.996, 3.048, 2.974, 3.147, 3.402 | 5/5 |
| long_prose.edit_middle median | 2.648 | 2.233 | 2.689, 2.779, 2.796, 2.790, 2.803 | 5/5 |
| long_prose.edit_middle p95 | 3.022 | 3.663 | 2.970, 3.074, 3.123, 3.196, 3.283 | 4/5 |
| long_prose.edit_end median | 2.575 | 2.179 | 2.559, 2.633, 2.657, 2.659, 2.695 | 4/5 |
| long_prose.edit_end p95 | 2.737 | 3.632 | 2.769, 2.954, 2.828, 2.953, 2.889 | 5/5 |
| unique_prose.initial median | 47.000 | 40.751 | 34.266, 33.939, 34.511, 34.599, 34.587 | 0/5 |
| unique_prose.initial p95 | 74.006 | 49.860 | 36.993, 37.194, 36.583, 36.244, 37.251 | 0/5 |
| unique_prose.resize median | 12.343 | 10.667 | 8.957, 8.842, 9.184, 9.000, 9.187 | 0/5 |
| unique_prose.resize p95 | 24.313 | 12.305 | 9.980, 9.674, 9.987, 9.760, 9.970 | 0/5 |
| unique_prose.edit_beginning median | 12.675 | 10.672 | 8.557, 8.538, 8.668, 8.644, 8.758 | 0/5 |
| unique_prose.edit_beginning p95 | 18.714 | 11.698 | 10.194, 9.787, 9.561, 9.776, 10.322 | 0/5 |
| unique_prose.edit_middle median | 13.077 | 10.898 | 8.515, 8.451, 8.751, 8.635, 8.723 | 0/5 |
| unique_prose.edit_middle p95 | 19.288 | 12.121 | 10.257, 9.019, 9.950, 9.416, 10.082 | 0/5 |
| unique_prose.edit_end median | 12.949 | 10.735 | 8.556, 8.482, 8.703, 8.568, 8.748 | 0/5 |
| unique_prose.edit_end p95 | 16.830 | 11.587 | 9.676, 9.015, 9.724, 8.998, 9.867 | 0/5 |
| decorated_code.initial median | 51.908 | 37.697 | 34.505, 35.027, 35.311, 35.136, 35.380 | 0/5 |
| decorated_code.initial p95 | 73.576 | 41.426 | 36.175, 36.890, 36.558, 36.399, 36.339 | 0/5 |
| decorated_code.resize median | 15.466 | 9.053 | 7.908, 7.909, 8.114, 7.936, 7.949 | 0/5 |
| decorated_code.resize p95 | 24.359 | 10.264 | 8.635, 8.362, 8.513, 8.238, 8.713 | 0/5 |
| decorated_code.edit_beginning median | 14.507 | 9.162 | 8.056, 8.076, 8.027, 8.115, 8.045 | 0/5 |
| decorated_code.edit_beginning p95 | 27.245 | 10.436 | 8.538, 8.767, 8.666, 8.387, 8.400 | 0/5 |
| decorated_code.edit_middle median | 14.138 | 11.200 | 10.299, 10.762, 9.588, 10.623, 10.648 | 0/5 |
| decorated_code.edit_middle p95 | 40.855 | 13.105 | 11.054, 11.345, 10.193, 11.213, 12.267 | 0/5 |
| decorated_code.edit_end median | 14.461 | 10.803 | 10.066, 9.018, 10.226, 9.092, 9.046 | 0/5 |
| decorated_code.edit_end p95 | 22.225 | 13.514 | 10.614, 9.863, 11.084, 10.498, 10.406 | 0/5 |

## Geometry checks

Every sampled line/fragment/height-retry count set matches the baseline for all five workloads and operations.

## Reproduce

From `performance/`, run the command five times with distinct output filenames. Keep the baseline, 20% allowance, 30 samples, and five warm-ups unchanged. A reused disposable host avoids unnecessary clean builds while each run launches a fresh app process.

```sh
dart run lib/main_profile_macos.dart \
  --baseline assets/metrics/baseline.json \
  --host-directory /tmp/flow-layout-repeat-host \
  --output benchmark_results/repeat-run-1.json
```

Each run retains its original result JSON, including failed gates. This checkpoint does not promote a new baseline or replace dashboard assets. Original baseline/snapshot timestamps and historical path metadata remain unchanged. Run order is fixed, not randomized; five repeats show recurrence but do not establish the cause of a regression or a formal confidence interval.

## Artifacts

- [All 50 checks and per-run values](../../benchmark_results/repeatability-2026-10-28-summary.json)
- [Verified input hashes](../../benchmark_results/repeatability-2026-10-28-inputs.sha256)
- [Run 1](../../benchmark_results/repeatability-2026-10-28-run-1.json)
- [Run 2](../../benchmark_results/repeatability-2026-10-28-run-2.json)
- [Run 3](../../benchmark_results/repeatability-2026-10-28-run-3.json)
- [Run 4](../../benchmark_results/repeatability-2026-10-28-run-4.json)
- [Run 5](../../benchmark_results/repeatability-2026-10-28-run-5.json)


Follow-up: [native CPU and work-count investigation](TIMING_MISS_INVESTIGATION_2026_10_28.md).
