# Real-world content gallery

Run `flutter run -t lib/main_rich_samples.dart` from `performance/`, or open
**Real-world samples** in the comparison app.

| Case | Actual selected content | Layout coverage |
| --- | --- | --- |
| Wikipedia: *Portrait of Ada Lovelace* | Article body, references, bibliography and complete infobox, revision 1362383547 | Actual painting, measured right float, metadata table, links, bold/italic, citation markers |
| RFC 9110: GET | Complete section 9.3.1, eight paragraphs | Technical document, heading, cross-references, requirement keywords |
| WildChat: TrueNAS planning | Complete six-message GPT-4 conversation, row 63 | Nested lists, inline code paths, bold text, short follow-up questions and long answers |
| WildChat: AutoCAD integration | Complete four-message conversation, row 170 | Actual C# code blocks, indentation, blank lines, lists and inline code |
| Lean community Zulip discussion | Three consecutive messages: 571712464, 571712677, 572369490 | Real authors/timestamps, mention chip, quote, inline code, original screenshot |

Text is not rewritten, repeated or padded. Images and mentions are actual source
content. WildChat contains real user/model exchanges, not synthetic chat prompts.
Every selected message is retained verbatim, including historical assistant
mistakes. Network and location metadata are excluded.

The old Pretext/ProseMirror/CodeMirror demo and test-pattern adaptations no longer
appear in the gallery. Their original source snapshots remain in `upstream/` for
reference. Separate timing fixtures and recorded comparison results are unchanged.

## Rendering differences

- Actual paragraphs and list items remain separate blocks. Flow handles their
  text, marks, inline code decorations and mention widgets.
- The Wikipedia infobox uses its source width of 22em at 88% of a 16px article
  font. Its measured height, including image and metadata, excludes text across
  successive paragraphs. Below 640px it stacks above the article.
- The original mention node retains `data-user-id="459227"`. Its 3px padding,
  3px radius, 0.95em font and no-wrap rule follow the captured Zulip CSS. The
  archive carries the markup; production Zulip supplies those styling rules.
- Code fences keep their original content, indentation, explicit newlines and
  blank lines. Each original source line is a shared document block, with text
  laid out by the selected engine and long lines scrolling horizontally. This
  does not rely on `flutter_pretext` honoring embedded hard breaks in one
  prepared string; its current line walker skips those controls.
- App fonts and dark colors replace site themes. Citation markers use smaller
  text; superscript positioning is not reproduced. Link text, styling and URLs
  are retained, but content-link activation/navigation is not implemented.
- WildChat provides text and roles, not a captured ChatGPT interface. Message
  framing is an app presentation choice. Zulip cards use the app's framing too.
- Both published Pretext packages render the complete Wikipedia and HTTP GET
  documents and the four-message AutoCAD conversation. Their own segmentation/cursor APIs choose all line breaks. The
  comparison adapter measures the actual mixed-style segments into the fresh
  prepared handle's public width arrays, then paints matching TextSpans for the
  returned source ranges. Bold, italic, smaller citation text and link styling
  are retained; style boundaries are not made into artificial line breaks.
- The Wikipedia image, infobox framing and metadata labels are common Flutter
  widgets. Infobox text values and article text use the selected layout package.
  The same measured obstacle and responsive stacking are shared by all engines.
- The TrueNAS conversation still needs an adapter for padded, fragmentable inline code.
  The Zulip case still needs an inline mention-widget adapter. Their messages
  describe these specific gaps rather than marking ordinary styled text as an
  unsupported package feature. No elements are stripped to produce a preview.
- Styled preparation is adapter work, not a built-in mixed-style API in either
  package. These previews do not add or alter recorded performance results.


The information button identifies each exact content selection and differences.
This reproduces content layouts, not entire websites or editing applications.

## Sources and regeneration

[`cases.json`](../../assets/samples/cases.json) contains the selected content;
[`sources.json`](../../assets/samples/sources.json) records capture URLs and
SHA-256 hashes. Raw captures and original images are in
[`authentic/`](../../assets/samples/authentic/). See
[`ATTRIBUTION.md`](../../assets/samples/authentic/ATTRIBUTION.md) for credits.

Regenerate the case catalog deterministically from the offline captures:

```sh
dart run lib/fixtures/rich_samples/import_sources.dart
```

The importer does not download new revisions or contact an AI service.

```sh
flutter test test/rich_samples_test.dart test/pretext_comparison_test.dart
```

Checks cover source/message preservation, paragraph boundaries, widths
320/640/900, actual infobox clearance across resize, atomic mentions, local
attachments, code fences and honest comparison states. The package has a
regression for the blank-line metric failure exposed by the real code content.

## ChatGPT-style conversation

**ChatGPT · mobile documentation review** is an authored six-message session,
not a captured ChatGPT transcript. It uses the real Lean documentation screenshot
from the attributed Zulip capture, with an authored review brief attached as a
file. Body paragraphs mix long fragmentable code, nested emphasis, mathematical
Unicode, strikethrough, keyboard shortcuts, and inline file/web source chips.
Two fractions are explicit, taller Flutter widgets; this fixture does not add a
general LaTeX renderer. Lean and JSON code blocks preserve their source lines.

The fixture lives in `assets/samples/chatgpt_conversation.json`, separate from
the captured corpus so regenerating upstream cases preserves it. The canonical
preview is `?sample=chatgpt-docs-review`; the previous museum-label URL redirects
the gallery selection to this replacement.

Desktop framing keeps right-aligned image and file attachments above separate
user text bubbles, open assistant responses, a response toolbar, source preview
popovers, code headers with copy actions, and no composer. Gallery controls sit
outside the transcript. Voice and regeneration are disabled; feedback stays
local. FlowParagraph handles body text, FlowDecoration handles wrapping code,
and FlowBox handles atomic citations and fractions. The file card is outside
the text bubble; file citations remain inline. Both Pretext choices retain the
missing-inline-adapter notice.
