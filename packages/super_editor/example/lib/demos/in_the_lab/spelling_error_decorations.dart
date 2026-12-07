import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_example/demos/in_the_lab/in_the_lab_scaffold.dart";

class SpellingErrorDecorationsDemo extends StatefulWidget {
  const SpellingErrorDecorationsDemo({super.key});

  @override
  State<SpellingErrorDecorationsDemo> createState() => _SpellingErrorDecorationsDemoState();
}

class _SpellingErrorDecorationsDemoState extends State<SpellingErrorDecorationsDemo> {
  late final MutableDocument _document;
  late final MutableDocumentComposer _composer;
  late final Editor _editor;

  // The meaning of a `null` decoration is a desire to set
  // the decoration in the stylesheet.
  _DecorationType? _decoration = _DecorationType.squiggles;

  @override
  void initState() {
    super.initState();

    _document = MutableDocument(nodes: [
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText(
          "SuperEditor cna sytle spelling error attribtions with various decorations, including custom decorations.",
          AttributedSpans(
            attributions: [
              const SpanMarker(attribution: spellingErrorAttribution, offset: 12, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: spellingErrorAttribution, offset: 14, markerType: SpanMarkerType.end),
              const SpanMarker(attribution: spellingErrorAttribution, offset: 16, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: spellingErrorAttribution, offset: 20, markerType: SpanMarkerType.end),
              const SpanMarker(attribution: spellingErrorAttribution, offset: 37, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: spellingErrorAttribution, offset: 47, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      ),
    ]);
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(document: _document, composer: _composer);
  }

  @override
  Widget build(BuildContext context) {
    return InTheLabScaffold(
      content: Center(
        child: _buildEditor(),
      ),
      supplemental: _buildControlPanel(),
    );
  }

  Widget _buildEditor() {
    return SuperEditor(
      editor: _editor,
      shrinkWrap: true,
      componentBuilders: [
        // When `_decoration` is non-null, we apply it directly to our own
        // custom component to show direct application. When it's `null`,
        // we specify the decoration in the stylesheet and let it flow down
        // to the standard components.
        //
        // As a result, we're able to demo both direct and indirect application
        // of the underline style.
        if (_decoration != null) //
          SpellingErrorParagraphComponentBuilder(_decoration!.style),
        ...defaultComponentBuilders,
      ],
      stylesheet: defaultStylesheet.copyWith(
        addRulesAfter: [
          ...darkModeStyles,
          ...largeTextStyles,
          // When `_decoration` is null, place the underline in the
          // stylesheet instead of applying it directly to each component.
          if (_decoration == null)
            StyleRule(
              BlockSelector.all,
              (doc, docNode) {
                return {
                  Styles.spellingErrorUnderlineStyle: const SquiggleUnderlineStyle(color: Colors.blue),
                };
              },
            ),
        ],
      ),
      documentOverlayBuilders: [
        DefaultCaretOverlayBuilder(
          caretStyle: const CaretStyle().copyWith(color: Colors.redAccent),
        ),
      ],
    );
  }

  Widget _buildControlPanel() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildButton(
            label: "From Stylesheet",
            isEnabled: _decoration != null,
            onPressed: () {
              setState(() {
                _decoration = null;
              });
            },
          ),
          const SizedBox(height: 16),
          _buildButton(
            label: "Line",
            isEnabled: _decoration != _DecorationType.line,
            onPressed: () {
              setState(() {
                _decoration = _DecorationType.line;
              });
            },
          ),
          const SizedBox(height: 16),
          _buildButton(
            label: "Dots",
            isEnabled: _decoration != _DecorationType.dots,
            onPressed: () {
              setState(() {
                _decoration = _DecorationType.dots;
              });
            },
          ),
          const SizedBox(height: 16),
          _buildButton(
            label: "Squiggles",
            isEnabled: _decoration != _DecorationType.squiggles,
            onPressed: () {
              setState(() {
                _decoration = _DecorationType.squiggles;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildButton({
    required String label,
    bool isEnabled = true,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: isEnabled ? onPressed : null,
      child: Text(label),
    );
  }
}

enum _DecorationType {
  line,
  dots,
  squiggles;

  UnderlineStyle get style {
    switch (this) {
      case _DecorationType.line:
        return const StraightUnderlineStyle(
          color: Colors.red,
        );
      case _DecorationType.dots:
        return const DottedUnderlineStyle();
      case _DecorationType.squiggles:
        return const SquiggleUnderlineStyle();
    }
  }
}

class SpellingErrorParagraphComponentBuilder implements ComponentBuilder {
  const SpellingErrorParagraphComponentBuilder(this.underlineStyle);

  final UnderlineStyle underlineStyle;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    final viewModel = const ParagraphComponentBuilder().createViewModel(document, node) as ParagraphComponentViewModel?;
    if (viewModel == null) {
      return null;
    }

    debugPrint("Creating paragraph view model with style: $underlineStyle");
    return viewModel
      ..spellingErrorUnderlineStyle = underlineStyle
      ..spellingErrors = (node as TextNode)
          .text
          .getAttributionSpansByFilter((a) => a == spellingErrorAttribution)
          .map((a) => TextRange(start: a.start, end: a.end + 1)) // +1 because text range end is exclusive
          .toList();
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    return const ParagraphComponentBuilder().createComponent(componentContext, componentViewModel);
  }
}
