import "dart:convert";
import "dart:typed_data";

import "package:http/http.dart" as http;

/// Resolved Open Graph metadata for a bordered Medium link preview card (`S10`).
class MediumLinkPreviewMetadata {
  const MediumLinkPreviewMetadata({
    required this.url,
    required this.title,
    required this.description,
    required this.domain,
    this.thumbnailUrl,
    this.thumbnailBytes,
  });

  final String url;
  final String title;
  final String description;
  final String domain;
  final String? thumbnailUrl;
  final Uint8List? thumbnailBytes;
}

/// Resolved oEmbed metadata for a Medium 16:9 embedded video card (`+ -> Add a video`).
class MediumVideoEmbedMetadata {
  const MediumVideoEmbedMetadata({
    required this.url,
    required this.title,
    required this.authorName,
    required this.provider,
    this.thumbnailUrl,
    this.thumbnailBytes,
  });

  final String url;
  final String title;
  final String authorName;
  final String provider;
  final String? thumbnailUrl;
  final Uint8List? thumbnailBytes;
}

/// Fetches real remote metadata & thumbnails for pasted URLs and video embeds.
abstract interface class MediumEmbedResolver {
  Future<MediumLinkPreviewMetadata?> resolveLinkPreview(String rawUrl);

  Future<MediumVideoEmbedMetadata?> resolveVideoEmbed(String rawUrl);
}

/// Live HTTP implementation backed by Open Graph HTML meta tags and YouTube / Vimeo oEmbed.
class HttpMediumEmbedResolver implements MediumEmbedResolver {
  static const _requestTimeout = Duration(seconds: 8);
  static const _headers = <String, String>{
    "User-Agent": "Mozilla/5.0 (compatible; MediumCloneEmbedBot/1.0)",
    "Accept": "text/html,application/xhtml+xml,application/json;q=0.9,*/*;q=0.8",
  };

