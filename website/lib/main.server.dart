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
      title: "SuperEditor - A supercharged rich text editor for Flutter",
      meta: {
        "description": "A supercharged rich text editor for Flutter",
      },
      head: [
        link(rel: "manifest", href: "/manifest.json"),
        link(rel: "stylesheet", href: "/styles/base.css"),
      ],
      body: App(),
    ),
  );
}
