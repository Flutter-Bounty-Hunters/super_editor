import "package:jaspr/jaspr.dart";
import "package:website/homepage/home_flutter_embeds.dart";

/// Client island that mounts the live Flutter [AttributedTextDemoApp] widget.
@client
class AttributedTextDemoEmbed extends StatelessComponent {
  const AttributedTextDemoEmbed({super.key});

  @override
  Component build(BuildContext context) => HomeFlutterEmbeds.buildAttributedText();
}
