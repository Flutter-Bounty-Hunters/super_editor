import "dart:ui";

import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Helper to build richly attributed inline text spans cleanly.
AttributedText _rich(List<(String text, Set<Attribution> attrs)> segments) {
  final buffer = StringBuffer();
  final markers = <SpanMarker>[];
  var offset = 0;
  for (final (segment, attrs) in segments) {
    if (segment.isEmpty) {
      continue;
    }
    buffer.write(segment);
    for (final attr in attrs) {
      markers
        ..add(SpanMarker(attribution: attr, offset: offset, markerType: SpanMarkerType.start))
        ..add(SpanMarker(attribution: attr, offset: offset + segment.length - 1, markerType: SpanMarkerType.end));
    }
    offset += segment.length;
  }
  return AttributedText(buffer.toString(), AttributedSpans(attributions: markers));
}

ParagraphNode _heading(String id, int level, String text) {
  return ParagraphNode(
    id: id,
    text: AttributedText(text),
    metadata: {
      NodeMetadata.blockType: obsidianHeaderAttributionForLevel(level),
    },
  );
}

/// Seeds the default Obsidian 1.15.1 showcase vault grounded directly in `clone_spec/` screenshots
/// (`S01`, `S04`, `S07`, `S10`, `S11`, `S12`, `S13`, `S14`, `S15`, `S16`).
List<ObsidianNote> createInitialObsidianVault() {
  return [
    _buildWritingIsTelepathyNote(),
    _buildStartHereNote(),
    _buildEvergreenNotesNote(),
    _buildMineralHardnessNote(),
    _buildCalloutsShowcaseNote(),
    _buildFormattingAndHighlightsNote(),
    _buildEmbedsAndMediaNote(),
    _buildOnWritingNote(),
    _buildCalmnessNote(),
    _buildEverythingIsARemixNote(),
    _buildDailyNote(),
    _buildNoPriorExperienceNote(),
  ];
}

/// Hero note matching `S01` and `S07`: "Writing is telepathy" in `Ideas/`.
ObsidianNote _buildWritingIsTelepathyNote() {
  return ObsidianNote(
    id: "note-writing-is-telepathy",
    title: "Writing is telepathy",
    folder: "Ideas",
    isBookmarked: true,
    properties: const [
      ObsidianProperty(
        key: "aliases",
        type: ObsidianPropertyType.list,
        listValues: ["Telepathy", "Stephen King"],
      ),
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["evergreen", "writing"],
      ),
      ObsidianProperty(
        key: "related",
        type: ObsidianPropertyType.text,
        textValue: "[[Evergreen notes]]",
      ),
      ObsidianProperty(
        key: "last updated",
        type: ObsidianPropertyType.dateTime,
        textValue: "12/11/2026, 09:30 AM",
      ),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "wt_tags",
          text: _rich([
            ("#evergreen", {obsidianTagAttribution}),
          ]),
        ),
        ParagraphNode(
          id: "wt_from",
          text: _rich([
            ("From ", const {}),
            (
              "On Writing",
              {const ObsidianWikiLinkAttribution(targetNoteTitle: "On Writing")},
            ),
          ]),
        ),
        _heading("wt_h2_ideas", 2, "Ideas can travel through time and space"),
        ParagraphNode(
          id: "wt_p1",
          text: _rich([
            ("Ideas can travel through time and space without being uttered out loud. The process of ", const {}),
            ("telepathy", {obsidianDefaultHighlightAttribution}),
            (" requires two places:", const {}),
          ]),
        ),
        ListItemNode.unordered(
          id: "wt_li1",
          text: _rich([
            ("A ", const {}),
            ("sending place", {boldAttribution}),
            (", a transmission place — where the writer sends ideas, such as a desk", const {}),
          ]),
        ),
        ListItemNode.unordered(
          id: "wt_li2",
          text: _rich([
            ("A ", const {}),
            ("receiving place", {boldAttribution}),
            (" — where the reader receives the ideas/imagery such as a couch, a comfortable chair, in bed", const {}),
          ]),
        ),
        _heading("wt_h2_quote", 2, "Quote"),
        ParagraphNode(
          id: "wt_quote",
          text: AttributedText(
            "Look, here's a table covered with red cloth. On it is a cage the size of a small fish aquarium. "
            "In the cage is a white rabbit with a pink nose and pink-rimmed eyes. On its back, clearly marked "
            "in blue ink, is the numeral 8. The most interesting thing here isn't even the carrot-munching rabbit "
            "in the cage, but the number on its back. I never opened my mouth and you never opened yours. "
            "We're engaged in an act of telepathy.",
          ),
          metadata: const {
            NodeMetadata.blockType: blockquoteAttribution,
          },
        ),
        _heading("wt_h2_tasks", 2, "Next steps"),
        TaskNode(
          id: "wt_task1",
          isComplete: true,
          text: _rich([
            ("Connect back to ", const {}),
            ("Evergreen notes", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Evergreen notes")}),
          ]),
        ),
        TaskNode(
          id: "wt_task2",
          isComplete: false,
          text: _rich([
            ("Compare notes with ", const {}),
            (
              "Everything is a remix",
              {const ObsidianWikiLinkAttribution(targetNoteTitle: "Everything is a remix")},
            ),
          ]),
        ),
        TaskNode(
          id: "wt_task3",
          isComplete: false,
          text: _rich([
            ("Review highlights in ", const {}),
            (
              "Formatting & Highlights",
              {const ObsidianWikiLinkAttribution(targetNoteTitle: "Formatting & Highlights")},
            ),
          ]),
        ),
      ],
    ),
  );
}

