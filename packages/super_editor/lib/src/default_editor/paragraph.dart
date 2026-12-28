import "package:attributed_text/attributed_text.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/document_layout.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/edit_context.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/attributions.dart";
import "package:super_editor/src/default_editor/blocks/indentation.dart";
import "package:super_editor/src/default_editor/box_component.dart";
import "package:super_editor/src/default_editor/layout_single_column/layout_single_column.dart";
import "package:super_editor/src/default_editor/multi_node_editing.dart";
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/default_editor/text/custom_underlines.dart";
import "package:super_editor/src/default_editor/text_tools.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/infrastructure/attributed_text_styles.dart";
import "package:super_editor/src/infrastructure/composable_text.dart";
import "package:super_editor/src/infrastructure/key_event_extensions.dart";
import "package:super_editor/src/infrastructure/keyboard.dart";
import "package:super_editor/src/infrastructure/platforms/platform.dart";
import "package:super_editor/src/presentation/invalidation.dart";
import "package:super_editor/src/presentation/node_component_builder.dart";
import "package:super_text_layout/super_text_layout.dart";

@immutable
class ParagraphNode extends TextNode {
  ParagraphNode({
    required super.id,
    required super.text,
    this.indent = 0,
    super.metadata,
  }) {
    if (getMetadataValue("blockType") == null) {
      initAddToMetadata({
        "blockType": paragraphAttribution,
      });
    }
  }

  /// The indent level of this paragraph - `0` is no indent.
  final int indent;

  bool canSplitAt(NodePosition position) {
    return position is TextNodePosition && position.offset > 0 && position.offset <= text.length;
  }

  (DocumentNode firstPart, DocumentNode secondPart) splitAt(NodePosition nodePosition, {required String newId}) {
    if (!canSplitAt(nodePosition)) {
      throw Exception("Can't split paragraph ($id) at $nodePosition");
    }

    return (
      copyParagraphWith(
        text: text.copyText(0, (nodePosition as TextNodePosition).offset),
      ),
      copyParagraphWith(
        id: newId,
        text: text.copyText(nodePosition.offset),
      ),
    );
  }

  ParagraphNode copyParagraphWith({
    String? id,
    AttributedText? text,
    int? indent,
    Map<String, dynamic>? metadata,
  }) {
    return ParagraphNode(
      id: id ?? this.id,
      text: text ?? this.text,
      indent: indent ?? this.indent,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  ParagraphNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return copyParagraphWith(
      id: id,
      text: text,
      metadata: metadata,
    );
  }

  @override
  ParagraphNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return copyParagraphWith(
      metadata: newMetadata,
    );
  }

  @override
  ParagraphNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return copyParagraphWith(
      metadata: {
        ...metadata,
        ...newProperties,
      },
    );
  }

  @override
  ParagraphNode copy() {
    return ParagraphNode(id: id, text: text.copyText(0), metadata: Map.from(metadata));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is ParagraphNode && runtimeType == other.runtimeType && indent == other.indent;

  @override
  int get hashCode => super.hashCode ^ indent.hashCode;
}

class ParagraphComponentBuilder extends NodeComponentBuilder {
  const ParagraphComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());

    TextAlign textAlign = (textDirection == TextDirection.ltr) ? TextAlign.left : TextAlign.right;
    final textAlignName = node.getMetadataValue("textAlign");
    switch (textAlignName) {
      case "left":
        textAlign = TextAlign.left;
      case "center":
        textAlign = TextAlign.center;
      case "right":
        textAlign = TextAlign.right;
      case "justify":
        textAlign = TextAlign.justify;
    }

    return ParagraphComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      blockType: node.getMetadataValue(NodeMetadata.blockType) as Attribution?,
      indent: node.indent,
      indentCalculator: defaultParagraphIndentCalculator,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      textDirection: textDirection,
      textAlignment: textAlign,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
      SingleColumnDocumentComponentContext componentContext, SingleColumnLayoutComponentViewModel componentViewModel) {
    if (componentViewModel is! ParagraphComponentViewModel) {
      return null;
    }

    editorLayoutLog.fine("Building paragraph component for node: ${componentViewModel.nodeId}");

    if (componentViewModel.selection != null) {
      editorLayoutLog
        ..finer(" - painting a text selection:")
        ..finer("   base: ${componentViewModel.selection!.base}")
        ..finer("   extent: ${componentViewModel.selection!.extent}");
    } else {
      editorLayoutLog.finer(" - not painting any text selection");
    }

    return ParagraphComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
    );
  }
}

class ParagraphComponentViewModel extends SingleColumnLayoutComponentViewModel with TextComponentViewModel {
  ParagraphComponentViewModel({
    required super.nodeId,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    this.blockType,
    this.indent = 0,
    this.indentCalculator = defaultParagraphIndentCalculator,
    required this.text,
    required this.textStyleBuilder,
    this.inlineWidgetBuilders = const [],
    this.textDirection = TextDirection.ltr,
    this.textAlignment = TextAlign.left,
    this.textScaler,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.selection,
    required this.selectionColor,
    this.highlightWhenEmpty = false,
    Set<CustomUnderline> customUnderlines = const <CustomUnderline>{},
    TextRange? composingRegion,
    bool showComposingRegionUnderline = false,
    UnderlineStyle spellingErrorUnderlineStyle = const SquiggleUnderlineStyle(color: Colors.red),
    List<TextRange> spellingErrors = const <TextRange>[],
    UnderlineStyle grammarErrorUnderlineStyle = const SquiggleUnderlineStyle(color: Colors.blue),
    List<TextRange> grammarErrors = const <TextRange>[],
  }) {
    this.customUnderlines = customUnderlines;

    this.composingRegion = composingRegion;
    this.showComposingRegionUnderline = showComposingRegionUnderline;

    this.spellingErrorUnderlineStyle = spellingErrorUnderlineStyle;
    this.spellingErrors = spellingErrors;

    this.grammarErrorUnderlineStyle = grammarErrorUnderlineStyle;
    this.grammarErrors = grammarErrors;
  }

  Attribution? blockType;

  int indent;
  TextBlockIndentCalculator indentCalculator;

