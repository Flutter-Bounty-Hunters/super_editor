import "dart:math" as math;

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_callout_component.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_rich_components.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_table_component.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_editor_commands.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_folding.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Returns the ordered [ComponentBuilder] chain for Obsidian 1.15.1.
List<ComponentBuilder> buildObsidianComponentBuilders({
  required Editor editor,
  required ObsidianThemeData theme,
  required List<ObsidianNote> allNotes,
  required ValueChanged<String> onOpenNoteByTitle,
  required ValueChanged<ObsidianImageNode> onOpenLightbox,
  VoidCallback? onRequestEditorFocus,
  bool isReadingView = false,
  Set<String> foldedNodeIds = const {},
  Set<String> hiddenNodeIds = const {},
  ValueChanged<String>? onToggleFold,
}) {
  return [
    ObsidianFoldedNodeComponentBuilder(hiddenNodeIds: hiddenNodeIds),
    ObsidianCalloutComponentBuilder(editor: editor, theme: theme, isReadingView: isReadingView),
    ObsidianTableComponentBuilder(editor: editor, theme: theme, isReadingView: isReadingView),
    ObsidianImageComponentBuilder(
      editor: editor,
      theme: theme,
      onOpenLightbox: onOpenLightbox,
      onRequestEditorFocus: onRequestEditorFocus,
      isReadingView: isReadingView,
    ),
    ObsidianTransclusionComponentBuilder(
      editor: editor,
      theme: theme,
      allNotes: allNotes,
      onOpenNoteByTitle: onOpenNoteByTitle,
      onRequestEditorFocus: onRequestEditorFocus,
      isReadingView: isReadingView,
    ),
    ObsidianFootnoteDefinitionComponentBuilder(
      theme: theme,
      onReturnToReference: (label) => ObsidianEditorCommands.jumpToFootnoteReference(editor, label),
    ),
    ObsidianCodeBlockComponentBuilder(
      editor: editor,
      theme: theme,
      isReadingView: isReadingView,
    ),
    ObsidianBlockquoteComponentBuilder(theme: theme),
    ObsidianHeadingComponentBuilder(
      theme: theme,
      foldedNodeIds: foldedNodeIds,
      onToggleFold: onToggleFold,
    ),
    ObsidianListItemComponentBuilder(
      theme: theme,
      foldedNodeIds: foldedNodeIds,
      onToggleFold: onToggleFold,
    ),
    ObsidianTaskComponentBuilder(
      editor: editor,
      theme: theme,
      foldedNodeIds: foldedNodeIds,
      onToggleFold: onToggleFold,
    ),
    ObsidianHorizontalRuleComponentBuilder(theme: theme),
    ...defaultComponentBuilders,
  ];
}

// ---------------------------------------------------------------------------
// 1. Headings with Hover / Folded Left-Gutter Chevron (`S01`, `S04`, `S12`)
// ---------------------------------------------------------------------------

class ObsidianHeadingComponentBuilder implements ComponentBuilder {
  const ObsidianHeadingComponentBuilder({
    required this.theme,
    this.foldedNodeIds = const {},
    this.onToggleFold,
  });

  final ObsidianThemeData theme;
  final Set<String> foldedNodeIds;
  final ValueChanged<String>? onToggleFold;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    final level = obsidianHeadingLevelForNode(node);
    if (level == null || node is! ParagraphNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return _ObsidianHeadingViewModel(
      nodeId: node.id,
      headingLevel: level,
      canFold: obsidianNodeCanFold(document, node),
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
    if (componentViewModel is! _ObsidianHeadingViewModel) {
      return null;
    }
    return _ObsidianHeadingComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
      onToggleFold: onToggleFold,
    );
  }
}

