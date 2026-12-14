import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/foundation.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

// =============================================================================
// Atomic Inline Smart Chip Placeholders (rendered via SuperEditor InlineWidgetBuilder)
// =============================================================================

/// Base class for all atomic inline Google Docs Smart Chips (`S03`, `S08`, `S09`, `S12`, `C02`).
@immutable
sealed class DocsSmartChipPlaceholder {
  const DocsSmartChipPlaceholder({required this.id});

  final String id;
}

/// People smart chip (`Amanda Hayes`, `Alan Cook` — `S08`, `S09`, `C02`).
@immutable
class PeopleChipPlaceholder extends DocsSmartChipPlaceholder {
  const PeopleChipPlaceholder({
    required super.id,
    required this.name,
    required this.email,
    this.role = "Team Member",
    this.avatarColor = const Color(0xFF1A73E8),
  });

  final String name;
  final String email;
  final String role;
  final Color avatarColor;

  String get initials {
    final parts = name.trim().split(RegExp(r"\s+"));
    if (parts.length >= 2) {
      return "${parts.first[0]}${parts.last[0]}".toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : "?";
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PeopleChipPlaceholder && other.id == id && other.name == name && other.email == email;

  @override
  int get hashCode => Object.hash(id, name, email);
}

/// Date smart chip (`Aug 1, 2024`, `Nov 18, 2024` — `S03`, `S09`, `S15`).
@immutable
class DateChipPlaceholder extends DocsSmartChipPlaceholder {
  const DateChipPlaceholder({
    required super.id,
    required this.date,
  });

  final DateTime date;

  static const _months = <String>[
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
  ];

  String get formatted => "${_months[date.month - 1]} ${date.day}, ${date.year}";

  DateChipPlaceholder copyWith({DateTime? date}) => DateChipPlaceholder(id: id, date: date ?? this.date);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateChipPlaceholder &&
          other.id == id &&
          other.date.year == date.year &&
          other.date.month == date.month &&
          other.date.day == date.day;

  @override
  int get hashCode => Object.hash(id, date.year, date.month, date.day);
}

/// Option inside a Dropdown status smart chip (`S09`).
@immutable
class DropdownChipOption {
  const DropdownChipOption({
    required this.label,
    required this.background,
    required this.ink,
  });

  final String label;
  final Color background;
  final Color ink;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DropdownChipOption &&
          other.label == label &&
          other.background == background &&
          other.ink == ink;

  @override
  int get hashCode => Object.hash(label, background, ink);
}

/// Interactive color-coded Dropdown smart chip (`Not started`, `In progress`, `Blocked`, `Approved` — `S09`).
@immutable
class DropdownChipPlaceholder extends DocsSmartChipPlaceholder {
  const DropdownChipPlaceholder({
    required super.id,
    required this.options,
    required this.selectedIndex,
  });

  final List<DropdownChipOption> options;
  final int selectedIndex;

  DropdownChipOption get selectedOption => options[selectedIndex.clamp(0, options.length - 1)];

  DropdownChipPlaceholder copyWith({
    List<DropdownChipOption>? options,
    int? selectedIndex,
  }) {
    return DropdownChipPlaceholder(
      id: id,
      options: options ?? this.options,
      selectedIndex: selectedIndex ?? this.selectedIndex,
    );
  }

  factory DropdownChipPlaceholder.projectStatus({
    required String id,
    int selectedIndex = 0,
  }) {
    return DropdownChipPlaceholder(
      id: id,
      options: projectStatusOptions,
      selectedIndex: selectedIndex,
    );
  }

  static List<DropdownChipOption> get projectStatusOptions => const <DropdownChipOption>[
        DropdownChipOption(label: "Not started", background: Color(0xFFE6E6E6), ink: Color(0xFF313131)),
        DropdownChipOption(label: "In progress", background: Color(0xFFFFE59F), ink: Color(0xFF372813)),
        DropdownChipOption(label: "Blocked", background: Color(0xFFFECFC8), ink: Color(0xFFAB0000)),
        DropdownChipOption(label: "Approved", background: Color(0xFFD4EDBB), ink: Color(0xFF006A43)),
      ];

  static List<DropdownChipOption> get reviewStageOptions => const <DropdownChipOption>[
        DropdownChipOption(label: "New", background: Color(0xFFFFC8AA), ink: Color(0xFF642200)),
        DropdownChipOption(label: "Under review", background: Color(0xFFFFE59F), ink: Color(0xFF372813)),
        DropdownChipOption(label: "Interviewing", background: Color(0xFFBEE1F6), ink: Color(0xFF0641A3)),
        DropdownChipOption(label: "Offer stage", background: Color(0xFFD4EDBB), ink: Color(0xFF006A43)),
      ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DropdownChipPlaceholder &&
          other.id == id &&
          other.selectedIndex == selectedIndex &&
          listEquals(other.options, options);

  @override
  int get hashCode => Object.hash(id, selectedIndex, Object.hashAll(options));
}

enum FileChipKind { doc, sheet, slide, pdf, figma, jira, confluence }

/// File or third-party link Smart Chip (`S09`, `S12`).
@immutable
class FileChipPlaceholder extends DocsSmartChipPlaceholder {
  const FileChipPlaceholder({
    required super.id,
    required this.title,
    this.url = "https://docs.google.com",
    this.kind = FileChipKind.doc,
  });

  final String title;
  final String url;
  final FileChipKind kind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileChipPlaceholder && other.id == id && other.title == title && other.url == url && other.kind == kind;

  @override
  int get hashCode => Object.hash(id, title, url, kind);
}

/// Interactive emoji Voting Smart Chip (`+1` / `👍 3` — `S08`).
@immutable
class VotingChipPlaceholder extends DocsSmartChipPlaceholder {
  const VotingChipPlaceholder({
    required super.id,
    this.emoji = "👍",
    this.count = 1,
    this.votedByMe = false,
  });

  final String emoji;
  final int count;
  final bool votedByMe;

  VotingChipPlaceholder copyWith({
    String? emoji,
    int? count,
    bool? votedByMe,
  }) {
    return VotingChipPlaceholder(
      id: id,
      emoji: emoji ?? this.emoji,
      count: count ?? this.count,
      votedByMe: votedByMe ?? this.votedByMe,
    );
  }

  VotingChipPlaceholder toggleVote() => VotingChipPlaceholder(
        id: id,
        emoji: emoji,
        count: votedByMe ? (count - 1).clamp(0, 999) : count + 1,
        votedByMe: !votedByMe,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VotingChipPlaceholder &&
          other.id == id &&
          other.emoji == emoji &&
          other.count == count &&
          other.votedByMe == votedByMe;

  @override
  int get hashCode => Object.hash(id, emoji, count, votedByMe);
}

/// Placeholder Smart Chip (`Person`, `File`, `Date` template slot — `S08`, `S09`).
@immutable
class SlotPlaceholderChip extends DocsSmartChipPlaceholder {
  const SlotPlaceholderChip({
    required super.id,
    required this.label,
    required this.slotKind,
  });

  final String label;
  final String slotKind; // "person" | "file" | "date" | "dropdown"

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlotPlaceholderChip && other.id == id && other.label == label && other.slotKind == slotKind;

  @override
  int get hashCode => Object.hash(id, label, slotKind);
}

/// Inline superscript footnote reference (`¹`, `²` — `S06`, `S07`).
@immutable
class FootnoteRefPlaceholder extends DocsSmartChipPlaceholder {
  const FootnoteRefPlaceholder({
    required super.id,
    required this.number,
    required this.footnoteText,
  });

  final int number;
  final String footnoteText;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FootnoteRefPlaceholder &&
          other.id == id &&
          other.number == number &&
          other.footnoteText == footnoteText;

  @override
  int get hashCode => Object.hash(id, number, footnoteText);
}

// =============================================================================
// Custom Block Document Nodes
// =============================================================================

/// Syntax-highlighted Google Docs Code Block (`S11`).
class DocsCodeBlockNode extends TextNode {
  DocsCodeBlockNode({
    required super.id,
    required super.text,
    this.language = "Dart",
    super.metadata,
  });

  final String language;

  static const supportedLanguages = <String>[
    "C/C++",
    "CSharp",
    "CSS",
    "Dart",
    "Go",
    "HTML",
    "Java",
    "JavaScript",
    "JSON",
    "Kotlin",
    "PHP",
    "Python",
    "Rust",
    "SQL",
    "Swift",
    "TypeScript",
    "Unset",
  ];

  @override
  DocsCodeBlockNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return DocsCodeBlockNode(
      id: id ?? this.id,
      text: text ?? this.text,
      language: language,
      metadata: metadata ?? copyMetadata(),
    );
  }

  DocsCodeBlockNode copyCodeBlockWith({
    String? id,
    AttributedText? text,
    String? language,
    Map<String, dynamic>? metadata,
  }) {
    return DocsCodeBlockNode(
      id: id ?? this.id,
      text: text ?? this.text,
      language: language ?? this.language,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is DocsCodeBlockNode && language == other.language && text == other.text;
  }

  @override
  DocsCodeBlockNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return copyCodeBlockWith(metadata: {...metadata, ...newProperties});
  }

  @override
  DocsCodeBlockNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return copyCodeBlockWith(metadata: newMetadata);
  }
}

/// Cell data inside a [DocsTableNode].
@immutable
class DocsTableCell {
  const DocsTableCell({
    required this.text,
    this.backgroundColor,
    this.textAlign = TextAlign.left,
    this.headerIcon,
  });

  final AttributedText text;
  final Color? backgroundColor;
  final TextAlign textAlign;
  final IconData? headerIcon;

  DocsTableCell copyWith({
    AttributedText? text,
    Color? backgroundColor,
    bool clearBackgroundColor = false,
    TextAlign? textAlign,
    IconData? headerIcon,
  }) {
    return DocsTableCell(
      text: text ?? this.text,
      backgroundColor: clearBackgroundColor ? null : (backgroundColor ?? this.backgroundColor),
      textAlign: textAlign ?? this.textAlign,
      headerIcon: headerIcon ?? this.headerIcon,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocsTableCell &&
          other.text == text &&
          other.backgroundColor == backgroundColor &&
          other.textAlign == textAlign &&
          other.headerIcon == headerIcon;

  @override
  int get hashCode => Object.hash(text, backgroundColor, textAlign, headerIcon);
}

/// Position inside a [DocsTableNode] pointing to a specific cell and character offset.
@immutable
class DocsTableNodePosition implements NodePosition {
  const DocsTableNodePosition({
    required this.row,
    required this.col,
    required this.offset,
    this.affinity = TextAffinity.downstream,
  });

  final int row;
  final int col;
  final int offset;
  final TextAffinity affinity;

  @override
  bool isEquivalentTo(NodePosition other) {
    return other is DocsTableNodePosition && other.row == row && other.col == col && other.offset == offset;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocsTableNodePosition &&
          other.row == row &&
          other.col == col &&
          other.offset == offset &&
          other.affinity == affinity;

  @override
  int get hashCode => Object.hash(row, col, offset, affinity);
}

/// Editable Google Docs Table supporting Building Block title/header rows,
/// Smart Chips inside cells, cell fills, border styling, and column weights (`S06`, `S09`, `S10`).
class DocsTableNode extends BlockNode {
  DocsTableNode({
    required this.id,
    required this.rows,
    this.title,
    this.hasStyledHeaderRow = false,
    this.headerBackgroundColor,
    this.headerTextColor,
    this.borderColor = DocsThemeData.tableBorderDefault,
    this.borderWidth = 1.0,
    this.cellPadding = 8.0,
    this.pinHeaderRow = false,
    this.columnWeights,
    super.metadata,
  });

  factory DocsTableNode.empty({
    required String id,
    int rowCount = 3,
    int columnCount = 3,
  }) {
    return DocsTableNode(
      id: id,
      rows: List.generate(
        rowCount,
        (_) => List.generate(columnCount, (_) => DocsTableCell(text: AttributedText(""))),
      ),
    );
  }

  @override
  final String id;
  final List<List<DocsTableCell>> rows;
  final String? title;
  final bool hasStyledHeaderRow;
  final Color? headerBackgroundColor;
  final Color? headerTextColor;
  final Color borderColor;
  final double borderWidth;
  final double cellPadding;
  final bool pinHeaderRow;
  final List<double>? columnWeights;

  bool get hasHeaderRow => hasStyledHeaderRow;
  int get rowCount => rows.length;
  int get columnCount => rows.isEmpty ? 0 : rows.first.length;

  List<double> get effectiveColumnWeights {
    if (columnWeights != null && columnWeights!.length == columnCount) {
      return columnWeights!;
    }
    return List<double>.filled(columnCount, 1.0);
  }

  DocsTableNode withInsertedRow(int atIndex) {
    final nextRows = rows.map(List<DocsTableCell>.from).toList();
    final cols = columnCount > 0 ? columnCount : 3;
    final emptyRow = List.generate(cols, (_) => DocsTableCell(text: AttributedText("")));
    nextRows.insert(atIndex.clamp(0, nextRows.length), emptyRow);
    return copyTableWith(rows: nextRows);
  }

  DocsTableNode withInsertedColumn(int atIndex) {
    final nextRows = rows.map((r) {
      final copy = List<DocsTableCell>.from(r);
      copy.insert(atIndex.clamp(0, copy.length), DocsTableCell(text: AttributedText("")));
      return copy;
    }).toList();
    return copyTableWith(rows: nextRows, columnWeights: null);
  }

  DocsTableNode copyTableWith({
    String? id,
    List<List<DocsTableCell>>? rows,
    String? title,
    bool clearTitle = false,
    bool? hasStyledHeaderRow,
    bool? hasHeaderRow,
    Color? headerBackgroundColor,
    bool clearHeaderBg = false,
    Color? headerTextColor,
    bool clearHeaderText = false,
    Color? borderColor,
    double? borderWidth,
    double? cellPadding,
    bool? pinHeaderRow,
    List<double>? columnWeights,
    Map<String, dynamic>? metadata,
  }) {
    return DocsTableNode(
      id: id ?? this.id,
      rows: rows ?? this.rows.map(List<DocsTableCell>.from).toList(),
      title: clearTitle ? null : (title ?? this.title),
      hasStyledHeaderRow: hasHeaderRow ?? hasStyledHeaderRow ?? this.hasStyledHeaderRow,
      headerBackgroundColor: clearHeaderBg ? null : (headerBackgroundColor ?? this.headerBackgroundColor),
      headerTextColor: clearHeaderText ? null : (headerTextColor ?? this.headerTextColor),
      borderColor: borderColor ?? this.borderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      cellPadding: cellPadding ?? this.cellPadding,
      pinHeaderRow: pinHeaderRow ?? this.pinHeaderRow,
      columnWeights: columnWeights ?? (this.columnWeights != null ? List<double>.from(this.columnWeights!) : null),
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  String copyContent(NodeSelection selection) {
    return rows.map((row) => row.map((c) => c.text.toPlainText()).join("\t")).join("\n");
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    if (other is! DocsTableNode) {
      return false;
    }
    if (title != other.title ||
        rows.length != other.rows.length ||
        borderColor != other.borderColor ||
        borderWidth != other.borderWidth ||
        headerBackgroundColor != other.headerBackgroundColor ||
        headerTextColor != other.headerTextColor ||
        hasStyledHeaderRow != other.hasStyledHeaderRow ||
        pinHeaderRow != other.pinHeaderRow ||
        cellPadding != other.cellPadding ||
        !listEquals(columnWeights, other.columnWeights)) {
      return false;
    }
    for (var r = 0; r < rows.length; r++) {
      if (!listEquals(rows[r], other.rows[r])) {
        return false;
      }
    }
    return true;
  }

  @override
  DocsTableNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return copyTableWith(metadata: {...metadata, ...newProperties});
  }

  @override
  DocsTableNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return copyTableWith(metadata: newMetadata);
  }
}

enum DocsImageWrapMode { inline, wrapText, breakText, behindText, inFrontOfText }

/// Rich Google Docs Image block with resizable width/height, wrap modes, alt text, and optional inline caption (`S13`).
class DocsImageNode extends BlockNode {
  DocsImageNode({
    required this.id,
    required this.title,
    required this.artworkVariant,
    this.width = 480,
    this.height = 220,
    this.wrapMode = DocsImageWrapMode.inline,
    this.marginInches = 0.125,
    this.caption = "",
    this.altText = "",
    this.alignment = TextAlign.center,
    super.metadata,
  });

  @override
  final String id;
  final String title;
  final String artworkVariant;
  final double width;
  final double height;
  final DocsImageWrapMode wrapMode;
  final double marginInches;
  final String caption;
  final String altText;
  final TextAlign alignment;

  DocsImageNode copyImageWith({
    String? id,
    String? title,
    String? artworkVariant,
    double? width,
    double? height,
    DocsImageWrapMode? wrapMode,
    double? marginInches,
    String? caption,
    String? altText,
    TextAlign? alignment,
    Map<String, dynamic>? metadata,
  }) {
    return DocsImageNode(
      id: id ?? this.id,
      title: title ?? this.title,
      artworkVariant: artworkVariant ?? this.artworkVariant,
      width: width ?? this.width,
      height: height ?? this.height,
      wrapMode: wrapMode ?? this.wrapMode,
      marginInches: marginInches ?? this.marginInches,
      caption: caption ?? this.caption,
      altText: altText ?? this.altText,
      alignment: alignment ?? this.alignment,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  String? copyContent(NodeSelection selection) => caption.isNotEmpty ? caption : title;

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is DocsImageNode &&
        other.title == title &&
        other.artworkVariant == artworkVariant &&
        other.width == width &&
        other.height == height &&
        other.wrapMode == wrapMode &&
        other.caption == caption &&
        other.altText == altText &&
        other.alignment == alignment;
  }

  @override
  DocsImageNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return copyImageWith(metadata: {...metadata, ...newProperties});
  }

  @override
  DocsImageNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return copyImageWith(metadata: newMetadata);
  }
}

enum DocsBreakKind { page, sectionContinuous, column }

/// Explicit Page Break / Section Break / Column Break block (`S07`, `S16`).
class DocsBreakNode extends BlockNode {
  DocsBreakNode({
    required this.id,
    this.kind = DocsBreakKind.page,
    super.metadata,
  });

  @override
  final String id;
  final DocsBreakKind kind;

  @override
  String? copyContent(NodeSelection selection) => "\n";

  @override
  bool hasEquivalentContent(DocumentNode other) => other is DocsBreakNode && other.kind == kind;

  @override
  DocsBreakNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return DocsBreakNode(id: id, kind: kind, metadata: {...metadata, ...newProperties});
  }

  @override
  DocsBreakNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return DocsBreakNode(id: id, kind: kind, metadata: newMetadata);
  }
}

/// Auto-generated clickable Table of Contents block (`S07`).
class DocsTocNode extends BlockNode {
  DocsTocNode({
    required this.id,
    this.style = "links",
    super.metadata,
  });

  @override
  final String id;
  final String style;

  @override
  String? copyContent(NodeSelection selection) => "Table of contents";

  @override
  bool hasEquivalentContent(DocumentNode other) => other is DocsTocNode && other.style == style;

  @override
  DocsTocNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return DocsTocNode(id: id, style: style, metadata: {...metadata, ...newProperties});
  }

  @override
  DocsTocNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return DocsTocNode(id: id, style: style, metadata: newMetadata);
  }
}
