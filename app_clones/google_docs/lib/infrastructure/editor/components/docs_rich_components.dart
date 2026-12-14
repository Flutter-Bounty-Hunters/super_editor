import "dart:async";

import "package:example_docs/infrastructure/editor/components/docs_text_components.dart";
import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

// =============================================================================
// 1. Google Docs Code Block Component (`S11`)
// =============================================================================

/// Renders Google Docs' `#EEF1F2` rounded Code Block with language picker dropdown,
/// copy button, and live syntax highlighting (`S11`).
class DocsCodeBlockComponentBuilder implements ComponentBuilder {
  const DocsCodeBlockComponentBuilder({
    required this.editor,
    required this.collapsedHiddenNodeIds,
  });

  final Editor editor;
  final Set<String> collapsedHiddenNodeIds;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! DocsCodeBlockNode) {
      return null;
    }

    return _DocsCodeBlockViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      text: _syntaxHighlightedCode(node.text, node.language),
      language: node.language,
      textStyleBuilder: noStyleBuilder,
      selectionColor: DocsThemeData.selectionFill,
      isHiddenByCollapse: collapsedHiddenNodeIds.contains(node.id),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsCodeBlockViewModel) {
      return null;
    }
    if (componentViewModel.isHiddenByCollapse) {
      return SizedBox.shrink(key: componentContext.componentKey);
    }

    return _DocsCodeBlockComponent(
      textKey: componentContext.componentKey,
      viewModel: componentViewModel,
      onChangeLanguage: (lang) {
        editor.execute([
          ChangeCodeBlockLanguageRequest(nodeId: componentViewModel.nodeId, language: lang),
        ]);
      },
    );
  }
}

class _DocsCodeBlockViewModel extends SingleColumnLayoutComponentViewModel
    with TextComponentViewModel {
  _DocsCodeBlockViewModel({
    required super.nodeId,
    super.createdAt,
    required this.text,
    required this.language,
    required this.textStyleBuilder,
    required this.selectionColor,
    required this.isHiddenByCollapse,
  }) : super(padding: const EdgeInsets.symmetric(vertical: 8));

  @override
  AttributedText text;
  final String language;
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
  TextOverflow overflow = TextOverflow.clip;
  @override
  TextSelection? selection;
  @override
  Color selectionColor;
  @override
  var highlightWhenEmpty = false;
  final bool isHiddenByCollapse;

  @override
  _DocsCodeBlockViewModel copy() {
    return _DocsCodeBlockViewModel(
      nodeId: nodeId,
      createdAt: createdAt,
      text: text.copy(),
      language: language,
      textStyleBuilder: textStyleBuilder,
      selectionColor: selectionColor,
      isHiddenByCollapse: isHiddenByCollapse,
    )
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity
      ..selection = selection;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _DocsCodeBlockViewModel &&
          text == other.text &&
          language == other.language &&
          selection == other.selection &&
          isHiddenByCollapse == other.isHiddenByCollapse;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, text, language, selection, isHiddenByCollapse);
}

class _DocsCodeBlockComponent extends StatefulWidget {
  const _DocsCodeBlockComponent({
    required this.textKey,
    required this.viewModel,
    required this.onChangeLanguage,
  });

  final GlobalKey textKey;
  final _DocsCodeBlockViewModel viewModel;
  final void Function(String language) onChangeLanguage;

  @override
  State<_DocsCodeBlockComponent> createState() => _DocsCodeBlockComponentState();
}

