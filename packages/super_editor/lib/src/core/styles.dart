import "package:attributed_text/attributed_text.dart";
import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/default_editor/text/custom_underlines.dart";
import "package:super_editor/src/infrastructure/attributed_text_styles.dart";

/// Stylesheet for styling content within a document.
///
/// A stylesheet is a series of priority-order rules that generate style
/// metadata, which is then applied to the layout and the blocks within the
/// layout.
class Stylesheet {
  const Stylesheet({
    this.documentPadding,
    required this.rules,
    required this.inlineTextStyler,
    this.inlineWidgetBuilders = const [],
    this.selectedTextColorStrategy,
    this.inheritDefaultTextStyle = false,
  });

  /// Padding applied around the interior edge of the document.
  ///
  /// A `null` value means that you have no opinion about the padding and
  /// you want to defer to other style preferences, as opposed to
  /// `EdgeInsets.zero`, which means that you affirmatively want zero padding.
  final EdgeInsets? documentPadding;

  /// Styles all in-line text in the document.
  final AttributionStyleAdjuster inlineTextStyler;

  /// Chain of inline widget builders, used to map [AttributedText] placeholders
  /// to inline widgets.
  final InlineWidgetBuilderChain inlineWidgetBuilders;

  /// The strategy that chooses the color for selected text.
  final SelectedTextColorStrategy? selectedTextColorStrategy;

  /// Whether to inherit the default text style from the context.
  ///
  /// If `true` the [TextStyle] obtained from the [rules] will be merged with
  /// the closest enclosing [DefaultTextStyle].
  ///
  /// Defaults to `false`.
  final bool inheritDefaultTextStyle;

  /// Priority-order list of style rules.
  final List<StyleRule> rules;

  Stylesheet copyWith({
    EdgeInsets? documentPadding,
    AttributionStyleAdjuster? inlineTextStyler,
    InlineWidgetBuilderChain? inlineWidgetBuilders,
    SelectedTextColorStrategy? selectedTextColorStrategy,
    bool? inheritDefaultTextStyle,
    List<StyleRule> addRulesBefore = const [],
    List<StyleRule>? rules,
    List<StyleRule> addRulesAfter = const [],
  }) {
    return Stylesheet(
      documentPadding: documentPadding ?? this.documentPadding,
      inlineTextStyler: inlineTextStyler ?? this.inlineTextStyler,
      inlineWidgetBuilders: inlineWidgetBuilders ?? this.inlineWidgetBuilders,
      selectedTextColorStrategy: selectedTextColorStrategy ?? this.selectedTextColorStrategy,
      inheritDefaultTextStyle: inheritDefaultTextStyle ?? this.inheritDefaultTextStyle,
      rules: [
        ...addRulesBefore,
        ...(rules ?? this.rules),
        ...addRulesAfter,
      ],
    );
  }
}

/// Default [SelectedTextColorStrategy], which retains the original text color,
/// regardless of selection color.
Color defaultSelectedTextColorStrategy({
  required Color originalTextColor,
  required Color selectionHighlightColor,
}) {
  return originalTextColor;
}

/// Returns the [Color] that should be used for selected text, possibly based
/// on the [originalTextColor].
typedef SelectedTextColorStrategy = Color Function({
  required Color originalTextColor,
  required Color selectionHighlightColor,
});

/// Adjusts the given [existingStyle] based on the given [attributions].
typedef AttributionStyleAdjuster = TextStyle Function(Set<Attribution> attributions, TextStyle existingStyle);

/// A single style rule within a [Stylesheet].
///
/// A style rule combines a [selector], which identifies desired blocks within
/// a document, and a [styler], which generates style metadata for those blocks.
///
/// There is no explicit contract for the style metadata. Different blocks might
/// expect different styles. For example, a paragraph might understand text styles,
/// but an image wouldn't. The style system ignores any style metadata that a
/// given block doesn't understand.
///
/// When several rules match the same block, they're applied in [Stylesheet.rules]
/// order, and a later rule's value for a key replaces an earlier one's, except that a
/// [TextStyle] is merged into the earlier one, and a `CascadingPadding` is applied
/// on top of it. A `null` value means that the rule has no opinion about that
/// key, so it leaves any earlier value in place.
class StyleRule {
  /// Creates a rule whose styles are generated from both the [Document] and [DocumentNode].
  ///
  /// Prefer [StyleRule.styles] or [StyleRule.forNode] so incremental presenters can
  /// rely solely on [selector] for cross-node invalidation without falling back to
  /// document-wide restyling.
  const StyleRule(this.selector, Styler styler)
      : _documentStyler = styler,
        _nodeStyler = null,
        _staticStyles = null;

