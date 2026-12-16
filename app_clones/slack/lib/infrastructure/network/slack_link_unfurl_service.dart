import "dart:typed_data";

import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/network/slack_link_unfurl_stub.dart"
    if (dart.library.io) "package:slack/infrastructure/network/slack_link_unfurl_io.dart" as platform;

/// Asynchronous fetcher that resolves a live URL into a [SlackLinkUnfurl],
/// or returns `null` if the URL cannot be unfurled.
typedef SlackLinkUnfurlFetcher = Future<SlackLinkUnfurl?> Function(String url);

/// Parsed OpenGraph / HTML metadata extracted from a webpage's `<head>`.
@immutable
class ParsedOpenGraphMetadata {
  const ParsedOpenGraphMetadata({
    required this.siteName,
    required this.title,
    required this.description,
    required this.accentColor,
    this.imageUrl,
    this.faviconUrl,
  });

  final String siteName;
  final String title;
  final String description;
  final Color accentColor;
  final String? imageUrl;
  final String? faviconUrl;
}

/// Fetches real OpenGraph / HTML metadata, preview image, and favicon for [url].
///
/// Uses an in-memory session cache so repeated links resolve instantaneously.
/// Returns `null` when [url] is invalid, unreachable, or has no unfurlable metadata.
Future<SlackLinkUnfurl?> fetchSlackLinkUnfurl(
  String url, {
  bool bypassTestHttpOverrides = false,
}) {
  return platform.fetchSlackLinkUnfurlPlatform(
    url,
    bypassTestHttpOverrides: bypassTestHttpOverrides,
  );
}

/// Parses OpenGraph (`og:*`), Twitter Card (`twitter:*`), standard HTML `<title>` /
/// `<meta name="description">`, `theme-color`, and `<link rel="icon">` tags from [html].
ParsedOpenGraphMetadata? parseOpenGraphHtml(String html, Uri pageUri) {
  final headEnd = html.toLowerCase().indexOf("</head>");
  final head = headEnd != -1 ? html.substring(0, headEnd) : html;

  final metaByProperty = <String, String>{};
  final metaByName = <String, String>{};

  for (final tagMatch in _metaTagRegExp.allMatches(head)) {
    final attrs = _parseTagAttributes(tagMatch.group(1) ?? "");
    final content = attrs["content"];
    if (content == null || content.trim().isEmpty) {
      continue;
    }
    final decoded = _cleanText(decodeHtmlEntities(content));
    final property = attrs["property"]?.toLowerCase();
    final name = attrs["name"]?.toLowerCase();
    if (property != null && property.isNotEmpty) {
      metaByProperty.putIfAbsent(property, () => decoded);
    }
    if (name != null && name.isNotEmpty) {
      metaByName.putIfAbsent(name, () => decoded);
    }
  }

  String? pageTitle;
  final titleMatch = _titleTagRegExp.firstMatch(head);
  if (titleMatch != null) {
    final cleaned = _cleanText(decodeHtmlEntities(titleMatch.group(1) ?? ""));
    if (cleaned.isNotEmpty) {
      pageTitle = cleaned;
    }
  }

  final rawTitle = metaByProperty["og:title"] ??
      metaByName["twitter:title"] ??
      metaByProperty["twitter:title"] ??
      pageTitle;
  final rawDescription = metaByProperty["og:description"] ??
      metaByName["twitter:description"] ??
      metaByProperty["twitter:description"] ??
      metaByName["description"] ??
      "";
  final rawImage = metaByProperty["og:image"] ??
      metaByProperty["og:image:secure_url"] ??
      metaByName["twitter:image"] ??
      metaByProperty["twitter:image"];

  if ((rawTitle == null || rawTitle.isEmpty) &&
      rawDescription.isEmpty &&
      (rawImage == null || rawImage.isEmpty)) {
    return null;
  }

  final host = pageUri.host.replaceFirst(RegExp(r"^www\."), "");
  final rawSiteName = metaByProperty["og:site_name"];
  final siteName = (rawSiteName != null && rawSiteName.isNotEmpty)
      ? rawSiteName
      : _formatHostAsSiteName(host);

  final title = (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : siteName;
  final imageUrl = _resolveHttpUrl(rawImage, pageUri);
  final faviconUrl = _pickBestFaviconUrl(head, pageUri);
  final accentColor = _parseThemeColor(metaByName["theme-color"]) ?? _fallbackAccentForHost(host);

  return ParsedOpenGraphMetadata(
    siteName: siteName,
    title: title,
    description: rawDescription,
    accentColor: accentColor,
    imageUrl: imageUrl,
    faviconUrl: faviconUrl,
  );
}

/// Formats a byte count into Slack's compact size label (e.g. `"98 kB"`, `"1.2 MB"`).
String formatUnfurlByteSize(int byteCount) {
  if (byteCount < 1024) {
    return "$byteCount B";
  }
  final kb = byteCount / 1024.0;
  if (kb < 1024) {
    return "${kb.round()} kB";
  }
  final mb = kb / 1024.0;
  return "${mb.toStringAsFixed(1)} MB";
}

/// Returns true if [bytes] begin with a PNG, JPEG, GIF, or WebP magic header
/// supported by Flutter's `Image.memory` codec.
bool isSupportedRasterImageBytes(Uint8List bytes) {
  if (bytes.length < 12) {
    return false;
  }
  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
    return true;
  }
  // JPEG: FF D8 FF
  if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
    return true;
  }
  // GIF: GIF87a / GIF89a
  if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x38) {
    return true;
  }
  // WebP: RIFF....WEBP
  if (bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return true;
  }
  return false;
}