  @override
  AttributedText text;
  @override
  AttributionStyleBuilder textStyleBuilder;
  @override
  InlineWidgetBuilderChain inlineWidgetBuilders;
  @override
  TextDirection textDirection;
  @override
  TextAlign textAlignment;
  @override
  int? maxLines;
  @override
  TextOverflow overflow;

  /// The text scaling policy.
  ///
  /// Defaults to `MediaQuery.textScalerOf()`.
  TextScaler? textScaler;

  @override
  TextSelection? selection;
  @override
  Color selectionColor;
  @override
  bool highlightWhenEmpty;

  @override
  ParagraphComponentViewModel copy() {
    final copy = internalCopy(
      ParagraphComponentViewModel(
        nodeId: nodeId,
        createdAt: createdAt,
        // FIXME: Do we need to send in the `text`? Isn't the superclass already doing it?
        text: text,
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    );

    return copy;
  }

  @override
  ParagraphComponentViewModel internalCopy(ParagraphComponentViewModel subclassInstance) {
    final copy = super.internalCopy(subclassInstance) as ParagraphComponentViewModel
      ..blockType = blockType
        ..indent = indent
        ..indentCalculator = indentCalculator
        ..textScaler = textScaler;

    return copy;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is ParagraphComponentViewModel &&
          runtimeType == other.runtimeType &&
          textViewModelEquals(other) &&
          blockType == other.blockType &&
          indent == other.indent &&
          textScaler == other.textScaler;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode =>
      super.hashCode ^ textViewModelHashCode ^ blockType.hashCode ^ indent.hashCode ^ textScaler.hashCode;
}

/// Returns the style of a hint, given the [attributions] of a span within the hint, which
/// include the block type of the hint's node, and the [baseStyle] of the node's content
/// with those [attributions], e.g., the style of a header in a header node.
///
/// The returned style is applied on top of the [baseStyle].
typedef HintTextStyler = TextStyle Function(BuildContext context, Set<Attribution> attributions, TextStyle baseStyle);

/// Returns `true` if the given [node] within the [document] should display a hint while
/// it's empty.
typedef ShowHintDelegate = bool Function(Document document, ParagraphNode node);

/// A [ComponentBuilder] that displays hint text in empty [ParagraphNode]s.
///
/// By default, a hint is displayed only in the only node of a document. To display hints
/// in other nodes, e.g., an empty title at the top of a document, provide a `shouldShowHint`
/// delegate.
///
/// The hint is styled on top of the style of the node's content, so that the hint follows
/// the node's block type, e.g., a hint in a header node is displayed as a header.
class HintComponentBuilder extends ParagraphComponentBuilder {
  /// A [ShowHintDelegate] that displays a hint in a node only when it's the only node in
  /// the document.
  static bool showHintInOnlyNode(Document document, ParagraphNode node) => document.length == 1;

  @Deprecated("Use HintComponentBuilder.plainText() or HintComponentBuilder.richText() instead")
  const HintComponentBuilder(
    String hint,
    TextStyle Function(BuildContext) hintStyleBuilder,
  )   : _plainTextHint = hint,
        _richTextHint = null,
        _hintTextStyle = null,
        _hintStyleBuilder = null,
        _deprecatedHintStyleBuilder = hintStyleBuilder,
        shouldShowHint = showHintInOnlyNode;

  /// Creates a [HintComponentBuilder] that displays the given plain text [hint].
  ///
  /// Provide either a [hintTextStyle], or a [hintStyleBuilder], to style the hint on top of
  /// the style of the node's content.
  ///
  /// The [shouldShowHint] delegate decides which nodes display the hint while they're empty.
  const HintComponentBuilder.plainText(
    String hint, {
    this.shouldShowHint = showHintInOnlyNode,
    TextStyle? hintTextStyle,
    HintTextStyler? hintStyleBuilder,
  })  : assert(hintTextStyle != null || hintStyleBuilder != null, "Provide either a hintTextStyle or a hintStyleBuilder"),
        assert(hintTextStyle == null || hintStyleBuilder == null, "Provide a hintTextStyle or a hintStyleBuilder, not both"),
        _plainTextHint = hint,
        _richTextHint = null,
        _hintTextStyle = hintTextStyle,
        _hintStyleBuilder = hintStyleBuilder,
        _deprecatedHintStyleBuilder = null;

  /// Creates a [HintComponentBuilder] that displays the given [hint], with its attributions,
  /// e.g., bold or italics.
  ///
  /// Provide either a [hintTextStyle], or a [hintStyleBuilder], to style the hint on top of
  /// the style of the node's content.
  ///
  /// The [shouldShowHint] delegate decides which nodes display the hint while they're empty.
  const HintComponentBuilder.richText(
    AttributedText hint, {
    this.shouldShowHint = showHintInOnlyNode,
    TextStyle? hintTextStyle,
    HintTextStyler? hintStyleBuilder,
  })  : assert(hintTextStyle != null || hintStyleBuilder != null, "Provide either a hintTextStyle or a hintStyleBuilder"),
        assert(hintTextStyle == null || hintStyleBuilder == null, "Provide a hintTextStyle or a hintStyleBuilder, not both"),
        _plainTextHint = null,
        _richTextHint = hint,
        _hintTextStyle = hintTextStyle,
        _hintStyleBuilder = hintStyleBuilder,
        _deprecatedHintStyleBuilder = null;

  // Only one of these is non-null, depending on the constructor. The hint is stored as
  // given, rather than as an AttributedText, so that the constructors can be const.
  final String? _plainTextHint;
  final AttributedText? _richTextHint;

  /// The hint that this builder displays.
  AttributedText get hintText => _richTextHint ?? AttributedText(_plainTextHint);

  /// The plain text of the hint that this builder displays.
  @Deprecated("Use hintText instead")
  String get hint => hintText.toPlainText();

  /// Decides which nodes display the hint while they're empty.
  final ShowHintDelegate shouldShowHint;

  final TextStyle? _hintTextStyle;
  final HintTextStyler? _hintStyleBuilder;
  final TextStyle Function(BuildContext)? _deprecatedHintStyleBuilder;

  TextStyle _buildHintStyle(BuildContext context, Set<Attribution> attributions, TextStyle baseStyle) {
    if (_deprecatedHintStyleBuilder != null) {
      return _deprecatedHintStyleBuilder(context);
    }
    if (_hintStyleBuilder != null) {
      return _hintStyleBuilder(context, attributions, baseStyle);
    }
    return _hintTextStyle ?? const TextStyle();
  }

  @override
  InvalidationScope computeInvalidation(
    Document document,
    DocumentChangeLog changeLog,
  ) {
    if (shouldShowHint != showHintInOnlyNode) {
      // Custom `shouldShowHint` delegates may inspect arbitrary nodes in the document.
      return const InvalidationScope.all();
    }

    final wasSingleNode = changeLog.previousNodeCount(document.nodeCount) == 1;
    final isSingleNode = document.nodeCount == 1;
    if (wasSingleNode != isSingleNode && document.firstOrNull != null) {
      return InvalidationScope.nodes({document.firstOrNull!.id});
    }
    return const InvalidationScope.none();
  }

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(
    Document document,
    DocumentNode node,
  ) {
    if (node is! ParagraphNode) {
      return null;
    }

    if (!shouldShowHint(document, node)) {
      // This node shouldn't display a hint. Let another builder display it.
      return null;
    }

    return HintComponentViewModel.fromParagraphViewModel(
      super.createViewModel(document, node)! as ParagraphComponentViewModel,
      hintText: hintText,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! HintComponentViewModel) {
      return null;
    }

    return TextWithHintComponent(
      key: componentContext.componentKey,
      text: componentViewModel.text,
      inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
      textStyleBuilder: componentViewModel.textStyleBuilder,
      maxLines: componentViewModel.maxLines,
      overflow: componentViewModel.overflow,
      hintText: componentViewModel.hintText,
      // The attributions given to this builder include the node's block type, so the
      // base style is the style of the node's content, e.g., a header.
      hintStyleBuilder: (attributions) => _buildHintStyle(
        componentContext.context,
        attributions,
        componentViewModel.textStyleBuilder(attributions),
      ),
      hintMaxLines: componentViewModel.maxLines,
      hintOverflow: componentViewModel.overflow,
      textSelection: componentViewModel.selection,
      selectionColor: componentViewModel.selectionColor,
      underlines: componentViewModel.createUnderlines(),
      metadata: {
        if (componentViewModel.blockType != null) //
          "blockType": componentViewModel.blockType,
      },
    );
  }
}

class HintComponentViewModel extends SingleColumnLayoutComponentViewModel with TextComponentViewModel {
  factory HintComponentViewModel.fromParagraphViewModel(
    ParagraphComponentViewModel viewModel, {
    required AttributedText hintText,
  }) {
    return HintComponentViewModel(
      nodeId: viewModel.nodeId,
      createdAt: viewModel.createdAt,
      maxWidth: viewModel.maxWidth,
      padding: viewModel.padding,
      opacity: viewModel.opacity,
      blockType: viewModel.blockType,
      text: viewModel.text,
      hintText: hintText,
      inlineWidgetBuilders: viewModel.inlineWidgetBuilders,
      textAlignment: viewModel.textAlignment,
      textDirection: viewModel.textDirection,
      maxLines: viewModel.maxLines,
      overflow: viewModel.overflow,
      textStyleBuilder: viewModel.textStyleBuilder,
      selectionColor: viewModel.selectionColor,
      indent: viewModel.indent,
      selection: viewModel.selection,
      highlightWhenEmpty: viewModel.highlightWhenEmpty,
    );
  }

  HintComponentViewModel({
    required super.nodeId,
    required super.createdAt,
    super.maxWidth,
    required super.padding,
    super.opacity = 1.0,
    this.blockType,
    required this.text,
    required this.hintText,
    this.inlineWidgetBuilders = const [],
    this.textAlignment = TextAlign.left,
    this.textDirection = TextDirection.ltr,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    required this.textStyleBuilder,
    required this.selectionColor,
    this.indent = 0,
    this.selection,
    this.highlightWhenEmpty = false,
  });

  AttributedText hintText;

  Attribution? blockType;

  @override
  AttributedText text;
  @override
  AttributionStyleBuilder textStyleBuilder;
  @override
  InlineWidgetBuilderChain inlineWidgetBuilders;
  @override
  TextDirection textDirection;
  @override
  TextAlign textAlignment;
  @override
  int? maxLines;
  @override
  TextOverflow overflow;
  int indent;
  @override
  TextSelection? selection;
  @override
  Color selectionColor;
  @override
  bool highlightWhenEmpty;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  HintComponentViewModel copy() {
    return internalCopy(
      HintComponentViewModel(
        nodeId: nodeId,
        createdAt: createdAt,
        padding: padding,
        text: text,
        inlineWidgetBuilders: inlineWidgetBuilders,
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
        hintText: hintText,
      ),
    );
  }

  @override
  HintComponentViewModel internalCopy(HintComponentViewModel subclassInstance) {
    final copy = super.internalCopy(subclassInstance) as HintComponentViewModel
      ..blockType = blockType
        ..indent = indent
        ..hintText = hintText;

    return copy;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is HintComponentViewModel &&
          runtimeType == other.runtimeType &&
          textViewModelEquals(other) &&
          blockType == other.blockType &&
          indent == other.indent &&
          hintText == hintText;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => super.hashCode ^ textViewModelHashCode ^ blockType.hashCode ^ indent.hashCode ^ hintText.hashCode;
}

/// The standard [TextBlockIndentCalculator] used by paragraphs in `SuperEditor`.
double defaultParagraphIndentCalculator(TextStyle textStyle, int indent) {
  return ((textStyle.fontSize ?? 16) * 0.60) * 4 * indent;
}

/// A document component that displays a paragraph.
class ParagraphComponent extends StatefulWidget {
  const ParagraphComponent({
    super.key,
    required this.viewModel,
    this.showDebugPaint = false,
  });

  final ParagraphComponentViewModel viewModel;
  final bool showDebugPaint;

  @override
  State<ParagraphComponent> createState() => _ParagraphComponentState();
}

class _ParagraphComponentState extends State<ParagraphComponent>
    with ProxyDocumentComponent<ParagraphComponent>, ProxyTextComposable {
  final GlobalKey<State<StatefulWidget>> _textKey = GlobalKey();

  @override
  GlobalKey<State<StatefulWidget>> get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => childDocumentComponentKey.currentState! as TextComposable;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.viewModel.textDirection,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Indent spacing on left.
          SizedBox(
            width: widget.viewModel.indentCalculator(
              widget.viewModel.textStyleBuilder({}),
              widget.viewModel.indent,
            ),
          ),
          // The actual paragraph UI.
          Expanded(
            child: TextComponent(
              key: _textKey,
              text: widget.viewModel.text,
              textDirection: widget.viewModel.textDirection,
              textAlign: widget.viewModel.textAlignment,
              textScaler: widget.viewModel.textScaler,
              maxLines: widget.viewModel.maxLines,
              overflow: widget.viewModel.overflow,
              textStyleBuilder: widget.viewModel.textStyleBuilder,
              inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
              metadata: widget.viewModel.blockType != null
                  ? {
                      "blockType": widget.viewModel.blockType,
                    }
                  : {},
              textSelection: widget.viewModel.selection,
              selectionColor: widget.viewModel.selectionColor,
              highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
              underlines: widget.viewModel.createUnderlines(),
              showDebugPaint: widget.showDebugPaint,
            ),
          ),
        ],
      ),
    );
  }
}

