// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Renders Quill v2 line-oriented [QuillCodeBlockLineNode]s so adjacent code
/// lines visually merge into a single `#23241F` rounded container (`3px` radius)
/// with Atom One Dark syntax highlighting and a top-right 14-language `<select>`
/// overlay on the first line of each contiguous block (`S03`, `S11`).
class QuillCodeBlockComponentBuilder implements ComponentBuilder {
  const QuillCodeBlockComponentBuilder({
    required this.onLanguageChanged,
  });

  final void Function(String anchorNodeId, String language) onLanguageChanged;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! QuillCodeBlockLineNode) {
      return null;
    }
    final index = document.getNodeIndexById(node.id);
    final isFirstInBlock = index == 0 || document.getNodeAt(index - 1) is! QuillCodeBlockLineNode;
    final isLastInBlock = index == document.nodeCount - 1 || document.getNodeAt(index + 1) is! QuillCodeBlockLineNode;

    return QuillCodeLineViewModel(
      nodeId: node.id,
      text: _highlightCodeLine(node.text.toPlainText(), node.language),
      textStyleBuilder: _codeTokenStyler,
      selectionColor: const Color(0xFF3E4451),
      language: node.language,
      isFirstInBlock: isFirstInBlock,
      isLastInBlock: isLastInBlock,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! QuillCodeLineViewModel) {
      return null;
    }
    return QuillCodeLineComponent(
      textKey: componentContext.componentKey,
      viewModel: componentViewModel,
      onLanguageChanged: (lang) => onLanguageChanged(componentViewModel.nodeId, lang),
    );
  }
}

TextStyle _codeTokenStyler(Set<Attribution> attributions) {
  var style = const TextStyle(
    fontFamily: QuillTypography.monospaceFamily,
    fontSize: QuillTypography.bodyFontSize,
    height: QuillTypography.bodyLineHeight,
    color: QuillColors.codeBlockText,
  );
  for (final a in attributions) {
    if (a is ColorAttribution) {
      style = style.copyWith(color: a.color);
    } else if (a == italicsAttribution) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    }
  }
  return style;
}

