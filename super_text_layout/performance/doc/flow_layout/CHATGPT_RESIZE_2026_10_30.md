# ChatGPT conversation resize investigation — 2026-10-30

The primary cost is repeated exact candidate shaping in the custom line
composer. The screenshot, source chip widgets, and fractions are not the main
layout costs in this capture. No layout behavior was changed by this investigation.

## Measurements

Actual `chatgpt-docs-review` fixture, all six messages, original image, file
attachment, citations, inline code, fractions, and code blocks. Apple M4,
macOS 26.4; exact Flutter/Dart revisions are in the archived summary.
Native macOS **profile mode**, 3 warmup widths (950/930/910), then 24 distinct
widths from 900 to 325, in 25px steps. Paragraph render objects survive resizing.
The probe wraps the actual RichSampleBody render subtree, including snapshot
replacement/publication. Paragraph composition timings exclude the final
snapshot replacement and child commit. Widget builds and painting are outside
the root layout probe.

| Measurement | Median | p95 |
| --- | ---: | ---: |
| Complete content subtree layout | 18.17 ms | 32.19 ms |
| Sum of paragraph composition | 16.32 ms | 29.37 ms |

At width 900, subtree layout was 15.77 ms; at width 325, 32.19 ms. Initial
layout at 950 was 116.18 ms (one cold observation, not a distribution).
These are native profile layout costs, not browser measurements or full
presented frame times. The currently served browser app is a debug build.
Recorded `pumpUs` contains asynchronous frame/test scheduling waits and must
not be treated as a displayed frame duration. A separate tagged CPU run's
median subtree layout was 19.11 ms.

## Main causes

1. **Rich paragraphs leave the retained native paragraph route.** There are
   43 paragraph render objects (including code lines). The 15 using the custom
   composer account for **97.2%** of measured paragraph composition. The other
   28 account for 2.8%. Decorations and inline widgets are legitimate reasons
   to retain our fragmentation machinery, but currently also lose the native
   line-breaking route.
2. **The custom numeric fitter rejects whole consecutive text groups for
   common Unicode.** Its gate accepts printable ASCII and graphic Latin-1.
   This conversation contains smart quotes, `•`, `⌘`, Greek, arrows, subscripts,
   and emoji. In a decorated paragraph, one such character disables numeric
   fitting for the surrounding consecutive text group. List bullets are
   inserted as FlowText prefixes, so an otherwise ASCII list item can fail
   this gate too. Ten affected paragraphs account for **87.5%** of all measured
   paragraph composition. Ordinary native-route Unicode text is unaffected;
   this restriction belongs to the custom fitter.
3. **Fallback fitting shapes many candidate ranges, then discards them.**
   `_Composer._select` tests candidates from the longest remaining range
   backwards until one fits. Without a numeric rejection bound, each test
   constructs/layouts exact text; padded spans can split a candidate into
   multiple shaping chunks. Narrower widths produce more lines and repeat the
   search for more starting offsets. The shape cache is created anew in each
   `performLayout`, so its exact shapes do not survive a resize. Across the
   separate debug counter run: 316 new shapes at width 900, 416 at 600, and
   777 at 320. Those are debug counters, not profile timing observations.

The slowest individual paragraph is the explanation beginning “For a function
f : α → β…” (12.6% of paragraph composition). The user message requesting
mixed notation and the final handoff's opening paragraph each account for
about 11.6%. The actual fraction paragraph accounts for only 1.5%.

## CPU evidence

Separate native profile capture with `FLOW_PROFILE_LAYOUT=true`: 458 total
samples, 345 tagged inside flow layout, nominal 1ms sampling period. Every
measured resize had samples. Exclusive buckets partition those 345 samples:

| Bucket | Samples | Share |
| --- | ---: | ---: |
| Exact fragment measurement/artifacts | 307 | 89.0% |
| Other layout | 20 | 5.8% |
| Numeric exact widths | 6 | 1.7% |
| Child widget layout | 4 | 1.2% |
| Numeric model preparation | 4 | 1.2% |
| Other individual buckets | 4 | 1.2% |

Overlapping inclusive observations: `_Composer._select` 90.1%,
`_PreparedText.measureRange` 83.2%, `TextPainter.layout` 65.8%, and
`_TextShape.build` 64.3%. These percentages **must not be added**. Candidate
measurement, including its native shaping, is the dominant work. There were
no samples tagged as height retries in this short capture; this is not proof
that retries are free. Snapshot commit, source preparation, numeric search,
and child widget layout are small sampled contributors. Build/paint work
also exists outside these tags, but is not the primary sampled cost here.

## Recommended next checkpoint

Develop retained Flutter-measured break guidance for decorated/mixed text,
while preserving exact padding, arbitrary-widget fragmentation, shaping,
selection, and caret geometry. Avoid turning the character gate into another
ad-hoc whitelist expansion. Benchmark this fixture at the same widths before
and after. Reusing width-independent shaping across resize is another candidate,
with bounded lifetime and memory accounting; do not confuse cached text shapes
with reusable owner-specific placements.

## Reproduce

From `performance/`, for uninstrumented timings:

```sh
FLOW_BENCHMARK_OUTPUT=build/profile/chatgpt-resize.json flutter drive \
  --profile -d macos --driver=test_driver/profile_driver.dart \
  --target=integration_test/chatgpt_resize_test.dart
```

For CPU attribution, run the following two commands in separate terminals:

```sh
FLOW_BENCHMARK_OUTPUT=build/profile/chatgpt-resize-cpu-response.json flutter drive \
  --profile -d macos --driver=test_driver/profile_driver.dart \
  --target=integration_test/chatgpt_resize_test.dart \
  --dart-define=CHATGPT_WAIT_FOR_PROFILER=true \
  --dart-define=FLOW_PROFILE_LAYOUT=true > build/profile/chatgpt-cpu.log 2>&1
```

```sh
dart run lib/main_capture_cpu_profile.dart build/profile/chatgpt-cpu.log \
  build/profile/chatgpt-resize-cpu.json
dart run lib/main_summarize_cpu_profile.dart build/profile/chatgpt-resize-cpu.json \
  build/profile/chatgpt-resize-cpu-summary.json
```

Debug counters only (do not compare their wall time with profile mode):

```sh
CHATGPT_DIAGNOSTICS_OUTPUT=/tmp/chatgpt-diagnostics.json \
  flutter test test/chatgpt_resize_diagnostics_test.dart
```

Artifacts in `benchmark_results/chatgpt-resize-2026-10-30*` include both runs,
raw CPU samples (gzip), counter output, summaries, source archive, and a SHA-256
manifest. The tree has uncommitted changes; the source archive, rather than
Git HEAD alone, identifies the measured implementation. The profile harness's
debug counters are assertion-only and read as zero in profile mode; use the
separate diagnostics artifact for their actual values.