  /// Creates a rule that applies a static map of [styles] to every block matching
  /// [selector].
  ///
  /// Because this rule never reads other nodes from the document, incremental
  /// presenters can restrict invalidation strictly to nodes affected by [selector].
  const StyleRule.styles(this.selector, Map<String, dynamic> styles)
      : _staticStyles = styles,
        _nodeStyler = null,
        _documentStyler = null;

  /// Creates a rule that computes styles for a single matching [DocumentNode]
  /// without reading other nodes in the document.
  ///
  /// Because cross-node dependencies live exclusively in [selector], incremental
  /// presenters can restrict invalidation strictly to nodes affected by [selector].
  const StyleRule.forNode(this.selector, NodeStyler styler)
      : _nodeStyler = styler,
        _staticStyles = null,
        _documentStyler = null;

  /// Selector that identifies document blocks that this rule should apply to.
  final BlockSelector selector;

  final Styler? _documentStyler;
  final NodeStyler? _nodeStyler;
  final Map<String, dynamic>? _staticStyles;

  /// Returns `true` if this rule's styler receives the whole [Document] and may
  /// read arbitrary other nodes beyond what [selector] declares.
  bool get hasDocumentDependency => _documentStyler != null;

  /// Styles the blocks that this rule applies to.
  ///
  /// Callers invoking [styler] directly should verify `selector.matches(document, node)`
  /// first, or call [resolveStylesIfMatched] instead.
  Styler get styler => _documentStyler ?? _resolveStyles;

  /// Returns this rule's styles for [node] within [document] if [selector] matches
  /// [node], or `null` if this rule does not apply to [node].
  Map<String, dynamic>? resolveStylesIfMatched(Document document, DocumentNode node) {
    if (!selector.matches(document, node)) {
      return null;
    }
    return _resolveStyles(document, node);
  }

  Map<String, dynamic> _resolveStyles(Document document, DocumentNode node) {
    if (_staticStyles != null) {
      return _staticStyles;
    }
    if (_nodeStyler != null) {
      return _nodeStyler(node);
    }
    return _documentStyler!(document, node);
  }
}

/// Generates style metadata for the given [DocumentNode] within the [Document].
///
/// See [Styles] for the list of available keys.
typedef Styler = Map<String, dynamic> Function(Document, DocumentNode);

/// Generates style metadata for a single [DocumentNode] without reading other
/// nodes in the document.
///
/// See [Styles] for the list of available keys.
typedef NodeStyler = Map<String, dynamic> Function(DocumentNode node);

/// Selects blocks in a document that matches a given rule.
class BlockSelector {
  static const all = BlockSelector._();

  const BlockSelector(this._blockType)
      : _precedingBlockType = null,
        _followingBlockType = null,
        _indexMatcher = null;

  const BlockSelector._({
    this._blockType,
    this._precedingBlockType,
    this._followingBlockType,
    this._indexMatcher,
  });

  /// The desired type of block, or `null` to match any block.
  final String? _blockType;

  /// Type of block that appears immediately before the desired block.
  final String? _precedingBlockType;

  /// Returns a modified version of this selector that only selects blocks
  /// that appear immediately after the given [_blockType].
  BlockSelector after(String precedingBlockType) => BlockSelector._(
        blockType: _blockType,
        precedingBlockType: precedingBlockType,
        followingBlockType: _followingBlockType,
        indexMatcher: _indexMatcher,
      );

  /// Type of block that appears immediately after the desired block.
  final String? _followingBlockType;

  /// Returns a modified version of this selector that only selects blocks
  /// that appear immediately before the given [_blockType].
  BlockSelector before(String followingBlockType) => BlockSelector._(
        blockType: _blockType,
        precedingBlockType: _precedingBlockType,
        followingBlockType: followingBlockType,
        indexMatcher: _indexMatcher,
      );

