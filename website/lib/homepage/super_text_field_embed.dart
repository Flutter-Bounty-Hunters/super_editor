import "package:jaspr/jaspr.dart";
import "package:website/homepage/home_flutter_embeds.dart";

/// Client island that mounts the live Flutter [SuperTextFieldDemoApp] widget.
@client
class SuperTextFieldDemoEmbed extends StatelessComponent {
  const SuperTextFieldDemoEmbed({super.key});

  @override
  Component build(BuildContext context) => HomeFlutterEmbeds.buildSuperTextField();
}