AttributedText _highlightCodeLine(String line, String language) {
    if (line.isEmpty || language == "plain") {
      return AttributedText(line);
    }
    final markers = <SpanMarker>[];
    void addSpan(int start, int end, Attribution attr) {
      if (start < end && start >= 0 && end <= line.length) {
        markers
          ..add(SpanMarker(attribution: attr, offset: start, markerType: SpanMarkerType.start))
          ..add(SpanMarker(attribution: attr, offset: end - 1, markerType: SpanMarkerType.end));
      }
    }

    final trimmed = line.trimLeft();
    if (trimmed.startsWith("//") || trimmed.startsWith("#")) {
      final offset = line.length - trimmed.length;
      addSpan(offset, line.length, const ColorAttribution(QuillColors.syntaxComment));
      addSpan(offset, line.length, italicsAttribution);
      return AttributedText(line, AttributedSpans(attributions: markers));
    }

    // Track claimed character positions so strings/comments take precedence.
    final claimed = List<bool>.filled(line.length, false);

    // 1. Inline comments
    final commentMatch = RegExp(r"//.*$").firstMatch(line);
    if (commentMatch != null) {
      addSpan(commentMatch.start, commentMatch.end, const ColorAttribution(QuillColors.syntaxComment));
      addSpan(commentMatch.start, commentMatch.end, italicsAttribution);
      for (var i = commentMatch.start; i < commentMatch.end; i++) {
        claimed[i] = true;
      }
    }

    // 2. Quoted strings
    for (final m in RegExp(r'''('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|`(?:\\.|[^`\\])*`)''').allMatches(line)) {
      if (!claimed[m.start]) {
        addSpan(m.start, m.end, const ColorAttribution(QuillColors.syntaxString));
        for (var i = m.start; i < m.end; i++) {
          claimed[i] = true;
        }
      }
    }

    // 3. Keywords
    const kwPattern =
        r"\b(const|let|var|function|return|new|class|extends|implements|import|export|from|if|else|for|while|switch|case|break|default|async|await|try|catch|throw|def|self|SELECT|FROM|WHERE|INSERT|UPDATE|DELETE|JOIN|CREATE|TABLE|public|private|static|void|int|final)\b";
    for (final m in RegExp(kwPattern).allMatches(line)) {
      if (!claimed[m.start]) {
        addSpan(m.start, m.end, const ColorAttribution(QuillColors.syntaxKeyword));
        for (var i = m.start; i < m.end; i++) {
          claimed[i] = true;
        }
      }
    }

    // 4. Booleans / literals
    for (final m in RegExp(r"\b(true|false|null|undefined|None|True|False)\b").allMatches(line)) {
      if (!claimed[m.start]) {
        addSpan(m.start, m.end, const ColorAttribution(QuillColors.syntaxLiteral));
        for (var i = m.start; i < m.end; i++) {
          claimed[i] = true;
        }
      }
    }

    // 5. Numbers
    for (final m in RegExp(r"\b\d+(?:\.\d+)?\b").allMatches(line)) {
      if (!claimed[m.start]) {
        addSpan(m.start, m.end, const ColorAttribution(QuillColors.syntaxNumber));
        for (var i = m.start; i < m.end; i++) {
          claimed[i] = true;
        }
      }
    }

    // 6. Object keys / attributes (`key:`)
    for (final m in RegExp(r"\b([A-Za-z_][A-Za-z0-9_]*)(?=\s*:)").allMatches(line)) {
      if (!claimed[m.start]) {
        addSpan(m.start, m.end, const ColorAttribution(QuillColors.syntaxNumber));
        for (var i = m.start; i < m.end; i++) {
          claimed[i] = true;
        }
      }
    }

    // 7. Constructors / function names (`Quill(`, `formatDelta(`)
    for (final m in RegExp(r"\b([A-Za-z_][A-Za-z0-9_]*)(?=\s*\()").allMatches(line)) {
      if (!claimed[m.start]) {
        addSpan(m.start, m.end, const ColorAttribution(QuillColors.syntaxTitle));
        for (var i = m.start; i < m.end; i++) {
          claimed[i] = true;
        }
      }
    }

    return AttributedText(line, AttributedSpans(attributions: markers));
}

class QuillCodeLineViewModel extends SingleColumnLayoutComponentViewModel with TextComponentViewModel {
  QuillCodeLineViewModel({
    required super.nodeId,
    required this.text,
    required this.textStyleBuilder,
    required this.selectionColor,
    required this.language,
    required this.isFirstInBlock,
    required this.isLastInBlock,
    this.selection,
    this.highlightWhenEmpty = false,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
  }) : super(createdAt: null);

  @override
  AttributedText text;

  @override
  AttributionStyleBuilder textStyleBuilder;

  @override
  InlineWidgetBuilderChain inlineWidgetBuilders = const [];

  @override
  TextDirection textDirection = TextDirection.ltr;

  @override
  TextAlign textAlignment = TextAlign.left;

  @override
  int? maxLines;

  @override
  TextOverflow overflow;

  @override
  TextSelection? selection;

  @override
  Color selectionColor;

  @override
  bool highlightWhenEmpty;

