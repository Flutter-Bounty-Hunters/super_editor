import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Snapshot of active Quill formatting at the current selection/caret, used
/// to keep Snow & Bubble toolbar icons, pickers, and Snow Link Preview in sync.
@immutable
class QuillActiveFormats {
  const QuillActiveFormats({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrike = false,
    this.isInlineCode = false,
    this.isSubscript = false,
    this.isSuperscript = false,
    this.font,
    this.size,
    this.textColor,
    this.backgroundColor,
    this.linkUrl,
    this.headerLevel,
    this.isBlockquote = false,
    this.isCodeBlock = false,
    this.listType,
    this.indent = 0,
    this.isRtl = false,
    this.align = "left",
  });

  factory QuillActiveFormats.compute({
    required Document document,
    required DocumentComposer composer,
  }) {
    final selection = composer.selection;
    if (selection == null) {
      return const QuillActiveFormats();
    }

    final baseNode = document.getNodeById(selection.extent.nodeId);
    if (baseNode == null) {
      return const QuillActiveFormats();
    }

    // Inline attributions from composer preferences (collapsed) or selection start.
    Set<Attribution> inline = const {};
    if (selection.isCollapsed) {
      inline = composer.preferences.currentAttributions;
      if (baseNode is TextNode) {
        final pos = selection.extent.nodePosition;
        if (pos is TextNodePosition && baseNode.text.isNotEmpty) {
          final probe = (pos.offset > 0 ? pos.offset - 1 : 0).clamp(0, baseNode.text.length - 1);
          final atCaret = baseNode.text.getAllAttributionsAt(probe);
          // Merge link attribution from caret position so Snow Link Preview triggers on click inside link.
          final linkAtCaret = atCaret.whereType<LinkAttribution>().firstOrNull;
          if (linkAtCaret != null && !inline.any((a) => a is LinkAttribution)) {
            inline = {...inline, linkAtCaret};
          }
        }
      }
    } else if (baseNode is TextNode && baseNode.text.isNotEmpty) {
      final range = document.getNodeIndexById(selection.base.nodeId) <= document.getNodeIndexById(selection.extent.nodeId)
          ? selection
          : DocumentSelection(base: selection.extent, extent: selection.base);
      final startNode = document.getNodeById(range.base.nodeId);
      if (startNode is TextNode && startNode.text.isNotEmpty) {
        final pos = range.base.nodePosition;
        final offset = pos is TextNodePosition ? pos.offset.clamp(0, startNode.text.length - 1) : 0;
        inline = startNode.text.getAllAttributionsAt(offset);
      }
    }

    int? headerLevel;
    var isBlockquote = false;
    var isCodeBlock = false;
    String? listType;
    var indent = 0;

    if (baseNode is QuillCodeBlockLineNode) {
      isCodeBlock = true;
    } else if (baseNode is ListItemNode) {
      listType = baseNode.type == ListItemType.ordered ? "ordered" : "bullet";
      indent = baseNode.indent;
    } else if (baseNode is TaskNode) {
      listType = "check";
      indent = baseNode.indent;
    } else if (baseNode is ParagraphNode) {
      final bt = baseNode.getMetadataValue("blockType");
      if (bt == header1Attribution) {
        headerLevel = 1;
      } else if (bt == header2Attribution) {
        headerLevel = 2;
      } else if (bt == header3Attribution) {
        headerLevel = 3;
      } else if (bt == header4Attribution) {
        headerLevel = 4;
      } else if (bt == header5Attribution) {
        headerLevel = 5;
      } else if (bt == header6Attribution) {
        headerLevel = 6;
      } else if (bt == blockquoteAttribution) {
        isBlockquote = true;
      }
      final rawIndent = baseNode.getMetadataValue(QuillMetadataKeys.indent);
      if (rawIndent is int) {
        indent = rawIndent;
      }
    }

    final rawAlign = baseNode.getMetadataValue(QuillMetadataKeys.textAlign);
    final align = rawAlign is String && rawAlign.isNotEmpty ? rawAlign : "left";
    final isRtl = baseNode.getMetadataValue(QuillMetadataKeys.direction) == "rtl";

    return QuillActiveFormats(
      isBold: inline.contains(boldAttribution),
      isItalic: inline.contains(italicsAttribution),
      isUnderline: inline.contains(underlineAttribution),
      isStrike: inline.contains(strikethroughAttribution),
      isInlineCode: inline.contains(codeAttribution),
      isSubscript: inline.contains(subscriptAttribution),
      isSuperscript: inline.contains(superscriptAttribution),
      font: inline.whereType<QuillFontAttribution>().firstOrNull?.font,
      size: inline.whereType<QuillSizeAttribution>().firstOrNull?.size,
      textColor: inline.whereType<ColorAttribution>().firstOrNull?.color,
      backgroundColor: inline.whereType<BackgroundColorAttribution>().firstOrNull?.color,
      linkUrl: inline.whereType<LinkAttribution>().firstOrNull?.plainTextUri,
      headerLevel: headerLevel,
      isBlockquote: isBlockquote,
      isCodeBlock: isCodeBlock,
      listType: listType,
      indent: indent,
      isRtl: isRtl,
      align: align,
    );
  }

  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrike;
  final bool isInlineCode;
  final bool isSubscript;
  final bool isSuperscript;
  final String? font;
  final String? size;
  final Color? textColor;
  final Color? backgroundColor;
  final String? linkUrl;

  final int? headerLevel;
  final bool isBlockquote;
  final bool isCodeBlock;
  final String? listType; // 'ordered' | 'bullet' | 'check'
  final int indent;
  final bool isRtl;
  final String align; // 'left' | 'center' | 'right' | 'justify'
}
