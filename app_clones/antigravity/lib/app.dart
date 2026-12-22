import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/features/workspace/antigravity_workspace_shell.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Root widget for the Google Antigravity App clone.
class AntigravityApp extends StatefulWidget {
  const AntigravityApp({
    super.key,
    this.controller,
  });

  final AntigravityWorkspaceController? controller;

  @override
  State<AntigravityApp> createState() => _AntigravityAppState();
}

class _AntigravityAppState extends State<AntigravityApp> {
  late AntigravityWorkspaceController _controller;
  late bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AntigravityWorkspaceController();
  }

  @override
  void didUpdateWidget(covariant AntigravityApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller = widget.controller ?? AntigravityWorkspaceController();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Antigravity",
      debugShowCheckedModeBanner: false,
      theme: buildAntigravityThemeData(),
      home: AntigravityWorkspaceShell(controller: _controller),
    );
  }
}
