import "package:web/web.dart" as web;

/// Updates the browser tab favicon to the Super Messenger mark while viewing `/super-messenger`.
void setSuperMessengerFavicon() {
  _setFavicon(href: "super_messenger_favicon.svg", type: "image/svg+xml");
}

/// Restores the default Super Editor favicon when leaving `/super-messenger`.
void restoreDefaultFavicon() {
  _setFavicon(href: "favicon.png", type: "image/png");
}

void _setFavicon({
  required String href,
  required String type,
}) {
  final head = web.document.head;
  if (head == null) {
    return;
  }

  final existing = web.document.querySelector('link[rel~="icon"]') as web.HTMLLinkElement?;
  if (existing != null) {
    existing
      ..type = type
      ..href = href;
    return;
  }

  final link = (web.document.createElement("link") as web.HTMLLinkElement)
    ..rel = "icon"
    ..type = type
    ..href = href;
  head.append(link);
}
