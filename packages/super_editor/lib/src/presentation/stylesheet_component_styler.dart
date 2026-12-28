import "package:attributed_text/attributed_text.dart";
import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/styles.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/presentation/component_styler.dart";
import "package:super_editor/src/presentation/invalidation.dart";

/// A [ComponentStyler] that compiles a [Stylesheet] into an indexed lookup
/// structure and incrementally applies matching rules only to dirty nodes.
///
/// When all rules in [stylesheet] are defined with [StyleRule.styles] or
/// [StyleRule.forNode], cross-node invalidation (`.after`, `.before`, `.first`,
/// `.last`, `.atIndex`) is computed statically in O(dirty) time. If any rule
/// uses the legacy `StyleRule(selector, (document, node) => ...)` constructor,
/// [computeInvalidation] conservatively falls back to [InvalidationScope.all]
/// so behavior remains identical to [SingleColumnStylesheetStyler].
class StylesheetComponentStyler extends ComponentStyler {
  StylesheetComponentStyler({
    required Stylesheet stylesheet,
    this._defaultTextStyle,
  })  : _stylesheet = stylesheet,
        _index = _StylesheetIndex.compile(stylesheet);

  Stylesheet _stylesheet;
  _StylesheetIndex _index;

  /// Returns the currently active [Stylesheet].
  Stylesheet get stylesheet => _stylesheet;

  /// Replaces the active [Stylesheet], recompiling the rule index and marking
  /// all nodes dirty if [newStylesheet] differs from the current one.
  set stylesheet(Stylesheet newStylesheet) {
    if (newStylesheet == _stylesheet) {
      return;
    }

    _stylesheet = newStylesheet;
    _index = _StylesheetIndex.compile(newStylesheet);
    markAllDirty();
  }

  TextStyle? _defaultTextStyle;

  /// The enclosing Flutter `DefaultTextStyle`, used when
  /// [Stylesheet.inheritDefaultTextStyle] is `true`.
  set defaultTextStyle(TextStyle? newDefaultTextStyle) {
    if (newDefaultTextStyle == _defaultTextStyle) {
      return;
    }

    _defaultTextStyle = newDefaultTextStyle;
    if (_stylesheet.inheritDefaultTextStyle) {
      markAllDirty();
    }
  }

  @override
  EdgeInsetsGeometry resolveDocumentPadding(
    Document document,
    EdgeInsetsGeometry currentPadding,
  ) {
    return _stylesheet.documentPadding ?? currentPadding;
  }

  @override
  InvalidationScope computeInvalidation(
    Document document,
    DocumentChangeContext changeContext,
  ) {
    if (_index.hasDocumentDependentRule) {
      return const InvalidationScope.all();
    }

    final dirtyIds = <String>{};

    void addIfPresent(String? nodeId) {
      if (nodeId != null && document.getNodeById(nodeId) != null) {
        dirtyIds.add(nodeId);
      }
    }

    // 1. Positional selectors: .first(), .last(), .atIndex(k).
    if (_index.hasFirstRule) {
      final previousFirst = changeContext.previousFirstNodeId;
      final currentFirst = document.firstOrNull?.id;
      if (previousFirst != currentFirst) {
        addIfPresent(previousFirst);
        addIfPresent(currentFirst);
      }
    }

    if (_index.hasLastRule) {
      final previousLast = changeContext.previousLastNodeId;
      final currentLast = document.lastOrNull?.id;
      if (previousLast != currentLast) {
        addIfPresent(previousLast);
        addIfPresent(currentLast);
      }
    }

    for (final index in _index.indexedRulePositions) {
      final previousAtIndex = changeContext.previousNodeIdAt(index);
      final currentAtIndex = document.getNodeAt(index)?.id;
      if (previousAtIndex != currentAtIndex) {
        addIfPresent(previousAtIndex);
        addIfPresent(currentAtIndex);
      }
    }

    // 2. Sibling selectors: .after(...) and .before(...).
    final hasAfterRules = _index.afterBlockTypes.isNotEmpty;
    final hasBeforeRules = _index.beforeBlockTypes.isNotEmpty;

    if (hasAfterRules || hasBeforeRules) {
      for (final change in changeContext.changeLog.changes) {
        if (change is NodeInsertedEvent) {
          if (hasAfterRules) {
            addIfPresent(document.getNodeAfterById(change.nodeId)?.id);
          }
          if (hasBeforeRules) {
            addIfPresent(document.getNodeBeforeById(change.nodeId)?.id);
          }
        } else if (change is NodeRemovedEvent) {
          if (hasAfterRules) {
            addIfPresent(changeContext.previousNodeAfter(change.nodeId));
          }
          if (hasBeforeRules) {
            addIfPresent(changeContext.previousNodeBefore(change.nodeId));
          }
        } else if (change is NodeMovedEvent) {
          addIfPresent(change.nodeId);
          if (hasAfterRules) {
            addIfPresent(changeContext.previousNodeAfter(change.nodeId));
            addIfPresent(document.getNodeAfterById(change.nodeId)?.id);
          }
          if (hasBeforeRules) {
            addIfPresent(changeContext.previousNodeBefore(change.nodeId));
            addIfPresent(document.getNodeBeforeById(change.nodeId)?.id);
          }
        } else if (change is NodeChangeEvent) {
          final currentNode = document.getNodeById(change.nodeId);
          final previousBlockType = changeContext.previousBlockTypeByNodeId[change.nodeId];
          final currentBlockType = _blockTypeOf(currentNode);

          if (previousBlockType == currentBlockType) {
            continue;
          }

          if (hasAfterRules &&
              (_index.afterBlockTypes.contains(previousBlockType) ||
                  _index.afterBlockTypes.contains(currentBlockType))) {
            addIfPresent(document.getNodeAfterById(change.nodeId)?.id);
          }
          if (hasBeforeRules &&
              (_index.beforeBlockTypes.contains(previousBlockType) ||
                  _index.beforeBlockTypes.contains(currentBlockType))) {
            addIfPresent(document.getNodeBeforeById(change.nodeId)?.id);
          }
        }
      }
    }

    if (dirtyIds.isEmpty) {
      return const InvalidationScope.none();
    }
    return InvalidationScope.nodes(dirtyIds);
  }

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    final aggregateStyles = <String, dynamic>{
      Styles.inlineTextStyler: _stylesheet.inlineTextStyler,
      Styles.inlineWidgetBuilders: _stylesheet.inlineWidgetBuilders,
    };