  final String language;
  final bool isFirstInBlock;
  final bool isLastInBlock;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return internalCopy(
      QuillCodeLineViewModel(
        nodeId: nodeId,
        text: text.copyText(0),
        textStyleBuilder: textStyleBuilder,
        selectionColor: selectionColor,
        language: language,
        isFirstInBlock: isFirstInBlock,
        isLastInBlock: isLastInBlock,
        selection: selection,
        highlightWhenEmpty: highlightWhenEmpty,
        maxLines: maxLines,
        overflow: overflow,
        padding: padding,
        opacity: opacity,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is QuillCodeLineViewModel &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          language == other.language &&
          isFirstInBlock == other.isFirstInBlock &&
          isLastInBlock == other.isLastInBlock &&
          selection == other.selection;

  @override
  int get hashCode => super.hashCode ^ text.hashCode ^ language.hashCode ^ isFirstInBlock.hashCode ^ isLastInBlock.hashCode;
}

class QuillCodeLineComponent extends StatelessWidget {
  const QuillCodeLineComponent({
    super.key,
    required this.textKey,
    required this.viewModel,
    required this.onLanguageChanged,
  });

  final GlobalKey textKey;
  final QuillCodeLineViewModel viewModel;
  final ValueChanged<String> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: Radius.circular(viewModel.isFirstInBlock ? 3 : 0),
      topRight: Radius.circular(viewModel.isFirstInBlock ? 3 : 0),
      bottomLeft: Radius.circular(viewModel.isLastInBlock ? 3 : 0),
      bottomRight: Radius.circular(viewModel.isLastInBlock ? 3 : 0),
    );

    final lineContainer = Container(
      margin: EdgeInsets.only(
        top: viewModel.isFirstInBlock ? 5 : 0,
        bottom: viewModel.isLastInBlock ? 5 : 0,
      ),
      padding: EdgeInsets.only(
        left: 10,
        right: 10,
        top: viewModel.isFirstInBlock ? 6 : 0,
        bottom: viewModel.isLastInBlock ? 6 : 0,
      ),
      decoration: BoxDecoration(
        color: QuillColors.codeBlockBackground,
        borderRadius: radius,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.only(right: viewModel.isFirstInBlock ? 98 : 0),
            child: SizedBox(
              width: double.infinity,
              child: TextComponent(
                key: textKey,
                text: viewModel.text,
                textStyleBuilder: viewModel.textStyleBuilder,
                textAlign: TextAlign.left,
                textSelection: viewModel.selection,
                selectionColor: viewModel.selectionColor,
                highlightWhenEmpty: viewModel.highlightWhenEmpty,
              ),
            ),
          ),
          if (viewModel.isFirstInBlock)
            Positioned(
              top: -1,
              right: -4,
              child: _QuillLanguageDropdown(
                language: viewModel.language,
                onChanged: onLanguageChanged,
              ),
            ),
        ],
      ),
    );

    if (viewModel.isLastInBlock) {
      return lineContainer;
    }

    // Seal sub-pixel anti-aliasing seams between stacked line containers at fractional DPRs.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        lineContainer,
        const Positioned(
          left: 0,
          right: 0,
          bottom: -1,
          height: 2,
          child: ColoredBox(color: QuillColors.codeBlockBackground),
        ),
      ],
    );
  }
}

class _QuillLanguageDropdown extends StatelessWidget {
  const _QuillLanguageDropdown({
    required this.language,
    required this.onChanged,
  });

  final String language;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: "Code language",
      initialValue: language,
      onSelected: onChanged,
      color: QuillColors.toolbarBackground,
      elevation: 4,
      padding: EdgeInsets.zero,
      itemBuilder: (context) => [
        for (final lang in kQuillCodeLanguages)
          PopupMenuItem<String>(
            value: lang.id,
            height: 28,
            child: Text(
              lang.label,
              style: TextStyle(
                fontFamily: QuillTypography.sansSerifFamily,
                fontSize: 12,
                color: lang.id == language ? QuillColors.activeBlue : QuillColors.textPrimary,
                fontWeight: lang.id == language ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
      ],
      child: Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: const Color(0xFF999999), width: 0.75),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              quillLanguageLabel(language),
              style: const TextStyle(
                fontFamily: QuillTypography.sansSerifFamily,
                fontSize: 11,
                color: QuillColors.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            const CustomPaint(
              size: Size(8, 6),
              painter: _QuillSelectChevronPainter(color: QuillColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuillSelectChevronPainter extends CustomPainter {
  const _QuillSelectChevronPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(1, 1.5)
      ..lineTo(size.width / 2, size.height - 1.5)
      ..lineTo(size.width - 1, 1.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_QuillSelectChevronPainter oldDelegate) => oldDelegate.color != color;
}
