import "dart:typed_data";

import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Placement widths supported by Medium's floating image toolbar (`S08`, Help Center `215679797`).
enum MediumImagePlacement {
  leftInset,
  columnWidth,
  outset,
  fullBleed,
}

/// Deterministic built-in editorial artwork scenes rendered cleanly offline and in tests.
enum MediumArtworkScene {
  pacificCoast,
  minimalistDesk,
  architecturalLight,
  alpineMorning,
  urbanTransit,
  botanicalStudy,
  editorialType,
}

/// Centered three-dot editorial section separator (`·    ·    ·`) inserted via
/// `⌘+Enter` / `Ctrl+Enter` or `+ -> Add a new part`.
class MediumSectionDividerNode extends BlockNode {
  MediumSectionDividerNode({
    required this.id,
    super.metadata,
  });

  @override
  final String id;

  @override
  bool get isDeletable => true;

  @override
  String? copyContent(dynamic selection) => "---";

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) =>
      MediumSectionDividerNode(id: id, metadata: {...metadata, ...newProperties});

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) =>
      MediumSectionDividerNode(id: id, metadata: newMetadata);

  MediumSectionDividerNode copy() => MediumSectionDividerNode(id: id, metadata: copyMetadata());

  @override
  bool hasEquivalentContent(DocumentNode other) => other is MediumSectionDividerNode;
}

/// Medium Story Editor image block supporting placement widths (`S08`), centered caption,
/// alt text, clickable hyperlink (`⌘+K`), featured-image badge (`Shift+F`, `S14`),
/// and normalized focal point (`Opt+Click`).
class MediumImageNode extends BlockNode {
  MediumImageNode({
    required this.id,
    required this.scene,
    this.title = "",
    this.caption = "",
    this.altText = "",
    this.linkUrl = "",
    this.placement = MediumImagePlacement.columnWidth,
    this.isFeatured = false,
    this.intrinsicWidth = 1600,
    this.aspectRatio = 16 / 10,
    this.focalPoint = const Offset(0.5, 0.5),
    this.showFocalPoint = false,
    super.metadata,
  });

  @override
  final String id;

  final MediumArtworkScene scene;
  final String title;
  final String caption;
  final String altText;
  final String linkUrl;
  final MediumImagePlacement placement;
  final bool isFeatured;
  final int intrinsicWidth;
  final double aspectRatio;
  final Offset focalPoint;
  final bool showFocalPoint;

  MediumImageNode copyWith({
    MediumArtworkScene? scene,
    String? title,
    String? caption,
    String? altText,
    String? linkUrl,
    MediumImagePlacement? placement,
    bool? isFeatured,
    int? intrinsicWidth,
    double? aspectRatio,
    Offset? focalPoint,
    bool? showFocalPoint,
    Map<String, dynamic>? metadata,
  }) {
    return MediumImageNode(
      id: id,
      scene: scene ?? this.scene,
      title: title ?? this.title,
      caption: caption ?? this.caption,
      altText: altText ?? this.altText,
      linkUrl: linkUrl ?? this.linkUrl,
      placement: placement ?? this.placement,
      isFeatured: isFeatured ?? this.isFeatured,
      intrinsicWidth: intrinsicWidth ?? this.intrinsicWidth,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      focalPoint: focalPoint ?? this.focalPoint,
      showFocalPoint: showFocalPoint ?? this.showFocalPoint,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  String? copyContent(dynamic selection) => caption.isNotEmpty ? caption : title;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) =>
      copyWith(metadata: {...metadata, ...newProperties});

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => copyWith(metadata: newMetadata);

  MediumImageNode copy() => copyWith();

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is MediumImageNode &&
        other.scene == scene &&
        other.caption == caption &&
        other.altText == altText &&
        other.linkUrl == linkUrl &&
        other.placement == placement &&
        other.isFeatured == isFeatured;
  }
}

/// Multi-image horizontal photo grid created when uploading 2+ images together (`S11`).
class MediumPhotoGridNode extends BlockNode {
  MediumPhotoGridNode({
    required this.id,
    required this.items,
    this.caption = "",
    super.metadata,
  });

  @override
  final String id;

  final List<MediumPhotoGridItem> items;
  final String caption;

  MediumPhotoGridNode copyWith({
    List<MediumPhotoGridItem>? items,
    String? caption,
    Map<String, dynamic>? metadata,
  }) {
    return MediumPhotoGridNode(
      id: id,
      items: items ?? this.items,
      caption: caption ?? this.caption,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  String? copyContent(dynamic selection) => caption;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) =>
      copyWith(metadata: {...metadata, ...newProperties});

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => copyWith(metadata: newMetadata);

  MediumPhotoGridNode copy() => copyWith(items: List.of(items));

  @override
  bool hasEquivalentContent(DocumentNode other) {
    if (other is! MediumPhotoGridNode || other.caption != caption || other.items.length != items.length) {
      return false;
    }
    for (var i = 0; i < items.length; i++) {
      if (items[i] != other.items[i]) {
        return false;
      }
    }
    return true;
  }
}

@immutable
class MediumPhotoGridItem {
  const MediumPhotoGridItem({
    required this.scene,
    required this.label,
  });

