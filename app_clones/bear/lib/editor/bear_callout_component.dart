import "package:bear/editor/bear_attributions.dart";
import "package:bear/theme/bear_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// All 5 Bear 3.0.7 Callout variants pixel-matched to `clone_spec/media/screenshots/07_callouts_all_5.png`.
enum BearCalloutType {
  note(
    label: "Note",
    markdownTag: "NOTE",
    icon: Icons.sticky_note_2_outlined,
    lightAccent: Color(0xFF2B73B8),
    lightFill: Color(0xFFF3F7FC),
    lightBorder: Color(0xFFDDE8F5),
    darkAccent: Color(0xFF5DA5EC),
    darkFill: Color(0xFF293545),
    darkBorder: Color(0xFF394C64),
  ),
  tip(
    label: "Tip",
    markdownTag: "TIP",
    icon: Icons.auto_awesome,
    lightAccent: Color(0xFF42A853),
    lightFill: Color(0xFFF3FAF3),
    lightBorder: Color(0xFFD9EED9),
    darkAccent: Color(0xFF67C978),
    darkFill: Color(0xFF283A2F),
    darkBorder: Color(0xFF385241),
  ),
  important(
    label: "Important",
    markdownTag: "IMPORTANT",
    icon: Icons.feedback_outlined,
    lightAccent: Color(0xFF9B46B8),
    lightFill: Color(0xFFFAF4FC),
    lightBorder: Color(0xFFECDAF3),
    darkAccent: Color(0xFFC37BE0),
    darkFill: Color(0xFF3A2D45),
    darkBorder: Color(0xFF523E61),
  ),
  warning(
    label: "Warning",
    markdownTag: "WARNING",
    icon: Icons.warning_amber_rounded,
    lightAccent: Color(0xFFE3B315),
    lightFill: Color(0xFFFEFBF0),
    lightBorder: Color(0xFFF4E8C1),
    darkAccent: Color(0xFFF0C646),
    darkFill: Color(0xFF403A26),
    darkBorder: Color(0xFF594F32),
  ),
  caution(
    label: "Caution",
    markdownTag: "CAUTION",
    icon: Icons.error_outline,
    lightAccent: Color(0xFFE86A1E),
    lightFill: Color(0xFFFEF6F0),
    lightBorder: Color(0xFFF6DFCE),
    darkAccent: Color(0xFFF28B4E),
    darkFill: Color(0xFF423128),
    darkBorder: Color(0xFF5E4335),
  );

  static BearCalloutType? fromMarkdownTag(String tag) {
    final upper = tag.trim().toUpperCase();
    for (final value in BearCalloutType.values) {
      if (value.markdownTag == upper) {
        return value;
      }
    }
    return null;
  }

  BearCalloutType({
    required this.label,
    required this.markdownTag,
    required this.icon,
    required this.lightAccent,
    required this.lightFill,
    required this.lightBorder,
    required this.darkAccent,
    required this.darkFill,
    required this.darkBorder,
  });

  final String label;
  final String markdownTag;
  final IconData icon;
  final Color lightAccent;
  final Color lightFill;
  final Color lightBorder;
  final Color darkAccent;
  final Color darkFill;
  final Color darkBorder;

  Color accentColor(BearThemeData theme) => theme.isDark ? darkAccent : lightAccent;
  Color fillColor(BearThemeData theme) => theme.isDark ? darkFill : lightFill;
  Color borderColor(BearThemeData theme) => theme.isDark ? darkBorder : lightBorder;
}

