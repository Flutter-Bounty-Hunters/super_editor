import "package:jaspr/jaspr.dart";
import "package:website/homepage/home_flutter_embeds.dart";

/// Client island that mounts the live Flutter [FeaturedEditorApp] hero widget.
@client
class FeaturedEditorEmbed extends StatelessComponent {
  const FeaturedEditorEmbed({super.key});

  @override
  Component build(BuildContext context) => HomeFlutterEmbeds.buildFeaturedEditor();
}
