import "dart:async";

import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_editor_commands.dart";
import "package:bear/editor/bear_rich_components.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:bear/editor/bear_table_component.dart";
import "package:bear/theme/bear_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Returns the ordered [ComponentBuilder] chain for Bear 3.0.7.
List<ComponentBuilder> buildBearComponentBuilders({
  required Editor editor,
  required BearThemeData theme,
  ValueChanged<BearLinkPreviewNode>? onEditLinkPreview,
}) {
  return [
    BearTableComponentBuilder(editor: editor, theme: theme),
    BearLinkPreviewComponentBuilder(
      theme: theme,
      onEditLinkPreview: onEditLinkPreview ?? (_) {},
    ),
    BearMediaComponentBuilder(editor: editor, theme: theme),
    BearPdfAttachmentComponentBuilder(editor: editor, theme: theme),
    BearFootnoteDefinitionComponentBuilder(editor: editor, theme: theme),
    BearCodeBlockComponentBuilder(theme: theme),
    BearBlockquoteComponentBuilder(theme: theme),
    BearHeadingComponentBuilder(editor: editor, theme: theme),
    BearListItemComponentBuilder(theme: theme),
    BearTaskComponentBuilder(editor: editor, theme: theme),
    BearHorizontalRuleComponentBuilder(theme: theme),
    ...defaultComponentBuilders,
  ];
}

// ---------------------------------------------------------------------------
// 1. Focused Heading Left-Gutter Badge (`≡₁` – `≡₆`) + Heading Menu (S11)
// ---------------------------------------------------------------------------

class BearHeadingComponentBuilder implements ComponentBuilder {
  const BearHeadingComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    final level = BearEditorCommands.headingLevelForNode(node);
    if (level == null || node is! ParagraphNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return BearHeadingComponentViewModel(
      nodeId: node.id,
      headingLevel: level,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      textDirection: textDirection,
      textAlignment: textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! BearHeadingComponentViewModel) {
      return null;
    }

    return _BearHeadingComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
    );
  }
}

class BearHeadingComponentViewModel extends ParagraphComponentViewModel {
  BearHeadingComponentViewModel({
    required super.nodeId,
    required this.headingLevel,
    super.createdAt,
    super.maxWidth,
    super.padding,
    super.opacity,
    super.blockType,
    required super.text,
    required super.textStyleBuilder,
    super.inlineWidgetBuilders,
    super.textDirection,
    super.textAlignment,
    super.selection,
    required super.selectionColor,
    super.highlightWhenEmpty,
  });

  final int headingLevel;

  @override
  BearHeadingComponentViewModel copy() {
    return internalCopy(
      BearHeadingComponentViewModel(
        nodeId: nodeId,
        headingLevel: headingLevel,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as BearHeadingComponentViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is BearHeadingComponentViewModel && headingLevel == other.headingLevel;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, headingLevel);
}

class _BearHeadingComponent extends StatefulWidget {
  const _BearHeadingComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
  });

  final GlobalKey componentKey;
  final BearHeadingComponentViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;

  @override
  State<_BearHeadingComponent> createState() => _BearHeadingComponentState();
}

