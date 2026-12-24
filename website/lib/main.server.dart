/// The entrypoint for the **server** (static pre-rendering) environment.
library;

import "package:jaspr/dom.dart";
import "package:jaspr/server.dart";
import "package:website/app.dart";
import "package:website/main.server.options.dart";

void main() {
  Jaspr.initializeApp(
    options: defaultServerOptions,
  );

  runApp(
    const Document(
      title: "Super Editor — Build any editor or composer in Flutter",
      meta: {
        "description":
            "Open-source Flutter engine for document editing, document viewing, user chat composing, and AI chat composing across desktop, tablet, and phone.",
      },
      head: [
        link(rel: "manifest", href: "/manifest.json"),
        link(rel: "stylesheet", href: "/styles/base.css"),
      ],
      body: App(),
    ),
  );
}