  final _BlockMatcher? _indexMatcher;

  BlockSelector first() => BlockSelector._(
        blockType: _blockType,
        precedingBlockType: _precedingBlockType,
        followingBlockType: _followingBlockType,
        indexMatcher: const _FirstBlockMatcher(),
      );

  BlockSelector last() => BlockSelector._(
        blockType: _blockType,
        precedingBlockType: _precedingBlockType,
        followingBlockType: _followingBlockType,
        indexMatcher: const _LastBlockMatcher(),
      );

  BlockSelector atIndex(int index) => BlockSelector._(
        blockType: _blockType,
        precedingBlockType: _precedingBlockType,
        followingBlockType: _followingBlockType,
        indexMatcher: _IndexBlockMatcher(index),
      );

  /// Returns `true` if this selector matches the block for the given [node], or
  /// `false`, otherwise.
  bool matches(Document document, DocumentNode node) {
    if (_blockType != null && node.blockType != _blockType) {
      return false;
    }

    if (_indexMatcher != null && !_indexMatcher.matches(document, node)) {
      return false;
    }

    if (_precedingBlockType != null) {
      final nodeBefore = document.getNodeBeforeById(node.id);
      if (nodeBefore == null || nodeBefore.blockType != _precedingBlockType) {
        return false;
      }
    }

    if (_followingBlockType != null) {
      final nodeAfter = document.getNodeAfterById(node.id);
      if (nodeAfter == null || nodeAfter.blockType != _followingBlockType) {
        return false;
      }
    }

    return true;
  }

  /// Returns the [InvalidationScope] describing any additional nodes in
  /// [document] whose match status for this selector may have changed due to
  /// [changeLog].
  ///
  /// Nodes that were directly inserted or modified in [changeLog] are assumed to
  /// already be invalidated by the caller and do not need to be repeated here.
  ///
  /// Returns [FullDocumentInvalidation] if [changeLog] lacked information
  /// required to narrow the scope (such as a [NodeRemovedEvent] without a
  /// `removalIndex`).
  InvalidationScope findAffectedNodes(
    Document document,
    DocumentChangeLog changeLog,
  ) {
    if (_indexMatcher == null && _precedingBlockType == null && _followingBlockType == null) {
      return const InvalidationScope.none();
    }

    final affectedNodeIds = <String>{};

    if (_indexMatcher != null) {
      switch (_indexMatcher.findAffectedNodes(document, changeLog)) {
        case NoInvalidation():
          break;
        case FullDocumentInvalidation():
          return const InvalidationScope.all();
        case PartialDocumentInvalidation(:final nodeIds):
          for (final nodeId in nodeIds) {
            _addNodeIdIfMatchingBlockType(document, nodeId, affectedNodeIds);
          }
      }
    }

    if (_precedingBlockType == null && _followingBlockType == null) {
      return affectedNodeIds.isEmpty ? const InvalidationScope.none() : InvalidationScope.nodes(affectedNodeIds);
    }

    for (var changeIndex = 0; changeIndex < changeLog.changes.length; changeIndex += 1) {
      final change = changeLog.changes[changeIndex];
      if (change is NodeInsertedEvent) {
        if (_precedingBlockType != null) {
          _addNodeIfMatchingBlockType(document.getNodeAfterById(change.nodeId), affectedNodeIds);
        }
        if (_followingBlockType != null) {
          _addNodeIfMatchingBlockType(document.getNodeBeforeById(change.nodeId), affectedNodeIds);
        }
      } else if (change is NodeRemovedEvent) {
        final removalIndex = change.removalIndex;
        if (removalIndex == null) {
          return const InvalidationScope.all();
        }
        if (_precedingBlockType != null) {
          final projectedAfter = changeLog.projectIndexToCurrentDocument(
            removalIndex,
            afterChangeIndex: changeIndex,
          );
          if (projectedAfter == null) {
            return const InvalidationScope.all();
          }
          if (projectedAfter >= 0) {
            _addNodeIfMatchingBlockType(document.getNodeAt(projectedAfter), affectedNodeIds);
          }
        }
        if (_followingBlockType != null) {
          final projectedBefore = changeLog.projectIndexToCurrentDocument(
            removalIndex - 1,
            afterChangeIndex: changeIndex,
          );
          if (projectedBefore == null) {
            return const InvalidationScope.all();
          }
          if (projectedBefore >= 0) {
            _addNodeIfMatchingBlockType(document.getNodeAt(projectedBefore), affectedNodeIds);
          }
        }
      } else if (change is NodeMovedEvent) {
        _addNodeIdIfMatchingBlockType(document, change.nodeId, affectedNodeIds);
        if (_precedingBlockType != null) {
          _addNodeIfMatchingBlockType(document.getNodeAfterById(change.nodeId), affectedNodeIds);
          _addNodeIfMatchingBlockType(document.getNodeAt(change.from), affectedNodeIds);
          _addNodeIfMatchingBlockType(document.getNodeAt(change.from + 1), affectedNodeIds);
        }
        if (_followingBlockType != null) {
          _addNodeIfMatchingBlockType(document.getNodeBeforeById(change.nodeId), affectedNodeIds);
          _addNodeIfMatchingBlockType(document.getNodeAt(change.from - 1), affectedNodeIds);
          _addNodeIfMatchingBlockType(document.getNodeAt(change.from), affectedNodeIds);
        }
      } else if (change is NodeChangeEvent) {
        final currentNode = document.getNodeById(change.nodeId);
        final previousNode = change.previousNode;
        if (previousNode == null) {
          if (_precedingBlockType != null) {
            _addNodeIfMatchingBlockType(document.getNodeAfterById(change.nodeId), affectedNodeIds);
          }
          if (_followingBlockType != null) {
            _addNodeIfMatchingBlockType(document.getNodeBeforeById(change.nodeId), affectedNodeIds);
          }
          continue;
        }

        final previousBlockType = previousNode.blockType;
        final currentBlockType = currentNode?.blockType;

        if (previousBlockType == currentBlockType) {
          continue;
        }

        if (_precedingBlockType != null &&
            (previousBlockType == _precedingBlockType || currentBlockType == _precedingBlockType)) {
          _addNodeIfMatchingBlockType(document.getNodeAfterById(change.nodeId), affectedNodeIds);
        }
        if (_followingBlockType != null &&
            (previousBlockType == _followingBlockType || currentBlockType == _followingBlockType)) {
          _addNodeIfMatchingBlockType(document.getNodeBeforeById(change.nodeId), affectedNodeIds);
        }
      }
    }

    return affectedNodeIds.isEmpty ? const InvalidationScope.none() : InvalidationScope.nodes(affectedNodeIds);
  }

