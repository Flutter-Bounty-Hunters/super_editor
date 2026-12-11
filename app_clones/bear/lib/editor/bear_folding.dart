import "package:bear/editor/bear_editor_commands.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:bear/theme/bear_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Computes the set of document node IDs that should be hidden because an ancestor
/// heading (H1–H6) or parent list item is currently folded (`S10`, `⌘'`).
Set<String> computeBearFoldedHiddenNodeIds(Document document, Set<String> foldedAnchorIds) {
  if (foldedAnchorIds.isEmpty) {
    return const {};
  }

  final hidden = <String>{};
  int? activeFoldHeadingLevel;
  int? activeFoldListIndent;

  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node == null) {
      continue;
    }

    final headingLevel = BearEditorCommands.headingLevelForNode(node);

    // Footnotes always remain visible at the bottom of the note.
    if (node is BearFootnoteDefinitionNode) {
      activeFoldHeadingLevel = null;
      activeFoldListIndent = null;
      continue;
    }

    // Check if an active heading fold ends at this heading.
    if (activeFoldHeadingLevel != null) {
      if (headingLevel != null && headingLevel <= activeFoldHeadingLevel) {
        activeFoldHeadingLevel = null;
      } else {
        hidden.add(node.id);
        continue;
      }
    }

    // Check if an active list-item fold ends here.
    if (activeFoldListIndent != null) {
      if (node is ListItemNode && node.indent > activeFoldListIndent) {
        hidden.add(node.id);
        continue;
      } else {
        activeFoldListIndent = null;
      }
    }

    // Start a new fold if this visible anchor is folded.
    if (!foldedAnchorIds.contains(node.id)) {
      continue;
    }
    if (headingLevel != null) {
      activeFoldHeadingLevel = headingLevel;
    } else if (node is ListItemNode) {
      activeFoldListIndent = node.indent;
    }
  }

  return hidden;
}

/// Returns `true` if [node] has at least one subordinate node that can be folded beneath it.
bool bearNodeCanFold(Document document, DocumentNode node) {
  final idx = document.getNodeIndexById(node.id);
  if (idx < 0 || idx + 1 >= document.nodeCount) {
    return false;
  }

  final headingLevel = BearEditorCommands.headingLevelForNode(node);
  if (headingLevel != null) {
    final next = document.getNodeAt(idx + 1);
    if (next == null || next is BearFootnoteDefinitionNode) {
      return false;
    }
    final nextHeading = BearEditorCommands.headingLevelForNode(next);
    return nextHeading == null || nextHeading > headingLevel;
  }

  if (node is ListItemNode) {
    final next = document.getNodeAt(idx + 1);
    return next is ListItemNode && next.indent > node.indent;
  }

  return false;
}

/// Finds the nearest foldable heading or list item at or above [nodeId] for `⌘'`.
String? findBearFoldTargetNodeId(Document document, String? nodeId) {
  if (nodeId == null) {
    return null;
  }
  final idx = document.getNodeIndexById(nodeId);
  if (idx < 0) {
    return null;
  }
  final current = document.getNodeAt(idx);
  if (current != null && bearNodeCanFold(document, current)) {
    return current.id;
  }
  // Walk upward to the enclosing section heading so ⌘' works from anywhere inside a section.
  for (var i = idx - 1; i >= 0; i--) {
    final candidate = document.getNodeAt(i);
    if (candidate != null &&
        BearEditorCommands.headingLevelForNode(candidate) != null &&
        bearNodeCanFold(document, candidate)) {
      return candidate.id;
    }
  }
  return null;
}

/// Placed FIRST in the Bear component builder chain so nodes inside folded sections
/// render as zero-height collapsed boxes without mutating the underlying [Document].
class BearFoldedNodeComponentBuilder implements ComponentBuilder {
  const BearFoldedNodeComponentBuilder({
    required this.hiddenNodeIds,
  });

  final Set<String> hiddenNodeIds;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (!hiddenNodeIds.contains(node.id)) {
      return null;
    }
    return _BearCollapsedNodeViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _BearCollapsedNodeViewModel) {
      return null;
    }
    return BoxComponent(
      key: componentContext.componentKey,
      child: const SizedBox.shrink(),
    );
  }
}

class _BearCollapsedNodeViewModel extends SingleColumnLayoutComponentViewModel {
  _BearCollapsedNodeViewModel({
    required super.nodeId,
    super.createdAt,
  }) : super(padding: EdgeInsets.zero, maxWidth: double.infinity, opacity: 0.0);

  @override
  set padding(EdgeInsetsGeometry value) {
    // Always keep collapsed nodes strictly zero-height regardless of stylesheet rules.
    super.padding = EdgeInsets.zero;
  }

  @override
  _BearCollapsedNodeViewModel copy() => _BearCollapsedNodeViewModel(
        nodeId: nodeId,
        createdAt: createdAt,
      );
}

/// Bear 3.0.7 muted rounded `···` pill shown beside a folded heading or list item (`S10`).
class BearFoldedEllipsisPill extends StatelessWidget {
  const BearFoldedEllipsisPill({
    super.key,
    required this.theme,
    required this.onUnfold,
  });

  final BearThemeData theme;
  final VoidCallback onUnfold;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Unfold section (⌘')",
      waitDuration: const Duration(milliseconds: 900),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onUnfold,
          child: Container(
            height: 18,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: theme.foldedEllipsisPillBackground,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 2.5),
                  Container(
                    width: 3.5,
                    height: 3.5,
                    decoration: BoxDecoration(
                      color: theme.secondaryText.withValues(alpha: 0.78),
                      shape: BoxShape.circle,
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