/// Properties-rich onboarding note matching `S04`: "Start Here".
ObsidianNote _buildStartHereNote() {
  return ObsidianNote(
    id: "note-start-here",
    title: "Start Here",
    folder: "",
    isBookmarked: true,
    properties: const [
      ObsidianProperty(
        key: "aliases",
        type: ObsidianPropertyType.list,
        listValues: ["Welcome", "Home"],
      ),
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["basics"],
      ),
      ObsidianProperty(
        key: "related",
        type: ObsidianPropertyType.text,
        textValue: "[[No prior experience]]",
      ),
      ObsidianProperty(
        key: "published",
        type: ObsidianPropertyType.checkbox,
        boolValue: true,
      ),
      ObsidianProperty(
        key: "last updated",
        type: ObsidianPropertyType.dateTime,
        textValue: "07/26/2026, 08:00 AM",
      ),
    ],
    document: MutableDocument(
      nodes: [
        _heading("sh_h2", 2, "I'm interested in Obsidian"),
        ParagraphNode(
          id: "sh_p1",
          text: AttributedText("First of all, tell me a little bit about what's your experience with note-taking apps like?"),
        ),
        ListItemNode.unordered(
          id: "sh_li1",
          text: _rich([
            (
              "I have no prior experience",
              {
                const ObsidianWikiLinkAttribution(
                  targetNoteTitle: "No prior experience",
                  alias: "I have no prior experience",
                ),
              },
            ),
          ]),
        ),
        ListItemNode.unordered(
          id: "sh_li2",
          text: _rich([
            (
              "Explore Visual Tables and sorting",
              {
                const ObsidianWikiLinkAttribution(
                  targetNoteTitle: "Mineral Hardness",
                  alias: "Explore Visual Tables and sorting",
                ),
              },
            ),
          ]),
        ),
        ListItemNode.unordered(
          id: "sh_li3",
          text: _rich([
            (
              "Browse all 13 native Callout types",
              {
                const ObsidianWikiLinkAttribution(
                  targetNoteTitle: "Callouts Showcase",
                  alias: "Browse all 13 native Callout types",
                ),
              },
            ),
          ]),
        ),
        HorizontalRuleNode(id: "sh_hr"),
        ObsidianCalloutNode(
          id: "sh_tip",
          calloutType: ObsidianCalloutType.tip,
          customTitle: "Keyboard-first workflow",
          isFoldable: true,
          text: _rich([
            ("Press ", const {}),
            ("⌘P", {codeAttribution}),
            (" for the Command Palette, ", const {}),
            ("⌘O", {codeAttribution}),
            (" for the Quick Switcher, or ", const {}),
            ("⌘E", {codeAttribution}),
            (" to toggle between Live Preview and Reading View.", const {}),
          ]),
        ),
      ],
    ),
  );
}