    if (_stylesheet.inheritDefaultTextStyle && _defaultTextStyle != null) {
      aggregateStyles[Styles.textStyle] = _defaultTextStyle;
    }

    final universal = _index.universalRules;
    final blockType = _blockTypeOf(node);
    final specific = blockType != null ? (_index.rulesByBlockType[blockType] ?? const <_IndexedStyleRule>[]) : const <_IndexedStyleRule>[];

    // Two-pointer merge preserves exact Stylesheet.rules priority order while
    // skipping rules targeted at unrelated block types.
    var u = 0;
    var s = 0;
    while (u < universal.length || s < specific.length) {
      final _IndexedStyleRule candidate;
      if (s >= specific.length || (u < universal.length && universal[u].order < specific[s].order)) {
        candidate = universal[u];
        u += 1;
      } else {
        candidate = specific[s];
        s += 1;
      }

      if (candidate.rule.selector.matches(document, node)) {
        _mergeStyles(
          existingStyles: aggregateStyles,
          newStyles: candidate.rule.resolveStyles(document, node),
        );
      }
    }

    return viewModel.copy()..applyStyles(aggregateStyles);
  }

  String? _blockTypeOf(DocumentNode? node) {
    return (node?.getMetadataValue(NodeMetadata.blockType) as NamedAttribution?)?.name;
  }

  void _mergeStyles({
    required Map<String, dynamic> existingStyles,
    required Map<String, dynamic> newStyles,
  }) {
    for (final entry in newStyles.entries) {
      if (entry.value == null) {
        continue;
      }

      if (existingStyles.containsKey(entry.key)) {
        final oldValue = existingStyles[entry.key];
        final newValue = entry.value;

        if (oldValue is TextStyle && newValue is TextStyle) {
          existingStyles[entry.key] = oldValue.merge(newValue);
        } else if (oldValue is CascadingPadding && newValue is CascadingPadding) {
          existingStyles[entry.key] = newValue.applyOnTopOf(oldValue);
        } else {
          existingStyles[entry.key] = newValue;
        }
      } else {
        existingStyles[entry.key] = entry.value;
      }
    }
  }
}

class _IndexedStyleRule {
  const _IndexedStyleRule({
    required this.order,
    required this.rule,
  });

  final int order;
  final StyleRule rule;
}

class _StylesheetIndex {
  factory _StylesheetIndex.compile(Stylesheet stylesheet) {
    final universalRules = <_IndexedStyleRule>[];
    final rulesByBlockType = <String, List<_IndexedStyleRule>>{};
    var hasDocumentDependentRule = false;
    final afterBlockTypes = <String>{};
    final beforeBlockTypes = <String>{};
    var hasFirstRule = false;
    var hasLastRule = false;
    final indexedRulePositions = <int>{};

    for (var i = 0; i < stylesheet.rules.length; i += 1) {
      final rule = stylesheet.rules[i];
      final selector = rule.selector;
      final indexed = _IndexedStyleRule(order: i, rule: rule);

      if (rule.hasDocumentDependency) {
        hasDocumentDependentRule = true;
      }

      final blockType = selector.blockType;
      if (blockType == null) {
        universalRules.add(indexed);
      } else {
        rulesByBlockType.putIfAbsent(blockType, () => <_IndexedStyleRule>[]).add(indexed);
      }

      final preceding = selector.precedingBlockType;
      if (preceding != null) {
        afterBlockTypes.add(preceding);
      }

      final following = selector.followingBlockType;
      if (following != null) {
        beforeBlockTypes.add(following);
      }

      if (selector.matchesFirst) {
        hasFirstRule = true;
      }
      if (selector.matchesLast) {
        hasLastRule = true;
      }

      final matchedIndex = selector.matchedIndex;
      if (matchedIndex != null) {
        indexedRulePositions.add(matchedIndex);
      }
    }

    return _StylesheetIndex._(
      universalRules: universalRules,
      rulesByBlockType: rulesByBlockType,
      hasDocumentDependentRule: hasDocumentDependentRule,
      afterBlockTypes: afterBlockTypes,
      beforeBlockTypes: beforeBlockTypes,
      hasFirstRule: hasFirstRule,
      hasLastRule: hasLastRule,
      indexedRulePositions: indexedRulePositions,
    );
  }

  const _StylesheetIndex._({
    required this.universalRules,
    required this.rulesByBlockType,
    required this.hasDocumentDependentRule,
    required this.afterBlockTypes,
    required this.beforeBlockTypes,
    required this.hasFirstRule,
    required this.hasLastRule,
    required this.indexedRulePositions,
  });

  final List<_IndexedStyleRule> universalRules;
  final Map<String, List<_IndexedStyleRule>> rulesByBlockType;
  final bool hasDocumentDependentRule;
  final Set<String> afterBlockTypes;
  final Set<String> beforeBlockTypes;
  final bool hasFirstRule;
  final bool hasLastRule;
  final Set<int> indexedRulePositions;
}
