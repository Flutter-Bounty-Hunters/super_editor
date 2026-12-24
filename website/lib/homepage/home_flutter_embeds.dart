import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:jaspr_flutter_embed/jaspr_flutter_embed.dart";

@Import.onWeb(
  "flutter_widgets/home_embeds_barrel.dart",
  show: [
    #FeaturedEditorApp,
    #SuperTextFieldDemoApp,
    #SelectableTextDemoApp,
    #AttributedTextDemoApp,
  ],
)
// ignore: always_use_package_imports
import "home_flutter_embeds.imports.dart" deferred as home_embeds;

/// Shared deferred Flutter embed builders used by the homepage `@client` widgets.
abstract final class HomeFlutterEmbeds {
  static Component buildFeaturedEditor() {
    return FlutterEmbedView.deferred(
      styles: Styles(
        width: 100.percent,
        height: 100.percent,
      ),
      constraints: ViewConstraints(
        minWidth: 280,
        minHeight: 400,
        maxWidth: double.infinity,
        maxHeight: double.infinity,
      ),
      loader: const div(classes: "se-editor-placeholder", [
        h1([Component.text("A supercharged rich text editor for Flutter")]),
        p([
          strong([Component.text("The missing WYSIWYG editor")]),
          Component.text(" for Flutter."),
        ]),
        p([
          Component.text("Open source and "),
          u([Component.text("built natively for Flutter.")]),
          Component.text(" Comes with a modular architecture that allows you to customize it to your needs."),
        ]),
        p([Component.text("Try it right here >>")]),
      ]),
      loadLibrary: home_embeds.loadLibrary(),
      builder: () => home_embeds.FeaturedEditorApp(),
    );
  }

  static Component buildSuperTextField() {
    return FlutterEmbedView.deferred(
      styles: Styles(
        width: 100.percent,
        height: 48.px,
      ),
      constraints: ViewConstraints(
        minWidth: 240,
        minHeight: 48,
        maxWidth: double.infinity,
        maxHeight: 48,
      ),
      loader: const div(classes: "se-tool-input-placeholder", [
        Component.text("start typing here..."),
      ]),
      loadLibrary: home_embeds.loadLibrary(),
      builder: () => home_embeds.SuperTextFieldDemoApp(),
    );
  }

  static Component buildSelectableText() {
    return FlutterEmbedView.deferred(
      styles: Styles(
        width: 100.percent,
        height: 68.px,
      ),
      constraints: ViewConstraints(
        minWidth: 240,
        minHeight: 68,
        maxWidth: double.infinity,
        maxHeight: 68,
      ),
      loader: const div(classes: "se-tool-selectable-placeholder", [
        Component.text("This text is "),
        Component.element(tag: "mark", children: [Component.text("selectable")]),
        Component.text(". The caret and selection rendering is custom."),
      ]),
      loadLibrary: home_embeds.loadLibrary(),
      builder: () => home_embeds.SelectableTextDemoApp(),
    );
  }

  static Component buildAttributedText() {
    return FlutterEmbedView.deferred(
      styles: Styles(
        width: 100.percent,
        height: 290.px,
      ),
      constraints: ViewConstraints(
        minWidth: 240,
        minHeight: 290,
        maxWidth: double.infinity,
        maxHeight: 290,
      ),
      loader: const div(classes: "se-attributed-placeholder", [
        Component.text("Loading interactive AttributedText demo..."),
      ]),
      loadLibrary: home_embeds.loadLibrary(),
      builder: () => home_embeds.AttributedTextDemoApp(),
    );
  }
}