/// Evergreen notes MOC matching `S07`.
ObsidianNote _buildEvergreenNotesNote() {
  return ObsidianNote(
    id: "note-evergreen-notes",
    title: "Evergreen notes",
    folder: "",
    properties: const [
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["evergreen", "pkm"],
      ),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "en_tag",
          text: _rich([
            ("#evergreen", {obsidianTagAttribution}),
          ]),
        ),
        ParagraphNode(
          id: "en_p1",
          text: _rich([
            ("Evergreen notes", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Evergreen notes")}),
            (" allow you to think about complex ideas by breaking them down into smaller composable ideas.", const {}),
          ]),
        ),
        ParagraphNode(
          id: "en_p2",
          text: AttributedText(
            "Evergreen notes have titles that distill each idea in a succinct way, so that you can use them in a sentence. For example:",
          ),
        ),
        ListItemNode.unordered(
          id: "en_li1",
          text: _rich([
            (
              "Calmness is a superpower",
              {const ObsidianWikiLinkAttribution(targetNoteTitle: "Calmness is a superpower")},
            ),
          ]),
        ),
        ListItemNode.unordered(
          id: "en_li2",
          text: _rich([
            (
              "Everything is a remix",
              {const ObsidianWikiLinkAttribution(targetNoteTitle: "Everything is a remix")},
            ),
          ]),
        ),
        ListItemNode.unordered(
          id: "en_li3",
          text: _rich([
            (
              "Writing is telepathy",
              {const ObsidianWikiLinkAttribution(targetNoteTitle: "Writing is telepathy")},
            ),
          ]),
        ),
        ListItemNode.unordered(
          id: "en_li4",
          text: _rich([
            (
              "You have no obligation to your former self",
              {
                const ObsidianWikiLinkAttribution(
                  targetNoteTitle: "You have no obligation to your former self",
                  isResolved: false,
                ),
              },
            ),
          ]),
        ),
        ParagraphNode(
          id: "en_quote",
          text: _rich([
            ("If you believe ", const {}),
            ("Everything is a remix", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Everything is a remix")}),
            (", then creativity is combinatory — built from the quality and appeal of the combination of elements.", const {}),
          ]),
          metadata: const {NodeMetadata.blockType: blockquoteAttribution},
        ),
      ],
    ),
  );
}

