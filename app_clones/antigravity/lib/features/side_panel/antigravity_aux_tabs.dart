import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Source file viewer tab with line numbers and `Quote` action (`S06`, `S15`).
class AntigravityFileTabView extends StatelessWidget {
  const AntigravityFileTabView({
    super.key,
    required this.controller,
    required this.filePath,
  });

  final AntigravityWorkspaceController controller;
  final String filePath;

  ProjectFile? _findFile() {
    for (final file in controller.activeProject.files) {
      if (file.path == filePath || file.name == filePath) {
        return file;
      }
    }
    for (final project in controller.projects) {
      for (final file in project.files) {
        if (file.path == filePath || file.name == filePath) {
          return file;
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final file = _findFile();
    if (file == null) {
      return Center(
        child: Text(
          "File not found: $filePath",
          style: const TextStyle(color: AntigravityColors.textMuted, fontSize: 13),
        ),
      );
    }
    final lines = file.content.split("\n");

    return Column(
      children: [
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: const BoxDecoration(
            color: AntigravityColors.canvasPrimary,
            border: Border(bottom: BorderSide(color: AntigravityColors.dividerSubtle)),
          ),
          child: Row(
            children: [
              FileTypeBadge(filename: file.name, size: 13),
              const SizedBox(width: 8),
              Text(
                file.path,
                style: const TextStyle(
                  color: AntigravityColors.textSecondary,
                  fontSize: 12,
                  fontFamily: AntigravityTypography.monoFamily,
                ),
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  final excerpt = lines.take(4).join("\n");
                  controller.addQuotedContext(
                    sourceLabel: file.name,
                    quotedText: excerpt,
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.format_quote_rounded, size: 13.5, color: AntigravityColors.textSecondary),
                      SizedBox(width: 4),
                      Text(
                        "Quote",
                        style: TextStyle(color: AntigravityColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: AntigravityColors.codeBlockBg,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              itemCount: lines.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(
                          "${index + 1}",
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontFamily: AntigravityTypography.monoFamily,
                            fontSize: 12,
                            color: AntigravityColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SelectableText.rich(
                          _highlightCodeLine(lines[index]),
                          style: const TextStyle(
                            fontFamily: AntigravityTypography.monoFamily,
                            fontSize: 12.5,
                            height: 1.5,
                            color: AntigravityColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

TextSpan _highlightCodeLine(String text) {
  final tokenRegex = RegExp(
    r"('(?:\\.|[^'])*'|`(?:\\.|[^`])*`|\b(?:const|let|var|if|return|async|await|null|true|false|new|export|function|module|exports)\b|\b\d+\b|\b(?:require|prepare|get|all|post|status|json|describe|it|expect|request|Router)\b|\berror\b(?=:))",
  );
  final spans = <InlineSpan>[];
  var cursor = 0;
  for (final match in tokenRegex.allMatches(text)) {
    if (match.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, match.start)));
    }
    final tok = match.group(0)!;
    Color color;
    if (tok.startsWith("'") || tok.startsWith("`")) {
      color = const Color(0xFF98C379);
    } else if (RegExp(r"^\d+$").hasMatch(tok)) {
      color = const Color(0xFFC678DD);
    } else if (tok == "error") {
      color = const Color(0xFFE06C75);
    } else if (const {
      "const",
      "let",
      "var",
      "if",
      "return",
      "async",
      "await",
      "null",
      "true",
      "false",
      "new",
      "export",
      "function",
      "module",
      "exports",
    }.contains(tok)) {
      color = const Color(0xFF56B6C2);
    } else {
      color = const Color(0xFFE5C07B);
    }
    spans.add(TextSpan(text: tok, style: TextStyle(color: color)));
    cursor = match.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor)));
  }
  return TextSpan(children: spans);
}

/// Interactive Workspace Terminal tab with simulated commands & Quote-to-Composer support.
class AntigravityTerminalTabView extends StatefulWidget {
  const AntigravityTerminalTabView({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  State<AntigravityTerminalTabView> createState() => _AntigravityTerminalTabViewState();
}

class _AntigravityTerminalTabViewState extends State<AntigravityTerminalTabView> {
  final _inputController = TextEditingController();
  final _lines = [
    r"$ npm test",
    "✔ GET /v1/bookmarks returns paginated list (12ms)",
    "✔ GET /v1/bookmarks/:id returns 200 for owned bookmark (6ms)",
    "✔ GET /v1/bookmarks/:id returns 404 for unknown id (4ms)",
    "✔ GET /v1/bookmarks/:id returns 404 for non-numeric id (3ms)",
    "✔ POST /v1/bookmarks validates required url field (5ms)",
    "ℹ tests 5 | pass 5 | fail 0",
  ];

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _runCommand(String raw) {
    final cmd = raw.trim();
    if (cmd.isEmpty) {
      return;
    }
    _inputController.clear();
    setState(() {
      if (cmd == "clear") {
        _lines.clear();
        return;
      }
      _lines.add("\$ $cmd");
      if (cmd == "git status") {
        _lines.add("On branch ${widget.controller.activeConversation.branchName}");
        for (final f in widget.controller.activeConversation.diffFiles) {
          _lines.add("  modified:   ${f.directory}/${f.filename}");
        }
      } else if (cmd == "ls") {
        final names = widget.controller.activeProject.files.map((f) => f.path).join("  ");
        _lines.add(names);
      } else if (cmd == "npm test") {
        _lines.add("ℹ tests 5 | pass 5 | fail 0");
      } else {
        _lines.add("Executed `$cmd` (exit 0)");
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AntigravityColors.codeBlockBg,
      child: Column(
        children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              color: AntigravityColors.canvasPrimary,
              border: Border(bottom: BorderSide(color: AntigravityColors.dividerSubtle)),
            ),
            child: Row(
              children: [
                const Icon(Icons.terminal_rounded, size: 14, color: AntigravityColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  "zsh — ${widget.controller.activeProject.name}",
                  style: const TextStyle(
                    color: AntigravityColors.textSecondary,
                    fontSize: 12,
                    fontFamily: AntigravityTypography.monoFamily,
                  ),
                ),
                const Spacer(),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    widget.controller.addQuotedContext(
                      sourceLabel: "Terminal",
                      quotedText: _lines.isEmpty ? "Terminal session" : _lines.last,
                    );
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      "Quote Output",
                      style: TextStyle(color: AntigravityColors.textSecondary, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _lines.length,
              itemBuilder: (context, index) {
                final line = _lines[index];
                final isPass = line.startsWith("✔") || line.startsWith("✓");
                final isInfo = line.startsWith("ℹ");
                final isPrompt = line.startsWith("\$");
                final displayText = (isPass || isInfo) ? line.substring(1).trimLeft() : line;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isPass) ...[
                        const Padding(
                          padding: EdgeInsets.only(top: 2, right: 7),
                          child: Icon(
                            Icons.check_rounded,
                            size: 13.5,
                            color: AntigravityColors.diffStatAdd,
                          ),
                        ),
                      ] else if (isInfo) ...[
                        const Padding(
                          padding: EdgeInsets.only(top: 2, right: 7),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 13.5,
                            color: AntigravityColors.linkBlue,
                          ),
                        ),
                      ],
                      Expanded(
                        child: SelectableText(
                          displayText,
                          style: TextStyle(
                            fontFamily: AntigravityTypography.monoFamily,
                            fontSize: 12.5,
                            height: 1.45,
                            color: isPass
                                ? AntigravityColors.diffAddedText
                                : isPrompt
                                    ? AntigravityColors.textPrimary
                                    : AntigravityColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AntigravityColors.dividerSubtle)),
            ),
            child: Row(
              children: [
                const Text(
                  "\$ ",
                  style: TextStyle(
                    fontFamily: AntigravityTypography.monoFamily,
                    fontSize: 12.5,
                    color: AntigravityColors.primaryBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    onSubmitted: _runCommand,
                    style: const TextStyle(
                      fontFamily: AntigravityTypography.monoFamily,
                      fontSize: 12.5,
                      color: AntigravityColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: "Run command (npm test, git status, ls, clear)…",
                      hintStyle: TextStyle(
                        fontFamily: AntigravityTypography.monoFamily,
                        fontSize: 12.5,
                        color: AntigravityColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Built-in Browser preview tab matching `S01` and Step 3 painted spec with full interactive controls.
class AntigravityBrowserTabView extends StatefulWidget {
  const AntigravityBrowserTabView({
    super.key,
    required this.url,
    this.controller,
  });

  final String url;
  final AntigravityWorkspaceController? controller;

  @override
  State<AntigravityBrowserTabView> createState() => _AntigravityBrowserTabViewState();
}

class _AntigravityBrowserTabViewState extends State<AntigravityBrowserTabView> {
  static const _locales = ["EN", "DE", "JA", "FR"];

  late final List<String> _history;
  late int _historyIndex;
  late final TextEditingController _urlController;
  final _urlFocusNode = FocusNode();
  var _isEditingUrl = false;
  var _showAnnouncementBanner = true;
  var _localeIndex = 0;

  String get _currentUrl => _history[_historyIndex];
  bool get _canGoBack => _historyIndex > 0;
  bool get _canGoForward => _historyIndex < _history.length - 1;

  String get _displayHost {
    return _currentUrl.replaceFirst(RegExp("^https?://"), "").replaceFirst(RegExp(r"/$"), "");
  }

  @override
  void initState() {
    super.initState();
    // Seed a prior history entry so Back appears active (#8A8B92) and Forward disabled (#47484F)
    // matching Screen 1, while allowing real Back/Forward navigation.
    _history = ["https://google.com", widget.url];
    _historyIndex = 1;
    _urlController = TextEditingController(text: _displayHost);
    _urlFocusNode.addListener(() {
      if (!_urlFocusNode.hasFocus && _isEditingUrl) {
        setState(() {
          _isEditingUrl = false;
          _urlController.text = _displayHost;
        });
      }
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _urlFocusNode.dispose();
    super.dispose();
  }

  void _navigateTo(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final normalized = trimmed.startsWith("http://") || trimmed.startsWith("https://")
        ? trimmed
        : "https://$trimmed";
    setState(() {
      if (_historyIndex < _history.length - 1) {
        _history.removeRange(_historyIndex + 1, _history.length);
      }
      _history.add(normalized);
      _historyIndex = _history.length - 1;
      _isEditingUrl = false;
      _urlController.text = _displayHost;
    });
  }

  void _goBack() {
    if (!_canGoBack) {
      return;
    }
    setState(() {
      _historyIndex--;
      _urlController.text = _displayHost;
    });
  }

  void _goForward() {
    if (!_canGoForward) {
      return;
    }
    setState(() {
      _historyIndex++;
      _urlController.text = _displayHost;
    });
  }

  void _reload() {
    widget.controller?.showTransientStatus("Reloaded $_displayHost");
  }

  @override
  Widget build(BuildContext context) {
    final isDownloadPage = _currentUrl.contains("/download");
    final isBlogPage = _currentUrl.contains("/blog");

    return Column(
      children: [
        // Browser chrome toolbar (`height: 40`, `y=40..80`, 26x26 buttons on 28px pitch)
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: const BoxDecoration(
            color: AntigravityColors.canvasPrimary,
            border: Border(bottom: BorderSide(color: AntigravityColors.dividerSubtle)),
          ),
          child: Row(
            children: [
              _BrowserToolbarIcon(
                key: const Key("antigravity_browser_back"),
                icon: Icons.arrow_back_rounded,
                tooltip: "Back",
                color: _canGoBack ? const Color(0xFF8A8B92) : const Color(0xFF47484F),
                onTap: _canGoBack ? _goBack : null,
              ),
              const SizedBox(width: 2),
              _BrowserToolbarIcon(
                key: const Key("antigravity_browser_forward"),
                icon: Icons.arrow_forward_rounded,
                tooltip: "Forward",
                color: _canGoForward ? const Color(0xFF8A8B92) : const Color(0xFF47484F),
                onTap: _canGoForward ? _goForward : null,
              ),
              const SizedBox(width: 2),
              _BrowserToolbarIcon(
                key: const Key("antigravity_browser_reload"),
                icon: Icons.refresh_rounded,
                tooltip: "Reload",
                color: const Color(0xFF8A8B92),
                onTap: _reload,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isEditingUrl = true;
                      _urlController.text = _displayHost;
                    });
                    _urlFocusNode.requestFocus();
                  },
                  child: Container(
                    height: 29,
                    padding: const EdgeInsets.only(left: 4, right: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101011),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _isEditingUrl ? AntigravityColors.primaryBlue : const Color(0xFF1C1C20),
                      ),
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => widget.controller?.showTransientStatus("Connection is secure (HTTPS)"),
                          child: const SizedBox(
                            width: 24,
                            height: 24,
                            child: Center(
                              child: Icon(Icons.tune_rounded, size: 13, color: Color(0xFF8A8B92)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _isEditingUrl
                              ? TextField(
                                  key: const Key("antigravity_browser_url_input"),
                                  controller: _urlController,
                                  focusNode: _urlFocusNode,
                                  style: const TextStyle(
                                    color: Color(0xFFEAEAEF),
                                    fontSize: 13,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onSubmitted: _navigateTo,
                                )
                              : Text(
                                  _displayHost,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFEAEAEF),
                                    fontSize: 13,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              _BrowserToolbarIcon(
                icon: Icons.download_outlined,
                tooltip: "Downloads",
                color: const Color(0xFF8A8B92),
                onTap: () => _navigateTo("https://antigravity.google/download"),
              ),
              const SizedBox(width: 2),
              _BrowserToolbarIcon(
                key: const Key("antigravity_browser_screenshot"),
                icon: Icons.photo_camera_outlined,
                tooltip: "Capture screenshot",
                color: const Color(0xFF8A8B92),
                onTap: () => widget.controller?.showTransientStatus("Captured browser screenshot"),
              ),
              const SizedBox(width: 2),
              _BrowserToolbarIcon(
                icon: Icons.open_in_new_rounded,
                tooltip: "Open in external browser",
                color: const Color(0xFF8A8B92),
                onTap: () => widget.controller?.showTransientStatus("Opened $_displayHost externally"),
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Colors.white,
            child: Column(
              children: [
                // Website nav bar (`height: 52`, `y=80..132`)
                Container(
                  height: 52,
                  padding: const EdgeInsets.only(left: 36, right: 30),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: Color(0xFFF0F0F1))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => _navigateTo("https://antigravity.google"),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AntigravityLogoMark(size: 17, monochrome: false),
                                  SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      "Google Antigravity",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFF1F1F24),
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _navigateTo("https://antigravity.google.com"),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 156),
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFE5E5E8)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Open web app",
                                style: TextStyle(
                                  color: Color(0xFF1F1F24),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.north_east_rounded, size: 13.5, color: Color(0xFF1F1F24)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => widget.controller?.showTransientStatus("Opened site navigation menu"),
                        child: Container(
                          width: 50,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFF121317),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Icon(Icons.menu_rounded, size: 17, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        key: const Key("antigravity_browser_locale_btn"),
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => setState(() => _localeIndex = (_localeIndex + 1) % _locales.length),
                        child: SizedBox(
                          height: 32,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.translate_rounded, size: 16, color: Color(0xFF3C4043)),
                                const SizedBox(width: 5),
                                Text(
                                  _locales[_localeIndex],
                                  style: const TextStyle(
                                    color: Color(0xFF3C4043),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: Color(0xFF5F6368)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Announcement strip (`height: 40`, `y=132..172`)
                if (_showAnnouncementBanner)
                  Container(
                    key: const Key("antigravity_browser_announcement"),
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8F9FA),
                      border: Border(bottom: BorderSide(color: Color(0xFFE8E8E9))),
                    ),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 36),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  constraints: const BoxConstraints(minWidth: 60),
                                  height: 19,
                                  padding: const EdgeInsets.symmetric(horizontal: 7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF202124),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.auto_awesome_rounded, size: 10.5, color: Colors.white),
                                      SizedBox(width: 4),
                                      Text(
                                        "NEW",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Flexible(
                                  child: Text(
                                    "Gemini 4 Neon and Orchestrator now in Google Antigravity",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Color(0xFF202124),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Container(
                                  width: 1,
                                  height: 13,
                                  color: const Color(0xFFD0D2D6),
                                ),
                                const SizedBox(width: 10),
                                InkWell(
                                  borderRadius: BorderRadius.circular(5),
                                  onTap: () => _navigateTo("https://antigravity.google/blog/gemini-4-neon"),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "Read post",
                                          style: TextStyle(
                                            color: Color(0xFF202124),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(Icons.arrow_forward_rounded, size: 13.5, color: Color(0xFF202124)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: 26,
                          top: 8,
                          child: InkWell(
                            key: const Key("antigravity_browser_dismiss_banner"),
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => setState(() => _showAnnouncementBanner = false),
                            child: const SizedBox(
                              width: 24,
                              height: 24,
                              child: Center(
                                child: Icon(Icons.close_rounded, size: 13, color: Color(0xFF5F6368)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Hero canvas with subtle Antigravity confetti field
                Expanded(
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: CustomPaint(painter: _HeroConfettiPainter()),
                      ),
                      Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 222, left: 10, right: 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AntigravityLogoMark(size: 25, monochrome: false),
                                  SizedBox(width: 8),
                                  Text(
                                    "Google Antigravity",
                                    style: TextStyle(
                                      color: Color(0xFF1F1F24),
                                      fontSize: 25,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 50),
                              Text(
                                isDownloadPage
                                    ? "Download Antigravity for\nmacOS, Windows, and Linux"
                                    : isBlogPage
                                        ? "Gemini 4 Neon & Orchestrator\nare now in Google Antigravity"
                                        : "Experience liftoff with the\nnext-gen agent platform",
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF121317),
                                  fontSize: 46,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: -1.5,
                                  height: 1.18,
                                ),
                              ),
                              const SizedBox(height: 60),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => _navigateTo("https://antigravity.google.com"),
                                    child: Container(
                                      constraints: const BoxConstraints(minWidth: 154),
                                      height: 44,
                                      padding: const EdgeInsets.symmetric(horizontal: 18),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8F8FB),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: const Color(0xFFE7E7ED)),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        "Open web app",
                                        style: TextStyle(
                                          color: Color(0xFF121317),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => _navigateTo("https://antigravity.google/download"),
                                    child: Container(
                                      constraints: const BoxConstraints(minWidth: 139),
                                      height: 45,
                                      padding: const EdgeInsets.symmetric(horizontal: 18),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF121317),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            "Download",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          SizedBox(width: 7),
                                          Icon(Icons.download_rounded, size: 15.5, color: Colors.white),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BrowserToolbarIcon extends StatelessWidget {
  const _BrowserToolbarIcon({
    super.key,
    required this.icon,
    required this.color,
    this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: SizedBox(
        width: 26,
        height: 26,
        child: Center(child: Icon(icon, size: 14, color: color)),
      ),
    );
    if (tooltip == null) {
      return child;
    }
    return Tooltip(message: tooltip, child: child);
  }
}

class _HeroConfettiPainter extends CustomPainter {
  const _HeroConfettiPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Deterministic subtle radial particle dashes matching the upper-left antigravity.google hero canvas
    const particles = [
      (0.06, 0.08, 0.3, Color(0xFF4285F4)),
      (0.11, 0.04, 0.9, Color(0xFF7B61FF)),
      (0.16, 0.10, -0.5, Color(0xFF4285F4)),
      (0.22, 0.06, 0.4, Color(0xFFEA4335)),
      (0.27, 0.14, 1.1, Color(0xFF7B61FF)),
      (0.32, 0.07, -0.3, Color(0xFF4285F4)),
      (0.39, 0.12, 0.7, Color(0xFFEA4335)),
      (0.45, 0.09, -0.8, Color(0xFFFBBC05)),
      (0.04, 0.18, 0.6, Color(0xFF7B61FF)),
      (0.09, 0.22, -0.4, Color(0xFF4285F4)),
      (0.14, 0.19, 1.0, Color(0xFFEA4335)),
      (0.19, 0.27, 0.2, Color(0xFF7B61FF)),
      (0.25, 0.23, -0.7, Color(0xFF4285F4)),
      (0.34, 0.21, 0.5, Color(0xFFEA4335)),
      (0.07, 0.33, -0.9, Color(0xFF4285F4)),
      (0.13, 0.37, 0.4, Color(0xFF7B61FF)),
      (0.20, 0.34, -0.2, Color(0xFFEA4335)),
      (0.05, 0.44, 0.8, Color(0xFF7B61FF)),
      (0.12, 0.48, -0.6, Color(0xFF4285F4)),
      (0.08, 0.57, 0.3, Color(0xFF7B61FF)),
    ];

    final paint = Paint()
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (final (fx, fy, angle, color) in particles) {
      paint.color = color.withValues(alpha: 0.52);
      final cx = size.width * fx;
      final cy = size.height * fy;
      canvas
        ..save()
        ..translate(cx, cy)
        ..rotate(angle)
        ..drawLine(const Offset(-2.5, 0), const Offset(2.5, 0), paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(covariant _HeroConfettiPainter oldDelegate) => false;
}

/// New Tab launcher page inside Side Panel (`docs: side-panel`).
class AntigravityNewTabView extends StatelessWidget {
  const AntigravityNewTabView({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final project = controller.activeProject;
    return ColoredBox(
      color: AntigravityColors.canvasPrimary,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Open in Side Panel",
                  style: TextStyle(
                    color: AntigravityColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                _LauncherTile(
                  icon: Icons.difference_outlined,
                  title: "Review Changes",
                  subtitle: "${controller.activeConversation.diffFiles.length} modified files",
                  onTap: controller.openReviewTab,
                ),
                _LauncherTile(
                  icon: Icons.terminal_rounded,
                  title: "Terminal",
                  subtitle: "zsh in ${project.name}",
                  onTap: controller.openTerminalTab,
                ),
                _LauncherTile(
                  icon: Icons.public_rounded,
                  title: "Browser Preview",
                  subtitle: "antigravity.google",
                  onTap: controller.openBrowserTab,
                ),
                if (project.files.any((f) => !f.isFolder)) ...[
                  const SizedBox(height: 12),
                  const Text(
                    "Project Files",
                    style: TextStyle(
                      color: AntigravityColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final file in project.files.where((f) => !f.isFolder).take(4))
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => controller.openFileTab(file.path),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        child: Row(
                          children: [
                            FileTypeBadge(filename: file.name, size: 13),
                            const SizedBox(width: 9),
                            Text(
                              file.path,
                              style: const TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LauncherTile extends StatelessWidget {
  const _LauncherTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AntigravityColors.elevatedCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AntigravityColors.cardBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: AntigravityColors.textSecondary),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AntigravityColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(color: AntigravityColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 16, color: AntigravityColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