@immutable
class ChangeParagraphAlignmentRequest implements EditRequest {
  const ChangeParagraphAlignmentRequest({
    required this.nodeId,
    required this.alignment,
  });

  final String nodeId;
  final TextAlign alignment;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeParagraphAlignmentRequest &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          alignment == other.alignment;

  @override
  int get hashCode => nodeId.hashCode ^ alignment.hashCode;
}

class ChangeParagraphAlignmentCommand extends EditCommand {
  const ChangeParagraphAlignmentCommand({
    required this.nodeId,
    required this.alignment,
  });

  final String nodeId;
  final TextAlign alignment;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;

    final existingNode = document.getNodeById(nodeId)! as ParagraphNode;

    String? alignmentName;
    switch (alignment) {
      case TextAlign.left:
      case TextAlign.start:
        alignmentName = "left";
      case TextAlign.center:
        alignmentName = "center";
      case TextAlign.right:
      case TextAlign.end:
        alignmentName = "right";
      case TextAlign.justify:
        alignmentName = "justify";
    }

    document.replaceNodeById(
      existingNode.id,
      existingNode.copyParagraphWith(
        metadata: {
          ...existingNode.metadata,
          "textAlign": alignmentName,
        },
      ),
    );

    executor.logChanges([
      DocumentEdit(
        NodeChangeEvent(nodeId),
      ),
    ]);
  }
}

