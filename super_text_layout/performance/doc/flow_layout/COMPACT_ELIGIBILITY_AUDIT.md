# Text layout admission audit

The production audit on 2026-10-30 covers 22 content/style classes and compares
actual paragraph fragment geometry with exhaustive fitting at three widths.
The raw result is `benchmark_results/compact-eligibility-audit-2026-10-30.json`.
Run it from `performance/` with:

```sh
flutter test test/compact_eligibility_audit_test.dart
```

This is an audit of current routing, not a certificate of glyph coverage,
script support, or universal correctness for arbitrary fonts. It uses bundled
Roboto with platform fallback. The test records gaps without requiring them to
remain blocked in future implementations.

## What the current model admits

Printable ASCII, graphic Latin-1 and positive spacing enter compact fitting.
Latin Extended, typographic punctuation, protected spaces, hard breaks, tabs,
soft hyphens, combining marks, Greek, Cyrillic, Arabic, Devanagari, Thai, CJK,
emoji and mathematical symbols all miss current admission. Negative spacing,
explicit features/variations and mutable Paint also miss admission. All 22
cases retained the exhaustive implementation's fragment geometry in this audit.

These exclusions have different causes and should not be treated as a single
category of text that Flutter cannot measure:

- The current numeric tables index UTF-16 code units. Printable ASCII and
  admitted Latin-1 characters each occupy one unit. Combining sequences and
  supplementary characters need grapheme-aware indexing before broad admission.
- Cached local measurements approximate longer shaping interactions. The real
  requirement is reliable rejection of oversized candidate ranges. A model
  that overestimates a fitting range could choose the wrong break, even though
  the selected line is later measured exactly. Calibration is a practical guard,
  not a proof for arbitrary fonts and contexts.
- Tabs have position-dependent advances. Hard controls, discretionary hyphens
  and protected spaces need their existing break semantics preserved; their
  exclusion is not a missing-font problem.
- Mutable paints concern cache validity. Font settings and negative spacing
  concern shaping interactions and, separately, assumptions used by binary
  break search.

Earlier grapheme-based research tested much broader scripts and font families
(see PRETEXT_CHECKPOINT_5.md), with encouraging results. Those width probes did
not establish full production layout, bidi ordering, interaction geometry or
universal font certification. They should inform further tests, not silently
promote every script through the current code-unit implementation.

## Native routing implemented after this audit

The automatic native route is now implemented for ordinary text-only rectangular
paragraphs. See [native paragraph results](NATIVE_PARAGRAPH_2026_10_30.md). The
matrix above still describes the compact model inside the custom flow route;
it no longer describes routing for every ordinary text paragraph. The audit's
custom-composer test explicitly disables native routing to keep measuring that
model. New native tests check Unicode and styled geometry against Flutter.

## Why native layout is preferred where custom fitting is unnecessary

Before expanding this model, route ordinary rectangular text paragraphs through
Flutter's native paragraph layout. Mixed bold, italic, link colors, combining
marks and emoji do not by themselves require a custom width model. Flutter can
shape and wrap those paragraphs and supply native geometry to map back to our
participants, carets and externally painted selection.

Custom fitting remains relevant to changing line regions and fragmentable inline
participants. Atomic inline widgets alone are not a fundamental reason to reject
native layout: Flutter has WidgetSpan, though our widget and geometry contracts
would still need an appropriate bridge.

The next implementation checkpoint should therefore establish automatic native
routing for text-only rectangular paragraphs, then compare the real HTTP GET
case's initial layout and continuous resizing while validating interaction
geometry. This avoids trying to enumerate every character Flutter already
handles. For genuinely custom flow, the follow-on work is grapheme-aware tables,
range-local exclusions, explicit routing diagnostics, and broader shaping tests;
a steadily growing Unicode-block whitelist is not the desired design.

The historical audit did not itself promote broader script support. The native
route added afterward delegates shaping to Flutter rather than certifying the
compact width model for those scripts.
