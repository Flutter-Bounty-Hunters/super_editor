import "package:bear/domain/bear_note.dart";
import "package:bear/editor/bear_attributions.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Builds the initial set of 5 realistic Bear 3.0.7 sample notes so the Note List
/// and Editor immediately reflect Bear's authentic look and showcase every Tier 1
/// typography, inline style, list, todo, blockquote, and code block capability.
List<BearNote> createInitialBearNotes() {
  final now = DateTime.now();

  return [
    // 1. Pinned note (like S01 top card)
    BearNote(
      id: "note-gamepad-stand",
      updatedAt: now.subtract(const Duration(minutes: 19)),
      createdAt: now.subtract(const Duration(days: 3)),
      isPinned: true,
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Gamepad stand ideas"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "A few design references, sizes, and ideas for the next print. Still figuring out the best angle, cable clearance, and counterweight for #hobby/3D printing#.",
              tags: ["#hobby/3D printing#"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Dimensions & ergonomics"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 0,
            text: AttributedText("Base footprint"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 1,
            text: AttributedText("Width: 92 mm with recessed silicone feet"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 2,
            text: AttributedText("Front lip clearance"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 3,
            text: AttributedText("4 mm bevel so USB-C cable bends cleanly"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 1,
            text: AttributedText("Tilt angle: 28° backward lean"),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Checklist before slicing"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          TaskNode(
            id: Editor.createNodeId(),
            isComplete: true,
            text: AttributedText("Measure DualSense grip spacing"),
          ),
          TaskNode(
            id: Editor.createNodeId(),
            isComplete: false,
            text: AttributedText("Test 15% gyroid infill weight balance"),
          ),
          TaskNode(
            id: Editor.createNodeId(),
            isComplete: false,
            text: AttributedText("Export STEP file for remixing"),
          ),
        ],
      ),
    ),

    // 2. Hero active note (inspired directly by S01: "My 3D printing journal")
    BearNote(
      id: "note-3d-printing-journal",
      updatedAt: now.subtract(const Duration(seconds: 15)),
      createdAt: now.subtract(const Duration(days: 1)),
      thumbnailAccentColor: const Color(0xFF2B1C12),
      thumbnailIcon: Icons.rocket_launch_outlined,
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("My 3D printing journal"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "My latest #hobby/3D printing# rabbit hole: turning questionable ideas into plastic with my new 3D printer.",
              tags: ["#hobby/3D printing#"],
              bold: ["3D printer"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Working theory: every problem can be solved with one more prototype.",
              bold: ["Working theory:"],
              italics: ["one more prototype"],
              underline: ["one more prototype"],
            ),
            metadata: const {NodeMetadata.blockType: blockquoteAttribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Print queue"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          TaskNode(
            id: Editor.createNodeId(),
            isComplete: true,
            text: AttributedText("mini custom spaceship"),
          ),
          TaskNode(
            id: Editor.createNodeId(),
            isComplete: false,
            text: _buildTextWithSpans(
              "new cable clips from printables",
              links: {"printables": "https://www.printables.com"},
            ),
          ),
          TaskNode(
            id: Editor.createNodeId(),
            isComplete: false,
            text: _buildTextWithSpans(
              "game pad stand",
              highlights: ["game pad stand"],
            ),
          ),
          HorizontalRuleNode(id: Editor.createNodeId()),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Nozzle calibration notes"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Click inside any bold, italic, underlined, highlighted, struck-out, or inline code phrase to reveal Bear's muted Markdown syntax — then move your caret away to watch it cleanly hide again.",
              bold: ["bold"],
              italics: ["italic"],
              underline: ["underlined"],
              highlights: ["highlighted"],
              strikethrough: ["struck-out"],
              inlineCode: ["inline code"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText(
              "def estimate_print_minutes(layers, sec_per_layer):\n"
              "    if layers <= 0:\n"
              "        return 0\n"
              "    return round((layers * sec_per_layer) / 60, 1)\n\n"
              "print(estimate_print_minutes(240, 18))",
            ),
            metadata: const {
              NodeMetadata.blockType: codeAttribution,
              bearCodeLanguageMetadataKey: "py",
            },
          ),
        ],
      ),
    ),

    // 3. Filament experiments (like S01 third card)
    BearNote(
      id: "note-filament-experiments",
      updatedAt: now.subtract(const Duration(hours: 5)),
      createdAt: now.subtract(const Duration(days: 4)),
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Filament experiments"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Testing temperatures, overhangs, and the occasional spaghetti disaster. PLA is behaving nicely at 205°C in #hobby/3D printing# and #personal.",
              tags: ["#hobby/3D printing#", "#personal"],
              inlineCode: ["205°C"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Ordered test sequence"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ListItemNode.ordered(
            id: Editor.createNodeId(),
            text: AttributedText("Dry spool for 4 hours at 50°C"),
          ),
          ListItemNode.ordered(
            id: Editor.createNodeId(),
            text: AttributedText("Run temperature tower from 220°C down to 190°C"),
          ),
          ListItemNode.ordered(
            id: Editor.createNodeId(),
            text: AttributedText("Check 60° overhang bridging and stringing"),
          ),
        ],
      ),
    ),

    // 4. USA National Parks! (like S03 top card)
    BearNote(
      id: "note-national-parks",
      updatedAt: now.subtract(const Duration(hours: 28)),
      createdAt: now.subtract(const Duration(days: 9)),
      attachmentBadgeLabel: "Security Information.pdf",
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("USA National Parks!"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "If you're passionate about exploring and capturing the beauty of nature, you're in for an unforgettable trip across #life and #travel plans#.",
              tags: ["#life", "#travel plans#"],
              highlights: ["unforgettable trip"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Itinerary"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 0,
            text: AttributedText("California"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 1,
            text: AttributedText("Yosemite Valley"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 2,
            text: AttributedText("Glacier Point at sunrise"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 3,
            text: AttributedText("Pack 24–70mm lens & tripod"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 0,
            text: AttributedText("Utah"),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            indent: 1,
            text: AttributedText("Zion & Bryce Canyon"),
          ),
        ],
      ),
    ),

    // 5. Get started with Bear (showcases shortcuts & all heading levels)
    BearNote(
      id: "note-get-started",
      updatedAt: now.subtract(const Duration(days: 6)),
      createdAt: now.subtract(const Duration(days: 14)),
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Get started with Bear"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Welcome to the Bear 3.0.7 clone built with Super Editor! Try typing Markdown directly, toggling the bottom BIU style bar, or using macOS keyboard shortcuts. #bear",
              tags: ["#bear"],
              bold: ["Super Editor"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Try these shortcuts"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Headings: ⌘1 through ⌘6, or click the ≡₁ gutter badge when a heading is focused.",
              inlineCode: ["⌘1", "⌘6", "≡₁"],
            ),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Inline styles: ⌘B Bold, ⌘I Italic, ⌘U Red Underline, ⇧⌘U Strikethrough, ⇧⌘M Highlight, ⌥⌘C Code.",
              inlineCode: ["⌘B", "⌘I", "⌘U", "⇧⌘U", "⇧⌘M", "⌥⌘C"],
            ),
          ),
          ListItemNode.unordered(
            id: Editor.createNodeId(),
            text: _buildTextWithSpans(
              "Pane focus: ^1 Editor only, ^2 Note List + Editor, ^3 All 3 panes.",
              inlineCode: ["^1", "^2", "^3"],
            ),
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Heading 3 sample"),
            metadata: const {NodeMetadata.blockType: header3Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Heading 4 sample"),
            metadata: const {NodeMetadata.blockType: header4Attribution},
          ),
        ],
      ),
    ),
  ];
}