class _BearHeadingComponentState extends State<_BearHeadingComponent> {
  final GlobalKey _innerTextKey = GlobalKey();
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final isFocused = widget.viewModel.selection != null;
    final showGutterIcon = isFocused || _isHovering;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _innerTextKey,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            TextComponent(
              key: _innerTextKey,
              text: widget.viewModel.text,
              textDirection: widget.viewModel.textDirection,
              textAlign: widget.viewModel.textAlignment,
              textStyleBuilder: widget.viewModel.textStyleBuilder,
              inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
              textSelection: widget.viewModel.selection,
              selectionColor: widget.viewModel.selectionColor,
              highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
              underlines: widget.viewModel.createUnderlines(),
            ),
            if (showGutterIcon)
              Positioned(
                left: -34,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _HeadingGutterButton(
                    level: widget.viewModel.headingLevel,
                    theme: widget.theme,
                    onSelectLevel: (level) {
                      BearEditorCommands.setHeadingLevel(
                        widget.editor,
                        level,
                        nodeId: widget.viewModel.nodeId,
                      );
                    },
                    onConvertToParagraph: () {
                      BearEditorCommands.convertToParagraph(
                        widget.editor,
                        nodeId: widget.viewModel.nodeId,
                      );
                    },
                    onCopyLink: () {
                      final headingTitle = widget.viewModel.text.toPlainText().trim();
                      unawaited(Clipboard.setData(ClipboardData(text: "[[/$headingTitle]]")));
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeadingGutterButton extends StatelessWidget {
  const _HeadingGutterButton({
    required this.level,
    required this.theme,
    required this.onSelectLevel,
    required this.onConvertToParagraph,
    required this.onCopyLink,
  });

  final int level;
  final BearThemeData theme;
  final ValueChanged<int> onSelectLevel;
  final VoidCallback onConvertToParagraph;
  final VoidCallback onCopyLink;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: "Heading $level",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        if (value == "paragraph") {
          onConvertToParagraph();
        } else if (value == "copy_link") {
          onCopyLink();
        } else if (value.startsWith("h")) {
          final parsed = int.tryParse(value.substring(1));
          if (parsed != null) {
            onSelectLevel(parsed);
          }
        }
      },
      itemBuilder: (context) => [
        for (var i = 1; i <= 6; i++)
          PopupMenuItem<String>(
            value: "h$i",
            height: 30,
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: i == level
                      ? Icon(Icons.check, size: 14, color: theme.accent)
                      : null,
                ),
                Text(
                  "Heading $i",
                  style: TextStyle(fontSize: 13, color: theme.bodyText),
                ),
                const Spacer(),
                Text(
                  "⌘$i",
                  style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText),
                ),
              ],
            ),
          ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: "paragraph",
          height: 30,
          child: Row(
            children: [
              const SizedBox(width: 18),
              Text(
                "Normal Text",
                style: TextStyle(fontSize: 13, color: theme.bodyText),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: "copy_link",
          height: 30,
          child: Row(
            children: [
              const SizedBox(width: 18),
              Text(
                "Copy Link to here",
                style: TextStyle(fontSize: 13, color: theme.bodyText),
              ),
            ],
          ),
        ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: 28,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Icon(Icons.segment, size: 13, color: theme.mutedSyntaxText),
              Text(
                "$level",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: theme.mutedSyntaxText,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Unordered & Ordered Lists — 4-Level Cyclic Bear Red Bullets (S10)
// ---------------------------------------------------------------------------

class BearListItemComponentBuilder implements ComponentBuilder {
  const BearListItemComponentBuilder({required this.theme});

  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ListItemNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    final textAlign = textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right;

    if (node.type == ListItemType.unordered) {
      return UnorderedListItemComponentViewModel(
        nodeId: node.id,
        createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
        indent: node.indent,
        text: node.text,
        textDirection: textDirection,
        textAlignment: textAlign,
        textStyleBuilder: noStyleBuilder,
        selectionColor: const Color(0x00000000),
      );
    }

    final ordinalValue = computeListItemOrdinalValue(node, document);
    return OrderedListItemComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      indent: node.indent,
      ordinalValue: ordinalValue,
      text: node.text,
      textDirection: textDirection,
      textAlignment: textAlign,
      textStyleBuilder: noStyleBuilder,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is UnorderedListItemComponentViewModel) {
      return UnorderedListItemComponent(
        componentKey: componentContext.componentKey,
        text: componentViewModel.text,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        styleBuilder: componentViewModel.textStyleBuilder,
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
        indent: componentViewModel.indent,
        indentCalculator: (textStyle, indent) => 22.0 + (indent * 22.0),
        dotBuilder: (context, component) => _BearBulletMarker(
          indent: component.indent,
          color: theme.accent,
        ),
        textSelection: componentViewModel.selection,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
      );
    }

    if (componentViewModel is OrderedListItemComponentViewModel) {
      return OrderedListItemComponent(
        componentKey: componentContext.componentKey,
        listIndex: componentViewModel.ordinalValue ?? 1,
        text: componentViewModel.text,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        styleBuilder: componentViewModel.textStyleBuilder,
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
        indent: componentViewModel.indent,
        indentCalculator: (textStyle, indent) => 26.0 + (indent * 22.0),
        textSelection: componentViewModel.selection,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
      );
    }

    return null;
  }
}

/// Bear's signature 4-level cyclic red bullet progression (`S10`):
/// 0: filled circle ● · 1: hollow circle ○ · 2: filled diamond ◆ · 3: hollow diamond ◇
class _BearBulletMarker extends StatelessWidget {
  const _BearBulletMarker({
    required this.indent,
    required this.color,
  });

  final int indent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: CustomPaint(
          size: const Size(7, 7),
          painter: _BearBulletPainter(
            level: indent % 4,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _BearBulletPainter extends CustomPainter {
  const _BearBulletPainter({
    required this.level,
    required this.color,
  });

  final int level;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    switch (level) {
      case 0: // ● Filled circle
        canvas.drawCircle(center, 2.7, fillPaint);
      case 1: // ○ Hollow circle
        canvas.drawCircle(center, 2.6, strokePaint);
      case 2: // ◆ Filled diamond
        final path = _diamondPath(center, 3.2);
        canvas.drawPath(path, fillPaint);
      case 3: // ◇ Hollow diamond
        final path = _diamondPath(center, 3.0);
        canvas.drawPath(path, strokePaint);
    }
  }

  Path _diamondPath(Offset c, double r) {
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
  }

  @override
  bool shouldRepaint(_BearBulletPainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.color != color;
}

// ---------------------------------------------------------------------------
// 3. Bear Todo Checkboxes — Rounded Square, Dimmed Checked Text, NO Strike (S01, S10)
// ---------------------------------------------------------------------------

class BearTaskComponentBuilder implements ComponentBuilder {
  const BearTaskComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  TaskComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! TaskNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return TaskComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      padding: EdgeInsets.zero,
      indent: node.indent,
      indentCalculator: (textStyle, indent) => indent * 22.0,
      isComplete: node.isComplete,
      setComplete: (isComplete) {
        editor.execute([
          ChangeTaskCompletionRequest(
            nodeId: node.id,
            isComplete: isComplete,
          ),
        ]);
      },
      text: node.text,
      textDirection: textDirection,
      textAlignment: textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right,
      textStyleBuilder: noStyleBuilder,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! TaskComponentViewModel) {
      return null;
    }

    return _BearTaskComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
    );
  }
}

class _BearTaskComponent extends StatefulWidget {
  const _BearTaskComponent({
    super.key,
    required this.viewModel,
    required this.theme,
  });

  final TaskComponentViewModel viewModel;
  final BearThemeData theme;

  @override
  State<_BearTaskComponent> createState() => _BearTaskComponentState();
}

class _BearTaskComponentState extends State<_BearTaskComponent>
    with ProxyDocumentComponent<_BearTaskComponent>, ProxyTextComposable {
  final GlobalKey<State<StatefulWidget>> _textKey = GlobalKey();

  @override
  GlobalKey<State<StatefulWidget>> get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => childDocumentComponentKey.currentState! as TextComposable;

  /// Bear dims checked todo text to `#9E9E9E` with NO strikethrough (`S01`, `S10`).
  TextStyle _computeTaskStyles(Set<Attribution> attributions) {
    final style = widget.viewModel.textStyleBuilder(attributions);
    if (!widget.viewModel.isComplete) {
      return style;
    }
    return style.copyWith(color: widget.theme.checkedTodoText);
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = widget.viewModel.isComplete;
    final theme = widget.theme;
    final baseStyle = widget.viewModel.textStyleBuilder({});
    final lineHeight = (baseStyle.fontSize ?? BearThemeData.bodyFontSize) * (baseStyle.height ?? 1.5);

    return Directionality(
      textDirection: widget.viewModel.textDirection,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: widget.viewModel.indentCalculator(baseStyle, widget.viewModel.indent),
          ),
          SizedBox(
            height: lineHeight,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.viewModel.setComplete?.call(!isComplete),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: BearThemeData.todoCheckboxSize,
                      height: BearThemeData.todoCheckboxSize,
                      decoration: BoxDecoration(
                        color: isComplete
                            ? (theme.isDark ? const Color(0xFF474A5A) : const Color(0xFFF3F4F5))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(BearThemeData.todoCheckboxRadius),
                        border: Border.all(
                          color: isComplete
                              ? (theme.isDark ? const Color(0xFF6B6F82) : const Color(0xFFD0D2D6))
                              : (theme.isDark ? const Color(0xFF8C90A0) : const Color(0xFF93969B)),
                          width: 1.4,
                        ),
                      ),
                      child: isComplete
                          ? Icon(
                              Icons.check,
                              size: 12,
                              color: theme.checkedTodoText,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TextComponent(
              key: _textKey,
              text: widget.viewModel.text,
              textDirection: widget.viewModel.textDirection,
              textAlign: widget.viewModel.textAlignment,
              maxLines: widget.viewModel.maxLines,
              overflow: widget.viewModel.overflow,
              textStyleBuilder: _computeTaskStyles,
              inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
              textSelection: widget.viewModel.selection,
              selectionColor: widget.viewModel.selectionColor,
              highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
              underlines: widget.viewModel.createUnderlines(),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Bear Blockquote — Left Accent Bar, Regular Body Typography
// ---------------------------------------------------------------------------

class BearBlockquoteComponentBuilder implements ComponentBuilder {
  const BearBlockquoteComponentBuilder({required this.theme});

  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != blockquoteAttribution) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return BlockquoteComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      indent: node.indent,
      backgroundColor: Colors.transparent,
      borderRadius: BorderRadius.zero,
      textDirection: textDirection,
      textAlignment: textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! BlockquoteComponentViewModel) {
      return null;
    }

    return _BearBlockquoteComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
    );
  }
}

class _BearBlockquoteComponent extends StatefulWidget {
  const _BearBlockquoteComponent({
    required this.componentKey,
    required this.viewModel,
    required this.theme,
  });

  final GlobalKey componentKey;
  final BlockquoteComponentViewModel viewModel;
  final BearThemeData theme;

  @override
  State<_BearBlockquoteComponent> createState() => _BearBlockquoteComponentState();
}

class _BearBlockquoteComponentState extends State<_BearBlockquoteComponent> {
  final GlobalKey _textKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return ProxyTextDocumentComponent(
      key: widget.componentKey,
      textComponentKey: _textKey,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: widget.theme.accent,
              width: 3.0,
            ),
          ),
        ),
        padding: const EdgeInsets.only(left: 14, top: 2, bottom: 2),
        child: TextComponent(
          key: _textKey,
          text: widget.viewModel.text,
          textDirection: widget.viewModel.textDirection,
          textAlign: widget.viewModel.textAlignment,
          textStyleBuilder: widget.viewModel.textStyleBuilder,
          inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
          textSelection: widget.viewModel.selection,
          selectionColor: widget.viewModel.selectionColor,
          highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
          underlines: widget.viewModel.createUnderlines(),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Bear Fenced Code Block — Rounded `#F3F5F7` Card + Faint ``` + Language (S09)
// ---------------------------------------------------------------------------

class BearCodeBlockComponentBuilder implements ComponentBuilder {
  const BearCodeBlockComponentBuilder({required this.theme});

  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != codeAttribution) {
      return null;
    }

    final language = (node.metadata[bearCodeLanguageMetadataKey] as String?) ?? "";
    return BearCodeBlockViewModel(
      nodeId: node.id,
      language: language,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      text: _applyLightweightSyntaxHighlighting(node.text, theme),
      textStyleBuilder: noStyleBuilder,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! BearCodeBlockViewModel) {
      return null;
    }

    return _BearCodeBlockComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
    );
  }

  /// Applies subtle, non-destructive Bear-like syntax colors on the view model copy
  /// (keywords blue, strings/func names magenta, numbers sky blue, comments muted gray).
  AttributedText _applyLightweightSyntaxHighlighting(AttributedText source, BearThemeData theme) {
    final copy = source.copy();
    final plain = copy.toPlainText();
    if (plain.isEmpty) {
      return copy;
    }

    final keywordColor = theme.isDark ? const Color(0xFF79B8FF) : const Color(0xFF3E95C2);
    final numberColor = theme.isDark ? const Color(0xFF79C0FF) : const Color(0xFF288CC8);
    final funcColor = theme.isDark ? const Color(0xFFF97583) : const Color(0xFFE048B0);
    final stringColor = theme.isDark ? const Color(0xFF9ECBFF) : const Color(0xFFD04C4E);
    final commentColor = theme.mutedSyntaxText;

    void highlight(RegExp regex, Color color) {
      for (final match in regex.allMatches(plain)) {
        if (match.end > match.start) {
          copy.addAttribution(
            ColorAttribution(color),
            SpanRange(match.start, match.end - 1),
          );
        }
      }
    }

    highlight(
      RegExp(
        r"\b(?:def|class|return|if|else|elif|for|while|in|or|and|not|import|from|as|print|final|const|void|var|bool|int|double|String|async|await|true|false|null)\b",
      ),
      keywordColor,
    );
    highlight(RegExp(r"\b\d+(?:\.\d+)?\b"), numberColor);
    highlight(RegExp(r"(?<=\bdef\s)[A-Za-z_][A-Za-z0-9_]*"), funcColor);
    highlight(RegExp(r'''"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*' '''), stringColor);
    highlight(RegExp(r"(?:#|//).*$", multiLine: true), commentColor);

    return copy;
  }
}

class BearCodeBlockViewModel extends ParagraphComponentViewModel {
  BearCodeBlockViewModel({
    required super.nodeId,
    required this.language,
    super.createdAt,
    super.maxWidth,
    super.padding,
    super.opacity,
    super.blockType,
    required super.text,
    required super.textStyleBuilder,
    super.inlineWidgetBuilders,
    super.textDirection,
    super.textAlignment,
    super.selection,
    required super.selectionColor,
    super.highlightWhenEmpty,
  });

  final String language;

  @override
  BearCodeBlockViewModel copy() {
    return internalCopy(
      BearCodeBlockViewModel(
        nodeId: nodeId,
        language: language,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as BearCodeBlockViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is BearCodeBlockViewModel && language == other.language;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, language);
}

class _BearCodeBlockComponent extends StatefulWidget {
  const _BearCodeBlockComponent({
    required this.componentKey,
    required this.viewModel,
    required this.theme,
  });

  final GlobalKey componentKey;
  final BearCodeBlockViewModel viewModel;
  final BearThemeData theme;

  @override
  State<_BearCodeBlockComponent> createState() => _BearCodeBlockComponentState();
}

class _BearCodeBlockComponentState extends State<_BearCodeBlockComponent> {
  final GlobalKey _textKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final fenceStyle = TextStyle(
      fontFamily: BearThemeData.codeFontFamily,
      fontFamilyFallback: BearThemeData.codeFontFallback,
      fontSize: 12,
      color: theme.mutedSyntaxText.withValues(alpha: 0.75),
    );

    return ProxyTextDocumentComponent(
      key: widget.componentKey,
      textComponentKey: _textKey,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.codeBlockBackground,
          borderRadius: BorderRadius.circular(BearThemeData.codeBlockRadius),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text("```", style: fenceStyle),
                if (widget.viewModel.language.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(
                    widget.viewModel.language,
                    style: fenceStyle.copyWith(color: theme.secondaryText),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            TextComponent(
              key: _textKey,
              text: widget.viewModel.text,
              textDirection: widget.viewModel.textDirection,
              textAlign: widget.viewModel.textAlignment,
              textStyleBuilder: widget.viewModel.textStyleBuilder,
              inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
              textSelection: widget.viewModel.selection,
              selectionColor: widget.viewModel.selectionColor,
              highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
              underlines: widget.viewModel.createUnderlines(),
            ),
            const SizedBox(height: 4),
            Text("```", style: fenceStyle),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Bear Horizontal Rule — Crisp 1px Hairline Divider (S13)
// ---------------------------------------------------------------------------

class BearHorizontalRuleComponentBuilder implements ComponentBuilder {
  const BearHorizontalRuleComponentBuilder({required this.theme});

  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! HorizontalRuleNode) {
      return null;
    }

    return HorizontalRuleComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      selectionColor: const Color(0x00000000),
      caretColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! HorizontalRuleComponentViewModel) {
      return null;
    }

    return HorizontalRuleComponent(
      componentKey: componentContext.componentKey,
      color: theme.paneDivider,
      thickness: 1.0,
      selection: componentViewModel.selection?.nodeSelection as UpstreamDownstreamNodeSelection?,
      selectionColor: componentViewModel.selectionColor,
      showCaret: componentViewModel.caret != null,
      caretColor: componentViewModel.caretColor,
      opacity: componentViewModel.opacity,
    );
  }
}