  void _addNodeIfMatchingBlockType(DocumentNode? candidate, Set<String> affectedNodeIds) {
    if (candidate == null) {
      return;
    }
    if (_blockType != null && candidate.blockType != _blockType) {
      return;
    }
    affectedNodeIds.add(candidate.id);
  }

  void _addNodeIdIfMatchingBlockType(Document document, String? candidateId, Set<String> affectedNodeIds) {
    if (candidateId == null) {
      return;
    }
    _addNodeIfMatchingBlockType(document.getNodeById(candidateId), affectedNodeIds);
  }

  @override
  String toString() =>
      "${_precedingBlockType != null ? "$_precedingBlockType + " : ""}[$_blockType]${_followingBlockType != null ? " + $_followingBlockType" : ""}";
}

abstract class _BlockMatcher {
  bool matches(Document document, DocumentNode node);

  InvalidationScope findAffectedNodes(
    Document document,
    DocumentChangeLog changeLog,
  );
}

class _FirstBlockMatcher implements _BlockMatcher {
  const _FirstBlockMatcher();

  @override
  bool matches(Document document, DocumentNode node) {
    return document.getNodeById(node.id) == document.firstOrNull;
  }

  @override
  InvalidationScope findAffectedNodes(
    Document document,
    DocumentChangeLog changeLog,
  ) {
    final affectedNodeIds = <String>{};

    for (final change in changeLog.changes) {
      if (change is NodeInsertedEvent && change.insertionIndex == 0) {
        affectedNodeIds
          ..addIfNotNull(document.firstOrNull?.id)
          ..addIfNotNull(document.getNodeAfterById(change.nodeId)?.id);
      } else if (change is NodeRemovedEvent) {
        if (change.removalIndex == null) {
          return const InvalidationScope.all();
        }
        if (change.removalIndex == 0) {
          affectedNodeIds.addIfNotNull(document.firstOrNull?.id);
        }
      } else if (change is NodeMovedEvent && (change.from == 0 || change.to == 0)) {
        affectedNodeIds
          ..add(change.nodeId)
          ..addIfNotNull(document.firstOrNull?.id);
      }
    }

    return affectedNodeIds.isEmpty ? const InvalidationScope.none() : InvalidationScope.nodes(affectedNodeIds);
  }
}