class _DocsCodeBlockComponentState extends State<_DocsCodeBlockComponent> {
  var _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    return Container(
      key: Key("docs_code_block_${vm.nodeId}"),
      decoration: BoxDecoration(
        color: DocsThemeData.codeBlockSurface,
        borderRadius: BorderRadius.circular(DocsThemeData.codeBlockRadius),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PopupMenuButton<String>(
                key: Key("docs_code_lang_${vm.nodeId}"),
                tooltip: "Change code language",
                position: PopupMenuPosition.under,
                offset: const Offset(0, 4),
                popUpAnimationStyle: AnimationStyle.noAnimation,
                menuPadding: const EdgeInsets.symmetric(vertical: 4),
                constraints: const BoxConstraints(minWidth: 140, maxHeight: 268),
                onSelected: widget.onChangeLanguage,
                color: DocsThemeData.popoverSurface,
                surfaceTintColor: Colors.transparent,
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                itemBuilder: (context) => [
                  for (final lang in DocsCodeBlockNode.supportedLanguages)
                    PopupMenuItem<String>(
                      key: Key("docs_code_lang_item_${lang.toLowerCase()}"),
                      value: lang,
                      height: 32,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              lang,
                              style: DocsThemeData.uiTextStyle(
                                fontSize: 13,
                                fontWeight: lang == vm.language ? FontWeight.w600 : FontWeight.w400,
                                color: lang == vm.language ? DocsThemeData.primaryBlue : DocsThemeData.chromeTitleInk,
                              ),
                            ),
                          ),
                          if (lang == vm.language)
                            const Icon(Icons.check, size: 15, color: DocsThemeData.primaryBlue),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        vm.language,
                        style: DocsThemeData.uiTextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.arrow_drop_down, size: 16, color: DocsThemeData.chromeMutedInk),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Tooltip(
                message: _copied ? "Copied" : "Copy code",
                child: InkWell(
                  key: Key("docs_code_copy_${vm.nodeId}"),
                  borderRadius: BorderRadius.circular(4),
                  onTap: () {
                    unawaited(Clipboard.setData(ClipboardData(text: vm.text.toPlainText())));
                    _copiedTimer?.cancel();
                    setState(() => _copied = true);
                    _copiedTimer = Timer(const Duration(seconds: 2), () {
                      if (mounted) {
                        setState(() => _copied = false);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _copied ? Icons.check : Icons.content_copy_outlined,
                          size: 15,
                          color: _copied ? DocsThemeData.suggestingGreen : DocsThemeData.chromeMutedInk,
                        ),
                        if (_copied) ...[
                          const SizedBox(width: 4),
                          Text(
                            "Copied",
                            style: DocsThemeData.uiTextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: DocsThemeData.suggestingGreen,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextComponent(
            key: widget.textKey,
            text: vm.text,
            textStyleBuilder: (attributions) {
              var base = const TextStyle(
                fontFamily: DocsThemeData.monoFontFamily,
                fontFamilyFallback: DocsThemeData.monoFontFallback,
                fontSize: 13,
                height: 1.48,
                color: DocsThemeData.codeIdentifierDark,
              );
              for (final a in attributions) {
                if (a is ColorAttribution) {
                  base = base.copyWith(color: a.color);
                }
              }
              return base;
            },
            textSelection: vm.selection,
            selectionColor: vm.selectionColor,
            highlightWhenEmpty: true,
          ),
        ],
      ),
    );
  }
}

AttributedText _syntaxHighlightedCode(AttributedText source, String language) {
  final plain = source.toPlainText();
  if (plain.isEmpty || language == "Unset") {
    return AttributedText(plain);
  }

  final spans = AttributedSpans();
  final lang = language.toLowerCase();

  final Set<String> keywords;
  final String commentPattern;
  if (lang == "python") {
    commentPattern = r"#[^\n]*";
    keywords = const {
      "def", "class", "return", "import", "from", "if", "elif", "else", "for", "in",
      "while", "with", "as", "True", "False", "None", "async", "await", "pass", "try",
      "except", "finally", "raise", "lambda", "yield", "not", "and", "or", "is", "break", "continue",
    };
  } else if (lang == "sql") {
    commentPattern = r"--[^\n]*|/\*[\s\S]*?\*/";
    keywords = const {
      "SELECT", "FROM", "WHERE", "JOIN", "LEFT", "RIGHT", "INNER", "ON", "GROUP", "BY",
      "ORDER", "INSERT", "INTO", "VALUES", "UPDATE", "SET", "DELETE", "CREATE", "TABLE",
      "AS", "AND", "OR", "NOT", "NULL", "LIMIT", "DISTINCT", "HAVING",
      "select", "from", "where", "join", "on", "group", "by", "order", "insert", "into",
      "values", "update", "set", "delete", "create", "table", "as", "and", "or", "not", "null", "limit",
    };
  } else if (lang == "json") {
    commentPattern = "(?!)";
    keywords = const {"true", "false", "null"};
  } else if (lang == "php") {
    commentPattern = r"//[^\n]*|/\*[\s\S]*?\*/|#[^\n]*";
    keywords = const {
      "echo", "function", "class", "public", "private", "protected", "static", "return",
      "if", "else", "elseif", "for", "foreach", "as", "while", "new", "true", "false", "null",
      "namespace", "use", "try", "catch", "throw",
    };
  } else {
    // Java, Dart, C/C++, CSharp, JavaScript, TypeScript, Go, Kotlin, Swift, Rust, CSS, HTML
    commentPattern = r"//[^\n]*|/\*[\s\S]*?\*/";
    keywords = const {
      "class", "void", "final", "const", "var", "val", "static", "public", "private", "protected",
      "return", "if", "else", "for", "while", "switch", "case", "break", "continue",
      "import", "export", "package", "new", "true", "false", "null", "async", "await",
      "function", "func", "fn", "let", "mut", "pub", "enum", "struct", "interface", "extends",
      "implements", "override", "super", "this", "try", "catch", "throw", "int", "double",
      "boolean", "bool", "string", "String", "char", "float", "long",
    };
  }

  // Single-pass non-overlapping tokenizer so comments & strings never leak keyword/number colors.
  final tokenRegex = RegExp(
    "(?<comment>$commentPattern)"
    r'|(?<string>"(?:\\.|[^"\\\n])*"|\x27(?:\\.|[^\x27\\\n])*\x27)'
    r"|(?<number>\b\d+(?:\.\d+)?\b)"
    r"|(?<ident>\b[A-Za-z_][A-Za-z0-9_]*\b)",
  );

  for (final m in tokenRegex.allMatches(plain)) {
    Color? color;
    if (m.namedGroup("comment") != null) {
      color = DocsThemeData.codeCommentMagenta;
    } else if (m.namedGroup("string") != null) {
      final isJsonKey = lang == "json" &&
          m.end < plain.length &&
          plain.substring(m.end).trimLeft().startsWith(":");
      color = isJsonKey ? DocsThemeData.codeKeywordBlue : DocsThemeData.codeStringGreen;
    } else if (m.namedGroup("number") != null) {
      color = DocsThemeData.codeNumberRed;
    } else if (m.namedGroup("ident") != null) {
      if (keywords.contains(m.group(0))) {
        color = DocsThemeData.codeKeywordBlue;
      }
    }
    if (color != null && m.end > m.start) {
      spans.addAttribution(
        newAttribution: ColorAttribution(color),
        start: m.start,
        end: m.end - 1,
      );
    }
  }

  return AttributedText(plain, spans);
}

// =============================================================================
// 2. Google Docs Image Component with 8-Handle Frame & Floating Wrap Bar (`S13`)
// =============================================================================

class DocsImageComponentBuilder implements ComponentBuilder {
  const DocsImageComponentBuilder({
    required this.editor,
    required this.selectedImageNodeId,
    required this.collapsedHiddenNodeIds,
    required this.onSelectImage,
    required this.onOpenImageOptions,
  });

  final Editor editor;
  final String? selectedImageNodeId;
  final Set<String> collapsedHiddenNodeIds;
  final void Function(String? nodeId) onSelectImage;
  final void Function(String nodeId) onOpenImageOptions;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! DocsImageNode) {
      return null;
    }
    return _DocsImageViewModel(
      nodeId: node.id,
      node: node,
      isSelected: node.id == selectedImageNodeId,
      isHiddenByCollapse: collapsedHiddenNodeIds.contains(node.id),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsImageViewModel) {
      return null;
    }
    if (componentViewModel.isHiddenByCollapse) {
      return SizedBox.shrink(key: componentContext.componentKey);
    }

    return BoxComponent(
      key: componentContext.componentKey,
      child: _DocsImageComponent(
        viewModel: componentViewModel,
        onSelect: () => onSelectImage(componentViewModel.nodeId),
        onUpdateImage: (updated) => editor.execute([UpdateDocsImageRequest(updatedImage: updated)]),
        onOpenImageOptions: () => onOpenImageOptions(componentViewModel.nodeId),
      ),
    );
  }
}

class _DocsImageViewModel extends SingleColumnLayoutComponentViewModel {
  _DocsImageViewModel({
    required super.nodeId,
    required this.node,
    required this.isSelected,
    required this.isHiddenByCollapse,
  }) : super(createdAt: DateTime.now(), padding: const EdgeInsets.symmetric(vertical: 10));

  final DocsImageNode node;
  final bool isSelected;
  final bool isHiddenByCollapse;

  @override
  _DocsImageViewModel copy() => _DocsImageViewModel(
        nodeId: nodeId,
        node: node,
        isSelected: isSelected,
        isHiddenByCollapse: isHiddenByCollapse,
      )
        ..maxWidth = maxWidth
        ..padding = padding
        ..opacity = opacity;
}

class _DocsImageComponent extends StatelessWidget {
  const _DocsImageComponent({
    required this.viewModel,
    required this.onSelect,
    required this.onUpdateImage,
    required this.onOpenImageOptions,
  });

  final _DocsImageViewModel viewModel;
  final VoidCallback onSelect;
  final void Function(DocsImageNode updated) onUpdateImage;
  final VoidCallback onOpenImageOptions;

  @override
  Widget build(BuildContext context) {
    final img = viewModel.node;
    final align = switch (img.alignment) {
      TextAlign.left => Alignment.centerLeft,
      TextAlign.right => Alignment.centerRight,
      _ => Alignment.center,
    };

    return Align(
      alignment: align,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            key: Key("docs_image_${img.id}"),
            onTap: onSelect,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: img.width,
                  height: img.height,
                  decoration: BoxDecoration(
                    border: viewModel.isSelected
                        ? Border.all(color: DocsThemeData.primaryBlue, width: 2)
                        : null,
                  ),
                  child: DocsEditorialArtwork(
                    variant: img.artworkVariant,
                    title: img.title,
                  ),
                ),
                if (viewModel.isSelected) ...[
                  // 8 resize handles (`S13`)
                  _handle(top: -4, left: -4),
                  _handle(top: -4, left: img.width / 2 - 4),
                  _handle(top: -4, right: -4),
                  _handle(top: img.height / 2 - 4, left: -4),
                  _handle(top: img.height / 2 - 4, right: -4),
                  _handle(bottom: -4, left: -4),
                  _handle(bottom: -4, left: img.width / 2 - 4),
                  // Interactive bottom-right drag resize handle
                  Positioned(
                    bottom: -5,
                    right: -5,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpLeftDownRight,
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          final nextW = (img.width + details.delta.dx).clamp(180.0, 624.0);
                          final ratio = img.height / img.width;
                          onUpdateImage(img.copyImageWith(width: nextW, height: (nextW * ratio).clamp(100.0, 420.0)));
                        },
                        child: _handleBox(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Optional inline caption (`S07`)
          if (img.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                img.caption,
                style: DocsThemeData.uiTextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: DocsThemeData.subtitleInk,
                ),
              ),
            ),

          // Floating Image Wrap Toolbar (`S13`)
          if (viewModel.isSelected)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                key: Key("docs_image_toolbar_${img.id}"),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: DocsThemeData.popoverSurface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFDADCE0)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _wrapBtn(Icons.format_align_justify, "Inline with text", DocsImageWrapMode.inline, img),
                    _wrapBtn(Icons.wrap_text, "Wrap text", DocsImageWrapMode.wrapText, img),
                    _wrapBtn(Icons.view_agenda_outlined, "Break text", DocsImageWrapMode.breakText, img),
                    _wrapBtn(Icons.flip_to_back, "Behind text", DocsImageWrapMode.behindText, img),
                    _wrapBtn(Icons.flip_to_front, "In front of text", DocsImageWrapMode.inFrontOfText, img),
                    Container(width: 1, height: 18, margin: const EdgeInsets.symmetric(horizontal: 6), color: DocsThemeData.toolbarDivider),
                    Text(
                      "${img.marginInches == 0.125 ? '1/8"' : '${img.marginInches}"'} margin",
                      style: DocsThemeData.uiTextStyle(fontSize: 12, color: DocsThemeData.chromeInk),
                    ),
                    Container(width: 1, height: 18, margin: const EdgeInsets.symmetric(horizontal: 6), color: DocsThemeData.toolbarDivider),
                    InkWell(
                      onTap: onOpenImageOptions,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        child: Text(
                          "All image options",
                          style: DocsThemeData.uiTextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: DocsThemeData.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _wrapBtn(IconData icon, String tooltip, DocsImageWrapMode mode, DocsImageNode img) {
    final active = img.wrapMode == mode;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => onUpdateImage(img.copyImageWith(wrapMode: mode)),
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? DocsThemeData.toolbarButtonSelected : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? DocsThemeData.primaryBlue : DocsThemeData.chromeInk,
          ),
        ),
      ),
    );
  }

  Widget _handle({double? top, double? bottom, double? left, double? right}) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: _handleBox(),
    );
  }

  Widget _handleBox() {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: DocsThemeData.primaryBlue,
        border: Border.all(color: Colors.white, width: 1),
      ),
    );
  }
}

