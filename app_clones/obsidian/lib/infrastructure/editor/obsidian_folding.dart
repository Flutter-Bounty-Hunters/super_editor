import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";

/// Computes node IDs hidden beneath any folded Heading (`H1`–`H6`) or parent list item (`ux_behaviors.md` §1.4).
Set<String> computeObsidianFoldedHiddenNodeIds(Document document, Set<String> foldedAnchorIds) {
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

    if (node is ObsidianFootnoteDefinitionNode) {
      activeFoldHeadingLevel = null;
      activeFoldListIndent = null;
      continue;
    }

    final headingLevel = obsidianHeadingLevelForNode(node);

    if (activeFoldHeadingLevel != null) {
      if (headingLevel != null && headingLevel <= activeFoldHeadingLevel) {
        activeFoldHeadingLevel = null;
      } else {
        hidden.add(node.id);
        continue;
      }
    }

    if (activeFoldListIndent != null) {
      final nodeIndent = _listOrTaskIndent(node);
      if (nodeIndent != null && nodeIndent > activeFoldListIndent) {
        hidden.add(node.id);
        continue;
      } else {
        activeFoldListIndent = null;
      }
    }

    if (!foldedAnchorIds.contains(node.id)) {
      continue;
    }
    if (headingLevel != null) {
      activeFoldHeadingLevel = headingLevel;
    } else {
      final indent = _listOrTaskIndent(node);
      if (indent != null) {
        activeFoldListIndent = indent;
      }
    }
  }

  return hidden;
}

int? _listOrTaskIndent(DocumentNode node) {
  if (node is ListItemNode) {
    return node.indent;
  }
  if (node is TaskNode) {
    return node.indent;
  }
  return null;
}

/// Returns `true` if [node] has subordinate content beneath it that can be folded.
bool obsidianNodeCanFold(Document document, DocumentNode node) {
  final idx = document.getNodeIndexById(node.id);
  if (idx < 0 || idx + 1 >= document.nodeCount) {
    return false;
  }

  final headingLevel = obsidianHeadingLevelForNode(node);
  if (headingLevel != null) {
    final next = document.getNodeAt(idx + 1);
    if (next == null || next is ObsidianFootnoteDefinitionNode) {
      return false;
    }
    final nextHeading = obsidianHeadingLevelForNode(next);
    return nextHeading == null || nextHeading > headingLevel;
  }

  final indent = _listOrTaskIndent(node);
  if (indent == null) {
    return false;
  }
  final next = document.getNodeAt(idx + 1);
  if (next == null) {
    return false;
  }
  final nextIndent = _listOrTaskIndent(next);
  return nextIndent != null && nextIndent > indent;
}

/// Returns all foldable anchor node IDs in [document] (for "Fold all headings and lists").
Set<String> allFoldableNodeIds(Document document) {
  final result = <String>{};
  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node != null && obsidianNodeCanFold(document, node)) {
      result.add(node.id);
    }
  }
  return result;
}

/// Placed FIRST in the component builder chain so folded nodes collapse to zero height
/// without mutating the underlying [Document].
class ObsidianFoldedNodeComponentBuilder implements ComponentBuilder {
  const ObsidianFoldedNodeComponentBuilder({
    required this.hiddenNodeIds,
  });

  final Set<String> hiddenNodeIds;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (!hiddenNodeIds.contains(node.id)) {
      return null;
    }
    return _ObsidianCollapsedNodeViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _ObsidianCollapsedNodeViewModel) {
      return null;
    }
    return BoxComponent(
      key: componentContext.componentKey,
      child: const SizedBox.shrink(),
    );
  }
}

class _ObsidianCollapsedNodeViewModel extends SingleColumnLayoutComponentViewModel {
  _ObsidianCollapsedNodeViewModel({
    required super.nodeId,
    super.createdAt,
  }) : super(padding: EdgeInsets.zero, maxWidth: double.infinity, opacity: 0.0);

  @override
  set padding(EdgeInsetsGeometry value) {
    super.padding = EdgeInsets.zero;
  }

  @override
  _ObsidianCollapsedNodeViewModel copy() => _ObsidianCollapsedNodeViewModel(
        nodeId: nodeId,
        createdAt: createdAt,
      );
}
