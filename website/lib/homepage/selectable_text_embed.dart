import "package:jaspr/jaspr.dart";
import "package:website/homepage/home_flutter_embeds.dart";

/// Client island that mounts the live Flutter [SelectableTextDemoApp] widget.
@client
class SelectableTextDemoEmbed extends StatelessComponent {
  const SelectableTextDemoEmbed({super.key});

  @override
  Component build(BuildContext context) => HomeFlutterEmbeds.buildSelectableText();
}
