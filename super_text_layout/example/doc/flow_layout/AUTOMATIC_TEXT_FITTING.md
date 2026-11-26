# Automatic text fitting in the paragraph

`FlowParagraph` chooses its layout route automatically. Applications set no
fitting-policy property. This implementation is additive to the package's
existing SuperText APIs.

## Routing

A text-only paragraph in a known rectangular region with no obstacles uses a
retained Flutter `TextPainter` for the complete paragraph. Flutter performs
shaping, line breaking, painting and text queries. Participant IDs and local
UTF-16 offsets are mapped onto that paragraph's geometry. There is no character
whitelist, compact model, candidate search or extra width cache on this route.
Mixed styles, Unicode, emoji, font features/variations and negative spacing do
not by themselves require custom fitting.

The flow composer remains responsible for obstacles and custom region providers,
inline boxes, custom participants and fragmentable decorations. Required/blank
lines, discretionary hyphens, tabs and protected no-break ranges retain their
established flow semantics; this preserves existing behavior rather than silently
changing it to Flutter's interpretation. Atomic inline widgets have not yet been
bridged to native WidgetSpan layout. Explicit decorations, even without padding,
also keep the existing fragment/decorator path.

Native layout uses Flutter's own line metrics, wrapping decisions and geometry;
it is not a faster implementation of the custom composer's exact break choices.
The native geometry tests use Flutter as their oracle. Custom fitting's compact
and exhaustive differential tests explicitly exercise the flow composer.

Within the flow composer, printable ASCII and graphic Latin-1 can use compact
numeric rejection in unpadded and padded text runs. Negative letter/word spacing,
non-inheriting styles, explicit features/variations and mutable Paint retain
exact measurement there. Calibration and exact committed artifacts still supply
placement, painting and interaction geometry. An eligible subrange can use compact
data even when other text has an unsupported immutable style. Other characters
and controls keep exact validation, with retained exact widths and accepted
glyph resources across resizes. Flutter-measured break guidance is available
without a character whitelist, but remains a proposal rather than permission
to skip unvalidated later candidates.
Custom participants retain their existing protocol.

Padded sources build numeric models for the same shaping chunks as exact compound
measurement. Each candidate sums intersecting text widths and fragment padding,
reusing common decoration edges across chunks. Margins accumulate per chunk.
An intersected unsupported chunk, failed calibration or empty chunk retains exact
measurement. Indivisible overflow and the maximum-width inspection band remain
exact. Padded candidates retain linear traversal; binary search is unchanged and
still applies only to eligible unpadded groups. See [padded fitting](../../../performance/doc/flow_layout/PADDED_TEXT_FITTING.md).

Flat numeric-only padded chunks now use Flutter's intrinsic paragraph width with
reusable encoded styles; temporary native paragraphs are disposed immediately.
Break analysis is lazy, so numeric sessions that need no breaks avoid redundant
Unicode work. Ordinary plain-text and mixed-owner width shaping retain their
previous TextPainter path. Models, calibration, margins and final exact artifacts
are unchanged. See [measured hotspots and limits](../../../performance/doc/flow_layout/PADDED_LAYOUT_HOTSPOTS.md).

Numeric data comes from three-grapheme interactions, with prefix sums for range
queries. The model is calibrated against exact whole-run, ordinary-segment and
neighboring-segment widths before use. A failed calibration caches an exact-path
decision instead. This is a practical guard, not a universal proof about arbitrary
fonts' contextual shaping. Prior fixture evidence and scope limits still apply.

A rejection requires a margin beyond the available width. Near the maximum-width
threshold the text measurement implementation measures exactly, preserving the normal/emergency-break
rule. Ranges with no legal internal break always remain exact so they retain
their overflow behavior. Small accumulated drift on huge unwrapped ranges remains
a nonblocking diagnostic. Committed artifacts never use approximate geometry.

## Break lookup

For at least 32 candidates in a wholly eligible unpadded text group, prepared data can
supply an internal furthest-potential-break bound. Its margin-adjusted endpoint
ordering is checked once and cached. Ordered windows use binary search to skip
the clearly oversized tail; short, mixed/unsupported or unordered windows keep
linear traversal. Exact measurements still resolve the near-fit window.

The first two characters, indivisible overflow ranges, maximum-width inspection
band and first-word emergency decision retain their existing handling. This
changes candidate traversal, not the public exact measurement protocol. See
[binary-search results](../../../performance/doc/flow_layout/BINARY_BREAK_SEARCH.md).

### Rich text and retained break guidance

