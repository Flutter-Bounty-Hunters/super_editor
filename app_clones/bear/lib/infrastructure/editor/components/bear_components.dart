import "dart:async";
import "dart:math" as math;

import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/bear_folding.dart";
import "package:bear/infrastructure/editor/components/bear_callout_component.dart";
import "package:bear/infrastructure/editor/components/bear_rich_components.dart";
import "package:bear/infrastructure/editor/components/bear_table_component.dart";
import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Returns the ordered [ComponentBuilder] chain for Bear 3.0.7.
List<ComponentBuilder> buildBearComponentBuilders({
  required Editor editor,
  required BearThemeData theme,
  ValueChanged<BearLinkPreviewNode>? onEditLinkPreview,
  Set<String> foldedNodeIds = const {},
  Set<String> hiddenNodeIds = const {},
  ValueChanged<String>? onToggleFold,
}) {
  return [
    BearFoldedNodeComponentBuilder(hiddenNodeIds: hiddenNodeIds),
    BearCalloutComponentBuilder(editor: editor, theme: theme),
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
    BearHeadingComponentBuilder(
      editor: editor,
      theme: theme,
      foldedNodeIds: foldedNodeIds,
      onToggleFold: onToggleFold,
    ),
    BearListItemComponentBuilder(
      theme: theme,
      foldedNodeIds: foldedNodeIds,
      onToggleFold: onToggleFold,
    ),
    BearTaskComponentBuilder(editor: editor, theme: theme),
    BearHorizontalRuleComponentBuilder(theme: theme),
    ...defaultComponentBuilders,
  ];
}

// ---------------------------------------------------------------------------
// 1. Focused Heading Left-Gutter Badge (`≡₁` – `≡₆`) + Folding + Heading Menu (S10, S11)
// ---------------------------------------------------------------------------

class BearHeadingComponentBuilder implements ComponentBuilder {
  const BearHeadingComponentBuilder({
    required this.editor,
    required this.theme,
    this.foldedNodeIds = const {},
    this.onToggleFold,
  });

  final Editor editor;
  final BearThemeData theme;
  final Set<String> foldedNodeIds;
  final ValueChanged<String>? onToggleFold;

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
      canFold: bearNodeCanFold(document, node),
      isFolded: foldedNodeIds.contains(node.id),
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
      onToggleFold: onToggleFold,
    );
  }
}

