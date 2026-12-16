import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/network/slack_link_unfurl_service.dart";

const _kRequestTimeout = Duration(seconds: 6);
const int _kMaxHtmlBytes = 256 * 1024;
const int _kMaxImageBytes = 3 * 1024 * 1024;
const int _kMaxFaviconBytes = 128 * 1024;
const _kUserAgent =
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36";

final Map<String, SlackLinkUnfurl?> _unfurlCache = {};
final Map<String, Future<SlackLinkUnfurl?>> _inFlight = {};

Future<SlackLinkUnfurl?> fetchSlackLinkUnfurlPlatform(
  String url, {
  bool bypassTestHttpOverrides = false,
}) {
  if (_unfurlCache.containsKey(url)) {
    return Future<SlackLinkUnfurl?>.syncValue(_unfurlCache[url]);
  }
  final existing = _inFlight[url];
  if (existing != null) {
    return existing;
  }

  final future = _fetchAndCache(url, bypassTestHttpOverrides: bypassTestHttpOverrides);
  _inFlight[url] = future;
  return future;
}

Future<SlackLinkUnfurl?> _fetchAndCache(
  String url, {
  required bool bypassTestHttpOverrides,
}) async {
  try {
    final result = bypassTestHttpOverrides
        ? await Zone.root.run(() => _fetchInternal(url, bypassTestHttpOverrides: true))
        : await _fetchInternal(url, bypassTestHttpOverrides: false);
    if (result != null) {
      _unfurlCache[url] = result;
    }
    return result;
  } catch (_) {
    return null;
  } finally {
    unawaited(_inFlight.remove(url));
  }
}

Future<SlackLinkUnfurl?> _fetchInternal(
  String url, {
  required bool bypassTestHttpOverrides,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != "http" && uri.scheme != "https")) {
    return null;
  }

  final client = _createHttpClient(bypassTestHttpOverrides: bypassTestHttpOverrides);
  try {
    final pageResult = await _getBytes(
      client,
      uri,
      accept: "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
      maxBytes: _kMaxHtmlBytes,
    );
    if (pageResult == null) {
      return null;
    }

    final contentType = pageResult.contentType.toLowerCase();
    if (contentType.isNotEmpty &&
        !contentType.contains("html") &&
        !contentType.contains("xml") &&
        !contentType.contains("text/plain")) {
      return null;
    }

    final html = utf8.decode(pageResult.bytes, allowMalformed: true);
    final parsed = parseOpenGraphHtml(html, pageResult.finalUri);
    if (parsed == null) {
      return null;
    }

    // Fetch real preview image and favicon concurrently
    Uint8List? imageBytes;
    double? imageAspectRatio;
    String? sizeLabel;
    Uint8List? faviconBytes;

    await Future.wait([
      if (parsed.imageUrl != null)
        _downloadRasterImage(client, parsed.imageUrl!, maxBytes: _kMaxImageBytes).then((bytes) async {
          if (bytes != null) {
            imageBytes = bytes;
            sizeLabel = formatUnfurlByteSize(bytes.length);
            imageAspectRatio = await _probeImageAspectRatio(bytes);
          }
        }),
      if (parsed.faviconUrl != null)
        _downloadRasterImage(client, parsed.faviconUrl!, maxBytes: _kMaxFaviconBytes).then((bytes) {
          faviconBytes = bytes;
        }),
    ]);

    return SlackLinkUnfurl(
      url: url,
      siteName: parsed.siteName,
      title: parsed.title,
      description: parsed.description,
      accentColor: parsed.accentColor,
      sizeLabel: sizeLabel,
      imageUrl: imageBytes != null ? parsed.imageUrl : null,
      imageBytes: imageBytes,
      imageAspectRatio: imageAspectRatio,
      faviconUrl: faviconBytes != null ? parsed.faviconUrl : null,
      faviconBytes: faviconBytes,
    );
  } finally {
    client.close(force: true);
  }
}

Future<double?> _probeImageAspectRatio(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final width = frame.image.width;
    final height = frame.image.height;
    frame.image.dispose();
    codec.dispose();
    if (width > 0 && height > 0) {
      return width / height;
    }
  } catch (_) {
    // Fall back to intrinsic layout if probe fails.
  }
  return null;
}

HttpClient _createHttpClient({required bool bypassTestHttpOverrides}) {
  return (bypassTestHttpOverrides
      ? HttpOverrides.runWithHttpOverrides(HttpClient.new, _DirectHttpOverrides())
      : HttpClient())
    ..connectionTimeout = _kRequestTimeout
    ..idleTimeout = _kRequestTimeout
    ..userAgent = _kUserAgent;
}

class _DirectHttpOverrides extends HttpOverrides {}

Future<Uint8List?> _downloadRasterImage(
  HttpClient client,
  String imageUrl, {
  required int maxBytes,
}) async {
  final uri = Uri.tryParse(imageUrl);
  if (uri == null || (uri.scheme != "http" && uri.scheme != "https")) {
    return null;
  }
  final res = await _getBytes(
    client,
    uri,
    accept: "image/png,image/jpeg,image/webp,image/gif,*/*;q=0.5",
    maxBytes: maxBytes,
  );
  if (res == null || !isSupportedRasterImageBytes(res.bytes)) {
    return null;
  }
  return res.bytes;
}

Future<_HttpBytesResponse?> _getBytes(
  HttpClient client,
  Uri uri, {
  required String accept,
  required int maxBytes,
}) async {
  try {
    final request = await client.getUrl(uri).timeout(_kRequestTimeout);
    request
      ..followRedirects = true
      ..maxRedirects = 5
      ..headers.set(HttpHeaders.userAgentHeader, _kUserAgent)
      ..headers.set(HttpHeaders.acceptHeader, accept)
      ..headers.set(HttpHeaders.acceptLanguageHeader, "en-US,en;q=0.9");

    final response = await request.close().timeout(_kRequestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.drain<void>();
      return null;
    }

    final finalUri = response.redirects.isNotEmpty
        ? uri.resolveUri(response.redirects.last.location)
        : uri;
    final contentType = response.headers.contentType?.mimeType ?? "";

    final builder = BytesBuilder(copy: false);
    final completer = Completer<Uint8List>();
    late StreamSubscription<List<int>> sub;

    sub = response.listen(
      (chunk) {
        final remaining = maxBytes - builder.length;
        if (remaining <= 0) {
          return;
        }
        if (chunk.length <= remaining) {
          builder.add(chunk);
        } else {
          builder.add(chunk.sublist(0, remaining));
          unawaited(sub.cancel());
          if (!completer.isCompleted) {
            completer.complete(builder.takeBytes());
          }
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.complete(builder.takeBytes());
        }
      },
      onError: (Object err) {
        if (!completer.isCompleted) {
          completer.completeError(err);
        }
      },
      cancelOnError: true,
    );

    final bytes = await completer.future.timeout(_kRequestTimeout);
    if (bytes.isEmpty) {
      return null;
    }
    return _HttpBytesResponse(
      bytes: bytes,
      finalUri: finalUri,
      contentType: contentType,
    );
  } catch (_) {
    return null;
  }
}

class _HttpBytesResponse {
  const _HttpBytesResponse({
    required this.bytes,
    required this.finalUri,
    required this.contentType,
  });

  final Uint8List bytes;
  final Uri finalUri;
  final String contentType;
}