class _LastBlockMatcher implements _BlockMatcher {
  const _LastBlockMatcher();

  @override
  bool matches(Document document, DocumentNode node) {
    return document.getNodeById(node.id) == document.lastOrNull;
  }

  @override
  InvalidationScope findAffectedNodes(
    Document document,
    DocumentChangeLog changeLog,
  ) {
    final affectedNodeIds = <String>{};

    var runningCount = changeLog.previousNodeCount(document.nodeCount);
    for (final change in changeLog.changes) {
      if (change is NodeInsertedEvent) {
        if (change.insertionIndex >= runningCount) {
          affectedNodeIds
            ..addIfNotNull(document.lastOrNull?.id)
            ..addIfNotNull(document.getNodeBeforeById(change.nodeId)?.id);
        }
        runningCount += 1;
      } else if (change is NodeRemovedEvent) {
        final removalIndex = change.removalIndex;
        if (removalIndex == null) {
          return const InvalidationScope.all();
        }
        if (removalIndex == runningCount - 1) {
          affectedNodeIds.addIfNotNull(document.lastOrNull?.id);
        }
        runningCount -= 1;
      } else if (change is NodeMovedEvent) {
        if (change.from == runningCount - 1 || change.to == runningCount - 1) {
          affectedNodeIds
            ..add(change.nodeId)
            ..addIfNotNull(document.lastOrNull?.id);
        }
      }
    }

    return affectedNodeIds.isEmpty ? const InvalidationScope.none() : InvalidationScope.nodes(affectedNodeIds);
  }
}

class _IndexBlockMatcher implements _BlockMatcher {
  const _IndexBlockMatcher(this._index);

  final int _index;

  @override
  bool matches(Document document, DocumentNode node) {
    return document.getNodeIndexById(node.id) == _index;
  }

  @override
  InvalidationScope findAffectedNodes(
    Document document,
    DocumentChangeLog changeLog,
  ) {
    final affectedNodeIds = <String>{};

    final previousCount = changeLog.previousNodeCount(document.nodeCount);
    final initialTrackedIndex = _index < previousCount ? _index : null;
    var trackedOldIndex = initialTrackedIndex;
    var indexAffected = false;

    var step = 0;
    while (step < changeLog.changes.length) {
      final change = changeLog.changes[step];
      if (change is NodeInsertedEvent) {
        if (trackedOldIndex != null && change.insertionIndex <= trackedOldIndex) {
          trackedOldIndex += 1;
        } else if (trackedOldIndex == null && change.insertionIndex <= _index) {
          indexAffected = true;
        }
        step += 1;
      } else if (change is NodeRemovedEvent) {
        final removalIndex = change.removalIndex;
        if (removalIndex == null) {
          return const InvalidationScope.all();
        }
        if (trackedOldIndex != null) {
          if (removalIndex == trackedOldIndex) {
            trackedOldIndex = null;
            indexAffected = true;
          } else if (removalIndex < trackedOldIndex) {
            trackedOldIndex -= 1;
          }
        }
        step += 1;
      } else if (change is NodeMovedEvent) {
        final batchStart = step;
        while (step < changeLog.changes.length && changeLog.changes[step] is NodeMovedEvent) {
          step += 1;
        }
        final batchLength = step - batchStart;

        int? mappedDestination;
        for (var moveIndex = batchStart; moveIndex < step; moveIndex += 1) {
          final move = changeLog.changes[moveIndex] as NodeMovedEvent;
          if (move.from == _index || move.to == _index) {
            affectedNodeIds.add(move.nodeId);
            indexAffected = true;
          }
          if (trackedOldIndex != null && move.from == trackedOldIndex) {
            mappedDestination = move.to;
          }
        }

        if (mappedDestination != null) {
          trackedOldIndex = mappedDestination;
        } else if (batchLength == 1 && trackedOldIndex != null) {
          final singleMove = changeLog.changes[batchStart] as NodeMovedEvent;
          if (singleMove.from < trackedOldIndex && trackedOldIndex <= singleMove.to) {
            trackedOldIndex -= 1;
          } else if (singleMove.to <= trackedOldIndex && trackedOldIndex < singleMove.from) {
            trackedOldIndex += 1;
          }
        }
      } else {
        step += 1;
      }
    }

    if (indexAffected || trackedOldIndex != initialTrackedIndex) {
      affectedNodeIds.addIfNotNull(document.getNodeAt(_index)?.id);
      if (trackedOldIndex != null) {
        affectedNodeIds.addIfNotNull(document.getNodeAt(trackedOldIndex)?.id);
      }
    }

    return affectedNodeIds.isEmpty ? const InvalidationScope.none() : InvalidationScope.nodes(affectedNodeIds);
  }
}

