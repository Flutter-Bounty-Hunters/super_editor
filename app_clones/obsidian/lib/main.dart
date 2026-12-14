import "package:flutter/foundation.dart";
import "package:macos_window_utils/macos_window_utils.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/app.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final isNativeMac = !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
  if (isNativeMac) {
    await _configureMacWindow();
  }

  runApp(
    ObsidianApp(
      showWindowTrafficLights: !isNativeMac,
    ),
  );
}

Future<void> _configureMacWindow() async {
  await WindowManipulator.initialize();

  // Display Obsidian's unified 40 px tab bar directly in the macOS titlebar region.
  await WindowManipulator.makeTitlebarTransparent();
  await WindowManipulator.hideTitle();
  await WindowManipulator.enableFullSizeContentView();

  // Match macOS toolbar height to Obsidian's tab strip.
  await WindowManipulator.addToolbar();
  await WindowManipulator.setToolbarStyle(toolbarStyle: NSWindowToolbarStyle.unifiedCompact);
}