/// Crisp vector-painted artwork for Cover Images and Document Images (works offline & in headless tests).
class DocsEditorialArtwork extends StatelessWidget {
  const DocsEditorialArtwork({
    super.key,
    required this.variant,
    required this.title,
  });

  final String variant;
  final String title;

  @override
  Widget build(BuildContext context) {
    final (colors, accentIcon) = switch (variant) {
      "nebula" => (
          const [Color(0xFF0E1D2F), Color(0xFF28465E), Color(0xFF8B633C), Color(0xFF1D2430)],
          Icons.auto_awesome,
        ),
      "architecture" => (
          const [Color(0xFF2C3E50), Color(0xFF4B6584), Color(0xFF778CA3)],
          Icons.architecture,
        ),
      "diagram" => (
          const [Color(0xFFE8F0FE), Color(0xFFD2E3FC), Color(0xFFF8FAFD)],
          Icons.hub_outlined,
        ),
      "coast" => (
          const [Color(0xFF1A3A4A), Color(0xFF2E6F7E), Color(0xFF7AA9B5), Color(0xFFD8C3A5)],
          Icons.waves,
        ),
      _ => (
          const [Color(0xFF1F2A37), Color(0xFF3E4C59), Color(0xFF616E7C)],
          Icons.landscape_outlined,
        ),
    };

    final isLight = variant == "diagram";

    return ClipRect(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: CustomPaint(
          painter: _ArtworkPatternPainter(isLight: isLight),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  accentIcon,
                  size: 34,
                  color: isLight ? DocsThemeData.primaryBlue : Colors.white.withValues(alpha: 0.85),
                ),
                if (title.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: DocsThemeData.uiTextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: isLight ? DocsThemeData.chromeTitleInk : Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArtworkPatternPainter extends CustomPainter {
  const _ArtworkPatternPainter({required this.isLight});
  final bool isLight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isLight ? DocsThemeData.primaryBlue : Colors.white).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (double i = -size.height; i < size.width; i += 44) {
      canvas.drawLine(Offset(i, size.height), Offset(i + size.height * 0.6, 0), paint);
    }
    final fillPaint = Paint()
      ..color = (isLight ? DocsThemeData.primaryBlue : Colors.white).withValues(alpha: 0.06);
    canvas
      ..drawCircle(Offset(size.width * 0.82, size.height * 0.25), size.height * 0.45, fillPaint)
      ..drawCircle(Offset(size.width * 0.18, size.height * 0.82), size.height * 0.35, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _ArtworkPatternPainter oldDelegate) => oldDelegate.isLight != isLight;
}

// =============================================================================
// 3. Page Break / Section Break / Column Break Component (`S07`, `S16`)
// =============================================================================

class DocsBreakComponentBuilder implements ComponentBuilder {
  const DocsBreakComponentBuilder({
    required this.isPageless,
    required this.showNonPrintingChars,
  });

  final bool isPageless;
  final bool showNonPrintingChars;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! DocsBreakNode) {
      return null;
    }
    return _DocsBreakViewModel(
      nodeId: node.id,
      kind: node.kind,
      isPageless: isPageless,
      showNonPrintingChars: showNonPrintingChars,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsBreakViewModel) {
      return null;
    }
    return BoxComponent(
      key: componentContext.componentKey,
      child: _DocsBreakComponent(viewModel: componentViewModel),
    );
  }
}

class _DocsBreakViewModel extends SingleColumnLayoutComponentViewModel {
  _DocsBreakViewModel({
    required super.nodeId,
    required this.kind,
    required this.isPageless,
    required this.showNonPrintingChars,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final DocsBreakKind kind;
  final bool isPageless;
  final bool showNonPrintingChars;

  @override
  _DocsBreakViewModel copy() => _DocsBreakViewModel(
        nodeId: nodeId,
        kind: kind,
        isPageless: isPageless,
        showNonPrintingChars: showNonPrintingChars,
      );
}

class _DocsBreakComponent extends StatelessWidget {
  const _DocsBreakComponent({required this.viewModel});
  final _DocsBreakViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (viewModel.kind == DocsBreakKind.page && !viewModel.isPageless) {
      // Visual sheet split across the white US Letter page in Paged mode
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            if (viewModel.showNonPrintingChars)
              _dashedBlueLabel("Page break"),
            Container(
              height: DocsThemeData.pageGap,
              margin: const EdgeInsets.symmetric(horizontal: -DocsThemeData.defaultPageMargin),
              decoration: const BoxDecoration(
                color: DocsThemeData.canvasPagedBackground,
                border: Border.symmetric(
                  horizontal: BorderSide(color: DocsThemeData.pageSheetBorder, width: 1),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final label = switch (viewModel.kind) {
      DocsBreakKind.page => "Page break",
      DocsBreakKind.sectionContinuous => "Section break (continuous)",
      DocsBreakKind.column => "Column break",
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: _dashedBlueLabel(label),
    );
  }

  Widget _dashedBlueLabel(String label) {
    return Row(
      children: [
        Expanded(child: _dashedLine()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            label,
            style: DocsThemeData.uiTextStyle(
              fontSize: 11,
              color: DocsThemeData.nonPrintingCharBlue,
            ),
          ),
        ),
        Expanded(child: _dashedLine()),
      ],
    );
  }

  Widget _dashedLine() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 7).floor().clamp(2, 120);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: 4, height: 1, color: DocsThemeData.nonPrintingCharBlue.withValues(alpha: 0.65)),
          ),
        );
      },
    );
  }
}