/// Padding that accepts null padding values for desired sides, so that this
/// [CascadingPadding] can combine with other [CascadingPadding]s to produce
/// an overall padding configuration.
@immutable
class CascadingPadding {
  /// Padding where all four sides have the given [padding].
  const CascadingPadding.all(double padding)
      : left = padding,
        right = padding,
        top = padding,
        bottom = padding;

  /// Padding where the left/right sides have [horizontal] padding, and
  /// top/bottom sides have [vertical] padding.
  const CascadingPadding.symmetric({
    double? horizontal,
    double? vertical,
  })  : left = horizontal,
        right = horizontal,
        top = vertical,
        bottom = vertical;

  /// Padding with the given [left], [right], [top], and [bottom] padding values.
  const CascadingPadding.only({
    this.left,
    this.right,
    this.top,
    this.bottom,
  });

  final double? left;
  final double? right;
  final double? top;
  final double? bottom;

  CascadingPadding applyOnTopOf(CascadingPadding other) => CascadingPadding.only(
        left: left ?? other.left,
        right: right ?? other.right,
        top: top ?? other.top,
        bottom: bottom ?? other.bottom,
      );

  EdgeInsets toEdgeInsets() => EdgeInsets.only(
        left: left ?? 0.0,
        right: right ?? 0.0,
        top: top ?? 0.0,
        bottom: bottom ?? 0.0,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CascadingPadding &&
          runtimeType == other.runtimeType &&
          left == other.left &&
          right == other.right &&
          top == other.top &&
          bottom == other.bottom;

  @override
  int get hashCode => left.hashCode ^ right.hashCode ^ top.hashCode ^ bottom.hashCode;
}

/// Styles applied to the user's selection, e.g., selected text.
@immutable
class SelectionStyles {
  const SelectionStyles({
    required this.selectionColor,
    this.highlightEmptyTextBlocks = true,
  });

  /// The color of selection rectangles.
  final Color selectionColor;

  /// Whether to show a small highlight at the beginning of an
  /// empty block of text, when the user selects multiple blocks.
  final bool highlightEmptyTextBlocks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SelectionStyles &&
          runtimeType == other.runtimeType &&
          selectionColor == other.selectionColor &&
          highlightEmptyTextBlocks == other.highlightEmptyTextBlocks;

  @override
  int get hashCode => selectionColor.hashCode ^ highlightEmptyTextBlocks.hashCode;
}

/// The keys to the style metadata used by a [StyleRule].
class Styles {
  /// Applies a [TextStyle] to the content.
  static const textStyle = "textStyle";

  /// Applies a [CascadingPadding] around the content.
  static const padding = "padding";

  /// Applies an opacity to an entire node.
  static const opacity = "opacity";

  /// Key to a `double` that defines the maximum width of the node.
  static const maxWidth = "maxWidth";

  /// Applies a background [Color] to a blockquote.
  static const backgroundColor = "backgroundColor";

  /// Applies a [BorderRadius] to a blockquote.
  static const borderRadius = "borderRadius";

