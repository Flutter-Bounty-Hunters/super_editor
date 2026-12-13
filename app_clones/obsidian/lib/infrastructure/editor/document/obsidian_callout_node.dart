import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";

/// All 13 native Obsidian 1.15.1 Callout types (`S11`) with their official aliases and Lucide-matched icons.
enum ObsidianCalloutType {
  note(
    identifier: "note",
    defaultTitle: "Note",
    aliases: ["note"],
    icon: Icons.edit_outlined,
  ),
  abstract(
    identifier: "abstract",
    defaultTitle: "Abstract",
    aliases: ["abstract", "summary", "tldr"],
    icon: Icons.assignment_outlined,
  ),
  info(
    identifier: "info",
    defaultTitle: "Info",
    aliases: ["info"],
    icon: Icons.info_outline,
  ),
  todo(
    identifier: "todo",
    defaultTitle: "Todo",
    aliases: ["todo"],
    icon: Icons.check_circle_outline,
  ),
  tip(
    identifier: "tip",
    defaultTitle: "Tip",
    aliases: ["tip", "hint", "important"],
    icon: Icons.local_fire_department_outlined,
  ),
  success(
    identifier: "success",
    defaultTitle: "Success",
    aliases: ["success", "check", "done"],
    icon: Icons.check_rounded,
  ),
  question(
    identifier: "question",
    defaultTitle: "Question",
    aliases: ["question", "help", "faq"],
    icon: Icons.help_outline_rounded,
  ),
  warning(
    identifier: "warning",
    defaultTitle: "Warning",
    aliases: ["warning", "caution", "attention"],
    icon: Icons.warning_amber_rounded,
  ),
  failure(
    identifier: "failure",
    defaultTitle: "Failure",
    aliases: ["failure", "fail", "missing"],
    icon: Icons.close_rounded,
  ),
  danger(
    identifier: "danger",
    defaultTitle: "Danger",
    aliases: ["danger", "error"],
    icon: Icons.bolt_rounded,
  ),
  bug(
    identifier: "bug",
    defaultTitle: "Bug",
    aliases: ["bug"],
    icon: Icons.bug_report_outlined,
  ),
  example(
    identifier: "example",
    defaultTitle: "Example",
    aliases: ["example"],
    icon: Icons.format_list_bulleted_rounded,
  ),
  quote(
    identifier: "quote",
    defaultTitle: "Quote",
    aliases: ["quote", "cite"],
    icon: Icons.format_quote_rounded,
  );

  static ObsidianCalloutType fromIdentifier(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final type in values) {
      if (type.aliases.contains(normalized)) {
        return type;
      }
    }
    return ObsidianCalloutType.note;
  }

  ObsidianCalloutType({
    required this.identifier,
    required this.defaultTitle,
    required this.aliases,
    required this.icon,
  });

  final String identifier;
  final String defaultTitle;
  final List<String> aliases;
  final IconData icon;
}

/// Obsidian 1.15.1 Callout block node (`> [!type]+ Title` / `> [!type]- Title`) (`S05`, `S11`).
///
/// Extends [ParagraphNode] so Super Editor's full inline typing, formatting, selection,
/// and undo/redo pipelines work directly inside the callout body without any embedded `TextField`.
class ObsidianCalloutNode extends ParagraphNode {
  ObsidianCalloutNode({
    required super.id,
    required this.calloutType,
    this.customTitle,
    this.isFoldable = false,
    this.isCollapsed = false,
    required super.text,
    Map<String, dynamic>? metadata,
  }) : super(
          metadata: {
            ...?metadata,
            NodeMetadata.blockType: obsidianCalloutBlockAttribution,
          },
        );

  final ObsidianCalloutType calloutType;
  final String? customTitle;
  final bool isFoldable;
  final bool isCollapsed;

  String get displayTitle {
    final trimmed = customTitle?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : calloutType.defaultTitle;
  }

  ObsidianCalloutNode copyWithCallout({
    ObsidianCalloutType? calloutType,
    String? customTitle,
    bool? isFoldable,
    bool? isCollapsed,
    AttributedText? text,
  }) {
    return ObsidianCalloutNode(
      id: id,
      calloutType: calloutType ?? this.calloutType,
      customTitle: customTitle ?? this.customTitle,
      isFoldable: isFoldable ?? this.isFoldable,
      isCollapsed: isCollapsed ?? this.isCollapsed,
      text: text ?? this.text.copy(),
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  ObsidianCalloutNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return ObsidianCalloutNode(
      id: id ?? this.id,
      calloutType: calloutType,
      customTitle: customTitle,
      isFoldable: isFoldable,
      isCollapsed: isCollapsed,
      text: text ?? this.text.copy(),
      metadata: metadata ?? Map<String, dynamic>.from(this.metadata),
    );
  }

  @override
  ObsidianCalloutNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return ObsidianCalloutNode(
      id: id,
      calloutType: calloutType,
      customTitle: customTitle,
      isFoldable: isFoldable,
      isCollapsed: isCollapsed,
      text: text.copy(),
      metadata: {
        ...metadata,
        ...newProperties,
      },
    );
  }

  @override
  ObsidianCalloutNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return ObsidianCalloutNode(
      id: id,
      calloutType: calloutType,
      customTitle: customTitle,
      isFoldable: isFoldable,
      isCollapsed: isCollapsed,
      text: text.copy(),
      metadata: newMetadata,
    );
  }

  @override
  ObsidianCalloutNode copy() {
    return ObsidianCalloutNode(
      id: id,
      calloutType: calloutType,
      customTitle: customTitle,
      isFoldable: isFoldable,
      isCollapsed: isCollapsed,
      text: text.copy(),
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is ObsidianCalloutNode &&
        other.calloutType == calloutType &&
        other.customTitle == customTitle &&
        other.isFoldable == isFoldable &&
        other.isCollapsed == isCollapsed &&
        super.hasEquivalentContent(other);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianCalloutNode &&
          super == other &&
          other.calloutType == calloutType &&
          other.customTitle == customTitle &&
          other.isFoldable == isFoldable &&
          other.isCollapsed == isCollapsed;

  @override
  int get hashCode => Object.hash(super.hashCode, calloutType, customTitle, isFoldable, isCollapsed);
}
