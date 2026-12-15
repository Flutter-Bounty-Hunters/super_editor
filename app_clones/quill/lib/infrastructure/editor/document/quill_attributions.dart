import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// Quill font family attribution (`sans-serif` is default/unattributed; `serif`
/// and `monospace` are explicit inline attributions).
@immutable
class QuillFontAttribution implements Attribution {
  const QuillFontAttribution(this.font);

  /// `'serif'` or `'monospace'`.
  final String font;

  @override
  String get id => "quill-font-$font";

  @override
  bool canMergeWith(Attribution other) => other is QuillFontAttribution && other.font == font;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is QuillFontAttribution && runtimeType == other.runtimeType && font == other.font;

  @override
  int get hashCode => font.hashCode;

  @override
  String toString() => "QuillFontAttribution($font)";
}

/// Quill font size attribution (`small`, `large`, `huge`; `normal` is unattributed).
@immutable
class QuillSizeAttribution implements Attribution {
  const QuillSizeAttribution(this.size);

  /// `'small'`, `'large'`, or `'huge'`.
  final String size;

  @override
  String get id => "quill-size-$size";

  @override
  bool canMergeWith(Attribution other) => other is QuillSizeAttribution && other.size == size;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is QuillSizeAttribution && runtimeType == other.runtimeType && size == other.size;

  @override
  int get hashCode => size.hashCode;

  @override
  String toString() => "QuillSizeAttribution($size)";
}

/// Inline Quill KaTeX formula attribution attached to an inline placeholder span.
@immutable
class QuillFormulaAttribution implements Attribution {
  const QuillFormulaAttribution(this.expression);

  final String expression;

  @override
  String get id => "quill-formula";

  @override
  bool canMergeWith(Attribution other) => false;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuillFormulaAttribution && runtimeType == other.runtimeType && expression == other.expression;

  @override
  int get hashCode => expression.hashCode;

  @override
  String toString() => "QuillFormulaAttribution($expression)";
}

/// Atomic inline placeholder object rendered via [QuillFormulaWidget].
@immutable
class QuillFormulaPlaceholder {
  const QuillFormulaPlaceholder(this.expression);

  final String expression;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuillFormulaPlaceholder && runtimeType == other.runtimeType && expression == other.expression;

  @override
  int get hashCode => expression.hashCode;

  @override
  String toString() => "QuillFormulaPlaceholder($expression)";
}

/// Canonical Quill block metadata keys stored on [DocumentNode.metadata].
abstract final class QuillMetadataKeys {
  static const indent = "quillIndent";
  static const direction = "quillDirection";
  static const textAlign = "textAlign";
}

/// Supported Quill block text direction values.
enum QuillDirection {
  ltr,
  rtl,
}

/// Official Quill v2.0.3 syntax module supported languages (`modules/syntax.ts`).
const List<({String id, String label})> kQuillCodeLanguages = [
  (id: "plain", label: "Plain"),
  (id: "bash", label: "Bash"),
  (id: "cpp", label: "C++"),
  (id: "cs", label: "C#"),
  (id: "css", label: "CSS"),
  (id: "diff", label: "Diff"),
  (id: "xml", label: "HTML/XML"),
  (id: "java", label: "Java"),
  (id: "javascript", label: "JavaScript"),
  (id: "markdown", label: "Markdown"),
  (id: "php", label: "PHP"),
  (id: "python", label: "Python"),
  (id: "ruby", label: "Ruby"),
  (id: "sql", label: "SQL"),
];

String quillLanguageLabel(String languageId) {
  for (final lang in kQuillCodeLanguages) {
    if (lang.id == languageId) {
      return lang.label;
    }
  }
  return "Plain";
}

/// Normalizes a raw user-entered video URL to an embeddable YouTube/Vimeo URL,
/// mirroring Quill's `BaseTheme` video handler.
String normalizeQuillVideoUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return trimmed;
  }
  final ytWatch = RegExp(r"(?:youtube\.com/watch\?.*v=|youtu\.be/)([A-Za-z0-9_-]{6,})").firstMatch(trimmed);
  if (ytWatch != null) {
    return "https://www.youtube.com/embed/${ytWatch.group(1)}?showinfo=0";
  }
  final vimeo = RegExp(r"vimeo\.com/(?:video/)?(\d+)").firstMatch(trimmed);
  if (vimeo != null) {
    return "https://player.vimeo.com/video/${vimeo.group(1)}";
  }
  if (!trimmed.startsWith("http://") && !trimmed.startsWith("https://")) {
    return "https://$trimmed";
  }
  return trimmed;
}

/// Normalizes a raw link input, auto-prefixing `mailto:` for email addresses
/// and `https://` for bare domains.
String normalizeQuillLinkUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return trimmed;
  }
  if (RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$").hasMatch(trimmed) && !trimmed.startsWith("mailto:")) {
    return "mailto:$trimmed";
  }
  if (!RegExp("^[a-zA-Z][a-zA-Z0-9+.-]*:").hasMatch(trimmed)) {
    return "https://$trimmed";
  }
  return trimmed;
}
