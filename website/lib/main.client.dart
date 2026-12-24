/// The entrypoint for the **client** browser environment.
library;

import "package:jaspr/client.dart";
import "package:website/main.client.options.dart";

void main() {
  Jaspr.initializeApp(
    options: defaultClientOptions,
  );

  runApp(const ClientApp());
}