@immutable
class ChangeParagraphBlockTypeRequest implements EditRequest {
  const ChangeParagraphBlockTypeRequest({
    required this.nodeId,
    required this.blockType,
  });

  final String nodeId;
  final Attribution? blockType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeParagraphBlockTypeRequest &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          blockType == other.blockType;

  @override
  int get hashCode => nodeId.hashCode ^ blockType.hashCode;
}

class ChangeParagraphBlockTypeCommand extends EditCommand {
  const ChangeParagraphBlockTypeCommand({
    required this.nodeId,
    required this.blockType,
  });

  final String nodeId;
  final Attribution? blockType;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;

    final existingNode = document.getNodeById(nodeId)! as ParagraphNode;
    document.replaceNodeById(
      existingNode.id,
      existingNode.copyParagraphWith(
        metadata: {
          ...existingNode.metadata,
          "blockType": blockType,
        },
      ),
    );

    executor.logChanges([
      DocumentEdit(
        NodeChangeEvent(nodeId),
      ),
    ]);
  }
}

/// [EditRequest] to combine the [ParagraphNode] with [firstNodeId] with the [ParagraphNode] after it, which
/// should have the [secondNodeId].
class CombineParagraphsRequest implements EditRequest {
  CombineParagraphsRequest({
    required this.firstNodeId,
    required this.secondNodeId,
  }) : assert(firstNodeId != secondNodeId, "Can't combine a paragraph with itself ($firstNodeId)");

  final String firstNodeId;
  final String secondNodeId;
}

/// Combines two consecutive `ParagraphNode`s, indicated by `firstNodeId`
/// and `secondNodeId`, respectively.
///
/// If the specified nodes are not sequential, or are sequential
/// in reverse order, the command fizzles.
///
/// If both nodes are not `ParagraphNode`s, the command fizzles.
class CombineParagraphsCommand extends EditCommand {
  CombineParagraphsCommand({
    required this.firstNodeId,
    required this.secondNodeId,
  }) : assert(firstNodeId != secondNodeId, "Can't combine a paragraph with itself ($firstNodeId)");

  final String firstNodeId;
  final String secondNodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    editorDocLog
      ..info("Executing CombineParagraphsCommand")
      ..info(' - merging "$firstNodeId" <- "$secondNodeId"');
    final document = context.document;
    final secondNode = document.getNodeById(secondNodeId);
    if (secondNode is! TextNode) {
      editorDocLog.info("WARNING: Cannot merge node of type: $secondNode into node above.");
      return;
    }

    DocumentNode? nodeAbove = document.getNodeBefore(secondNode);
    if (nodeAbove == null) {
      editorDocLog.info("At top of document. Cannot merge with node above.");
      return;
    }

    // Search for a node above the second node that has the id equal to `firstNodeId`.
    //
    // A `CombineParagraphsRequest` might reference nodes that are not contiguous.
    // For example, we might have:
    // - Paragraph 1
    // - <hr> (non-selectable, non-deletable)
    // - Paragraph 2
    //
    // If this case, it's possible to combine Paragraph 1 and Paragraph 2.
    //
    // Because of this, we need to loop until we find the node instead of just
    // comparing with the node immediately above the second node.
    while (nodeAbove != null && nodeAbove.id != firstNodeId) {
      nodeAbove = document.getNodeBefore(nodeAbove);
    }

    if (nodeAbove == null) {
      editorDocLog.info("The specified `firstNodeId` is not the node before `secondNodeId`.");
      return;
    }
    if (nodeAbove is! TextNode) {
      editorDocLog.info("Cannot merge ParagraphNode into node of type: $nodeAbove");
      return;
    }

    // Combine the text and delete the currently selected node.
    final isTopNodeEmpty = nodeAbove.text.isEmpty;