class BearHeadingComponentViewModel extends ParagraphComponentViewModel {
  BearHeadingComponentViewModel({
    required super.nodeId,
    required this.headingLevel,
    required this.canFold,
    required this.isFolded,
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
  final bool canFold;
  final bool isFolded;

  @override
  BearHeadingComponentViewModel copy() {
    return internalCopy(
      BearHeadingComponentViewModel(
        nodeId: nodeId,
        headingLevel: headingLevel,
        canFold: canFold,
        isFolded: isFolded,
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
      super == other &&
          other is BearHeadingComponentViewModel &&
          headingLevel == other.headingLevel &&
          canFold == other.canFold &&
          isFolded == other.isFolded;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, headingLevel, canFold, isFolded);
}

class _BearHeadingComponent extends StatefulWidget {
  const _BearHeadingComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
    required this.onToggleFold,
  });

  final GlobalKey componentKey;
  final BearHeadingComponentViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;
  final ValueChanged<String>? onToggleFold;

  @override
  State<_BearHeadingComponent> createState() => _BearHeadingComponentState();
}

class _BearHeadingComponentState extends State<_BearHeadingComponent> {
  final GlobalKey _innerTextKey = GlobalKey();
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final isFocused = widget.viewModel.selection != null;
    final isFolded = widget.viewModel.isFolded;
    final canFold = widget.viewModel.canFold;
    final showFoldChevron = canFold && widget.onToggleFold != null && (isFolded || isFocused || _isHovering);
    final showHeadingBadge = isFocused;

    final textScaler = MediaQuery.textScalerOf(context);
    final baseStyle = widget.viewModel.textStyleBuilder({});
    final fontSize = baseStyle.fontSize ?? BearThemeData.bodyFontSize;
    final scaledFontSize = textScaler.scale(fontSize);

    final metricsProbe = TextPainter(
      text: TextSpan(text: "H", style: baseStyle),
      textDirection: widget.viewModel.textDirection,
      textScaler: textScaler,
    )..layout();
    final baseline = metricsProbe.computeLineMetrics().first.baseline;
    metricsProbe.dispose();

    final capMidpoint = baseline - (scaledFontSize * 0.355);
    const chevronHeight = 20.0;
    const badgeHeight = 22.0;
    const pillHeight = 18.0;
    final gutterRowHeight = showHeadingBadge ? badgeHeight : chevronHeight;
    final gutterTopOffset = math.max(0.0, capMidpoint - (gutterRowHeight / 2));
    final pillTopOffset = math.max(0.0, capMidpoint - (pillHeight / 2));

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _innerTextKey,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 52,
              child: (showFoldChevron || showHeadingBadge)
                  ? Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: gutterTopOffset,
                          right: showHeadingBadge ? 4 : 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showFoldChevron)
                              Tooltip(
                                message: isFolded ? "Unfold Section (⌘')" : "Fold Section (⌘')",
                                waitDuration: const Duration(milliseconds: 900),
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    key: Key("bear_fold_chevron_${widget.viewModel.nodeId}"),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => widget.onToggleFold!(widget.viewModel.nodeId),
                                    child: SizedBox(
                                      width: 18,
                                      height: chevronHeight,
                                      child: Icon(
                                        isFolded ? Icons.chevron_right : Icons.keyboard_arrow_down,
                                        size: 16,
                                        color: widget.theme.mutedSyntaxText,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (showHeadingBadge)
                              _HeadingGutterButton(
                                level: widget.viewModel.headingLevel,
                                canFold: canFold && widget.onToggleFold != null,
                                isFolded: isFolded,
                                theme: widget.theme,
                                onSelectLevel: (level) {
                                  BearEditorCommands.setHeadingLevel(
                                    widget.editor,
                                    level,
                                    nodeId: widget.viewModel.nodeId,
                                  );
                                },
                                onToggleFold: () => widget.onToggleFold?.call(widget.viewModel.nodeId),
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
                          ],
                        ),
                      ),
                    )
                  : null,
            ),
            Flexible(
              fit: isFolded ? FlexFit.loose : FlexFit.tight,
              child: TextComponent(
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
            ),
            if (isFolded && widget.onToggleFold != null) ...[
              const SizedBox(width: 8),
              Padding(
                padding: EdgeInsets.only(top: pillTopOffset),
                child: BearFoldedEllipsisPill(
                  key: Key("bear_folded_pill_${widget.viewModel.nodeId}"),
                  theme: widget.theme,
                  onUnfold: () => widget.onToggleFold!(widget.viewModel.nodeId),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeadingGutterButton extends StatelessWidget {
  const _HeadingGutterButton({
    required this.level,
    required this.canFold,
    required this.isFolded,
    required this.theme,
    required this.onSelectLevel,
    required this.onToggleFold,
    required this.onConvertToParagraph,
    required this.onCopyLink,
  });

  final int level;
  final bool canFold;
  final bool isFolded;
  final BearThemeData theme;
  final ValueChanged<int> onSelectLevel;
  final VoidCallback onToggleFold;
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
        if (value == "fold") {
          onToggleFold();
        } else if (value == "paragraph") {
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
        if (canFold)
          PopupMenuItem<String>(
            value: "fold",
            height: 30,
            child: Row(
              children: [
                const SizedBox(width: 18),
                Text(
                  isFolded ? "Unfold Section" : "Fold Section",
                  style: TextStyle(fontSize: 13, color: theme.bodyText),
                ),
                const Spacer(),
                Text(
                  "⌘'",
                  style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText),
                ),
              ],
            ),
          ),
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
// 2. Unordered & Ordered Lists — 4-Level Cyclic Bear Red Bullets + Folding (S10)
// ---------------------------------------------------------------------------

class BearListItemComponentBuilder implements ComponentBuilder {
  const BearListItemComponentBuilder({
    required this.theme,
    this.foldedNodeIds = const {},
    this.onToggleFold,
  });

  final BearThemeData theme;
  final Set<String> foldedNodeIds;
  final ValueChanged<String>? onToggleFold;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ListItemNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    final textAlign = textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right;
    final canFold = bearNodeCanFold(document, node);
    final isFolded = foldedNodeIds.contains(node.id);

    if (node.type == ListItemType.unordered) {
      return _BearUnorderedListItemViewModel(
        nodeId: node.id,
        canFold: canFold,
        isFolded: isFolded,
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
    return _BearOrderedListItemViewModel(
      nodeId: node.id,
      canFold: canFold,
      isFolded: isFolded,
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
    if (componentViewModel is _BearUnorderedListItemViewModel) {
      return _BearListItemComponent(
        componentKey: componentContext.componentKey,
        nodeId: componentViewModel.nodeId,
        text: componentViewModel.text,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        styleBuilder: componentViewModel.textStyleBuilder,
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
        indent: componentViewModel.indent,
        canFold: componentViewModel.canFold,
        isFolded: componentViewModel.isFolded,
        textSelection: componentViewModel.selection,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
        theme: theme,
        onToggleFold: onToggleFold,
      );
    }

    if (componentViewModel is _BearOrderedListItemViewModel) {
      return _BearListItemComponent(
        componentKey: componentContext.componentKey,
        nodeId: componentViewModel.nodeId,
        text: componentViewModel.text,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        styleBuilder: componentViewModel.textStyleBuilder,
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
        indent: componentViewModel.indent,
        ordinalValue: componentViewModel.ordinalValue ?? 1,
        canFold: componentViewModel.canFold,
        isFolded: componentViewModel.isFolded,
        textSelection: componentViewModel.selection,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
        theme: theme,
        onToggleFold: onToggleFold,
      );
    }

    return null;
  }
}

class _BearListItemComponent extends StatefulWidget {
  const _BearListItemComponent({
    required this.componentKey,
    required this.nodeId,
    required this.text,
    required this.textDirection,
    required this.textAlignment,
    required this.styleBuilder,
    required this.inlineWidgetBuilders,
    required this.indent,
    this.ordinalValue,
    required this.canFold,
    required this.isFolded,
    required this.textSelection,
    required this.selectionColor,
    required this.highlightWhenEmpty,
    required this.underlines,
    required this.theme,
    required this.onToggleFold,
  });

  final GlobalKey componentKey;
  final String nodeId;
  final AttributedText text;
  final TextDirection textDirection;
  final TextAlign textAlignment;
  final AttributionStyleBuilder styleBuilder;
  final InlineWidgetBuilderChain inlineWidgetBuilders;
  final int indent;
  final int? ordinalValue;
  final bool canFold;
  final bool isFolded;
  final TextSelection? textSelection;
  final Color selectionColor;
  final bool highlightWhenEmpty;
  final List<Underlines> underlines;
  final BearThemeData theme;
  final ValueChanged<String>? onToggleFold;

  @override
  State<_BearListItemComponent> createState() => _BearListItemComponentState();
}

class _BearListItemComponentState extends State<_BearListItemComponent> {
  final GlobalKey _innerTextComponentKey = GlobalKey();
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final attributions = widget.text.getAllAttributionsAt(0).toSet();
    final textStyle = widget.styleBuilder(attributions);
    final textScaler = MediaQuery.textScalerOf(context);
    final fontSize = textStyle.fontSize ?? BearThemeData.bodyFontSize;
    final scaledFontSize = textScaler.scale(fontSize);
    final lineHeight = textScaler.scale(fontSize * (textStyle.height ?? 1.25));

    final metricsProbe = TextPainter(
      text: TextSpan(text: "H", style: textStyle),
      textDirection: widget.textDirection,
      textScaler: textScaler,
    )..layout();
    final baseline = metricsProbe.computeLineMetrics().first.baseline;
    metricsProbe.dispose();

    final capMidpoint = baseline - (scaledFontSize * 0.355);
    const chevronHeight = 18.0;
    const pillHeight = 18.0;
    final chevronTopOffset = math.max(0.0, capMidpoint - (chevronHeight / 2));
    final pillTopOffset = math.max(0.0, capMidpoint - (pillHeight / 2));

    final isFocused = widget.textSelection != null;
    final showFoldChevron =
        widget.canFold && widget.onToggleFold != null && (widget.isFolded || isFocused || _isHovering);
    final isOrdered = widget.ordinalValue != null;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _innerTextComponentKey,
        child: Directionality(
          textDirection: widget.textDirection,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: widget.indent * 22.0),
              SizedBox(
                width: 22.0,
                child: showFoldChevron
                    ? Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: EdgeInsets.only(top: chevronTopOffset, right: 2),
                          child: Tooltip(
                            message: widget.isFolded ? "Unfold list (⌘')" : "Fold list (⌘')",
                            waitDuration: const Duration(milliseconds: 900),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                key: Key("bear_fold_chevron_${widget.nodeId}"),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.onToggleFold!(widget.nodeId),
                                child: SizedBox(
                                  width: 18,
                                  height: chevronHeight,
                                  child: Icon(
                                    widget.isFolded ? Icons.chevron_right : Icons.keyboard_arrow_down,
                                    size: 16,
                                    color: widget.theme.mutedSyntaxText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(
                width: isOrdered ? 26.0 : 22.0,
                height: lineHeight,
                child: isOrdered
                    ? Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            "${widget.ordinalValue}.",
                            style: textStyle,
                            textScaler: textScaler,
                          ),
                        ),
                      )
                    : _BearBulletMarker(
                        indent: widget.indent,
                        color: widget.theme.accent,
                        textStyle: textStyle,
                        textDirection: widget.textDirection,
                      ),
              ),
              Flexible(
                fit: widget.isFolded ? FlexFit.loose : FlexFit.tight,
                child: TextComponent(
                  key: _innerTextComponentKey,
                  text: widget.text,
                  textDirection: widget.textDirection,
                  textAlign: widget.textAlignment,
                  textStyleBuilder: widget.styleBuilder,
                  inlineWidgetBuilders: widget.inlineWidgetBuilders,
                  textSelection: widget.textSelection,
                  textScaler: textScaler,
                  selectionColor: widget.selectionColor,
                  highlightWhenEmpty: widget.highlightWhenEmpty,
                  underlines: widget.underlines,
                ),
              ),
              if (widget.isFolded && widget.onToggleFold != null) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: EdgeInsets.only(top: pillTopOffset),
                  child: BearFoldedEllipsisPill(
                    key: Key("bear_folded_pill_${widget.nodeId}"),
                    theme: widget.theme,
                    onUnfold: () => widget.onToggleFold!(widget.nodeId),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BearUnorderedListItemViewModel extends UnorderedListItemComponentViewModel {
  _BearUnorderedListItemViewModel({
    required super.nodeId,
    required this.canFold,
    required this.isFolded,
    super.createdAt,
    required super.indent,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final bool canFold;
  final bool isFolded;

  @override
  _BearUnorderedListItemViewModel copy() {
    return internalCopy(
      _BearUnorderedListItemViewModel(
        nodeId: nodeId,
        canFold: canFold,
        isFolded: isFolded,
        createdAt: createdAt,
        indent: indent,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        textDirection: textDirection,
        textAlignment: textAlignment,
        selectionColor: selectionColor,
      ),
    ) as _BearUnorderedListItemViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _BearUnorderedListItemViewModel &&
          canFold == other.canFold &&
          isFolded == other.isFolded;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, canFold, isFolded);
}

class _BearOrderedListItemViewModel extends OrderedListItemComponentViewModel {
  _BearOrderedListItemViewModel({
    required super.nodeId,
    required this.canFold,
    required this.isFolded,
    super.createdAt,
    required super.indent,
    super.ordinalValue,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final bool canFold;
  final bool isFolded;

  @override
  _BearOrderedListItemViewModel copy() {
    return internalCopy(
      _BearOrderedListItemViewModel(
        nodeId: nodeId,
        canFold: canFold,
        isFolded: isFolded,
        createdAt: createdAt,
        indent: indent,
        ordinalValue: ordinalValue,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        textDirection: textDirection,
        textAlignment: textAlignment,
        selectionColor: selectionColor,
      ),
    ) as _BearOrderedListItemViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _BearOrderedListItemViewModel &&
          canFold == other.canFold &&
          isFolded == other.isFolded;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, canFold, isFolded);
}

/// Bear's signature 4-level cyclic red bullet progression (`S10`):
/// 0: filled circle ● · 1: hollow circle ○ · 2: filled diamond ◆ · 3: hollow diamond ◇
class _BearBulletMarker extends StatelessWidget {
  static const _bulletSize = 7.0;

  const _BearBulletMarker({
    required this.indent,
    required this.color,
    required this.textStyle,
    required this.textDirection,
  });

  final int indent;
  final Color color;
  final TextStyle textStyle;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final fontSize = textStyle.fontSize ?? BearThemeData.bodyFontSize;
    final scaledFontSize = textScaler.scale(fontSize);
    final lineHeight = textScaler.scale(fontSize * (textStyle.height ?? 1.25));

    final metricsProbe = TextPainter(
      text: TextSpan(text: "H", style: textStyle),
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    final baseline = metricsProbe.computeLineMetrics().first.baseline;
    metricsProbe.dispose();

    // Center the fixed 7×7 bullet on the optical midpoint between baseline and cap/x-height.
    final opticalMidpoint = baseline - (scaledFontSize * 0.335);
    final maxOffset = math.max(0.0, lineHeight - _bulletSize);
    final bulletTopOffset = (opticalMidpoint - (_bulletSize / 2)).clamp(0.0, maxOffset);

    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.only(top: bulletTopOffset, right: 10),
        child: CustomPaint(
          size: const Size(_bulletSize, _bulletSize),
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
    final textScaler = MediaQuery.textScalerOf(context);
    final baseStyle = widget.viewModel.textStyleBuilder({});
    final scaledFontSize = textScaler.scale(baseStyle.fontSize ?? BearThemeData.bodyFontSize);
    const checkboxSize = BearThemeData.todoCheckboxSize;

    // Measure the first line's exact alphabetic baseline (accounting for font metrics,
    // line-height leading distribution, and MediaQuery text scaling), then center the
    // fixed-size checkbox on the optical cap-height midpoint (~0.355 × scaledFontSize
    // above baseline). If the text line is shorter than the checkbox, nudge the text
    // down symmetrically so both stay optically centered.
    final metricsProbe = TextPainter(
      text: TextSpan(text: "H", style: baseStyle),
      textDirection: widget.viewModel.textDirection,
      textScaler: textScaler,
    )..layout();
    final baseline = metricsProbe.computeLineMetrics().first.baseline;
    metricsProbe.dispose();

    final capMidpoint = baseline - (scaledFontSize * 0.355);
    final alignmentDelta = capMidpoint - (checkboxSize / 2);
    final checkboxTopOffset = math.max(0.0, alignmentDelta);
    final textTopOffset = math.max(0.0, -alignmentDelta);

    return Directionality(
      textDirection: widget.viewModel.textDirection,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: widget.viewModel.indentCalculator(baseStyle, widget.viewModel.indent),
          ),
          Padding(
            padding: EdgeInsets.only(
              top: checkboxTopOffset,
              right: 10,
            ),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.viewModel.setComplete?.call(!isComplete),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: checkboxSize,
                  height: checkboxSize,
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
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: textTopOffset),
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
    final operatorColor = theme.isDark ? const Color(0xFFD2A8FF) : const Color(0xFFA05CE6);
    final commentColor = theme.mutedSyntaxText;

    final painted = List<bool>.filled(plain.length, false);

    void highlight(RegExp regex, Color color) {
      for (final match in regex.allMatches(plain)) {
        if (match.end <= match.start) {
          continue;
        }
        if (painted.getRange(match.start, match.end).any((p) => p)) {
          continue;
        }
        painted.fillRange(match.start, match.end, true);
        copy.addAttribution(
          ColorAttribution(color),
          SpanRange(match.start, match.end - 1),
        );
      }
    }

    // Apply highest-precedence spans first so comments & strings never conflict with keywords.
    highlight(RegExp(r"(?:#|//).*$", multiLine: true), commentColor);
    highlight(RegExp(r'"(?:[^"\\]|\\.)*"|' r"'(?:[^'\\]|\\.)*'"), stringColor);
    highlight(RegExp(r"(?<=\bdef\s)[A-Za-z_][A-Za-z0-9_]*"), funcColor);
    highlight(
      RegExp(
        r"\b(?:def|class|return|if|else|elif|for|while|in|or|and|not|import|from|as|print|final|const|void|var|bool|int|double|String|async|await|true|false|null|True|False|None)\b",
      ),
      keywordColor,
    );
    highlight(RegExp(r"\b\d+(?:\.\d+)?\b"), numberColor);
    highlight(RegExp(r"==|!=|<=|>=|[+\-*/%=<>]"), operatorColor);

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