/// Visual Table Editor showcase matching `S10` ("Mineral Hardness").
ObsidianNote _buildMineralHardnessNote() {
  return ObsidianNote(
    id: "note-mineral-hardness",
    title: "Mineral Hardness",
    folder: "Projects",
    properties: const [
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["geology", "reference"],
      ),
      ObsidianProperty(
        key: "scale",
        type: ObsidianPropertyType.text,
        textValue: "Mohs 1–10",
      ),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "mh_intro",
          text: _rich([
            ("Hover any row or column edge to grab its ", const {}),
            ("⋮⋮", {codeAttribution}),
            (" handle and reorder, press ", const {}),
            ("Tab", {codeAttribution}),
            (" in the final cell to append a row, or right-click any cell to align, duplicate, or sort.", const {}),
          ]),
        ),
        ObsidianTableNode(
          id: "mh_table",
          rows: [
            [
              AttributedText("Name"),
              AttributedText("Color"),
              AttributedText("Luster"),
              AttributedText("Hardness"),
              AttributedText("Category"),
            ],
            [
              AttributedText("Diamond"),
              AttributedText("Colorless"),
              AttributedText("Adamantine"),
              AttributedText("10"),
              AttributedText("Native"),
            ],
            [
              AttributedText("Basalt"),
              AttributedText("Dark grey"),
              AttributedText("Dull"),
              AttributedText("6"),
              AttributedText("Igneous rock"),
            ],
            [
              AttributedText("Obsidian"),
              AttributedText("Black"),
              AttributedText("Vitreous"),
              AttributedText("5 – 6"),
              AttributedText("Volcanic glass"),
            ],
            [
              AttributedText("Moonstone"),
              AttributedText("White to blue or peach"),
              AttributedText("Pearly"),
              AttributedText("6 – 6.5"),
              AttributedText("Feldspar"),
            ],
            [
              AttributedText("Amethyst"),
              AttributedText("Purple"),
              AttributedText("Vitreous"),
              AttributedText("7"),
              AttributedText("Mineral"),
            ],
            [
              AttributedText("Opal"),
              AttributedText("Varied"),
              AttributedText("Subvitreous"),
              AttributedText("5.5 – 6.5"),
              AttributedText("Mineraloid"),
            ],
          ],
          columnAlignments: const [
            TextAlign.left,
            TextAlign.left,
            TextAlign.left,
            TextAlign.left,
            TextAlign.left,
          ],
        ),
        ParagraphNode(
          id: "mh_after",
          text: _rich([
            ("Tip: Start a new Markdown table anywhere by typing ", const {}),
            ("| Name | Value | ", {codeAttribution}),
            ("followed by Space.", const {}),
          ]),
        ),
      ],
    ),
  );
}

/// All 13 native Obsidian 1.15.1 Callouts matching `S11`.
ObsidianNote _buildCalloutsShowcaseNote() {
  return ObsidianNote(
    id: "note-callouts-showcase",
    title: "Callouts Showcase",
    folder: "References",
    properties: const [
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["callouts", "syntax"],
      ),
    ],
    document: MutableDocument(
      nodes: [
        _heading("co_h2", 2, "Supported types"),
        ParagraphNode(
          id: "co_intro",
          text: _rich([
            ("Right-click any callout header in Live Preview to switch between all 13 built-in types, or type ", const {}),
            ("> [!tip] ", {codeAttribution}),
            ("to create one inline.", const {}),
          ]),
        ),
        ObsidianCalloutNode(
          id: "co_note",
          calloutType: ObsidianCalloutType.note,
          text: AttributedText("Use note callouts to highlight helpful context without breaking reading flow."),
        ),
        ObsidianCalloutNode(
          id: "co_abstract",
          calloutType: ObsidianCalloutType.abstract,
          isFoldable: true,
          text: AttributedText("Aliases: summary, tldr — ideal for concise executive recaps at the top of long notes."),
        ),
        ObsidianCalloutNode(
          id: "co_info",
          calloutType: ObsidianCalloutType.info,
          isFoldable: true,
          text: AttributedText("Neutral informational callouts share the crisp blue OKLCH tint."),
        ),
        ObsidianCalloutNode(
          id: "co_todo",
          calloutType: ObsidianCalloutType.todo,
          isFoldable: true,
          text: AttributedText("Track next actions and sprint checklists cleanly inside a callout card."),
        ),
        ObsidianCalloutNode(
          id: "co_tip",
          calloutType: ObsidianCalloutType.tip,
          isFoldable: true,
          text: AttributedText("Aliases: hint, important — surfaces power-user shortcuts and best practices."),
        ),
        ObsidianCalloutNode(
          id: "co_success",
          calloutType: ObsidianCalloutType.success,
          isFoldable: true,
          text: AttributedText("Aliases: check, done — confirms verified states and passing milestones."),
        ),
        ObsidianCalloutNode(
          id: "co_question",
          calloutType: ObsidianCalloutType.question,
          isFoldable: true,
          isCollapsed: true,
          customTitle: "Question — Click to expand FAQ",
          text: AttributedText("Aliases: help, faq — folded by default when authored with a trailing minus sign."),
        ),
        ObsidianCalloutNode(
          id: "co_warning",
          calloutType: ObsidianCalloutType.warning,
          isFoldable: true,
          text: AttributedText("Aliases: caution, attention — flags edge cases before making destructive edits."),
        ),
        ObsidianCalloutNode(
          id: "co_failure",
          calloutType: ObsidianCalloutType.failure,
          isFoldable: true,
          text: AttributedText("Aliases: fail, missing — documents rejected experiments or broken assumptions."),
        ),
        ObsidianCalloutNode(
          id: "co_danger",
          calloutType: ObsidianCalloutType.danger,
          isFoldable: true,
          text: AttributedText("Alias: error — reserves vivid red emphasis for critical pitfalls."),
        ),
        ObsidianCalloutNode(
          id: "co_bug",
          calloutType: ObsidianCalloutType.bug,
          isFoldable: true,
          text: AttributedText("Log reproducible defects alongside stack traces and reproduction steps."),
        ),
        ObsidianCalloutNode(
          id: "co_example",
          calloutType: ObsidianCalloutType.example,
          isFoldable: true,
          text: AttributedText("Purple-tinted card for worked examples, snippets, and walkthroughs."),
        ),
        ObsidianCalloutNode(
          id: "co_quote",
          calloutType: ObsidianCalloutType.quote,
          isFoldable: true,
          text: AttributedText("Alias: cite — attributed quotations with neutral slate styling."),
        ),
      ],
    ),
  );
}

