import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:super_editor/super_editor.dart";

/// Sample documents for the Medium Web Story Editor clone.
abstract final class MediumSampleStories {
  static const defaultAuthorName = "Clara Vance";

  /// Creates an empty Medium draft (`S02`, `C01`) with a `Title` H1 and `"Tell your story..."` body line.
  static MutableDocument createBlankDraft() {
    return MutableDocument(
      nodes: [
        ParagraphNode(
          id: "title",
          text: AttributedText(),
          metadata: const {NodeMetadata.blockType: header1Attribution},
        ),
        ParagraphNode(
          id: "body_0",
          text: AttributedText(),
        ),
      ],
    );
  }

  /// Creates a rich editorial showcase story exercising every Tier 1 & Tier 2 Medium feature:
  /// - Positional `Title` + `Subtitle`
  /// - Lead paragraph with bold, italic, link, and em-dash
  /// - Outset featured photograph (`pacificCoast`) with caption & alt text
  /// - `32px` Header + `24px` Subheader
  /// - Italic Blockquote with inverted roman emphasis + large `30px` Pull Quote
  /// - Paragraph with `TK` editorial placeholder showing the amber margin badge
  /// - Syntax-highlighted Code Block (`Auto (JavaScript)`)
  /// - Centered three-dot section divider (`· · ·`)
  /// - Multi-image horizontal Photo Grid
  /// - Bordered horizontal Link Preview Card
  /// - Single-level unordered list & trailing empty paragraph for the `+` insert menu
  static MutableDocument createEditorialShowcase() {
    return MutableDocument(
      nodes: [
        ParagraphNode(
          id: "story_title",
          text: AttributedText("The Quiet Craft of Writing on a Blank Canvas"),
          metadata: const {NodeMetadata.blockType: header1Attribution},
        ),
        ParagraphNode(
          id: "story_subtitle",
          text: AttributedText(
            "Why restraint, invisible chrome, and generous typographic rhythm still define longform publishing.",
          ),
          metadata: const {NodeMetadata.blockType: header2Attribution},
        ),
        ParagraphNode(
          id: "lead_dropcap",
          text: _attributedSubstrings(
            "When you sit down to draft an essay, the best interface is the one that steps out of the room. "
            "No ribbon of forty buttons, no persistent sidebars competing for your peripheral vision — just "
            "clear serif prose, a calm 700-pixel reading measure, and tools that surface only at the exact "
            "moment you highlight a phrase or start a new thought.",
            [
              (boldAttribution, "ribbon of forty buttons"),
              (italicsAttribution, "700-pixel reading measure"),
              (LinkAttribution.fromUri(Uri.parse("https://medium.com")), "highlight a phrase"),
            ],
          ),
          metadata: const {
            NodeMetadata.blockType: paragraphAttribution,
          },
        ),
        MediumImageNode(
          id: "hero_photo",
          scene: MediumArtworkScene.pacificCoast,
          title: "Pacific Coast Fog",
          caption: "Early morning mist along the northern headland — quiet space before the day begins.",
          altText: "Soft pastel coastal sunrise over layered headlands and ocean mist.",
          placement: MediumImagePlacement.outset,
          isFeatured: true,
          aspectRatio: 16 / 9,
          intrinsicWidth: 1600,
        ),
        ParagraphNode(
          id: "section_header_1",
          text: AttributedText("Designing for uninterrupted thought"),
          metadata: const {NodeMetadata.blockType: header1Attribution},
        ),
        ParagraphNode(
          id: "body_para_1",
          text: _attributedSubstrings(
            "Great editorial tools borrow their grammar from print magazines. A single heading hierarchy, "
            "purposeful em-dashes, and tiny inline code tokens like DocumentSelection keep technical writing "
            "effortless to scan without ever breaking the reading cadence. Even footnotes stay effortless "
            "with lightweight numeric exponents like 10³.",
            [
              (codeAttribution, "DocumentSelection"),
            ],
          ),
        ),
        ParagraphNode(
          id: "blockquote_1",
          text: _attributedSubstrings(
            "Good typography is invisible until it fails; great publishing software feels the same way — "
            "it quietly protects the writer’s attention.",
            [
              (mediumInverseItalicsAttribution, "great publishing software"),
            ],
          ),
          metadata: const {NodeMetadata.blockType: blockquoteAttribution},
        ),
        ParagraphNode(
          id: "section_subheader_1",
          text: AttributedText("Leaving reminders for your future editor"),
          metadata: const {NodeMetadata.blockType: header2Attribution},
        ),
        ParagraphNode(
          id: "tk_paragraph",
          text: AttributedText(
            "Journalists have relied on the shorthand TK for decades because almost no English word contains "
            "those two letters together. Drop TK into any unfinished sentence and an amber margin badge "
            "stays pinned beside the paragraph until you replace it before publishing.",
          ),
          metadata: const {
            NodeMetadata.blockType: paragraphAttribution,
            MediumMetadataKeys.privateNote: "Double-check the exact 1960s copy-desk citation before shipping.",
          },
        ),
        ParagraphNode(
          id: "pull_quote_1",
          text: AttributedText("“Restraint is not the absence of capability — it is capability arranged in silence.”"),
          metadata: const {NodeMetadata.blockType: mediumPullQuoteAttribution},
        ),
        ParagraphNode(
          id: "code_intro",
          text: _attributedSubstrings(
            "When an essay turns technical, typing triple backticks opens an understated code container with "
            "automatic language detection and highlight.js-inspired colors:",
            [
              (italicsAttribution, "triple backticks"),
            ],
          ),
        ),
        ParagraphNode(
          id: "code_block_1",
          text: AttributedText(
            "// Measure calm editorial rhythm\n"
            "function estimateReadingMinutes(wordCount) {\n"
            "  const wordsPerMinute = 265;\n"
            "  return Math.max(1, Math.round(wordCount / wordsPerMinute));\n"
            "}\n"
            "console.log(estimateReadingMinutes(1320));",
          ),
          metadata: const {
            NodeMetadata.blockType: mediumCodeBlockAttribution,
            MediumMetadataKeys.codeLanguage: MediumCodeLanguages.autoValue,
          },
        ),
        MediumSectionDividerNode(id: "divider_1"),
        ParagraphNode(
          id: "section_header_2",
          text: AttributedText("Visual cadence and rich embeds"),
          metadata: const {NodeMetadata.blockType: header1Attribution},
        ),
        ParagraphNode(
          id: "body_para_2",
          text: AttributedText(
            "Photographs can stay aligned inside the 700-pixel reading column, push outward to 1000 pixels, "
            "or group cleanly into equal-height horizontal galleries alongside crisp reference cards:",
          ),
        ),
        MediumPhotoGridNode(
          id: "photo_grid_1",
          items: const [
            MediumPhotoGridItem(scene: MediumArtworkScene.minimalistDesk, label: "Workspace"),
            MediumPhotoGridItem(scene: MediumArtworkScene.architecturalLight, label: "Light Study"),
            MediumPhotoGridItem(scene: MediumArtworkScene.botanicalStudy, label: "Botanical"),
          ],
          caption: "Studies in natural daylight, warm paper stock, and quiet architectural lines.",
        ),
        MediumLinkPreviewNode(
          id: "link_preview_1",
          url: "https://medium.com/design/editorial-typography-systems",
          title: "Building Editorial Typography Systems for Longform Reading",
          description: "How line measure, vertical rhythm, and restrained chrome turn the browser into a calm reading room.",
          domain: "medium.com",
          thumbnailScene: MediumArtworkScene.editorialType,
        ),
        ListItemNode.unordered(
          id: "list_1",
          text: AttributedText("Select any phrase to summon the floating charcoal formatting toolbar."),
        ),
        ListItemNode.unordered(
          id: "list_2",
          text: AttributedText("Click the photograph above to switch placement widths or edit Alt text."),
        ),
        ListItemNode.unordered(
          id: "list_3",
          text: AttributedText("Place your cursor on the empty line below and click + to insert new blocks."),
        ),
        ParagraphNode(
          id: "trailing_empty",
          text: AttributedText(),
        ),
      ],
    );
  }

  static AttributedText _attributedSubstrings(String text, List<(Attribution, String)> entries) {
    var result = AttributedText(text);
    for (final (attribution, needle) in entries) {
      final start = text.indexOf(needle);
      if (start >= 0) {
        result = result.addAttribution(attribution, SpanRange(start, start + needle.length - 1));
      }
    }
    return result;
  }
}
