import "package:material_ui/material_ui.dart";
import "package:website/homepage/flutter_widgets/featured_editor.dart";

/// Standalone Flutter app wrapper for embedding [FeaturedEditor] inside the
/// Jaspr homepage via `jaspr_flutter_embed`.
class FeaturedEditorApp extends StatelessWidget {
  const FeaturedEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: "Aeonik",
      ),
      home: Material(
        color: Colors.white,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final displayMode = constraints.maxWidth <= 540 ? DisplayMode.compact : DisplayMode.wide;
            return FeaturedEditor(displayMode: displayMode);
          },
        ),
      ),
    );
  }
}
