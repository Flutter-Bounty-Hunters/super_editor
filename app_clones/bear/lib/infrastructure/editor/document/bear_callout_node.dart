import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// All 5 Bear 3.0.7 Callout variants pixel-matched to `doc/clone_spec/media/screenshots/07_callouts_all_5.png`.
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