    // Avoid overriding the metadata when the nodeAbove isn't a ParagraphNode.
    //
    // If we are combining different kinds of nodes, e.g., a list item and a paragraph,
    // overriding the metadata will cause the nodeAbove to end up with an incorrect blockType.
    // This will cause incorrect styles to be applied.
    if (isTopNodeEmpty && nodeAbove is ParagraphNode) {
      // If the top node was empty, we want to retain everything in the
      // bottom node, including the block attribution and styles.
      document.replaceNodeById(
        nodeAbove.id,
        nodeAbove.copyTextNodeWith(
          text: nodeAbove.text.copyAndAppend(secondNode.text),
          metadata: secondNode.metadata,
        ),
      );
    } else {
      document.replaceNodeById(
        nodeAbove.id,
        nodeAbove.copyTextNodeWith(
          text: nodeAbove.text.copyAndAppend(secondNode.text),
        ),
      );
    }

    final bool didRemove = document.deleteNode(secondNode.id);
    if (!didRemove) {
      editorDocLog.info("ERROR: Failed to delete the currently selected node from the document.");
    }

    executor.logChanges([
      DocumentEdit(
        NodeRemovedEvent(secondNode.id, secondNode),
      ),
      DocumentEdit(
        NodeChangeEvent(nodeAbove.id),
      ),
    ]);
  }
}

class SplitParagraphRequest implements EditRequest {
  SplitParagraphRequest({
    required this.nodeId,
    required this.splitPosition,
    required this.newNodeId,
    required this.replicateExistingMetadata,
    this.attributionsToExtendToNewParagraph = defaultAttributionsToExtendToNewParagraph,
  });

  final String nodeId;
  final TextPosition splitPosition;
  final String newNodeId;
  final bool replicateExistingMetadata;
  // TODO: remove the attribution filter and move the decision to an EditReaction in #1296
  final AttributionFilter attributionsToExtendToNewParagraph;
}

/// The default [Attribution]s, which will be carried over from the end of a paragraph
/// to the beginning of a new paragraph, when splitting a paragraph at the very end.
///
/// In practice, this means that when a user places the caret at the end of paragraph
/// and presses ENTER, these [Attribution]s will be applied to the beginning of the
/// new paragraph.
// TODO: remove the attribution filter and move the decision to an EditReaction in #1296
bool defaultAttributionsToExtendToNewParagraph(Attribution attribution) {
  return _defaultAttributionsToExtend.contains(attribution);
}

final Set<NamedAttribution> _defaultAttributionsToExtend = {
  boldAttribution,
  italicsAttribution,
  underlineAttribution,
  strikethroughAttribution,
};

/// Splits the `ParagraphNode` affiliated with the given `nodeId` at the
/// given `splitPosition`, placing all text after `splitPosition` in a
/// new `ParagraphNode` with the given `newNodeId`, inserted after the
/// original node.
class SplitParagraphCommand extends EditCommand {
  SplitParagraphCommand({
    required this.nodeId,
    required this.splitPosition,
    required this.newNodeId,
    required this.replicateExistingMetadata,
    this.attributionsToExtendToNewParagraph = defaultAttributionsToExtendToNewParagraph,
  });

  final String nodeId;
  final TextPosition splitPosition;
  final String newNodeId;
  final bool replicateExistingMetadata;
  // TODO: remove the attribution filter and move the decision to an EditReaction in #1296
  final AttributionFilter attributionsToExtendToNewParagraph;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    editorDocLog.info("Executing SplitParagraphCommand");

    final document = context.document;
    final node = document.getNodeById(nodeId);
    if (node is! ParagraphNode) {
      editorDocLog.info("WARNING: Cannot split paragraph for node of type: $node.");
      return;
    }

    final text = node.text;
    final startText = text.copyText(0, splitPosition.offset);
    var endText = text.copyText(splitPosition.offset);
    editorDocLog
      ..info("Splitting paragraph:")
      ..info(' - start text: "${startText.toPlainText()}"')
      ..info(' - end text: "${endText.toPlainText()}"');

    if (splitPosition.offset == text.length) {
      // The paragraph was split at the very end, the user is creating a new,
      // empty paragraph. We should only extend desired attributions from the end
      // of one paragraph, to the beginning of a new paragraph.
      final newParagraphAttributions = endText.getAttributionSpansInRange(
        attributionFilter: (a) => true,
        range: const SpanRange(0, 0),
      );
      for (final attributionRange in newParagraphAttributions) {
        if (attributionsToExtendToNewParagraph(attributionRange.attribution)) {
          // This is an attribution that should continue into a new paragraph.
          // Letting it stay.
          continue;
        }

        // This attribution shouldn't extend from one paragraph to another. Remove it.
        endText = endText.removeAttribution(
          attributionRange.attribution,
          attributionRange.range,
        );
      }
    }

    // Change the current nodes content to just the text before the caret.
    editorDocLog.info(" - changing the original paragraph text due to split");
    final updatedNode = node.copyParagraphWith(text: startText);
    document.replaceNodeById(
      node.id,
      updatedNode,
    );

    // Create a new node that will follow the current node. Set its text
    // to the text that was removed from the current node. And create a
    // new copy of the metadata if `replicateExistingMetadata` is true.
    final newNode = ParagraphNode(
      id: newNodeId,
      text: endText,
      indent: node.indent,
      metadata: replicateExistingMetadata ? node.copyMetadata() : {},
    );

    // Insert the new node after the current node.
    editorDocLog.info(" - inserting new node in document");
    document.insertNodeAfter(
      existingNodeId: updatedNode.id,
      newNode: newNode,
    );

    editorDocLog.info(" - inserted new node: ${newNode.id} after old one: ${node.id}");

    // Move the caret to the new node.
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final oldSelection = composer.selection;
    final oldComposingRegion = composer.composingRegion.value;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(
        nodeId: newNodeId,
        nodePosition: const TextNodePosition(offset: 0),
      ),
    );

    composer
      ..setSelectionWithReason(newSelection, SelectionReason.userInteraction)
      ..setComposingRegion(null);

    final documentChanges = [
      DocumentEdit(
        NodeChangeEvent(node.id),
      ),
      DocumentEdit(
        NodeInsertedEvent(newNodeId, document.getNodeIndexById(newNodeId)),
      ),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.insertContent,
        reason: SelectionReason.userInteraction,
      ),
      ComposingRegionChangeEvent(
        oldComposingRegion: oldComposingRegion,
        newComposingRegion: null,
      ),
    ];

    if (newNode.text.isEmpty) {
      executor.logChanges([
        SubmitParagraphIntention.start(),
        ...documentChanges,
        SubmitParagraphIntention.end(),
      ]);
    } else {
      executor.logChanges([
        SplitParagraphIntention.start(),
        ...documentChanges,
        SplitParagraphIntention.end(),
      ]);
    }
  }
}