  final MediumArtworkScene scene;
  final String label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MediumPhotoGridItem && other.scene == scene && other.label == label;

  @override
  int get hashCode => Object.hash(scene, label);
}

/// Bordered horizontal Open Graph link preview card (`S10`) generated when pasting
/// a bare URL on an empty line and pressing `Enter`.
class MediumLinkPreviewNode extends BlockNode {
  MediumLinkPreviewNode({
    required this.id,
    required this.url,
    required this.title,
    required this.description,
    required this.domain,
    this.thumbnailScene,
    this.thumbnailUrl,
    this.thumbnailBytes,
    this.isLoading = false,
    super.metadata,
  });

  @override
  final String id;

  final String url;
  final String title;
  final String description;
  final String domain;
  final MediumArtworkScene? thumbnailScene;
  final String? thumbnailUrl;
  final Uint8List? thumbnailBytes;
  final bool isLoading;

  MediumLinkPreviewNode copyWith({
    String? url,
    String? title,
    String? description,
    String? domain,
    MediumArtworkScene? thumbnailScene,
    String? thumbnailUrl,
    Uint8List? thumbnailBytes,
    bool? isLoading,
    Map<String, dynamic>? metadata,
  }) {
    return MediumLinkPreviewNode(
      id: id,
      url: url ?? this.url,
      title: title ?? this.title,
      description: description ?? this.description,
      domain: domain ?? this.domain,
      thumbnailScene: thumbnailScene ?? this.thumbnailScene,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      thumbnailBytes: thumbnailBytes ?? this.thumbnailBytes,
      isLoading: isLoading ?? this.isLoading,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  String? copyContent(dynamic selection) => url;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) =>
      copyWith(metadata: {...metadata, ...newProperties});

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => copyWith(metadata: newMetadata);

  MediumLinkPreviewNode copy() => copyWith();

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is MediumLinkPreviewNode &&
        other.url == url &&
        other.title == title &&
        other.description == description &&
        other.domain == domain &&
        other.thumbnailUrl == thumbnailUrl &&
        other.isLoading == isLoading &&
        (other.thumbnailBytes?.length == thumbnailBytes?.length);
  }
}

/// Embedded video preview card created via `+ -> Add a video` or pasting a YouTube/Vimeo link.
class MediumVideoEmbedNode extends BlockNode {
  MediumVideoEmbedNode({
    required this.id,
    required this.url,
    required this.title,
    required this.provider,
    this.authorName = "",
    this.duration,
    this.caption = "",
    this.scene,
    this.thumbnailUrl,
    this.thumbnailBytes,
    this.isLoading = false,
    this.loadFailed = false,
    super.metadata,
  });

  @override
  final String id;

  final String url;
  final String title;
  final String provider;
  final String authorName;
  final String? duration;
  final String caption;
  final MediumArtworkScene? scene;
  final String? thumbnailUrl;
  final Uint8List? thumbnailBytes;
  final bool isLoading;
  final bool loadFailed;

  MediumVideoEmbedNode copyWith({
    String? title,
    String? provider,
    String? authorName,
    String? duration,
    String? caption,
    MediumArtworkScene? scene,
    String? thumbnailUrl,
    Uint8List? thumbnailBytes,
    bool? isLoading,
    bool? loadFailed,
    Map<String, dynamic>? metadata,
  }) {
    return MediumVideoEmbedNode(
      id: id,
      url: url,
      title: title ?? this.title,
      provider: provider ?? this.provider,
      authorName: authorName ?? this.authorName,
      duration: duration ?? this.duration,
      caption: caption ?? this.caption,
      scene: scene ?? this.scene,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      thumbnailBytes: thumbnailBytes ?? this.thumbnailBytes,
      isLoading: isLoading ?? this.isLoading,
      loadFailed: loadFailed ?? this.loadFailed,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  String? copyContent(dynamic selection) => url;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) =>
      copyWith(metadata: {...metadata, ...newProperties});

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => copyWith(metadata: newMetadata);

  MediumVideoEmbedNode copy() => copyWith();

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is MediumVideoEmbedNode &&
        other.url == url &&
        other.title == title &&
        other.authorName == authorName &&
        other.provider == provider &&
        other.caption == caption &&
        other.thumbnailUrl == thumbnailUrl &&
        other.isLoading == isLoading &&
        other.loadFailed == loadFailed &&
        (other.thumbnailBytes?.length == thumbnailBytes?.length);
  }
}

/// Supported Medium code block languages (`C02`) plus deterministic auto-detection
/// and `highlight.js`-style light/dark syntax highlighting (`S09`, `C02`).
abstract final class MediumCodeLanguages {
  static const autoValue = "auto";
  static const noneValue = "none";