class _ObsidianHeadingViewModel extends ParagraphComponentViewModel {
  _ObsidianHeadingViewModel({
    required super.nodeId,
    required this.headingLevel,
    required this.canFold,
    required this.isFolded,
    super.createdAt,
    super.opacity,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final int headingLevel;
  final bool canFold;
  final bool isFolded;

  @override
  _ObsidianHeadingViewModel copy() {
    return internalCopy(
      _ObsidianHeadingViewModel(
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
    ) as _ObsidianHeadingViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _ObsidianHeadingViewModel &&
          headingLevel == other.headingLevel &&
          canFold == other.canFold &&
          isFolded == other.isFolded;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, headingLevel, canFold, isFolded);
}

class _ObsidianHeadingComponent extends StatefulWidget {
  const _ObsidianHeadingComponent({
    required this.componentKey,
    required this.viewModel,
    required this.theme,
    required this.onToggleFold,
  });

  final GlobalKey componentKey;
  final _ObsidianHeadingViewModel viewModel;
  final ObsidianThemeData theme;
  final ValueChanged<String>? onToggleFold;

  @override
  State<_ObsidianHeadingComponent> createState() => _ObsidianHeadingComponentState();
}

class _ObsidianHeadingComponentState extends State<_ObsidianHeadingComponent> {
  final GlobalKey _textKey = GlobalKey();
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final showChevron = vm.canFold && widget.onToggleFold != null && (vm.isFolded || _isHovering || vm.selection != null);
    final baseStyle = vm.textStyleBuilder({});
    final fontSize = baseStyle.fontSize ?? ObsidianThemeData.h2FontSize;
    final topPad = math.max(0.0, fontSize * 0.25);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _textKey,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: showChevron
                  ? Padding(
                      padding: EdgeInsets.only(top: topPad),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          key: Key("obsidian_fold_chevron_${vm.nodeId}"),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onToggleFold!(vm.nodeId),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: Icon(
                              vm.isFolded ? Icons.chevron_right_rounded : Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: vm.isFolded ? widget.theme.accent : widget.theme.faintText,
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Flexible(
              fit: vm.isFolded ? FlexFit.loose : FlexFit.tight,
              child: TextComponent(
                key: _textKey,
                text: vm.text,
                textStyleBuilder: vm.textStyleBuilder,
                textAlign: vm.textAlignment,
                textDirection: vm.textDirection,
                textSelection: vm.selection,
                selectionColor: vm.selectionColor,
                highlightWhenEmpty: vm.highlightWhenEmpty,
              ),
            ),
            if (vm.isFolded)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: Key("obsidian_folded_pill_${vm.nodeId}"),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onToggleFold?.call(vm.nodeId),
                    child: Text(
                      "…",
                      style: baseStyle.copyWith(
                        color: widget.theme.faintText,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Unordered & Ordered Nested Lists with Indentation Guides (`S01`, `S13`)
// ---------------------------------------------------------------------------

class ObsidianListItemComponentBuilder implements ComponentBuilder {
  const ObsidianListItemComponentBuilder({
    required this.theme,
    this.foldedNodeIds = const {},
    this.onToggleFold,
  });

  final ObsidianThemeData theme;
  final Set<String> foldedNodeIds;
  final ValueChanged<String>? onToggleFold;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ListItemNode) {
      return null;
    }

    var ordinal = 1;
    if (node.type == ListItemType.ordered) {
      final idx = document.getNodeIndexById(node.id);
      for (var i = idx - 1; i >= 0; i--) {
        final prev = document.getNodeAt(i);
        if (prev is ListItemNode && prev.type == ListItemType.ordered) {
          if (prev.indent == node.indent) {
            ordinal += 1;
          } else if (prev.indent < node.indent) {
            break;
          }
        } else if (prev is! ListItemNode && prev is! TaskNode) {
          break;
        }
      }
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return _ObsidianListItemViewModel(
      nodeId: node.id,
      type: node.type,
      indent: node.indent,
      ordinal: ordinal,
      canFold: obsidianNodeCanFold(document, node),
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
    if (componentViewModel is! _ObsidianListItemViewModel) {
      return null;
    }
    return _ObsidianListItemComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
      onToggleFold: onToggleFold,
    );
  }
}

class _ObsidianListItemViewModel extends ParagraphComponentViewModel {
  _ObsidianListItemViewModel({
    required super.nodeId,
    required this.type,
    required super.indent,
    required this.ordinal,
    required this.canFold,
    required this.isFolded,
    super.createdAt,
    super.opacity,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final ListItemType type;
  final int ordinal;
  final bool canFold;
  final bool isFolded;

  @override
  _ObsidianListItemViewModel copy() {
    return internalCopy(
      _ObsidianListItemViewModel(
        nodeId: nodeId,
        type: type,
        indent: indent,
        ordinal: ordinal,
        canFold: canFold,
        isFolded: isFolded,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as _ObsidianListItemViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _ObsidianListItemViewModel &&
          type == other.type &&
          indent == other.indent &&
          ordinal == other.ordinal &&
          canFold == other.canFold &&
          isFolded == other.isFolded;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, type, indent, ordinal, canFold, isFolded);
}

class _ObsidianListItemComponent extends StatefulWidget {
  const _ObsidianListItemComponent({
    required this.componentKey,
    required this.viewModel,
    required this.theme,
    required this.onToggleFold,
  });

  final GlobalKey componentKey;
  final _ObsidianListItemViewModel viewModel;
  final ObsidianThemeData theme;
  final ValueChanged<String>? onToggleFold;

  @override
  State<_ObsidianListItemComponent> createState() => _ObsidianListItemComponentState();
}

class _ObsidianListItemComponentState extends State<_ObsidianListItemComponent> {
  final GlobalKey _textKey = GlobalKey();
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = widget.theme;
    const indentStep = 24.0;
    final showFold = vm.canFold && widget.onToggleFold != null && (vm.isFolded || _isHovering);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _textKey,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle vertical 1px indentation guides (`S01`, `S13`) aligned under parent bullets
              for (var level = 0; level < vm.indent; level++)
                SizedBox(
                  width: indentStep,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 22),
                      child: ColoredBox(
                        color: theme.divider,
                        child: const SizedBox(width: 1, height: double.infinity),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                width: 16,
                child: showFold
                    ? Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              key: Key("obsidian_list_fold_${vm.nodeId}"),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onToggleFold!(vm.nodeId),
                              child: Icon(
                                vm.isFolded ? Icons.chevron_right_rounded : Icons.keyboard_arrow_down_rounded,
                                size: 14,
                                color: vm.isFolded ? theme.accent : theme.faintText,
                              ),
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              SizedBox(
                width: 22,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1, left: 4),
                    child: vm.type == ListItemType.unordered
                        ? Padding(
                            padding: const EdgeInsets.only(top: 9),
                            child: SizedBox(
                              width: 5,
                              height: 5,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: theme.faintText,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            "${vm.ordinal}.",
                            style: TextStyle(
                              fontSize: ObsidianThemeData.bodyFontSize - 1,
                              height: ObsidianThemeData.bodyLineHeight,
                              color: theme.mutedText,
                            ),
                          ),
                  ),
                ),
              ),
              Flexible(
                fit: vm.isFolded ? FlexFit.loose : FlexFit.tight,
                child: TextComponent(
                  key: _textKey,
                  text: vm.text,
                  textStyleBuilder: vm.textStyleBuilder,
                  textAlign: vm.textAlignment,
                  textDirection: vm.textDirection,
                  textSelection: vm.selection,
                  selectionColor: vm.selectionColor,
                  highlightWhenEmpty: vm.highlightWhenEmpty,
                ),
              ),
              if (vm.isFolded)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: Key("obsidian_list_folded_ellipsis_${vm.nodeId}"),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onToggleFold?.call(vm.nodeId),
                      child: Text(
                        "…",
                        style: vm.textStyleBuilder({}).copyWith(
                          color: theme.faintText,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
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
// 3. Interactive Purple Task List Checkboxes (`S02`, `S03`, `S13`)
// ---------------------------------------------------------------------------

class ObsidianTaskComponentBuilder implements ComponentBuilder {
  const ObsidianTaskComponentBuilder({
    required this.editor,
    required this.theme,
    this.foldedNodeIds = const {},
    this.onToggleFold,
  });

  final Editor editor;
  final ObsidianThemeData theme;
  final Set<String> foldedNodeIds;
  final ValueChanged<String>? onToggleFold;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! TaskNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return _ObsidianTaskViewModel(
      nodeId: node.id,
      isComplete: node.isComplete,
      indent: node.indent,
      canFold: obsidianNodeCanFold(document, node),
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
    if (componentViewModel is! _ObsidianTaskViewModel) {
      return null;
    }
    return _ObsidianTaskComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
      onToggleFold: onToggleFold,
    );
  }
}

class _ObsidianTaskViewModel extends ParagraphComponentViewModel {
  _ObsidianTaskViewModel({
    required super.nodeId,
    required this.isComplete,
    required super.indent,
    required this.canFold,
    required this.isFolded,
    super.createdAt,
    super.opacity,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final bool isComplete;
  final bool canFold;
  final bool isFolded;

  @override
  _ObsidianTaskViewModel copy() {
    return internalCopy(
      _ObsidianTaskViewModel(
        nodeId: nodeId,
        isComplete: isComplete,
        indent: indent,
        canFold: canFold,
        isFolded: isFolded,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as _ObsidianTaskViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _ObsidianTaskViewModel &&
          isComplete == other.isComplete &&
          indent == other.indent &&
          canFold == other.canFold &&
          isFolded == other.isFolded;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, isComplete, indent, canFold, isFolded);
}

class _ObsidianTaskComponent extends StatefulWidget {
  const _ObsidianTaskComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
    required this.onToggleFold,
  });

  final GlobalKey componentKey;
  final _ObsidianTaskViewModel viewModel;
  final Editor editor;
  final ObsidianThemeData theme;
  final ValueChanged<String>? onToggleFold;

  @override
  State<_ObsidianTaskComponent> createState() => _ObsidianTaskComponentState();
}

class _ObsidianTaskComponentState extends State<_ObsidianTaskComponent> {
  final GlobalKey _textKey = GlobalKey();
  var _isHovering = false;

  void _toggleComplete() {
    final node = widget.editor.document.getNodeById(widget.viewModel.nodeId);
    if (node is! TaskNode) {
      return;
    }
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: TaskNode(
          id: node.id,
          isComplete: !node.isComplete,
          indent: node.indent,
          text: node.text.copy(),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = widget.theme;
    const indentStep = 24.0;
    final showFold = vm.canFold && widget.onToggleFold != null && (vm.isFolded || _isHovering);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _textKey,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle vertical 1px indentation guides (`S01`, `S13`) aligned with list bullets/checkboxes
              for (var level = 0; level < vm.indent; level++)
                SizedBox(
                  width: indentStep,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 22),
                      child: ColoredBox(
                        color: theme.divider,
                        child: const SizedBox(width: 1, height: double.infinity),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                width: 16,
                child: showFold
                    ? Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              key: Key("obsidian_list_fold_${vm.nodeId}"),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onToggleFold!(vm.nodeId),
                              child: Icon(
                                vm.isFolded ? Icons.chevron_right_rounded : Icons.keyboard_arrow_down_rounded,
                                size: 14,
                                color: vm.isFolded ? theme.accent : theme.faintText,
                              ),
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 10),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: Key("obsidian_checkbox_${vm.nodeId}"),
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleComplete,
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: vm.isComplete ? theme.accentCheckboxFill : Colors.transparent,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: vm.isComplete ? theme.accentCheckboxFill : theme.checkboxBorder,
                              width: 1.25,
                            ),
                          ),
                          child: vm.isComplete
                              ? const Icon(Icons.check_rounded, size: 12.5, color: Colors.white)
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Flexible(
                fit: vm.isFolded ? FlexFit.loose : FlexFit.tight,
                child: TextComponent(
                  key: _textKey,
                  text: vm.text,
                  textStyleBuilder: (attributions) {
                    final style = vm.textStyleBuilder(attributions);
                    if (!vm.isComplete) {
                      return style;
                    }
                    return style.copyWith(
                      color: theme.mutedText,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: theme.mutedText,
                    );
                  },
                  textAlign: vm.textAlignment,
                  textDirection: vm.textDirection,
                  textSelection: vm.selection,
                  selectionColor: vm.selectionColor,
                  highlightWhenEmpty: vm.highlightWhenEmpty,
                ),
              ),
              if (vm.isFolded)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: Key("obsidian_list_folded_ellipsis_${vm.nodeId}"),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onToggleFold?.call(vm.nodeId),
                      child: Text(
                        "…",
                        style: vm.textStyleBuilder({}).copyWith(
                          color: theme.faintText,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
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
// 4. Purple-Bar Blockquote (`S01`, `S07`, `S13`)
// ---------------------------------------------------------------------------

class ObsidianBlockquoteComponentBuilder implements ComponentBuilder {
  const ObsidianBlockquoteComponentBuilder({required this.theme});

  final ObsidianThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode || node is ObsidianCalloutNode) {
      return null;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != blockquoteAttribution) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return _ObsidianBlockquoteViewModel(
      nodeId: node.id,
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
    if (componentViewModel is! _ObsidianBlockquoteViewModel) {
      return null;
    }
    return _ObsidianBlockquoteComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
    );
  }
}

class _ObsidianBlockquoteViewModel extends ParagraphComponentViewModel {
  _ObsidianBlockquoteViewModel({
    required super.nodeId,
    super.createdAt,
    super.opacity,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  @override
  _ObsidianBlockquoteViewModel copy() {
    return internalCopy(
      _ObsidianBlockquoteViewModel(
        nodeId: nodeId,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as _ObsidianBlockquoteViewModel;
  }
}

class _ObsidianBlockquoteComponent extends StatefulWidget {
  const _ObsidianBlockquoteComponent({
    required this.componentKey,
    required this.viewModel,
    required this.theme,
  });

  final GlobalKey componentKey;
  final _ObsidianBlockquoteViewModel viewModel;
  final ObsidianThemeData theme;

  @override
  State<_ObsidianBlockquoteComponent> createState() => _ObsidianBlockquoteComponentState();
}

class _ObsidianBlockquoteComponentState extends State<_ObsidianBlockquoteComponent> {
  final GlobalKey _textKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ProxyTextDocumentComponent(
      key: widget.componentKey,
      textComponentKey: _textKey,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: widget.theme.accentBlockquoteBar, width: 2),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
          child: TextComponent(
            key: _textKey,
            text: vm.text,
            textStyleBuilder: vm.textStyleBuilder,
            textAlign: vm.textAlignment,
            textDirection: vm.textDirection,
            textSelection: vm.selection,
            selectionColor: vm.selectionColor,
            highlightWhenEmpty: vm.highlightWhenEmpty,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Fenced Code Block with Language Badge & Copy Button (`S13`, `S14`)
// ---------------------------------------------------------------------------

class ObsidianCodeBlockComponentBuilder implements ComponentBuilder {
  const ObsidianCodeBlockComponentBuilder({
    required this.editor,
    required this.theme,
    this.isReadingView = false,
  });

  final Editor editor;
  final ObsidianThemeData theme;
  final bool isReadingView;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode || node.getMetadataValue(NodeMetadata.blockType) != codeAttribution) {
      return null;
    }
    final textDirection = getParagraphDirection(node.text.toPlainText());
    return _ObsidianCodeBlockViewModel(
      nodeId: node.id,
      language: (node.getMetadataValue(obsidianCodeLanguageMetadataKey) as String?) ?? "",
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
    if (componentViewModel is! _ObsidianCodeBlockViewModel) {
      return null;
    }
    return _ObsidianCodeBlockComponent(
      componentKey: componentContext.componentKey,
      editor: editor,
      viewModel: componentViewModel,
      theme: theme,
      isReadingView: isReadingView,
    );
  }
}

class _ObsidianCodeBlockViewModel extends ParagraphComponentViewModel {
  _ObsidianCodeBlockViewModel({
    required super.nodeId,
    required this.language,
    super.createdAt,
    super.opacity,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final String language;

  @override
  _ObsidianCodeBlockViewModel copy() {
    return internalCopy(
      _ObsidianCodeBlockViewModel(
        nodeId: nodeId,
        language: language,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as _ObsidianCodeBlockViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) || super == other && other is _ObsidianCodeBlockViewModel && language == other.language;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, language);
}

class _ObsidianCodeBlockComponent extends StatefulWidget {
  const _ObsidianCodeBlockComponent({
    required this.componentKey,
    required this.editor,
    required this.viewModel,
    required this.theme,
    required this.isReadingView,
  });

  final GlobalKey componentKey;
  final Editor editor;
  final _ObsidianCodeBlockViewModel viewModel;
  final ObsidianThemeData theme;
  final bool isReadingView;

  @override
  State<_ObsidianCodeBlockComponent> createState() => _ObsidianCodeBlockComponentState();
}

class _ObsidianCodeBlockComponentState extends State<_ObsidianCodeBlockComponent> {
  final GlobalKey _textKey = GlobalKey();
  var _isHovering = false;
  var _justCopied = false;
  var _isCaretInside = false;

  @override
  void initState() {
    super.initState();
    _isCaretInside = _computeCaretInside();
    widget.editor.composer.selectionNotifier.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(_ObsidianCodeBlockComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editor != widget.editor) {
      oldWidget.editor.composer.selectionNotifier.removeListener(_onSelectionChanged);
      widget.editor.composer.selectionNotifier.addListener(_onSelectionChanged);
    }
    _isCaretInside = _computeCaretInside();
  }

  @override
  void dispose() {
    widget.editor.composer.selectionNotifier.removeListener(_onSelectionChanged);
    super.dispose();
  }

  bool _computeCaretInside() {
    if (widget.isReadingView) {
      return false;
    }
    final sel = widget.editor.composer.selection;
    if (sel == null) {
      return false;
    }
    return sel.base.nodeId == widget.viewModel.nodeId || sel.extent.nodeId == widget.viewModel.nodeId;
  }

  void _onSelectionChanged() {
    final next = _computeCaretInside();
    if (next != _isCaretInside && mounted) {
      setState(() => _isCaretInside = next);
    }
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.viewModel.text.toPlainText()));
    if (!mounted) {
      return;
    }
    setState(() => _justCopied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) {
      setState(() => _justCopied = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = widget.theme;
    final showFences = _isCaretInside && !widget.isReadingView;
    final plainLines = vm.text.toPlainText().split("\n");
    final hasTypedClosingFence = plainLines.isNotEmpty && plainLines.last.trimLeft().startsWith("`");
    final highlightedText = _highlightCodeBlockText(vm.text, vm.language, isDark: theme.isDark);
    final fenceStyle = TextStyle(
      fontFamily: ObsidianThemeData.codeFontFamily,
      fontFamilyFallback: ObsidianThemeData.codeFontFallback,
      fontSize: ObsidianThemeData.codeFontSize,
      height: 1.55,
      color: theme.faintText,
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _textKey,
        child: DecoratedBox(
          key: Key("obsidian_code_block_${vm.nodeId}"),
          decoration: BoxDecoration(
            color: theme.codeSurface,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, showFences ? 10 : 14, 16, showFences ? 10 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showFences) Text("```${vm.language}", style: fenceStyle),
                    TextComponent(
                      key: _textKey,
                      text: highlightedText,
                      textStyleBuilder: (attributions) {
                        var style = vm.textStyleBuilder(attributions);
                        final token = attributions.whereType<_ObsidianCodeTokenAttribution>().firstOrNull;
                        if (token != null) {
                          style = style.copyWith(color: token.color);
                        }
                        return style;
                      },
                      textAlign: vm.textAlignment,
                      textDirection: vm.textDirection,
                      textSelection: vm.selection,
                      selectionColor: vm.selectionColor,
                      highlightWhenEmpty: vm.highlightWhenEmpty,
                    ),
                    if (showFences && !hasTypedClosingFence) Text("```", style: fenceStyle),
                  ],
                ),
              ),
              if (!showFences)
                Positioned(
                  top: 6,
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (vm.language.isNotEmpty && !_isHovering && !_justCopied)
                        Text(
                          vm.language,
                          style: TextStyle(
                            fontFamily: ObsidianThemeData.codeFontFamily,
                            fontFamilyFallback: ObsidianThemeData.codeFontFallback,
                            fontSize: 11.5,
                            color: theme.faintText,
                          ),
                        ),
                      if (_isHovering || _justCopied)
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            key: Key("obsidian_code_copy_${vm.nodeId}"),
                            behavior: HitTestBehavior.opaque,
                            onTap: _copyCode,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.sidebarSurface,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: theme.divider),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _justCopied ? Icons.check_rounded : Icons.content_copy_rounded,
                                      size: 12.5,
                                      color: _justCopied ? theme.accent : theme.mutedText,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _justCopied ? "Copied" : "Copy",
                                      style: TextStyle(
                                        fontFamily: ObsidianThemeData.bodyFontFamily,
                                        fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: _justCopied ? theme.accent : theme.mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

@immutable
class _ObsidianCodeTokenAttribution implements Attribution {
  const _ObsidianCodeTokenAttribution(this.id, this.color);

  @override
  final String id;
  final Color color;

  @override
  bool canMergeWith(Attribution other) => other is _ObsidianCodeTokenAttribution && other.id == id;

  @override
  bool operator ==(Object other) => identical(this, other) || other is _ObsidianCodeTokenAttribution && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

final _codeTokenRegex = RegExp(
  r"(?<comment>//[^\n]*|#[^\n]*)"
  r'|(?<string>"(?:\\.|[^"\\])*"|'
  "'"
  r"(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`)"
  r"|(?<keyword>\b(?:abstract|as|async|await|bool|break|case|catch|class|const|continue|def|default|double|else|enum|export|extends|false|final|finally|for|from|function|if|implements|import|in|int|interface|is|let|new|null|num|override|return|static|super|switch|this|throw|true|try|type|var|void|while|with|yield)\b)"
  r"|(?<type>\b(?:String|List|Map|Set|Future|Stream|Widget|Object|Dynamic|RegExp|DateTime|Duration|Promise|Record|Console|Math)\b)"
  r"|(?<number>\b\d+(?:\.\d+)?\b)",
);

/// Non-destructively clones [source] and applies ephemeral Obsidian Prism-style syntax token colors.
AttributedText _highlightCodeBlockText(AttributedText source, String language, {required bool isDark}) {
  final plain = source.toPlainText();
  if (plain.isEmpty || language.trim().isEmpty) {
    return source;
  }
  final lang = language.trim().toLowerCase();
  const supported = {"dart", "js", "javascript", "ts", "typescript", "py", "python", "json", "bash", "sh"};
  if (!supported.contains(lang)) {
    return source;
  }

  final commentAttr = _ObsidianCodeTokenAttribution(
    "code_comment",
    isDark ? const Color(0xFF7F848E) : const Color(0xFF8C8C8C),
  );
  final stringAttr = _ObsidianCodeTokenAttribution(
    "code_string",
    isDark ? const Color(0xFF98C379) : const Color(0xFF2B7A3D),
  );
  final keywordAttr = _ObsidianCodeTokenAttribution(
    "code_keyword",
    isDark ? const Color(0xFFC678DD) : const Color(0xFF8A3FFC),
  );
  final typeAttr = _ObsidianCodeTokenAttribution(
    "code_type",
    isDark ? const Color(0xFF61AFEF) : const Color(0xFF0B63CE),
  );
  final numberAttr = _ObsidianCodeTokenAttribution(
    "code_number",
    isDark ? const Color(0xFFD19A66) : const Color(0xFFB35300),
  );

  final copy = source.copy();
  for (final m in _codeTokenRegex.allMatches(plain)) {
    if (m.end <= m.start) {
      continue;
    }
    _ObsidianCodeTokenAttribution? attr;
    if (m.namedGroup("comment") != null) {
      if (m.group(0)!.startsWith("#") && lang != "py" && lang != "python" && lang != "bash" && lang != "sh") {
        continue;
      }
      attr = commentAttr;
    } else if (m.namedGroup("string") != null) {
      attr = stringAttr;
    } else if (m.namedGroup("keyword") != null) {
      attr = keywordAttr;
    } else if (m.namedGroup("type") != null) {
      attr = typeAttr;
    } else if (m.namedGroup("number") != null) {
      attr = numberAttr;
    }
    if (attr != null) {
      copy.addAttribution(attr, SpanRange(m.start, m.end - 1));
    }
  }
  return copy;
}

// ---------------------------------------------------------------------------
// 6. Horizontal Rule (`---`, `S04`, `S11`)
// ---------------------------------------------------------------------------

class ObsidianHorizontalRuleComponentBuilder implements ComponentBuilder {
  const ObsidianHorizontalRuleComponentBuilder({required this.theme});

  final ObsidianThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! HorizontalRuleNode) {
      return null;
    }
    return HorizontalRuleComponentViewModel(
      nodeId: node.id,
      caretColor: theme.accent,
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
    return BoxComponent(
      key: componentContext.componentKey,
      child: Divider(
        height: 2,
        thickness: 1,
        color: theme.horizontalRule,
      ),
    );
  }
}