class DeleteUpstreamAtBeginningOfParagraphCommand extends EditCommand {
  DeleteUpstreamAtBeginningOfParagraphCommand(this.node);

  final DocumentNode node;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    if (node is! ParagraphNode) {
      return;
    }

    final deletionPosition = DocumentPosition(nodeId: node.id, nodePosition: node.beginningPosition);
    if (deletionPosition.nodePosition is! TextNodePosition) {
      return;
    }

    final document = context.document;
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final documentLayoutEditable = context.find<DocumentLayoutEditable>(Editor.layoutKey);

    final paragraphNode = node as ParagraphNode;
    if (paragraphNode.metadata["blockType"] != paragraphAttribution) {
      executor.executeCommand(
        ChangeParagraphBlockTypeCommand(
          nodeId: node.id,
          blockType: paragraphAttribution,
        ),
      );
      return;
    }

    DocumentNode? nodeBefore = document.getNodeBefore(node);
    while (nodeBefore is BlockNode && !nodeBefore.isDeletable) {
      nodeBefore = document.getNodeBefore(nodeBefore);
    }

    if (nodeBefore == null) {
      return;
    }

    if (nodeBefore is TextNode) {
      // The caret is at the beginning of one TextNode and is preceded by
      // another TextNode. Merge the two TextNodes.
      mergeTextNodeWithUpstreamTextNode(executor, document, composer);
      return;
    }

    final componentBefore = documentLayoutEditable.documentLayout.getComponentByNodeId(nodeBefore.id)!;
    if (!componentBefore.isVisualSelectionSupported()) {
      // The node/component above is not selectable. Delete it.
      executor.executeCommand(
        DeleteNodeCommand(nodeId: nodeBefore.id),
      );
      return;
    }

    moveSelectionToEndOfPrecedingNode(executor, document, composer);

    if ((node as TextNode).text.isEmpty) {
      // The caret is at the beginning of an empty TextNode and the preceding
      // node is not a TextNode. Delete the current TextNode and move the
      // selection up to the preceding node if exist.
      executor.executeCommand(
        DeleteNodeCommand(nodeId: node.id),
      );
    }
  }

  /// Merges the selected [TextNode] with the upstream [TextNode].
  ///
  /// If there are non-deletable [BlockNode]s between the two [TextNode]s,
  /// the [BlockNode]s are retained without modification.
  bool mergeTextNodeWithUpstreamTextNode(
    CommandExecutor executor,
    MutableDocument document,
    MutableDocumentComposer composer,
  ) {
    final node = document.getNodeById(composer.selection!.extent.nodeId);
    if (node == null) {
      return false;
    }

    DocumentNode? nodeAbove = document.getNodeBefore(node);
    while (nodeAbove is BlockNode && !nodeAbove.isDeletable) {
      nodeAbove = document.getNodeBefore(nodeAbove);
    }

    if (nodeAbove == null) {
      return false;
    }
    if (nodeAbove is! TextNode) {
      return false;
    }

    final aboveParagraphLength = nodeAbove.text.length;

    // Send edit command.
    executor
      ..executeCommand(
        CombineParagraphsCommand(
          firstNodeId: nodeAbove.id,
          secondNodeId: node.id,
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: nodeAbove.id,
              nodePosition: TextNodePosition(offset: aboveParagraphLength),
            ),
          ),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
      );

    return true;
  }

  void moveSelectionToEndOfPrecedingNode(
    CommandExecutor executor,
    MutableDocument document,
    MutableDocumentComposer composer,
  ) {
    if (composer.selection == null) {
      return;
    }

    final node = document.getNodeById(composer.selection!.extent.nodeId);
    if (node == null) {
      return;
    }

    final nodeBefore = document.getNodeBefore(node);
    if (nodeBefore == null) {
      return;
    }

    executor.executeCommand(
      ChangeSelectionCommand(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nodeBefore.id,
            nodePosition: nodeBefore.endPosition,
          ),
        ),
        SelectionChangeType.collapseSelection,
        SelectionReason.userInteraction,
      ),
    );
  }
}

class Intention extends EditEvent {
  Intention.start() : _isStart = true;

  Intention.end() : _isStart = false;

  final bool _isStart;

  bool get isStart => _isStart;

  bool get isEnd => !_isStart;
}

class SplitParagraphIntention extends Intention {
  SplitParagraphIntention.start() : super.start();

  SplitParagraphIntention.end() : super.end();
}

class SubmitParagraphIntention extends Intention {
  SubmitParagraphIntention.start() : super.start();

  SubmitParagraphIntention.end() : super.end();
}

ExecutionInstruction anyCharacterToInsertInParagraph({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (editContext.composer.selection == null) {
    return ExecutionInstruction.continueExecution;
  }

  // Do nothing if CMD or CTRL are pressed because this signifies an attempted
  // shortcut.
  if (HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed) {
    return ExecutionInstruction.continueExecution;
  }

  var character = keyEvent.character;
  if (character == null || character == "") {
    return ExecutionInstruction.continueExecution;
  }

  if (LogicalKeyboardKey.isControlCharacter(keyEvent.character!) || keyEvent.isArrowKeyPressed) {
    return ExecutionInstruction.continueExecution;
  }

  // On web, keys like shift and alt are sending their full name
  // as a character, e.g., "Shift" and "Alt". This check prevents
  // those keys from inserting their name into content.
  if (isKeyEventCharacterBlacklisted(character) && character != "Tab") {
    return ExecutionInstruction.continueExecution;
  }

  // The web reports a tab as "Tab". Intercept it and translate it to a space.
  if (character == "Tab") {
    character = " ";
  }

  final didInsertCharacter = editContext.commonOps.insertCharacter(character);

  return didInsertCharacter ? ExecutionInstruction.haltExecution : ExecutionInstruction.continueExecution;
}

class DeleteParagraphCommand extends EditCommand {
  DeleteParagraphCommand({
    required this.nodeId,
  });

  final String nodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    editorDocLog
      ..info("Executing DeleteParagraphCommand")
      ..info(' - deleting "$nodeId"');
    final document = context.document;
    final node = document.getNodeById(nodeId);
    if (node is! TextNode) {
      editorDocLog.shout("WARNING: Cannot delete node of type: $node.");
      return;
    }

    final bool didRemove = document.deleteNode(node.id);
    if (!didRemove) {
      editorDocLog.shout('ERROR: Failed to delete node "$node" from the document.');
    }

    executor.logChanges([
      DocumentEdit(
        NodeRemovedEvent(node.id, node),
      )
    ]);
  }
}