// =============================================================================
// 4. Auto-Generated Table of Contents Component (`S07`)
// =============================================================================

class DocsTocComponentBuilder implements ComponentBuilder {
  const DocsTocComponentBuilder({
    required this.onJumpToHeading,
    required this.onRefreshToc,
  });

  final void Function(String nodeId) onJumpToHeading;
  final VoidCallback onRefreshToc;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! DocsTocNode) {
      return null;
    }
    final entries = <({String nodeId, String text, int level})>[];
    for (var i = 0; i < document.nodeCount; i++) {
      final n = document.getNodeAt(i)!;
      final rank = docsHeadingRank(n);
      if (rank != null && n is ParagraphNode && n.text.isNotEmpty) {
        entries.add((nodeId: n.id, text: n.text.toPlainText(), level: rank));
      }
    }
    return _DocsTocViewModel(nodeId: node.id, entries: entries);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsTocViewModel) {
      return null;
    }
    return BoxComponent(
      key: componentContext.componentKey,
      child: Container(
        key: Key("docs_toc_${componentViewModel.nodeId}"),
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFDADCE0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  "Table of contents",
                  style: DocsThemeData.uiTextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: DocsThemeData.chromeMutedInk,
                  ),
                ),
                const Spacer(),
                Tooltip(
                  message: "Update table of contents",
                  child: InkWell(
                    onTap: onRefreshToc,
                    borderRadius: BorderRadius.circular(4),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.refresh, size: 15, color: DocsThemeData.chromeMutedInk),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (componentViewModel.entries.isEmpty)
              Text(
                "Add headings (Format > Paragraph styles) and they will appear here.",
                style: DocsThemeData.uiTextStyle(fontSize: 12, color: DocsThemeData.mutedDateInk),
              )
            else
              for (final entry in componentViewModel.entries)
                Padding(
                  padding: EdgeInsets.only(left: (entry.level - 1) * 16.0, bottom: 4),
                  child: InkWell(
                    onTap: () => onJumpToHeading(entry.nodeId),
                    child: Text(
                      entry.text,
                      style: DocsThemeData.uiTextStyle(
                        fontSize: 13,
                        color: DocsThemeData.linkBlue,
                      ).copyWith(decoration: TextDecoration.underline, decorationColor: DocsThemeData.linkBlue),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _DocsTocViewModel extends SingleColumnLayoutComponentViewModel {
  _DocsTocViewModel({
    required super.nodeId,
    required this.entries,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final List<({String nodeId, String text, int level})> entries;

  @override
  _DocsTocViewModel copy() => _DocsTocViewModel(nodeId: nodeId, entries: entries);
}