/// Inline formatting, v1.14 6-color highlights, nested Smart Lists, code blocks, footnotes & comments (`S12`–`S14`).
ObsidianNote _buildFormattingAndHighlightsNote() {
  return ObsidianNote(
    id: "note-formatting-highlights",
    title: "Formatting & Highlights",
    folder: "References",
    properties: const [
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["markdown", "v1-14", "v1-15"],
      ),
    ],
    document: MutableDocument(
      nodes: [
        _heading("fh_h2_inline", 2, "Inline styles & v1.14 six-color highlights"),
        ParagraphNode(
          id: "fh_p_styles",
          text: _rich([
            ("Obsidian Live Preview supports ", const {}),
            ("bold", {boldAttribution}),
            (", ", const {}),
            ("italic", {italicsAttribution}),
            (", ", const {}),
            ("bold italic", {boldAttribution, italicsAttribution}),
            (", ", const {}),
            ("strikethrough", {strikethroughAttribution}),
            (", ", const {}),
            ("inline code", {codeAttribution}),
            (", and external links like ", const {}),
            ("Obsidian Help", {const ObsidianExternalLinkAttribution("https://help.obsidian.md")}),
            (" alongside footnotes", const {}),
            ("[1]", {const ObsidianFootnoteRefAttribution("1")}),
            (".", const {}),
          ]),
        ),
        ParagraphNode(
          id: "fh_p_highlights",
          text: _rich([
            ("Place your caret inside any highlight to recolor it: ", const {}),
            ("Default", {obsidianDefaultHighlightAttribution}),
            ("  ", const {}),
            ("Red alert", {const ObsidianHighlightAttribution(ObsidianHighlightColor.red)}),
            ("  ", const {}),
            ("Orange note", {const ObsidianHighlightAttribution(ObsidianHighlightColor.orange)}),
            ("  ", const {}),
            ("Yellow key", {const ObsidianHighlightAttribution(ObsidianHighlightColor.yellow)}),
            ("  ", const {}),
            ("Green verified", {const ObsidianHighlightAttribution(ObsidianHighlightColor.green)}),
            ("  ", const {}),
            ("Blue insight", {const ObsidianHighlightAttribution(ObsidianHighlightColor.blue)}),
            ("  ", const {}),
            ("Purple idea", {const ObsidianHighlightAttribution(ObsidianHighlightColor.purple)}),
            (".", const {}),
          ]),
        ),
        ParagraphNode(
          id: "fh_p_comment",
          text: _rich([
            ("Hidden draft comments stay muted in Live Preview and disappear in Reading View: ", const {}),
            ("%%TODO: expand v1.15 Smart Lists examples%%", {obsidianCommentAttribution}),
          ]),
        ),
        _heading("fh_h2_lists", 2, "Nested Smart Lists & Task Checkboxes"),
        ListItemNode.unordered(
          id: "fh_li1",
          text: AttributedText("Parent item (Tab / Shift+Tab moves nested children together)"),
        ),
        ListItemNode.unordered(
          id: "fh_li1a",
          indent: 1,
          text: AttributedText("Nested bullet with subtle vertical indentation guide"),
        ),
        ListItemNode.unordered(
          id: "fh_li1b",
          indent: 2,
          text: AttributedText("Second-level nested child"),
        ),
        TaskNode(
          id: "fh_t1",
          isComplete: true,
          text: AttributedText("Press ⌘L to cycle bullet and task checkboxes"),
        ),
        TaskNode(
          id: "fh_t2",
          isComplete: false,
          text: AttributedText("Click the gutter fold chevron on any heading or parent list"),
        ),
        _heading("fh_h2_code", 2, "Fenced code blocks"),
        ParagraphNode(
          id: "fh_code",
          text: AttributedText(
            'const highlight = "==🟣Obsidian 1.15.1==";\n'
            "console.log(`Live Preview active: \${highlight}`);",
          ),
          metadata: const {
            NodeMetadata.blockType: codeAttribution,
            obsidianCodeLanguageMetadataKey: "js",
          },
        ),
        ObsidianFootnoteDefinitionNode(
          id: "fh_fn1",
          label: "1",
          text: AttributedText("Obsidian 1.14 introduced six semantic highlight colors stored as ==🔴..🟣text==."),
        ),
      ],
    ),
  );
}