/// When the caret is collapsed at the beginning of a ParagraphNode
/// and backspace is pressed, clear any existing block type, e.g.,
/// header 1, header 2, blockquote.
ExecutionInstruction backspaceToClearParagraphBlockType({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.backspace) {
    return ExecutionInstruction.continueExecution;
  }

  if (editContext.composer.selection == null) {
    return ExecutionInstruction.continueExecution;
  }

  if (!editContext.composer.selection!.isCollapsed) {
    return ExecutionInstruction.continueExecution;
  }

  final node = editContext.document.getNodeById(editContext.composer.selection!.extent.nodeId);
  if (node is! ParagraphNode) {
    return ExecutionInstruction.continueExecution;
  }

  final textPosition = editContext.composer.selection!.extent.nodePosition;
  if (textPosition is! TextNodePosition || textPosition.offset > 0) {
    return ExecutionInstruction.continueExecution;
  }

  final didClearBlockType = editContext.commonOps.convertToParagraph();
  return didClearBlockType ? ExecutionInstruction.haltExecution : ExecutionInstruction.continueExecution;
}

/// Un-indents the current paragraph if the paragraph is empty and the user
/// pressed Enter.
ExecutionInstruction enterToUnIndentParagraph({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.enter && keyEvent.logicalKey != LogicalKeyboardKey.numpadEnter) {
    return ExecutionInstruction.continueExecution;
  }

  final selection = editContext.composer.selection;
  if (selection == null) {
    return ExecutionInstruction.continueExecution;
  }
  if (!selection.isCollapsed) {
    return ExecutionInstruction.continueExecution;
  }

  final paragraph = editContext.document.getNodeById(selection.extent.nodeId);
  if (paragraph is! ParagraphNode) {
    // This policy only applies to paragraphs.
    return ExecutionInstruction.continueExecution;
  }
  if (paragraph.indent == 0) {
    // Nothing to un-indent.
    return ExecutionInstruction.continueExecution;
  }
  if (paragraph.text.isNotEmpty) {
    // We only un-indent when the user presses Enter in an empty paragraph.
    return ExecutionInstruction.continueExecution;
  }

  // Un-indent the paragraph.
  editContext.editor.execute([
    UnIndentParagraphRequest(paragraph.id),
  ]);

  return ExecutionInstruction.haltExecution;
}

ExecutionInstruction enterToInsertBlockNewline({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.enter && keyEvent.logicalKey != LogicalKeyboardKey.numpadEnter) {
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.execute([
    InsertNewlineAtCaretRequest(Editor.createNodeId()),
  ]);

  return ExecutionInstruction.haltExecution;
}

ExecutionInstruction tabToIndentParagraph({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.tab) {
    return ExecutionInstruction.continueExecution;
  }

  if (HardwareKeyboard.instance.isShiftPressed) {
    // Don't indent if Shift is pressed - that's for un-indenting.
    return ExecutionInstruction.continueExecution;
  }

  final selection = editContext.composer.selection;
  if (selection == null) {
    return ExecutionInstruction.continueExecution;
  }

  if (selection.base.nodeId != selection.extent.nodeId) {
    // Selection spans nodes, so even if this selection includes a paragraph,
    // it includes other stuff, too. So we can't treat this as a paragraph indentation.
    return ExecutionInstruction.continueExecution;
  }

  final node = editContext.document.getNodeById(editContext.composer.selection!.extent.nodeId);
  if (node is! ParagraphNode) {
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.execute([
    IndentParagraphRequest(node.id),
  ]);

  return ExecutionInstruction.haltExecution;
}

class SetParagraphIndentRequest implements EditRequest {
  const SetParagraphIndentRequest(
    this.nodeId, {
    required this.level,
  });

  final String nodeId;
  final int level;
}

class SetParagraphIndentCommand extends EditCommand {
  const SetParagraphIndentCommand(
    this.nodeId, {
    required this.level,
  });

  final String nodeId;
  final int level;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;

    final paragraph = document.getNodeById(nodeId);
    if (paragraph is! ParagraphNode) {
      // The specified node isn't a paragraph. Nothing for us to indent.
      return;
    }

    // Decrease the paragraph indentation of the desired paragraph.
    document.replaceNodeById(
      paragraph.id,
      paragraph.copyParagraphWith(
        indent: level,
      ),
    );

    // Log all changes.
    executor.logChanges([
      DocumentEdit(
        NodeChangeEvent(paragraph.id),
      ),
    ]);
  }
}

class IndentParagraphRequest implements EditRequest {
  const IndentParagraphRequest(this.nodeId);

  final String nodeId;
}

class IndentParagraphCommand extends EditCommand {
  const IndentParagraphCommand(this.nodeId);

  final String nodeId;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;

    final paragraph = document.getNodeById(nodeId);
    if (paragraph is! ParagraphNode) {
      // The specified node isn't a paragraph. Nothing for us to indent.
      return;
    }

    // Increase the paragraph indentation.
    document.replaceNodeById(
      paragraph.id,
      paragraph.copyParagraphWith(indent: paragraph.indent + 1),
    );

    executor.logChanges([
      DocumentEdit(
        NodeChangeEvent(paragraph.id),
      ),
    ]);
  }
}

