import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/editor/quill_editor_commands.dart";
import "package:super_editor/super_editor.dart";

/// Quill v2 list autofill reaction (`modules/keyboard.ts`):
/// Typing `- `, `* `, `1. `, `[] `, `[ ] `, or `[x] ` at the start of a plain
/// paragraph immediately strips the prefix and converts the line into the
/// matching list/checklist type. Ignored inside blockquotes and code blocks.
class QuillListAutofillReaction extends EditReaction {
  static final _orderedPrefix = RegExp(r"^1\.\s$");
  static final _bulletPrefix = RegExp(r"^[-*]\s$");
  static final _uncheckedPrefix = RegExp(r"^\[\s?\]\s$");
  static final _checkedPrefix = RegExp(r"^\[[xX]\]\s$");

  const QuillListAutofillReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }

    final didInsertSpace = changeList.any(
      (e) => e is DocumentEdit && e.change is TextInsertionEvent && (e.change as TextInsertionEvent).text.toPlainText().endsWith(" "),
    );
    if (!didInsertSpace) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is QuillCodeBlockLineNode) {
      return;
    }
    if (node.getMetadataValue("blockType") == blockquoteAttribution) {
      return;
    }
    final pos = selection.extent.nodePosition;
    if (pos is! TextNodePosition) {
      return;
    }

    final prefix = node.text.toPlainText().substring(0, pos.offset.clamp(0, node.text.length));
    DocumentNode? converted;
    final remaining = node.text.copyText(pos.offset);

    if (_orderedPrefix.hasMatch(prefix)) {
      converted = ListItemNode(
        id: node.id,
        itemType: ListItemType.ordered,
        text: remaining,
        metadata: node.copyMetadata(),
      );
    } else if (_bulletPrefix.hasMatch(prefix)) {
      converted = ListItemNode(
        id: node.id,
        itemType: ListItemType.unordered,
        text: remaining,
        metadata: node.copyMetadata(),
      );
    } else if (_uncheckedPrefix.hasMatch(prefix)) {
      converted = TaskNode(
        id: node.id,
        text: remaining,
        isComplete: false,
        metadata: node.copyMetadata(),
      );
    } else if (_checkedPrefix.hasMatch(prefix)) {
      converted = TaskNode(
        id: node.id,
        text: remaining,
        isComplete: true,
        metadata: node.copyMetadata(),
      );
    }

    if (converted == null) {
      return;
    }

    requestDispatcher.execute([
      _QuillConvertAutofillNodeCommand(
        nodeId: node.id,
        converted: converted,
      ),
    ]);
  }
}

class _QuillConvertAutofillNodeCommand extends QuillEditCommand {
  const _QuillConvertAutofillNodeCommand({
    required this.nodeId,
    required this.converted,
  });

  final String nodeId;
  final DocumentNode converted;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    document.replaceNodeById(nodeId, converted);
    final oldSelection = composer.selection;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
    );
    composer.setSelectionWithReason(newSelection, SelectionReason.contentChange);
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(nodeId)),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.placeCaret,
        reason: SelectionReason.contentChange,
      ),
    ]);
  }
}
