import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/styles.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/presentation/component_styler.dart";
import "package:super_editor/src/presentation/invalidation.dart";

/// A [ComponentStyler] that incrementally applies matching [Stylesheet] rules
/// only to dirty nodes.
///
/// When all rules in [stylesheet] are defined with [StyleRule.styles] or
/// [StyleRule.forNode], cross-node invalidation is delegated to each rule's
/// [BlockSelector.collectAffectedNodeIds]. If any rule uses the legacy
/// `StyleRule(selector, (document, node) => ...)` constructor,
/// [computeInvalidation] conservatively falls back to [InvalidationScope.all]
/// so behavior remains identical to [SingleColumnStylesheetStyler].
class StylesheetComponentStyler extends ComponentStyler {
  StylesheetComponentStyler({
    required Stylesheet stylesheet,
    this._defaultTextStyle,
  })  : _stylesheet = stylesheet,
        _hasDocumentDependentRule = stylesheet.rules.any((rule) => rule.hasDocumentDependency);

  Stylesheet _stylesheet;
  bool _hasDocumentDependentRule;

  /// Returns the currently active [Stylesheet].
  Stylesheet get stylesheet => _stylesheet;

  /// Replaces the active [Stylesheet] and marks all nodes dirty if
  /// [newStylesheet] differs from the current one.
  set stylesheet(Stylesheet newStylesheet) {
    if (newStylesheet == _stylesheet) {
      return;
    }

    _stylesheet = newStylesheet;
    _hasDocumentDependentRule = newStylesheet.rules.any((rule) => rule.hasDocumentDependency);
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
    DocumentChangeLog changeLog,
  ) {
    if (_hasDocumentDependentRule) {
      return const InvalidationScope.all();
    }

    final affectedNodeIds = <String>{};
    for (final rule in _stylesheet.rules) {
      final isIncremental = rule.selector.collectAffectedNodeIds(document, changeLog, affectedNodeIds);
      if (!isIncremental) {
        return const InvalidationScope.all();
      }
    }

    if (affectedNodeIds.isEmpty) {
      return const InvalidationScope.none();
    }
    return InvalidationScope.nodes(affectedNodeIds);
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

    for (final rule in _stylesheet.rules) {
      final ruleStyles = rule.resolveStylesIfMatched(document, node);
      if (ruleStyles != null) {
        _mergeStyles(
          existingStyles: aggregateStyles,
          newStyles: ruleStyles,
        );
      }
    }

    return viewModel.copy()..applyStyles(aggregateStyles);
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