ExecutionInstruction shiftTabToUnIndentParagraph({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.tab) {
    return ExecutionInstruction.continueExecution;
  }
  if (!HardwareKeyboard.instance.isShiftPressed) {
    return ExecutionInstruction.continueExecution;
  }

  final selection = editContext.composer.selection;
  if (selection == null) {
    return ExecutionInstruction.continueExecution;
  }

  if (selection.base.nodeId != selection.extent.nodeId) {
    // Selection spans nodes, so even if this selection includes a paragraph,
    // it includes other stuff, too. So we can't treat this as a paragraph indentation.
    return ExecutionInstruction.continueExecution;
  }

  final node = editContext.document.getNodeById(editContext.composer.selection!.extent.nodeId);
  if (node is! ParagraphNode) {
    return ExecutionInstruction.continueExecution;
  }

  if (node.indent == 0) {
    // Can't un-indent any further.
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.execute([
    UnIndentParagraphRequest(node.id),
  ]);

  return ExecutionInstruction.haltExecution;
}

class UnIndentParagraphRequest implements EditRequest {
  const UnIndentParagraphRequest(this.nodeId);

  final String nodeId;
}

class UnIndentParagraphCommand extends EditCommand {
  const UnIndentParagraphCommand(this.nodeId);

  final String nodeId;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;

    final paragraph = document.getNodeById(nodeId);
    if (paragraph is! ParagraphNode) {
      // The specified node isn't a paragraph. Nothing for us to indent.
      return;
    }

    if (paragraph.indent == 0) {
      // This paragraph is already at minimum indent. Nothing to do.
      return;
    }

    // Decrease the paragraph indentation of the desired paragraph.
    document.replaceNodeById(
      paragraph.id,
      paragraph.copyParagraphWith(indent: paragraph.indent - 1),
    );

    // Log all changes.
    executor.logChanges([
      DocumentEdit(
        NodeChangeEvent(paragraph.id),
      ),
    ]);
  }
}

ExecutionInstruction backspaceToUnIndentParagraph({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.backspace) {
    return ExecutionInstruction.continueExecution;
  }

  final selection = editContext.composer.selection;
  if (selection == null) {
    return ExecutionInstruction.continueExecution;
  }

  if (selection.base.nodeId != selection.extent.nodeId) {
    // Selection spans nodes, so even if this selection includes a paragraph,
    // it includes other stuff, too. So we can't treat this as a paragraph indentation.
    return ExecutionInstruction.continueExecution;
  }

  final node = editContext.document.getNodeById(editContext.composer.selection!.extent.nodeId);
  if (node is! ParagraphNode) {
    return ExecutionInstruction.continueExecution;
  }
  if ((editContext.composer.selection!.extent.nodePosition as TextPosition).offset > 0) {
    // Backspace should only un-indent if the caret is at the start of the text.
    return ExecutionInstruction.continueExecution;
  }

  if (node.indent == 0) {
    // Can't un-indent any further.
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.execute([
    UnIndentParagraphRequest(node.id),
  ]);

  return ExecutionInstruction.haltExecution;
}

ExecutionInstruction moveParagraphSelectionUpWhenBackspaceIsPressed({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent.logicalKey != LogicalKeyboardKey.backspace) {
    return ExecutionInstruction.continueExecution;
  }
  if (editContext.composer.selection == null) {
    return ExecutionInstruction.continueExecution;
  }
  if (!editContext.composer.selection!.isCollapsed) {
    return ExecutionInstruction.continueExecution;
  }

  final node = editContext.document.getNodeById(editContext.composer.selection!.extent.nodeId);
  if (node is! ParagraphNode) {
    return ExecutionInstruction.continueExecution;
  }

  if (node.text.isEmpty) {
    return ExecutionInstruction.continueExecution;
  }

  final nodeAbove = editContext.document.getNodeBeforeById(node.id);
  if (nodeAbove == null) {
    return ExecutionInstruction.continueExecution;
  }
  final newDocumentPosition = DocumentPosition(
    nodeId: nodeAbove.id,
    nodePosition: nodeAbove.endPosition,
  );

  editContext.editor.execute([
    ChangeSelectionRequest(
      DocumentSelection.collapsed(
        position: newDocumentPosition,
      ),
      SelectionChangeType.deleteContent,
      SelectionReason.userInteraction,
    ),
  ]);

  return ExecutionInstruction.haltExecution;
}

ExecutionInstruction doNothingWithEnterOnWeb({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.enter && keyEvent.logicalKey != LogicalKeyboardKey.numpadEnter) {
    return ExecutionInstruction.continueExecution;
  }

  if (CurrentPlatform.isWeb) {
    // On web, pressing enter generates both a key event and a `TextInputAction.newline` action.
    // We handle the newline action and ignore the key event.
    // We return blocked so the OS can process it.
    return ExecutionInstruction.blocked;
  }

  return ExecutionInstruction.continueExecution;
}

ExecutionInstruction doNothingWithBackspaceOnWeb({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.backspace) {
    return ExecutionInstruction.continueExecution;
  }

  if (CurrentPlatform.isWeb) {
    // On web, pressing backspace generates both a key event and a deletion delta.
    // We handle the deletion delta and ignore the key event.
    // We return blocked so the OS can process it.
    return ExecutionInstruction.blocked;
  }

  return ExecutionInstruction.continueExecution;
}

ExecutionInstruction doNothingWithCtrlOrCmdAndZOnWeb({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.keyZ) {
    return ExecutionInstruction.continueExecution;
  }

  if (CurrentPlatform.isApple && !HardwareKeyboard.instance.isMetaPressed) {
    return ExecutionInstruction.continueExecution;
  }

  if (!CurrentPlatform.isApple && !HardwareKeyboard.instance.isControlPressed) {
    return ExecutionInstruction.continueExecution;
  }

  if (CurrentPlatform.isWeb) {
    // On web, pressing Cmd + Z on Mac or Ctrl + Z on Windows and Linux
    // triggers the UNDO action of the HTML text input, which doesn't work for us.
    // Prevent the browser from handling the shortcut.
    return ExecutionInstruction.haltExecution;
  }

  return ExecutionInstruction.continueExecution;
}

ExecutionInstruction doNothingWithDeleteOnWeb({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  if (keyEvent.logicalKey != LogicalKeyboardKey.delete) {
    return ExecutionInstruction.continueExecution;
  }

  if (CurrentPlatform.isWeb) {
    // On web, pressing delete generates both a key event and a deletion delta.
    // We handle the deletion delta and ignore the key event.
    // We return blocked so the OS can process it.
    return ExecutionInstruction.blocked;
  }

  return ExecutionInstruction.continueExecution;
}