/// Interactive Image Embeds (`S15`, v1.13 keyboard resize) & Note Transclusions (`S16`).
ObsidianNote _buildEmbedsAndMediaNote() {
  return ObsidianNote(
    id: "note-embeds-media",
    title: "Embeds & Media",
    folder: "References",
    properties: const [
      ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["embeds", "v1-13"],
      ),
    ],
    document: MutableDocument(
      nodes: [
        _heading("em_h2_img", 2, "Interactive image resize & Lightbox"),
        ParagraphNode(
          id: "em_p1",
          text: _rich([
            ("Click the image below to frame it in Obsidian purple (", const {}),
            ("#8660D1", {codeAttribution}),
            ("), drag the bottom-right corner or press ", const {}),
            ("+", {codeAttribution}),
            (" / ", const {}),
            ("-", {codeAttribution}),
            (" / ", const {}),
            ("0", {codeAttribution}),
            (" to resize, click ", const {}),
            ("</>", {codeAttribution}),
            (" to inspect raw Markdown, or double-click to open the Lightbox.", const {}),
          ]),
        ),
        ObsidianImageNode(
          id: "em_img1",
          fileName: "knowledge_graph_architecture.png",
          artworkKey: "constellation",
          caption: "Interactive vault knowledge graph — drag handle or press +/- to resize",
          width: 460,
          defaultWidth: 460,
        ),
        _heading("em_h2_transclusion", 2, "Live note transclusion"),
        ParagraphNode(
          id: "em_p2",
          text: _rich([
            ("Prefixing any wikilink with ", const {}),
            ("!", {codeAttribution}),
            (" embeds live synchronized content directly inside the canvas:", const {}),
          ]),
        ),
        ObsidianTransclusionNode(
          id: "em_tr1",
          targetNoteTitle: "Writing is telepathy",
          headingFragment: "Quote",
        ),
      ],
    ),
  );
}