The custom composer keeps exact range widths for immutable mixed-style text,
including decorated Unicode groups. These widths include the current decoration
topology and padding, keyed independently of participant owners and available
width. Previously rejected candidates can be rejected by exact cached numbers,
without rebuilding styled spans or native paragraphs. Accepted chunks retain
Flutter glyph resources; placement and participant geometry are rebuilt for the
current owners, padding and line positions.

For an unexplored start position, a retained Flutter TextPainter suggests a line
break using the actual styled text. All padding and normal/emergency break rules
still receive exact validation. Later candidates are still checked, so contextual
shaping and nonmonotonic widths retain the exhaustive furthest-fitting contract.
Once the start position has cached exact range measurements, guidance is skipped.
There is no application-facing setting for this route.

## Retention and lifecycle

The native route retains one Flutter paragraph per render object and updates its
text/styles or available width through Flutter's APIs. Font notifications and
detachment release the cached paragraph. Its snapshot retains the painter until
that snapshot is replaced/disposed, so geometry queries do not access disposed
resources between invalidation and layout. Mutable Paint forces native rebuilding
on layout. Owner IDs and participant ranges are refreshed every layout.


The custom route bounds exact widths to 4,096 entries / 2,097,152 weighted
UTF-16 units; canonical group keys to 64 entries / 262,144 units; accepted glyphs
to 128 entries / 65,536 units; and break-guidance painters to 64 entries / 65,536
units per paragraph. Mutable Paint and custom TextStyle/InlineSpan subclasses
bypass this new retention. Caller-owned style lists are copied into immutable
keys. Font notifications, detachment and disposal clear every retained cache.
Snapshots and glyph caches own independent references, so cache eviction or
invalidation does not invalidate an already published snapshot. No participant,
widget, selection or placement is stored in retained shaping keys.

Mostly repeated short runs retain the existing shape/decision path because
compact preparation adds overhead there. Each paragraph bounds numeric models to 256 entries / 65,536 UTF-16 units, and
shared grapheme widths to 2,048 entries / 8,192 units, and separate calibration
widths to 2,048 entries / 65,536 units. At most 64 immutable style keys are indexed. Keys contain
immutable styled spans, not participant owners. Numeric caches retain no native
painters. Font notifications, detachment and disposal clear the data. Layouts
reuse prepared models across width changes; edited text/styles use distinct keys.

## Reference and measurement

The normal widget path is automatic. Differential tests can force the exact
reference through a `@visibleForTesting` render-object setter. The profile runner
supports `--text-fitting exhaustive` as a diagnostic build; no application setting
is required. New automatic profile artifacts record `fittingImplementation: native-paragraph-retained-rich-v1`.
Existing `compact-v1`, `compact-binary-v1` and `compact-padded-v1` automatic budgets remain compatible
because fixture inputs and the full-layout timing metric are unchanged; historical budgets remain regression limits, not newly promoted baselines. Older automatic runs without that model
identity are still rejected. `--text-fitting linear-compact` retains the prior
traversal for diagnostic comparisons, including the padded prefilter
(`compact-letter-pairs-linear-v1`).

See [integration results](../../../performance/doc/flow_layout/COMPACT_INTEGRATION.md),
[profile testing](../../../performance/doc/flow_layout/PROFILE_TESTING.md), and the [checkpoint reports](../../../performance/doc/flow_layout/PRETEXT_CHECKPOINT.md)
for preparation experiments and their remaining limits. The historical native
line-hint experiment remains diagnostic-only and does not drive normal fitting.


## Cache keys and edited models

Plain built-in text caches use owner-free text/style keys with cached style
hashes. Custom styles, mutable Paint, and list-valued styles keep their existing
structural-key paths. Existing retention limits and font/lifecycle invalidation
remain in effect.

For models at least 256 characters long, a nearby cached model with the same
immutable style can supply unchanged prefix/suffix interaction sums. At least
75% of the text must match. N-grams touching the edit are remeasured and the new
model passes the same complete calibration checks. Failed reuse retries ordinary
preparation. Short chunks retain their prior path. The recent-model index only
references entries in the bounded model cache and is cleared with it.

No document positions or participant owners are cached, and no widget setting
is required. Accepted fragments still use exact Flutter measurements. See the
[measured optimization results](../../../performance/doc/flow_layout/CACHE_KEYS_AND_EDIT_REUSE.md).

Unicode letter-pair analysis skips rules that cannot change LB28’s result.
See the [initial-width checkpoint](../../../performance/doc/flow_layout/INITIAL_WIDTH_PREPARATION_2026_10_29.md) for measurements and remaining costs.