/// Editable Bear 3.0.7 Callout block extending [TextNode] so full rich-text editing,
/// inline Markdown, selection, and keyboard navigation work natively inside the body (`S07`).
class BearCalloutNode extends TextNode {
  BearCalloutNode({
    required super.id,
    required this.calloutType,
    required super.text,
    this.title,
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: bearCalloutBlockAttribution});
  }

  final BearCalloutType calloutType;
  final String? title;

  String get displayTitle => (title != null && title!.trim().isNotEmpty) ? title!.trim() : calloutType.label;

  BearCalloutNode copyWithCalloutType(BearCalloutType nextType) {
    return BearCalloutNode(
      id: id,
      calloutType: nextType,
      title: title,
      text: text.copy(),
      metadata: metadata,
    );
  }

  @override
  BearCalloutNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return BearCalloutNode(
      id: id ?? this.id,
      calloutType: calloutType,
      title: title,
      text: text ?? this.text,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return BearCalloutNode(
      id: id,
      calloutType: calloutType,
      title: title,
      text: text,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return BearCalloutNode(
      id: id,
      calloutType: calloutType,
      title: title,
      text: text,
      metadata: newMetadata,
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is BearCalloutNode &&
        calloutType == other.calloutType &&
        title == other.title &&
        text == other.text;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is BearCalloutNode &&
          calloutType == other.calloutType &&
          title == other.title;

  @override
  int get hashCode => Object.hash(super.hashCode, calloutType, title);
}

/// Renders all 5 Bear 3.0.7 Callout cards (`07_callouts_all_5.png`) with a 3.5px colored
/// left accent stripe, tinted fill, subtle matching border, clickable callout-type switcher,
/// and inline-editable [TextComponent] body.
class BearCalloutComponentBuilder implements ComponentBuilder {
  const BearCalloutComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearCalloutNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    return BearCalloutComponentViewModel(
      nodeId: node.id,
      calloutType: node.calloutType,
      displayTitle: node.displayTitle,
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
    if (componentViewModel is! BearCalloutComponentViewModel) {
      return null;
    }

    return _BearCalloutComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
    );
  }
}

class BearCalloutComponentViewModel extends ParagraphComponentViewModel {
  BearCalloutComponentViewModel({
    required super.nodeId,
    required this.calloutType,
    required this.displayTitle,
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

  final BearCalloutType calloutType;
  final String displayTitle;

  @override
  BearCalloutComponentViewModel copy() {
    return internalCopy(
      BearCalloutComponentViewModel(
        nodeId: nodeId,
        calloutType: calloutType,
        displayTitle: displayTitle,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as BearCalloutComponentViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is BearCalloutComponentViewModel &&
          calloutType == other.calloutType &&
          displayTitle == other.displayTitle;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, calloutType, displayTitle);
}

class _BearCalloutComponent extends StatefulWidget {
  const _BearCalloutComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
  });

  final GlobalKey componentKey;
  final BearCalloutComponentViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;

  @override
  State<_BearCalloutComponent> createState() => _BearCalloutComponentState();
}

class _BearCalloutComponentState extends State<_BearCalloutComponent> {
  final GlobalKey _innerTextKey = GlobalKey();

  void _changeType(BearCalloutType nextType) {
    final node = widget.editor.document.getNodeById(widget.viewModel.nodeId);
    if (node is! BearCalloutNode) {
      return;
    }
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithCalloutType(nextType),
      ),
    ]);
  }

  void _convertToParagraph() {
    final node = widget.editor.document.getNodeById(widget.viewModel.nodeId);
    if (node is! BearCalloutNode) {
      return;
    }
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: node.id, text: node.text.copy()),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final type = widget.viewModel.calloutType;
    final accent = type.accentColor(theme);
    final fill = type.fillColor(theme);
    final border = type.borderColor(theme);

    return ProxyTextDocumentComponent(
      key: widget.componentKey,
      textComponentKey: _innerTextKey,
      child: DecoratedBox(
        key: Key("bear_callout_${type.name}_${widget.viewModel.nodeId}"),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(BearThemeData.calloutRadius),
          border: Border.all(color: border, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(BearThemeData.calloutRadius - 0.5),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3.5,
                child: ColoredBox(color: accent),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(17.5, 12, 16, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<String>(
                      tooltip: "Change Callout Style",
                      padding: EdgeInsets.zero,
                      color: theme.popoverBackground,
                      surfaceTintColor: Colors.transparent,
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: theme.cardBorder),
                      ),
                      onSelected: (value) {
                        if (value == "paragraph") {
                          _convertToParagraph();
                        } else {
                          for (final candidate in BearCalloutType.values) {
                            if (candidate.name != value) {
                              continue;
                            }
                            _changeType(candidate);
                            break;
                          }
                        }
                      },
                      itemBuilder: (_) => [
                        for (final candidate in BearCalloutType.values)
                          PopupMenuItem<String>(
                            value: candidate.name,
                            height: 30,
                            child: Row(
                              children: [
                                Icon(
                                  candidate.icon,
                                  size: 15,
                                  color: candidate.accentColor(theme),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  candidate.label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: candidate == type ? FontWeight.w700 : FontWeight.w400,
                                    color: theme.bodyText,
                                  ),
                                ),
                                if (candidate == type) ...[
                                  const Spacer(),
                                  Icon(Icons.check, size: 14, color: candidate.accentColor(theme)),
                                ],
                              ],
                            ),
                          ),
                        const PopupMenuDivider(height: 8),
                        PopupMenuItem<String>(
                          value: "paragraph",
                          height: 30,
                          child: Row(
                            children: [
                              Icon(Icons.notes, size: 15, color: theme.secondaryText),
                              const SizedBox(width: 8),
                              Text(
                                "Convert to Paragraph",
                                style: TextStyle(fontSize: 13, color: theme.bodyText),
                              ),
                            ],
                          ),
                        ),
                      ],
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(type.icon, size: 16, color: accent),
                            const SizedBox(width: 7),
                            Text(
                              widget.viewModel.displayTitle,
                              style: TextStyle(
                                fontFamily: BearThemeData.bodyFontFamily,
                                fontFamilyFallback: BearThemeData.bodyFontFallback,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: theme.headingText,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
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

/// Converts Bear/GitHub Callout Markdown triggers (`> [!NOTE] `, `> [!TIP] `,
/// `> [!IMPORTANT] `, `> [!WARNING] `, `> [!CAUTION] `) into an editable [BearCalloutNode].
/// Supports both single-shot paste (`> [!NOTE] `) and character-by-character typing
/// (where `> ` first converts the paragraph into a blockquote and `[!NOTE] ` upgrades it).
class BearCalloutConversionReaction extends EditReaction {
  static final _calloutRegExp = RegExp(r"^>\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s(.*)$", caseSensitive: false);
  static final _blockquoteCalloutRegExp =
      RegExp(r"^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s(.*)$", caseSensitive: false);

  const BearCalloutConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode) {
      return;
    }
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType == codeAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final match = _calloutRegExp.firstMatch(plain) ??
        (blockType == blockquoteAttribution ? _blockquoteCalloutRegExp.firstMatch(plain) : null);
    if (match == null) {
      return;
    }

    final type = BearCalloutType.fromMarkdownTag(match.group(1)!);
    if (type == null) {
      return;
    }

    final remainder = match.group(2) ?? "";
    final calloutNode = BearCalloutNode(
      id: node.id,
      calloutType: type,
      text: AttributedText(remainder),
    );

    requestDispatcher.execute([
      ReplaceNodeRequest(existingNodeId: node.id, newNode: calloutNode),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: remainder.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Request handler for [InsertNewlineAtCaretRequest] when the caret sits inside a [BearCalloutNode].
///
/// Must be placed ahead of [defaultRequestHandlers] so pressing Return inside a callout
/// inserts soft newlines for multi-line callouts and exits cleanly into a new empty
/// [ParagraphNode] beneath the callout when pressing Return on an empty trailing line
/// (matching Bear's callout/quote exit behavior and [InsertNewlineInCodeBlockAtCaretCommand]).
EditCommand? bearCalloutNewlineRequestHandler(Editor editor, EditRequest request) {
  if (request is! InsertNewlineAtCaretRequest) {
    return null;
  }

  final selection = editor.composer.selection;
  if (selection == null) {
    return null;
  }

  final node = editor.document.getNodeById(selection.base.nodeId);
  if (node is! BearCalloutNode) {
    return null;
  }

  return InsertNewlineInBearCalloutAtCaretCommand(request.newNodeId);
}

/// Handles Return inside a [BearCalloutNode]:
///  * In the middle or at the end of non-empty text -> inserts a `\n` inside the callout.
///  * At the end after a trailing `\n` (double-Return) -> strips the trailing `\n`, inserts a new
///    empty [ParagraphNode] immediately after the callout, and moves the caret into it.
///  * Inside an empty (title-only) callout -> inserts a new empty [ParagraphNode] immediately
///    after the callout and moves the caret into it.
class InsertNewlineInBearCalloutAtCaretCommand extends BaseInsertNewlineAtCaretCommand {
  const InsertNewlineInBearCalloutAtCaretCommand(this.newNodeId);

  final String newNodeId;

  @override
  void doInsertNewline(
    EditContext context,
    CommandExecutor executor,
    DocumentPosition caretPosition,
    NodePosition caretNodePosition,
  ) {
    final node = context.document.getNodeById(caretPosition.nodeId);
    if (node is! BearCalloutNode || caretNodePosition is! TextNodePosition) {
      return;
    }

    final isAtEnd = caretNodePosition.offset == node.text.length;
    final hasTrailingNewline = node.text.isNotEmpty && node.text.last == "\n";

    if (isAtEnd && (node.text.isEmpty || hasTrailingNewline)) {
      if (hasTrailingNewline) {
        executor.executeCommand(
          ReplaceNodeCommand(
            existingNodeId: node.id,
            newNode: node.copyTextNodeWith(
              text: node.text.removeRegion(
                startOffset: node.text.length - 1,
                endOffset: node.text.length,
              ),
            ),
          ),
        );
      }

      executor
        ..executeCommand(
          InsertNodeAfterNodeCommand(
            existingNodeId: node.id,
            newNode: ParagraphNode(
              id: newNodeId,
              text: AttributedText(),
            ),
          ),
        )
        ..executeCommand(
          ChangeSelectionCommand(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: newNodeId,
                nodePosition: const TextNodePosition(offset: 0),
              ),
            ),
            SelectionChangeType.insertContent,
            SelectionReason.userInteraction,
          ),
        );
      return;
    }

    // Insert a newline inside the callout at the caret offset (supports multi-line callouts).
    executor.executeCommand(
      InsertTextCommand(
        documentPosition: caretPosition,
        textToInsert: "\n",
        attributions: const {},
      ),
    );
  }
}