ObsidianNote _buildOnWritingNote() {
  return ObsidianNote(
    id: "note-on-writing",
    title: "On Writing",
    folder: "References",
    properties: const [
      ObsidianProperty(key: "author", type: ObsidianPropertyType.text, textValue: "Stephen King"),
      ObsidianProperty(key: "year", type: ObsidianPropertyType.number, textValue: "2000"),
      ObsidianProperty(key: "tags", type: ObsidianPropertyType.tags, listValues: ["books", "writing"]),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "ow_p1",
          text: _rich([
            ("Key insight captured in ", const {}),
            ("Writing is telepathy", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Writing is telepathy")}),
            (": clarity of imagery bridges the desk and the reader across decades.", const {}),
          ]),
        ),
      ],
    ),
  );
}

ObsidianNote _buildCalmnessNote() {
  return ObsidianNote(
    id: "note-calmness",
    title: "Calmness is a superpower",
    folder: "Ideas",
    properties: const [
      ObsidianProperty(key: "tags", type: ObsidianPropertyType.tags, listValues: ["evergreen"]),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "cs_p1",
          text: _rich([
            ("Part of ", const {}),
            ("Evergreen notes", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Evergreen notes")}),
            (". Calmness creates the space required for clear writing and durable decisions.", const {}),
          ]),
        ),
      ],
    ),
  );
}

ObsidianNote _buildEverythingIsARemixNote() {
  return ObsidianNote(
    id: "note-remix",
    title: "Everything is a remix",
    folder: "Ideas",
    properties: const [
      ObsidianProperty(key: "tags", type: ObsidianPropertyType.tags, listValues: ["evergreen", "creativity"]),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "er_p1",
          text: _rich([
            ("Copy, transform, and combine. Linked from ", const {}),
            ("Evergreen notes", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Evergreen notes")}),
            (" and ", const {}),
            ("Writing is telepathy", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Writing is telepathy")}),
            (".", const {}),
          ]),
        ),
      ],
    ),
  );
}

ObsidianNote _buildDailyNote() {
  return ObsidianNote(
    id: "note-daily-2026-12-11",
    title: "2026-12-11",
    folder: "Daily",
    properties: const [
      ObsidianProperty(key: "date", type: ObsidianPropertyType.date, textValue: "2026-12-11"),
      ObsidianProperty(key: "tags", type: ObsidianPropertyType.tags, listValues: ["daily"]),
    ],
    document: MutableDocument(
      nodes: [
        _heading("dn_h2", 2, "Today's focus"),
        TaskNode(
          id: "dn_t1",
          isComplete: true,
          text: _rich([
            ("Review ", const {}),
            ("Start Here", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Start Here")}),
          ]),
        ),
        TaskNode(
          id: "dn_t2",
          isComplete: false,
          text: _rich([
            ("Refine ", const {}),
            ("Mineral Hardness", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Mineral Hardness")}),
            (" table sorting", const {}),
          ]),
        ),
      ],
    ),
  );
}

ObsidianNote _buildNoPriorExperienceNote() {
  return ObsidianNote(
    id: "note-no-prior-experience",
    title: "No prior experience",
    folder: "Clippings",
    properties: const [
      ObsidianProperty(key: "tags", type: ObsidianPropertyType.tags, listValues: ["basics"]),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "np_p1",
          text: _rich([
            ("Welcome! Return to ", const {}),
            ("Start Here", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Start Here")}),
            (" or jump straight into ", const {}),
            ("Writing is telepathy", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Writing is telepathy")}),
            (" to see Live Preview in action.", const {}),
          ]),
        ),
      ],
    ),
  );
}
