import "package:bear/features/workspace/home_screen.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";

/// Root widget for the Bear 3.0.7 Super Editor clone.
class BearApp extends StatefulWidget {
  const BearApp({
    super.key,
    this.initialDarkTheme = false,
    this.initialNotes,
    this.initialSelectedNoteId,
  });

  final bool initialDarkTheme;
  final List<BearNote>? initialNotes;
  final String? initialSelectedNoteId;

  @override
  State<BearApp> createState() => _BearAppState();
}

class _BearAppState extends State<BearApp> {
  late bool _isDarkTheme;

  @override
  void initState() {
    super.initState();
    _isDarkTheme = widget.initialDarkTheme;
  }

  void _toggleTheme() {
    setState(() {
      _isDarkTheme = !_isDarkTheme;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bearTheme = _isDarkTheme ? BearThemeData.dark : BearThemeData.redGraphiteLight;

    return BearTheme(
      data: bearTheme,
      child: LiquidGlassWidgets.wrap(
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          title: "Bear",
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: bearTheme.brightness,
            colorScheme: ColorScheme.fromSeed(
              seedColor: bearTheme.accent,
              brightness: bearTheme.brightness,
            ),
            fontFamily: BearThemeData.bodyFontFamily,
            useMaterial3: true,
          ),
          home: HomeScreen(
            isDarkTheme: _isDarkTheme,
            onToggleTheme: _toggleTheme,
            initialNotes: widget.initialNotes,
            initialSelectedNoteId: widget.initialSelectedNoteId,
          ),
        ),
      ),
    );
  }
}

/// Legacy alias retained for compatibility.
class DashApp extends BearApp {
  const DashApp({super.key});
}