  static final _metaTagRegex = RegExp(r"<meta\s+[^>]+>", caseSensitive: false);
  static final _titleTagRegex = RegExp(r"<title[^>]*>([\s\S]*?)</title>", caseSensitive: false);
  static final _attrRegex = RegExp(
    r'''([a-zA-Z0-9_:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
    caseSensitive: false,
  );

  /// Normalizes a user-pasted URL string into a valid `http(s)` URI when possible.
  static Uri? normalizeUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final normalized = trimmed.contains("://") ? trimmed : "https://$trimmed";
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return null;
    }
    if (uri.scheme != "http" && uri.scheme != "https") {
      return null;
    }
    return uri;
  }

  /// Extracts a YouTube 11-character video ID from standard watch, short, or embed URLs.
  static String? extractYouTubeVideoId(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host == "youtu.be" || host == "www.youtu.be") {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (host.contains("youtube.com")) {
      final v = uri.queryParameters["v"];
      if (v != null && v.isNotEmpty) {
        return v;
      }
      if (uri.pathSegments.length >= 2 &&
          (uri.pathSegments.first == "embed" || uri.pathSegments.first == "shorts")) {
        return uri.pathSegments[1];
      }
    }
    return null;
  }

  static String _decodeHtmlEntities(String input) {
    return input
        .replaceAll("&amp;", "&")
        .replaceAll("&quot;", '"')
        .replaceAll("&#34;", '"')
        .replaceAll("&#39;", "'")
        .replaceAll("&apos;", "'")
        .replaceAll("&lt;", "<")
        .replaceAll("&gt;", ">")
        .replaceAll("&mdash;", "—")
        .replaceAll("&ndash;", "–")
        .replaceAll("&nbsp;", " ")
        .replaceAll(RegExp(r"\s+"), " ")
        .trim();
  }

  static Map<String, String> parseOpenGraphMeta(String html) {
    final result = <String, String>{};
    for (final match in _metaTagRegex.allMatches(html)) {
      final tag = match.group(0)!;
      String? key;
      String? content;
      for (final attr in _attrRegex.allMatches(tag)) {
        final name = attr.group(1)!.toLowerCase();
        final value = attr.group(2) ?? attr.group(3) ?? "";
        if (name == "property" || name == "name") {
          key = value.toLowerCase();
        } else if (name == "content") {
          content = value;
        }
      }
      if (key != null && content != null && content.isNotEmpty && !result.containsKey(key)) {
        result[key] = _decodeHtmlEntities(content);
      }
    }
    return result;
  }

  const HttpMediumEmbedResolver({this.client});

  final http.Client? client;

  Future<http.Response?> _get(Uri uri) async {
    final ownedClient = client == null ? http.Client() : null;
    final activeClient = client ?? ownedClient!;
    try {
      return await activeClient.get(uri, headers: _headers).timeout(_requestTimeout);
    } catch (_) {
      return null;
    } finally {
      ownedClient?.close();
    }
  }

  Future<Uint8List?> _fetchImageBytes(String? rawImageUrl, {Uri? baseUri}) async {
    if (rawImageUrl == null || rawImageUrl.trim().isEmpty) {
      return null;
    }
    Uri? imageUri = Uri.tryParse(rawImageUrl.trim());
    if (imageUri == null) {
      return null;
    }
    if (!imageUri.hasScheme && baseUri != null) {
      imageUri = baseUri.resolveUri(imageUri);
    }
    if (imageUri.scheme != "http" && imageUri.scheme != "https") {
      return null;
    }
    final res = await _get(imageUri);
    if (res == null || res.statusCode != 200 || res.bodyBytes.isEmpty) {
      return null;
    }
    final contentType = res.headers["content-type"]?.toLowerCase() ?? "";
    if (contentType.isNotEmpty && !contentType.startsWith("image/")) {
      return null;
    }
    return res.bodyBytes;
  }

  @override
  Future<MediumLinkPreviewMetadata?> resolveLinkPreview(String rawUrl) async {
    final uri = normalizeUri(rawUrl);
    if (uri == null) {
      return null;
    }

    final response = await _get(uri);
    if (response == null || response.statusCode < 200 || response.statusCode >= 400) {
      return null;
    }

    final html = utf8.decode(response.bodyBytes, allowMalformed: true);
    final meta = parseOpenGraphMeta(html);
    final htmlTitleMatch = _titleTagRegex.firstMatch(html);
    final htmlTitle = htmlTitleMatch != null ? _decodeHtmlEntities(htmlTitleMatch.group(1)!) : "";

    final domain = uri.host.replaceFirst(RegExp(r"^www\."), "");
    final title = meta["og:title"] ?? meta["twitter:title"] ?? (htmlTitle.isNotEmpty ? htmlTitle : domain);
    final description = meta["og:description"] ?? meta["twitter:description"] ?? meta["description"] ?? "";
    final imageRaw = meta["og:image"] ?? meta["twitter:image"];

    String? resolvedImageUrl;
    if (imageRaw != null && imageRaw.isNotEmpty) {
      final parsed = Uri.tryParse(imageRaw);
      resolvedImageUrl = parsed == null ? null : (parsed.hasScheme ? parsed.toString() : uri.resolveUri(parsed).toString());
    }
    final imageBytes = await _fetchImageBytes(resolvedImageUrl, baseUri: uri);

    return MediumLinkPreviewMetadata(
      url: uri.toString(),
      title: title,
      description: description,
      domain: domain,
      thumbnailUrl: resolvedImageUrl,
      thumbnailBytes: imageBytes,
    );
  }

  @override
  Future<MediumVideoEmbedMetadata?> resolveVideoEmbed(String rawUrl) async {
    final uri = normalizeUri(rawUrl);
    if (uri == null) {
      return null;
    }

    final host = uri.host.toLowerCase();
    final isYouTube = host.contains("youtube.com") || host.contains("youtu.be");
    final isVimeo = host.contains("vimeo.com");

    Uri? oEmbedUri;
    if (isYouTube) {
      oEmbedUri = Uri.https("www.youtube.com", "/oembed", {
        "url": uri.toString(),
        "format": "json",
      });
    } else if (isVimeo) {
      oEmbedUri = Uri.https("vimeo.com", "/api/oembed.json", {
        "url": uri.toString(),
      });
    } else {
      return null;
    }

    final response = await _get(oEmbedUri);
    if (response == null || response.statusCode != 200) {
      return null;
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    final title = (decoded["title"] as String?)?.trim() ?? "";
    if (title.isEmpty) {
      return null;
    }
    final authorName = (decoded["author_name"] as String?)?.trim() ?? "";
    final provider = (decoded["provider_name"] as String?)?.trim() ?? (isVimeo ? "Vimeo" : "YouTube");
    String? thumbnailUrl = (decoded["thumbnail_url"] as String?)?.trim();
    Uint8List? thumbnailBytes;

    // Prefer YouTube's native 16:9 `maxresdefault.jpg` (no 4:3 black letterbox bars) when available.
    if (isYouTube) {
      final videoId = extractYouTubeVideoId(uri);
      if (videoId != null) {
        final maxResUrl = "https://i.ytimg.com/vi/$videoId/maxresdefault.jpg";
        final maxResBytes = await _fetchImageBytes(maxResUrl);
        if (maxResBytes != null) {
          thumbnailUrl = maxResUrl;
          thumbnailBytes = maxResBytes;
        }
      }
    }

    thumbnailBytes ??= await _fetchImageBytes(thumbnailUrl);

    return MediumVideoEmbedMetadata(
      url: uri.toString(),
      title: title,
      authorName: authorName,
      provider: provider,
      thumbnailUrl: thumbnailUrl,
      thumbnailBytes: thumbnailBytes,
    );
  }
}
