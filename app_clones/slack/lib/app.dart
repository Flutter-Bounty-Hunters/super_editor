import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/features/workspace/slack_workspace_shell.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Root Flutter application for the Slack for Desktop (4.53.304) clone.
class SlackApp extends StatefulWidget {
  const SlackApp({
    super.key,
    this.controller,
    this.initialColorMode = SlackColorMode.light,
    this.onControllerReady,
    this.onMainComposerReady,
  });

  final SlackWorkspaceController? controller;
  final SlackColorMode initialColorMode;
  final ValueChanged<SlackWorkspaceController>? onControllerReady;
  final ValueChanged<SlackComposerHandle>? onMainComposerReady;

  @override
  State<SlackApp> createState() => _SlackAppState();
}

class _SlackAppState extends State<SlackApp> {
  late final SlackWorkspaceController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        SlackWorkspaceController(initialColorMode: widget.initialColorMode);
    widget.onControllerReady?.call(_controller);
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
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final palette = _controller.palette;
        return MaterialApp(
          title: "Slack — ${_controller.workspaceName}",
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            brightness: palette.isDark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: palette.topTitlebarBg,
            colorScheme: palette.isDark
                ? ColorScheme.dark(
                    primary: palette.linkAndMentionBlue,
                    surface: palette.mainCanvasBg,
                    onSurface: palette.primaryInk,
                  )
                : ColorScheme.light(
                    primary: palette.linkAndMentionBlue,
                    surface: palette.mainCanvasBg,
                    onSurface: palette.primaryInk,
                  ),
          ),
          home: SlackWorkspaceShell(
            controller: _controller,
            onMainComposerReady: widget.onMainComposerReady,
          ),
        );
      },
    );
  }
}