  /// Applies a [TextAlign] to a text component.
  static const textAlign = "textAlign";

  /// Applies a max line count to a text component, or no limit if `null`.
  static const maxLines = "maxLines";

  /// Applies a text overflow effect to a text component, e.g., clip, ellipsis, fade, show.
  static const overflow = "overflow";

  /// Defines the visual style for all custom underlines rendered by all
  /// text that matches the style rule selector.
  ///
  /// The value should be a [CustomUnderlineStyles].
  static const customUnderlineStyles = "customUnderlineStyles";

  /// Applies an [UnderlineStyle] to the composing region, e.g., the word
  /// the user is currently editing on mobile.
  static const composingRegionUnderlineStyle = "composingRegionUnderlineStyle";

  /// Whether to show an underline beneath the text that is currently in
  /// the composing region.
  ///
  /// It's common for Android to show an underline beneath the composing region.
  /// Showing an underline may not be expected on desktop. With this property app
  /// developers can make that choice for themselves.
  static const showComposingRegionUnderline = "showComposingRegionUnderline";

  /// Applies an [UnderlineStyle] to all spelling errors in a text node.
  static const spellingErrorUnderlineStyle = "spellingErrorUnderlineStyle";

  /// Applies an [UnderlineStyle] to all grammar errors in a text node.
  static const grammarErrorUnderlineStyle = "grammarErrorUnderlineStyle";

  /// Applies a [AttributionStyleAdjuster] to a text node.
  static const inlineTextStyler = "inlineTextStyler";

  /// Applies a [InlineWidgetBuilderChain] to text-based components.
  static const inlineWidgetBuilders = "inlineWidgetBuilders";

  /// Applies a [Color] to the dot of an unordered list item.
  static const dotColor = "dotColor";

  /// Applies a [BoxShape] to the dot of an unordered list item.
  static const dotShape = "dotShape";

  /// Applies a [Size] to the dot of an unordered list item.
  ///
  /// This is a [Size] instead of a radius because the dot can be rendered
  /// as a rectangle.
  static const dotSize = "dotSize";

  /// Applies a [OrderedListNumeralStyle] to an ordered list item.
  static const listNumeralStyle = "listNumeralStyle";
}

/// Describes which document nodes must be invalidated in response to a document change.
@immutable
sealed class InvalidationScope {
  /// No additional nodes need invalidation beyond those directly changed in
  /// the [DocumentChangeLog].
  const factory InvalidationScope.none() = NoInvalidation;

  /// Only the specified [nodeIds] need invalidation.
  const factory InvalidationScope.nodes(Set<String> nodeIds) = PartialDocumentInvalidation;

  /// Every node in the document must be invalidated.
  const factory InvalidationScope.all() = FullDocumentInvalidation;

  const InvalidationScope._();
}

/// An [InvalidationScope] indicating that no additional nodes were invalidated.
final class NoInvalidation extends InvalidationScope {
  const NoInvalidation() : super._();

  @override
  bool operator ==(Object other) => identical(this, other) || other is NoInvalidation;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => "NoInvalidation()";
}

/// An [InvalidationScope] indicating that a specific subset of [nodeIds] were invalidated.
final class PartialDocumentInvalidation extends InvalidationScope {
  const PartialDocumentInvalidation(this.nodeIds) : super._();

  /// The IDs of the specific document nodes that need invalidation.
  final Set<String> nodeIds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartialDocumentInvalidation && const SetEquality<String>().equals(nodeIds, other.nodeIds);

  @override
  int get hashCode => const SetEquality<String>().hash(nodeIds);

  @override
  String toString() => "PartialDocumentInvalidation($nodeIds)";
}

/// An [InvalidationScope] indicating that every node in the document must be invalidated.
final class FullDocumentInvalidation extends InvalidationScope {
  const FullDocumentInvalidation() : super._();

  @override
  bool operator ==(Object other) => identical(this, other) || other is FullDocumentInvalidation;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => "FullDocumentInvalidation()";
}

extension on DocumentNode {
  String? get blockType => (getMetadataValue(NodeMetadata.blockType) as NamedAttribution?)?.name;
}

extension on Set<String> {
  void addIfNotNull(String? value) {
    if (value != null) {
      add(value);
    }
  }
}
