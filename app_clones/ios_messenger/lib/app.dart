import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/screens/conversation_screen.dart";
import "package:ios_messenger/screens/messages_inbox_screen.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";

/// Apple Messages (iOS 26) clone powered by `SuperEditor`.
class IOSMessengerApp extends StatefulWidget {
  const IOSMessengerApp({
    super.key,
    this.controller,
    this.themeMode = ThemeMode.system,
    this.initialThreadId,
    this.startInInbox = false,
  });

  final MessagesController? controller;
  final ThemeMode themeMode;
  final String? initialThreadId;
  final bool startInInbox;

  @override
  State<IOSMessengerApp> createState() => _IOSMessengerAppState();
}

class _IOSMessengerAppState extends State<IOSMessengerApp> {
  late MessagesController _controller;
  late bool _ownsController;
  late bool _showingInbox;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        MessagesController(initialThreadId: widget.initialThreadId);
    _showingInbox = widget.startInInbox;
  }

  @override
  void didUpdateWidget(covariant IOSMessengerApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller = widget.controller ??
          MessagesController(initialThreadId: widget.initialThreadId);
    } else if (widget.initialThreadId != oldWidget.initialThreadId &&
        widget.initialThreadId != null &&
        _ownsController) {
      _controller.selectThread(widget.initialThreadId!);
    }
    if (widget.startInInbox != oldWidget.startInInbox) {
      _showingInbox = widget.startInInbox;
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _openInbox() {
    _controller.closePanels();
    setState(() => _showingInbox = true);
  }

  void _openThread(String threadId) {
    _controller.selectThread(threadId);
    setState(() => _showingInbox = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Messages",
      debugShowCheckedModeBanner: false,
      themeMode: widget.themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        fontFamilyFallback: MessagesTypography.fontFallback,
        scaffoldBackgroundColor: MessagesPalette.light.canvasBackground,
        colorScheme: ColorScheme.light(
          primary: MessagesPalette.light.sendButtonBlue,
          surface: MessagesPalette.light.canvasBackground,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        fontFamilyFallback: MessagesTypography.fontFallback,
        scaffoldBackgroundColor: MessagesPalette.dark.canvasBackground,
        colorScheme: ColorScheme.dark(
          primary: MessagesPalette.dark.sendButtonBlue,
          surface: MessagesPalette.dark.canvasBackground,
        ),
        useMaterial3: true,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _showingInbox
            ? MessagesInboxScreen(
                key: const ValueKey("inbox"),
                controller: _controller,
                onOpenThread: _openThread,
              )
            : ConversationScreen(
                key: const ValueKey("conversation"),
                controller: _controller,
                onNavigateToInbox: _openInbox,
              ),
      ),
    );
  }
}