AttributedText _buildTextWithSpans(
  String raw, {
  List<String> bold = const [],
  List<String> italics = const [],
  List<String> underline = const [],
  List<String> strikethrough = const [],
  List<String> highlights = const [],
  List<String> inlineCode = const [],
  List<String> tags = const [],
  Map<String, String> links = const {},
}) {
  final text = AttributedText(raw);

  void applyAll(List<String> phrases, Attribution attribution) {
    for (final phrase in phrases) {
      final start = raw.indexOf(phrase);
      if (start >= 0) {
        text.addAttribution(attribution, SpanRange(start, start + phrase.length - 1));
      }
    }
  }

  applyAll(bold, boldAttribution);
  applyAll(italics, italicsAttribution);
  applyAll(underline, bearUnderlineAttribution);
  applyAll(strikethrough, strikethroughAttribution);
  applyAll(highlights, bearHighlightAttribution);
  applyAll(inlineCode, codeAttribution);
  applyAll(tags, bearTagAttribution);

  for (final entry in links.entries) {
    final start = raw.indexOf(entry.key);
    if (start >= 0) {
      text.addAttribution(
        LinkAttribution.fromUri(Uri.parse(entry.value)),
        SpanRange(start, start + entry.key.length - 1),
      );
    }
  }

  return text;
}
