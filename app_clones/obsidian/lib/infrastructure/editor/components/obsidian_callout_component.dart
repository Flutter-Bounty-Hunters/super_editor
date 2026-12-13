import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";

export "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";

/// Request handler so pressing `Enter` at the end of an [ObsidianCalloutNode] inserts a
/// fresh paragraph right beneath the callout card instead of duplicating the callout.
EditCommand? obsidianCalloutNewlineRequestHandler(Editor editor, EditRequest request) {
  if (request is! InsertNewlineAtCaretRequest) {
    return null;
  }
  final selection = editor.composer.selection;
  if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
    return null;
  }
  final node = editor.document.getNodeById(selection.extent.nodeId);
  if (node is! ObsidianCalloutNode) {
    return null;
  }
  final offset = (selection.extent.nodePosition as TextNodePosition).offset;
  if (offset < node.text.length) {
    return null;
  }
  return _InsertParagraphAfterCalloutCommand(calloutId: node.id, newNodeId: request.newNodeId);
}

class _InsertParagraphAfterCalloutCommand extends EditCommand {
  const _InsertParagraphAfterCalloutCommand({
    required this.calloutId,
    required this.newNodeId,
  });

  final String calloutId;
  final String newNodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Insert paragraph after ObsidianCalloutNode";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    executor
      ..executeCommand(
        InsertNodeAfterNodeCommand(
          existingNodeId: calloutId,
          newNode: ParagraphNode(id: newNodeId, text: AttributedText()),
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: newNodeId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

/// Renders all 13 native Obsidian 1.15.1 Callout types (`S11`):
/// - `4 px` rounded tinted OKLCH container (`padding: 12 12 12 24`)
/// - Matching Lucide-style icon + bold colored title + optional fold chevron (`>` / `⌄`)
/// - Right-click (or type button) switcher across all 13 callout types
/// - Pure inline editable [TextComponent] body (zero `TextField`s)
class ObsidianCalloutComponentBuilder implements ComponentBuilder {
  const ObsidianCalloutComponentBuilder({
    required this.editor,
    required this.theme,
    this.isReadingView = false,
  });

  final Editor editor;
  final ObsidianThemeData theme;
  final bool isReadingView;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ObsidianCalloutNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return ObsidianCalloutComponentViewModel(
      nodeId: node.id,
      calloutType: node.calloutType,
      displayTitle: node.displayTitle,
      isFoldable: node.isFoldable,
      isCollapsed: node.isCollapsed,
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
    if (componentViewModel is! ObsidianCalloutComponentViewModel) {
      return null;
    }

    return _ObsidianCalloutComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
      isReadingView: isReadingView,
    );
  }
}

class ObsidianCalloutComponentViewModel extends ParagraphComponentViewModel {
  ObsidianCalloutComponentViewModel({
    required super.nodeId,
    required this.calloutType,
    required this.displayTitle,
    required this.isFoldable,
    required this.isCollapsed,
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

  final ObsidianCalloutType calloutType;
  final String displayTitle;
  final bool isFoldable;
  final bool isCollapsed;

  @override
  ObsidianCalloutComponentViewModel copy() {
    return internalCopy(
      ObsidianCalloutComponentViewModel(
        nodeId: nodeId,
        calloutType: calloutType,
        displayTitle: displayTitle,
        isFoldable: isFoldable,
        isCollapsed: isCollapsed,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as ObsidianCalloutComponentViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is ObsidianCalloutComponentViewModel &&
          calloutType == other.calloutType &&
          displayTitle == other.displayTitle &&
          isFoldable == other.isFoldable &&
          isCollapsed == other.isCollapsed;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, calloutType, displayTitle, isFoldable, isCollapsed);
}

class _ObsidianCalloutComponent extends StatefulWidget {
  const _ObsidianCalloutComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
    required this.isReadingView,
  });

  final GlobalKey componentKey;
  final ObsidianCalloutComponentViewModel viewModel;
  final Editor editor;
  final ObsidianThemeData theme;
  final bool isReadingView;

  @override
  State<_ObsidianCalloutComponent> createState() => _ObsidianCalloutComponentState();
}

class _ObsidianCalloutComponentState extends State<_ObsidianCalloutComponent> {
  final GlobalKey _innerTextKey = GlobalKey();
  var _isHovering = false;

  void _toggleCollapse() {
    final node = widget.editor.document.getNodeById(widget.viewModel.nodeId);
    if (node is! ObsidianCalloutNode) {
      return;
    }
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithCallout(isFoldable: true, isCollapsed: !node.isCollapsed),
      ),
    ]);
  }

  void _changeType(ObsidianCalloutType nextType) {
    final node = widget.editor.document.getNodeById(widget.viewModel.nodeId);
    if (node is! ObsidianCalloutNode) {
      return;
    }
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithCallout(calloutType: nextType),
      ),
    ]);
  }

  void _editRawMarkdown() {
    final node = widget.editor.document.getNodeById(widget.viewModel.nodeId);
    if (node is! ObsidianCalloutNode) {
      return;
    }

    final foldSuffix = node.isFoldable ? (node.isCollapsed ? "-" : "+") : "";
    final trimmedTitle = node.customTitle?.trim();
    final titleSuffix = (trimmedTitle != null && trimmedTitle.isNotEmpty) ? " $trimmedTitle" : "";
    final headerText = "[!${node.calloutType.identifier}]$foldSuffix$titleSuffix";

    final bodyLines = <AttributedText>[];
    if (node.text.isNotEmpty) {
      final plain = node.text.toPlainText();
      var start = 0;
      while (true) {
        final nl = plain.indexOf("\n", start);
        if (nl < 0) {
          bodyLines.add(node.text.copyText(start));
          break;
        }
        bodyLines.add(node.text.copyText(start, nl));
        start = nl + 1;
      }
    }

    final requests = <EditRequest>[
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: AttributedText(headerText),
          metadata: const {NodeMetadata.blockType: blockquoteAttribution},
        ),
      ),
    ];

    var prevId = node.id;
    for (final line in bodyLines) {
      final lineId = Editor.createNodeId();
      requests.add(
        InsertNodeAfterNodeRequest(
          existingNodeId: prevId,
          newNode: ParagraphNode(
            id: lineId,
            text: line,
            metadata: const {NodeMetadata.blockType: blockquoteAttribution},
          ),
        ),
      );
      prevId = lineId;
    }

    requests.add(
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: headerText.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    );

    widget.editor.execute(requests);
  }

  Future<void> _showTypeSwitcherMenu(Offset globalPosition) async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) {
      return;
    }
    final chosen = await showMenu<ObsidianCalloutType>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      constraints: const BoxConstraints(minWidth: 164, maxWidth: 192, maxHeight: 240),
      color: widget.theme.contextMenuSurface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: widget.theme.divider),
      ),
      items: [
        for (final type in ObsidianCalloutType.values)
          PopupMenuItem<ObsidianCalloutType>(
            key: Key("obsidian_callout_menu_${type.identifier}"),
            value: type,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Icon(
                  type.icon,
                  size: 14,
                  color: widget.theme.calloutPalette(type).titleColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    type.defaultTitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: widget.theme.bodyInk,
                      fontWeight: type == widget.viewModel.calloutType ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (type == widget.viewModel.calloutType)
                  Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: widget.theme.accent,
                  ),
              ],
            ),
          ),
      ],
    );
    if (chosen != null) {
      _changeType(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final palette = widget.theme.calloutPalette(vm.calloutType);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: ProxyTextDocumentComponent(
        key: widget.componentKey,
        textComponentKey: _innerTextKey,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onSecondaryTapUp: widget.isReadingView
              ? null
              : (details) => _showTypeSwitcherMenu(details.globalPosition),
          child: DecoratedBox(
            key: Key("obsidian_callout_${vm.nodeId}"),
            decoration: BoxDecoration(
              color: palette.background,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    key: Key("obsidian_callout_header_${vm.nodeId}"),
                    behavior: HitTestBehavior.opaque,
                    onTap: vm.isFoldable ? _toggleCollapse : null,
                    child: Row(
                      children: [
                        Icon(vm.calloutType.icon, size: 16, color: palette.titleColor),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            vm.displayTitle,
                            style: TextStyle(
                              color: palette.titleColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (vm.isFoldable) ...[
                          const SizedBox(width: 4),
                          Icon(
                            vm.isCollapsed ? Icons.chevron_right_rounded : Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: palette.titleColor.withValues(alpha: 0.85),
                          ),
                        ],
                        const Spacer(),
                        if (_isHovering && !widget.isReadingView)
                          Tooltip(
                            message: "Edit this block",
                            decoration: BoxDecoration(
                              color: widget.theme.contextMenuSurface,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: widget.theme.divider),
                            ),
                            textStyle: TextStyle(
                              fontFamily: ObsidianThemeData.bodyFontFamily,
                              fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                              fontSize: 12,
                              color: widget.theme.bodyInk,
                              fontWeight: FontWeight.w500,
                            ),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                key: Key("obsidian_callout_edit_btn_${vm.nodeId}"),
                                onTap: _editRawMarkdown,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  child: Icon(
                                    Icons.code_rounded,
                                    size: 14,
                                    color: widget.theme.mutedText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Keep inner TextComponent mounted (zero-height clipped when collapsed) so SuperEditor
                  // selection queries never hit an unmounted key.
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topLeft,
                      heightFactor: vm.isCollapsed ? 0.0 : 1.0,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: TextComponent(
                          key: _innerTextKey,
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