  /// Complete alphabetical language list matching Medium's `highlight.js` dropdown (`C02`).
  static const supported = <String>[
    "Bash",
    "C",
    "C#",
    "C++",
    "CSS",
    "Dart",
    "Diff",
    "Go",
    "GraphQL",
    "HTML, XML",
    "Java",
    "JavaScript",
    "JSON",
    "Kotlin",
    "Less",
    "Lua",
    "Makefile",
    "Markdown",
    "Objective-C",
    "Perl",
    "PHP",
    "Plaintext",
    "Python",
    "R",
    "Ruby",
    "Rust",
    "SCSS",
    "Shell",
    "SQL",
    "Swift",
    "TOML, INI",
    "TypeScript",
    "Visual Basic",
    "WebAssembly",
    "YAML",
  ];

  static final _keywordRegex = RegExp(
    r"\b(const|let|var|function|return|if|else|for|while|class|import|export|from|async|await|final|void|def|fn|pub|struct|enum|match|SELECT|FROM|WHERE|INSERT|UPDATE|package|func|type|interface|extends|implements|new|true|false|null|try|catch|throw)\b",
  );
  static final _builtinRegex = RegExp(
    r"\b(console|window|document|Math|Array|Object|String|Number|Promise|Widget|BuildContext|State|print|len|range|fmt|std|System)\b",
  );
  static final _methodRegex = RegExp(r"(?<=\.)[A-Za-z_][A-Za-z0-9_]*");
  static final _numberRegex = RegExp(r"\b\d+(?:\.\d+)?\b");
  static final _stringRegex = RegExp(r"""('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")""");
  static final _commentRegex = RegExp(r"(//[^\n]*|#[^\n]*)");

  /// Lightweight live language auto-detection matching Medium's `Auto (<Lang>)` behavior (`S09`, `C02`).
  static String detectLanguage(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      return "TypeScript";
    }
    if (trimmed.startsWith("{") && trimmed.contains('":')) {
      return "JSON";
    }
    if (RegExp(r"\b(SELECT|INSERT|UPDATE|CREATE TABLE)\b", caseSensitive: false).hasMatch(trimmed)) {
      return "SQL";
    }
    if (RegExp(r"\b(Widget|BuildContext|StatelessWidget|StatefulWidget|final\s+\w+\s*=|void\s+\w+\s*\()").hasMatch(trimmed)) {
      return "Dart";
    }
    if (RegExp(r"\b(def |import |elif |print\()").hasMatch(trimmed)) {
      return "Python";
    }
    if (RegExp(r"\b(fn |let mut |println!|impl )").hasMatch(trimmed)) {
      return "Rust";
    }
    if (RegExp(r"\b(func |package main|fmt\.)").hasMatch(trimmed)) {
      return "Go";
    }
    if (RegExp("<[a-zA-Z][^>]*>.*</[a-zA-Z]+>").hasMatch(trimmed)) {
      return "HTML, XML";
    }
    if (RegExp(r"\b(const|let|console\.log|=>|\.map\(|function\s)").hasMatch(trimmed)) {
      return "JavaScript";
    }
    if (RegExp(r"(^\s*\$|echo |chmod |curl |export )", multiLine: true).hasMatch(trimmed)) {
      return "Bash";
    }
    if (RegExp(r"[a-z-]+\s*:\s*[^;]+;").hasMatch(trimmed)) {
      return "CSS";
    }
    return "JavaScript";
  }

  /// Formats the code block's top-left dropdown button label (`Auto (JavaScript)`, `JavaScript`, or `None`).
  static String formatLabel(String selectedLanguage, String code) {
    if (selectedLanguage == noneValue) {
      return "None";
    }
    if (selectedLanguage == autoValue || selectedLanguage.isEmpty) {
      return "Auto (${detectLanguage(code)})";
    }
    return selectedLanguage;
  }

  /// Builds a syntax-highlighted [TextSpan] for [code] using Medium's sampled `highlight.js` palette (`S09`).
  static TextSpan highlight({
    required String code,
    required String language,
    required MediumThemeData theme,
    required TextStyle baseStyle,
  }) {
    if (language == noneValue || code.isEmpty) {
      return TextSpan(text: code, style: baseStyle);
    }

    final colors = List<Color?>.filled(code.length, null);

    void paintMatches(RegExp regex, Color color) {
      for (final match in regex.allMatches(code)) {
        for (var i = match.start; i < match.end; i++) {
          colors[i] = color;
        }
      }
    }

    paintMatches(_numberRegex, theme.syntaxNumberAndMethod);
    paintMatches(_methodRegex, theme.syntaxNumberAndMethod);
    paintMatches(_builtinRegex, theme.syntaxBuiltin);
    paintMatches(_keywordRegex, theme.syntaxKeyword);
    paintMatches(_stringRegex, theme.syntaxString);
    paintMatches(_commentRegex, theme.syntaxComment);

    final spans = <TextSpan>[];
    var runStart = 0;
    var currentColor = colors[0];

    for (var i = 1; i <= code.length; i++) {
      final nextColor = i < code.length ? colors[i] : null;
      if (i == code.length || nextColor != currentColor) {
        final segment = code.substring(runStart, i);
        spans.add(
          TextSpan(
            text: segment,
            style: currentColor == null ? baseStyle : baseStyle.copyWith(color: currentColor),
          ),
        );
        runStart = i;
        currentColor = nextColor;
      }
    }

    return TextSpan(style: baseStyle, children: spans);
  }
}
