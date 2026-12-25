import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:super_editor/super_editor.dart";

/// Builds the authentic Quill v2.0.3 standalone demo document matching `S03`
/// (`03_snow_full_standalone_idle.png`):
/// centered H1 title, intro paragraph with link/bold/inline-code, blockquote,
/// `Getting Started` H2, nested checked/unchecked checklist, Atom One Dark JS
/// code block, and inline formula + link footer.
MutableDocument createQuillStandaloneDocument() {
  final introText = AttributedText(
    "Quill is a free, open source WYSIWYG editor built for the modern web. With its modular architecture and expressive Delta API, it is completely customizable to fit any need.",
  )
      .addAttribution(
        LinkAttribution.fromUri(Uri.parse("https://quilljs.com")),
        const SpanRange(17, 27),
      )
      .addAttribution(
        boldAttribution,
        const SpanRange(79, 98),
      )
      .addAttribution(
        codeAttribution,
        const SpanRange(115, 123),
      );

  final footerText = AttributedText("Built with e = mc\u00B2 and precision formatting.")
      .addAttribution(
        const QuillFormulaAttribution("e=mc^2"),
        const SpanRange(11, 17),
      )
      .addAttribution(
        LinkAttribution.fromUri(Uri.parse("https://quilljs.com/docs/formats")),
        const SpanRange(23, 42),
      );

  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: "title",
        text: AttributedText("Quill Rich Text Editor"),
        metadata: const {
          "blockType": header1Attribution,
          QuillMetadataKeys.textAlign: "center",
        },
      ),
      ParagraphNode(
        id: "spacer-1",
        text: AttributedText(),
      ),
      ParagraphNode(
        id: "intro",
        text: introText,
      ),
      ParagraphNode(
        id: "quote",
        text: AttributedText("A clean, predictable document model backed by Parchment blots and JSON Deltas."),
        metadata: const {"blockType": blockquoteAttribution},
      ),
      ParagraphNode(
        id: "getting-started",
        text: AttributedText("Getting Started"),
        metadata: const {"blockType": header2Attribution},
      ),
      TaskNode(
        id: "check-1",
        text: AttributedText("Install via npm or CDN"),
        isComplete: true,
      ),
      TaskNode(
        id: "check-2",
        text: AttributedText("Configure Snow or Bubble theme"),
        isComplete: false,
      ),
      TaskNode(
        id: "check-3",
        text: AttributedText("Enable syntax highlighting with highlight.js"),
        isComplete: false,
        indent: 1,
      ),
      QuillCodeBlockLineNode(
        id: "code-1",
        text: AttributedText("const quill = new Quill('#editor', {"),
        language: "javascript",
      ),
      QuillCodeBlockLineNode(
        id: "code-2",
        text: AttributedText("  modules: { syntax: true, toolbar: '#toolbar-container' },"),
        language: "javascript",
      ),
      QuillCodeBlockLineNode(
        id: "code-3",
        text: AttributedText("  theme: 'snow'"),
        language: "javascript",
      ),
      QuillCodeBlockLineNode(
        id: "code-4",
        text: AttributedText("});"),
        language: "javascript",
      ),
      ParagraphNode(
        id: "spacer-2",
        text: AttributedText(),
      ),
      ParagraphNode(
        id: "footer",
        text: footerText,
      ),
    ],
  );
}

/// Builds an empty Quill document displaying the italic `"Compose an epic..."`
/// placeholder (`S02`, `S04`, `S15`).
MutableDocument createQuillEmptyDocument() {
  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: "empty-1",
        text: AttributedText(),
      ),
    ],
  );
}

/// Builds the Bubble theme showcase document matching `S14`.
MutableDocument createQuillBubbleDocument() {
  final body = AttributedText(
    "Select any phrase like formatted inline text to float the dark pill toolbar above or below the selection.",
  ).addAttribution(boldAttribution, const SpanRange(23, 43));

  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: "bubble-title",
        text: AttributedText("Quill Bubble Theme"),
        metadata: const {"blockType": header2Attribution},
      ),
      ParagraphNode(
        id: "bubble-body",
        text: body,
      ),
    ],
  );
}
