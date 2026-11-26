# Retained rich text layout — 2026-10-30

The actual six-message ChatGPT documentation review now reuses exact text
measurements and accepted glyph resources across resizing. Native profile
median subtree layout fell from **18.17 ms to 8.74 ms** (52% reduction);
p95 fell from **32.19 ms to 11.55 ms** (64% reduction). A preceding run with
the same final layout implementation measured 8.20 ms median / 11.63 ms p95.

This is an improvement to resize layout, not a claim that complete frames fit
a 120 FPS budget. Initial layout remains expensive: final cold observations were
94.83 ms and 109.22 ms. The browser preview runs in debug mode; these recorded
measurements are macOS profile layout only, excluding build, paint and display.
No conversation content or source widgets were removed or substituted.

## Implementation

- **Exact chunk widths survive a resize.** Immutable styled-span keys retain
  scalar widths. Rejected candidates do not need to create a new TextPainter.
  Accepted candidates get real geometry, paint, selection and caret resources.
- **Exact compound range widths bypass reconstruction.** A canonical text-group
  key includes immutable styles plus decoration topology and padding. A range
  lookup uses that group's owner-free token and local offsets. Previously
  rejected candidates are rejected by a constant-size lookup, including padded
  Unicode text. Changes to owners, padding and nesting still rebuild geometry.
- **Accepted glyph resources can survive a resize.** Native resources are bounded
  and separately reference counted from snapshot/layout handles. Rejected widths
  do not fill the glyph cache. Eviction/font invalidation cannot dispose a painter
  still used by a published snapshot. Abort only releases that layout's handles.
- **Flutter supplies break proposals for unexplored starts.** Retained one-line
  TextPainters measure actual mixed styles and Unicode, without the numeric
  fitter's character whitelist. Suggestions are adjusted and exactly validated
  against padding, ordinary/emergency break rules and available regions. Later
  candidates still receive validation: a native hint is not a proof that larger
  independently shaped substrings cannot fit. When exact exploration is already
  cached, another native guidance pass is skipped.

There is no new application-facing option. The plain text native paragraph route
is unchanged. Arbitrary participants, inline widgets, decorations, obstacles,
required/blank lines and interaction geometry remain supported. Mutable Paint
and custom style/span subclasses bypass the new retention. Caller-owned style
lists are copied into cache keys.

Each paragraph limits scalar widths to 4,096 entries / 2,097,152 weighted text
units, canonical source keys to 64 / 262,144 units, accepted glyphs to 128 /
65,536 units, and break-guidance painters to 64 / 65,536 units. Caches store no
participant references, selections or placement geometry. Font changes, detach,
and disposal clear every cache. Retention trades bounded memory for resize time.

## Sequential trials

Same fixture, host and 24 distinct widths (900 down to 325 in 25px steps), with
three warmup widths. Earlier trials are separate development steps, not repeated
samples of one implementation.

| Step | Median layout | p95 layout |
| --- | ---: | ---: |
| Before | 18.17 ms | 32.19 ms |
| Retain exact chunk widths | 10.09 ms | 13.76 ms |
| Initial retained native guidance trial | 11.88 ms | 15.83 ms |
| Add exact range lookup; skip redundant guidance | 9.76 ms | 13.26 ms |
| Retain accepted glyph resources | 8.20 ms | 11.63 ms |
| Final confirmation | **8.74 ms** | **11.55 ms** |

The isolated guidance trial regressed resize performance. It was not shipped in
that form: later exact checks are necessary for correctness, and repeating native
guidance on already explored starts was extra work. Final guidance is conditional.
The existing candidate traversal is still linear where no safe numeric bound is
available; this change avoids repeated shaping and span reconstruction rather
than assuming arbitrary contextual widths are monotonic.

## Verification and remaining work

All **92 package flow tests** and **29 performance/gallery/budget tests** passed.
The four new package tests compare against the exhaustive composer through
Unicode, combining characters, emoji, mixed styles, nested padding, inline
widgets, changing widths and obstacles, edits, owner replacement, negative
spacing, font features, caller-owned mutable style lists and font invalidation.
They compare fragments, lines, carets, selection boxes and hit tests, and check
bounded retention and disposal. Existing custom-content validation and lifecycle
tests remain in place. The actual gallery retains its source/fragment checks.

Separate debug diagnostics built 316 new shapes at 900px before this change and
**zero** at 900px after the preceding 950px layout. At a newly encountered 320px
width, builds fell from 777 to 446. These are debug shape counters, not profile
timing results. Native font metrics and intermediate width histories differ
between diagnostics and the profile benchmark.

A separate tagged CPU run recorded 107 flow-layout samples over the same 24
resizes, versus 345 before. The exact-fragment bucket fell from 307 samples to
59. These are statistical observations from separate captures, not exact stage
wall times. Raw data and summaries are archived for inspection.

Cold first layout and newly encountered ranges still require exact shaping.
Very narrow widths can exceed the 120 FPS layout budget, and total frame cost is
higher than layout alone. Further cold-layout work should reduce the number of
unexplored candidate ranges without weakening shaping and furthest-fit behavior.

## Reproduction and artifacts

Use the same native timing, CPU capture and debug-counter commands documented in
[the initial investigation](CHATGPT_RESIZE_2026_10_30.md#reproduce).
New automatic profile runs identify the implementation as
`native-paragraph-retained-rich-v1`; old compatible budget limits remain unchanged.

`benchmark_results/chatgpt-retained-rich-2026-10-30*` contains the final raw timing
JSON, compressed intermediate timing trials, CPU capture/summary, diagnostics,
source archive, summary and SHA-256 manifest. The tree has uncommitted changes;
the archived source identifies the final implementation, not Git HEAD alone.
