import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Pane layout modes matching Bear macOS (`^1`, `^2`, `^3`).
enum BearPaneMode {
  /// `^1` — Editor only (Focus Mode).
  editorOnly,

  /// `^2` — Note List + Editor.
  listAndEditor,

  /// `^3` — Sidebar + Note List + Editor (default).
  allThree,
}

/// Smart sections in Bear's left sidebar.
enum BearSmartSection {
  notes,
  untagged,
  todo,
  today,
  locked,
  pinned,
  archive,
  trash,
}

/// Active sidebar selection — either a smart section or a `#tag`.
@immutable
class BearSidebarFilter {
  const BearSidebarFilter.section(this.section) : tag = null;
  const BearSidebarFilter.tag(this.tag) : section = null;

  final BearSmartSection? section;
  final String? tag;

  bool get isTag => tag != null;

  String get displayTitle {
    if (tag != null) {
      return tag!;
    }
    return switch (section!) {
      BearSmartSection.notes => "Notes",
      BearSmartSection.untagged => "Untagged",
      BearSmartSection.todo => "Todo",
      BearSmartSection.today => "Today",
      BearSmartSection.locked => "Locked",
      BearSmartSection.pinned => "Pinned",
      BearSmartSection.archive => "Archive",
      BearSmartSection.trash => "Trash",
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearSidebarFilter && section == other.section && tag == other.tag;

  @override
  int get hashCode => Object.hash(section, tag);
}

/// An in-memory sample note for the Bear clone.
class BearNote {
  BearNote({
    required this.id,
    required this.document,
    required this.updatedAt,
    required this.createdAt,
    this.isPinned = false,
    this.isArchived = false,
    this.isTrashed = false,
    this.isLocked = false,
    this.attachmentBadgeLabel,
    this.thumbnailAccentColor,
    this.thumbnailIcon,
  });

  final String id;
  final MutableDocument document;
  DateTime updatedAt;
  final DateTime createdAt;
  bool isPinned;
  bool isArchived;
  bool isTrashed;
  bool isLocked;

  /// Optional compact attachment preview pill rendered in the Note List card (like S03).
  final String? attachmentBadgeLabel;

  /// Optional subtle visual thumbnail preview in the Note List card (like S01).
  final Color? thumbnailAccentColor;
  final IconData? thumbnailIcon;

  /// Extracts the note title from the first non-empty text node.
  String get title {
    for (final node in document) {
      if (node is! TextNode) {
        continue;
      }
      final plain = _stripSyntaxTokens(node.text).trim();
      if (plain.isNotEmpty) {
        return plain;
      }
    }
    return "New Note";
  }

  /// Extracts a 2-line plain-text preview snippet skipping the title line.
  String get snippet {
    var skippedTitle = false;
    final parts = <String>[];
    for (final node in document) {
      if (node is! TextNode) {
        continue;
      }
      final plain = _stripSyntaxTokens(node.text).trim();
      if (plain.isEmpty) {
        continue;
      }
      if (!skippedTitle) {
        skippedTitle = true;
        continue;
      }
      parts.add(plain);
      if (parts.join(" ").length > 140) {
        break;
      }
    }
    return parts.join(" ");
  }

  /// Concatenates the plain text of all [TextNode]s in the document (stripping reveal-only syntax tokens).
  String get plainText {
    final buffer = StringBuffer();
    for (final node in document) {
      if (node is! TextNode) {
        continue;
      }
      final plain = _stripSyntaxTokens(node.text);
      if (plain.isNotEmpty) {
        if (buffer.isNotEmpty) {
          buffer.writeln();
        }
        buffer.write(plain);
      }
    }
    return buffer.toString();
  }

  /// Extracts all unique `#tag` names (without `#` delimiters) found across the document.
  Set<String> get tags {
    final found = <String>{};
    final tagRegExp = RegExp(
      r"(?:^|(?<=\s))(?:#([^#\n]+?)#|#([A-Za-z0-9_/\-]+))(?=$|[\s.,;:!?)])",
    );
    for (final node in document) {
      if (node is! TextNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      for (final match in tagRegExp.allMatches(plain)) {
        final raw = (match.group(1) ?? match.group(2) ?? "").trim();
        if (raw.isNotEmpty) {
          found.add(raw);
        }
      }
    }
    return found;
  }

  /// Whether this note contains at least one incomplete [TaskNode].
  bool get hasOpenTodos {
    for (final node in document) {
      if (node is TaskNode && !node.isComplete) {
        return true;
      }
    }
    return false;
  }

  /// Whether this note matches the given [filter] and optional [searchQuery].
  bool matchesFilter(BearSidebarFilter filter, {String searchQuery = ""}) {
    final matchesSidebar = switch (filter.section) {
      null => !isTrashed && !isArchived && _matchesTag(filter.tag!),
      BearSmartSection.notes => !isTrashed && !isArchived,
      BearSmartSection.untagged => !isTrashed && !isArchived && tags.isEmpty,
      BearSmartSection.todo => !isTrashed && !isArchived && hasOpenTodos,
      BearSmartSection.today => !isTrashed && !isArchived && _isUpdatedToday,
      BearSmartSection.locked => !isTrashed && !isArchived && isLocked,
      BearSmartSection.pinned => !isTrashed && !isArchived && isPinned,
      BearSmartSection.archive => isArchived && !isTrashed,
      BearSmartSection.trash => isTrashed,
    };

    if (!matchesSidebar) {
      return false;
    }

    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return true;
    }

    if (title.toLowerCase().contains(query)) {
      return true;
    }
    for (final node in document) {
      if (node is TextNode && node.text.toPlainText().toLowerCase().contains(query)) {
        return true;
      }
    }
    return false;
  }

  bool _matchesTag(String selectedTag) {
    final normalized = selectedTag.toLowerCase();
    return tags.any((t) {
      final lower = t.toLowerCase();
      return lower == normalized || lower.startsWith("$normalized/");
    });
  }

  bool get _isUpdatedToday {
    final now = DateTime.now();
    return updatedAt.year == now.year && updatedAt.month == now.month && updatedAt.day == now.day;
  }

  /// Formats a human-friendly relative timestamp matching Bear's Note List (`Just now`, `19 minutes ago`, `Yesterday`).
  String formatRelativeTimestamp(DateTime now) {
    final diff = now.difference(updatedAt);
    if (diff.inSeconds < 60) {
      return "Just now";
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return "$m ${m == 1 ? "minute" : "minutes"} ago";
    }
    if (diff.inHours < 24 && now.day == updatedAt.day) {
      final h = diff.inHours;
      return "$h ${h == 1 ? "hour" : "hours"} ago";
    }
    if (diff.inHours < 48) {
      return "Yesterday";
    }
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    return "${updatedAt.day} ${months[updatedAt.month - 1]}";
  }
}

String _stripSyntaxTokens(AttributedText text) {
  final plain = text.toPlainText();
  if (plain.isEmpty) {
    return plain;
  }
  final buffer = StringBuffer();
  for (var i = 0; i < plain.length; i++) {
    final attrs = text.getAllAttributionsAt(i);
    final isSyntax = attrs.any((a) => a.id == "bear_markdown_syntax");
    if (!isSyntax) {
      buffer.write(plain[i]);
    }
  }
  return buffer.toString();
}

/// TagCon icon lookup matching Bear's iconic sidebar TagCons.
IconData tagConForTag(String tag) {
  final root = tag.split("/").first.toLowerCase();
  return switch (root) {
    "hobby" || "3d printing" => Icons.extension_outlined,
    "bear" || "welcome" => Icons.pets_outlined,
    "life" => Icons.eco_outlined,
    "travel" || "travel plans" => Icons.flight_outlined,
    "photography" => Icons.photo_camera_outlined,
    "personal" => Icons.lightbulb_outline,
    "code" || "dev" => Icons.code,
    "work" => Icons.work_outline,
    _ => Icons.tag,
  };
}