/// Decodes common named and numeric HTML character entities.
String decodeHtmlEntities(String input) {
  if (!input.contains("&")) {
    return input;
  }
  return input.replaceAllMapped(_htmlEntityRegExp, (match) {
    final token = match.group(1)!;
    if (token.startsWith("#x") || token.startsWith("#X")) {
      final code = int.tryParse(token.substring(2), radix: 16);
      return code != null ? String.fromCharCode(code) : match.group(0)!;
    }
    if (token.startsWith("#")) {
      final code = int.tryParse(token.substring(1));
      return code != null ? String.fromCharCode(code) : match.group(0)!;
    }
    return _namedEntities[token] ?? match.group(0)!;
  });
}

final _metaTagRegExp = RegExp(r"<meta\b([^>]*)/?>", caseSensitive: false, dotAll: true);
final _linkTagRegExp = RegExp(r"<link\b([^>]*)/?>", caseSensitive: false, dotAll: true);
final _titleTagRegExp = RegExp(r"<title\b[^>]*>(.*?)</title>", caseSensitive: false, dotAll: true);
final _attrRegExp = RegExp(
  r'''([a-zA-Z0-9:_-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))''',
  dotAll: true,
);
final _htmlEntityRegExp = RegExp("&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);");

const _namedEntities = <String, String>{
  "amp": "&",
  "lt": "<",
  "gt": ">",
  "quot": '"',
  "apos": "'",
  "nbsp": " ",
  "mdash": "—",
  "ndash": "–",
  "middot": "·",
  "bull": "•",
  "hellip": "…",
  "lsquo": "‘",
  "rsquo": "’",
  "ldquo": "“",
  "rdquo": "”",
  "copy": "©",
  "reg": "®",
  "trade": "™",
};

Map<String, String> _parseTagAttributes(String rawAttrs) {
  final map = <String, String>{};
  for (final m in _attrRegExp.allMatches(rawAttrs)) {
    final key = m.group(1)!.toLowerCase();
    final value = m.group(2) ?? m.group(3) ?? m.group(4) ?? "";
    map[key] = value;
  }
  return map;
}

String _cleanText(String value) {
  return value.replaceAll(RegExp(r"\s+"), " ").trim();
}

String? _resolveHttpUrl(String? raw, Uri baseUri) {
  if (raw == null || raw.trim().isEmpty) {
    return null;
  }
  final resolved = baseUri.resolve(raw.trim());
  if (resolved.scheme != "http" && resolved.scheme != "https") {
    return null;
  }
  return resolved.toString();
}

String? _pickBestFaviconUrl(String head, Uri pageUri) {
  String? bestRasterUrl;
  var bestScore = -1;

  for (final tagMatch in _linkTagRegExp.allMatches(head)) {
    final attrs = _parseTagAttributes(tagMatch.group(1) ?? "");
    final rel = (attrs["rel"] ?? "").toLowerCase();
    if (!rel.contains("icon")) {
      continue;
    }
    final resolved = _resolveHttpUrl(attrs["href"], pageUri);
    if (resolved == null) {
      continue;
    }
    final lowerUrl = resolved.toLowerCase();
    final type = (attrs["type"] ?? "").toLowerCase();
    final isSvg = lowerUrl.endsWith(".svg") || type.contains("svg");
    final isIco = lowerUrl.endsWith(".ico") || type.contains("x-icon") || type.contains("vnd.microsoft.icon");
    if (isSvg || isIco) {
      continue;
    }
    var score = 1;
    if (lowerUrl.contains(".png") || type.contains("png")) {
      score += 4;
    } else if (lowerUrl.contains(".webp") || lowerUrl.contains(".jpg") || lowerUrl.contains(".jpeg")) {
      score += 3;
    }
    if (rel == "icon" || rel == "shortcut icon") {
      score += 2;
    } else if (rel == "fluid-icon" || rel == "apple-touch-icon") {
      score += 1;
    }
    if (score > bestScore) {
      bestScore = score;
      bestRasterUrl = resolved;
    }
  }
  return bestRasterUrl;
}

Color? _parseThemeColor(String? raw) {
  if (raw == null) {
    return null;
  }
  final trimmed = raw.trim();
  final hexMatch = RegExp(r"^#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})$").firstMatch(trimmed);
  if (hexMatch == null) {
    return null;
  }
  var hex = hexMatch.group(1)!;
  if (hex.length == 3) {
    hex = "${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}";
  }
  final parsed = int.tryParse(hex, radix: 16);
  if (parsed == null) {
    return null;
  }
  return Color(0xFF000000 | parsed);
}

String _formatHostAsSiteName(String host) {
  if (host.isEmpty) {
    return "Web";
  }
  final parts = host.split(".");
  final base = parts.length >= 2 ? parts[parts.length - 2] : parts.first;
  if (base.isEmpty) {
    return host;
  }
  return "${base[0].toUpperCase()}${base.substring(1)}";
}

Color _fallbackAccentForHost(String host) {
  const palette = <Color>[
    Color(0xFF1264A3),
    Color(0xFF4A154B),
    Color(0xFF24292F),
    Color(0xFF007A5A),
    Color(0xFF6B4FBB),
    Color(0xFFD97706),
  ];
  var hash = 0;
  for (final codeUnit in host.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7FFFFFFF;
  }
  return palette[hash % palette.length];
}
