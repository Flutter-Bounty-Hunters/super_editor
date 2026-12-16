import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/theme/slack_avatar.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Result of Slack's `Add link` modal (`⌘⇧U`, `S05`).
@immutable
class SlackLinkModalResult {
  const SlackLinkModalResult({
    required this.text,
    required this.url,
  });

  final String text;
  final String url;
}

/// Shows Slack's `Add link` modal dialog (`Text` + `Link` + `Cancel` + green `Save`).
Future<SlackLinkModalResult?> showSlackAddLinkDialog(
  BuildContext context, {
  String initialText = "",
  String initialUrl = "",
}) {
  final palette = SlackTheme.of(context);
  return showDialog<SlackLinkModalResult>(
    context: context,
    builder: (dialogContext) => SlackTheme(
      palette: palette,
      child: _SlackAddLinkDialog(
        initialText: initialText,
        initialUrl: initialUrl,
      ),
    ),
  );
}

class _SlackAddLinkDialog extends StatefulWidget {
  const _SlackAddLinkDialog({
    required this.initialText,
    required this.initialUrl,
  });

  final String initialText;
  final String initialUrl;

  @override
  State<_SlackAddLinkDialog> createState() => _SlackAddLinkDialogState();
}

class _SlackAddLinkDialogState extends State<_SlackAddLinkDialog> {
  late final TextEditingController _textController;
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText);
    _urlController = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _textController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      return;
    }
    Navigator.of(context).pop(
      SlackLinkModalResult(text: _textController.text.trim(), url: url),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    return Dialog(
      backgroundColor: palette.popoverBg,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
        side: BorderSide(color: palette.popoverBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Add link",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: palette.secondaryMutedInk, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _DialogFieldLabel(label: "Text", palette: palette),
              const SizedBox(height: 6),
              _SlackDialogTextField(
                controller: _textController,
                hintText: "Release notes",
                palette: palette,
                autofocus: widget.initialText.isEmpty,
              ),
              const SizedBox(height: 14),
              _DialogFieldLabel(label: "Link", palette: palette),
              const SizedBox(height: 6),
              _SlackDialogTextField(
                controller: _urlController,
                hintText: "https://slack.com/features",
                palette: palette,
                autofocus: widget.initialText.isNotEmpty,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.primaryInk,
                      side: BorderSide(color: palette.composerBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.sendButtonActiveBg,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text("Save"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows Slack's `Create a snippet` modal (`S12`, `⌘⇧Enter`).
Future<SlackCodeSnippet?> showSlackCodeSnippetDialog(
  BuildContext context, {
  String initialCode = "",
}) {
  final palette = SlackTheme.of(context);
  return showDialog<SlackCodeSnippet>(
    context: context,
    builder: (dialogContext) => SlackTheme(
      palette: palette,
      child: _SlackCodeSnippetDialog(initialCode: initialCode),
    ),
  );
}

class _SlackCodeSnippetDialog extends StatefulWidget {
  const _SlackCodeSnippetDialog({required this.initialCode});

  final String initialCode;

  @override
  State<_SlackCodeSnippetDialog> createState() => _SlackCodeSnippetDialogState();
}

class _SlackCodeSnippetDialogState extends State<_SlackCodeSnippetDialog> {
  static const _languages = ["Python", "Dart", "TypeScript", "Bash", "JSON", "SQL", "Plain Text"];

  final _titleController = TextEditingController();
  late final TextEditingController _codeController;
  var _language = "Python";

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    return Dialog(
      backgroundColor: palette.popoverBg,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
        side: BorderSide(color: palette.popoverBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Create a code or text snippet",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: palette.secondaryMutedInk, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DialogFieldLabel(label: "Title (optional)", palette: palette),
                        const SizedBox(height: 5),
                        _SlackDialogTextField(
                          controller: _titleController,
                          hintText: "release_check.py",
                          palette: palette,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DialogFieldLabel(label: "Type", palette: palette),
                        const SizedBox(height: 5),
                        Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: palette.composerBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: palette.composerBorder),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _language,
                              isExpanded: true,
                              dropdownColor: palette.popoverBg,
                              style: TextStyle(
                                fontFamily: SlackTypography.primaryFontFamily,
                                fontSize: 14,
                                color: palette.primaryInk,
                              ),
                              items: [
                                for (final lang in _languages)
                                  DropdownMenuItem(value: lang, child: Text(lang)),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _language = v);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _DialogFieldLabel(label: "Content", palette: palette),
              const SizedBox(height: 5),
              TextField(
                controller: _codeController,
                minLines: 3,
                maxLines: 5,
                autofocus: true,
                style: TextStyle(
                  fontFamily: SlackTypography.monospaceFontFamily,
                  fontSize: 12.5,
                  color: palette.primaryInk,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  hintText: "# Paste or write code here...",
                  hintStyle: TextStyle(color: palette.tertiaryMutedInk),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  filled: true,
                  fillColor: palette.codeBlockBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: palette.composerBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: palette.linkAndMentionBlue),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.primaryInk,
                      side: BorderSide(color: palette.composerBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () {
                      final code = _codeController.text;
                      if (code.trim().isEmpty) {
                        return;
                      }
                      Navigator.of(context).pop(
                        SlackCodeSnippet(
                          title: _titleController.text.trim().isEmpty
                              ? "snippet.${_language.toLowerCase()}"
                              : _titleController.text.trim(),
                          language: _language,
                          code: code,
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.sendButtonActiveBg,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text("Create Snippet"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a native table creation dialog (accepts Markdown pipe table or TSV, `S13`).
Future<SlackTableData?> showSlackInsertTableDialog(BuildContext context) {
  final palette = SlackTheme.of(context);
  return showDialog<SlackTableData>(
    context: context,
    builder: (dialogContext) => SlackTheme(
      palette: palette,
      child: const _SlackInsertTableDialog(),
    ),
  );
}

class _SlackInsertTableDialog extends StatefulWidget {
  const _SlackInsertTableDialog();

  @override
  State<_SlackInsertTableDialog> createState() => _SlackInsertTableDialogState();
}

class _SlackInsertTableDialogState extends State<_SlackInsertTableDialog> {
  final _tableTextController = TextEditingController();

  @override
  void dispose() {
    _tableTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final parsed = tryParseSlackTable(_tableTextController.text);
    final canAttach = parsed != null;

    return Dialog(
      backgroundColor: palette.popoverBg,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
        side: BorderSide(color: palette.popoverBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Insert table",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: palette.secondaryMutedInk, size: 20),
                  ),
                ],
              ),
              Text(
                "Type or paste a Markdown pipe table or tab-separated spreadsheet rows.",
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 13,
                  color: palette.secondaryMutedInk,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tableTextController,
                autofocus: true,
                maxLines: 6,
                onChanged: (_) => setState(() {}),
                style: TextStyle(
                  fontFamily: SlackTypography.monospaceFontFamily,
                  fontSize: 13,
                  color: palette.primaryInk,
                ),
                decoration: InputDecoration(
                  hintText: "| Task | Owner | Hours |\n| --- | --- | --- |\n| Launch post | Jane | 6 |",
                  hintStyle: TextStyle(
                    fontFamily: SlackTypography.monospaceFontFamily,
                    fontSize: 13,
                    color: palette.tertiaryMutedInk,
                  ),
                  filled: true,
                  fillColor: palette.codeBlockBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: palette.composerBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: palette.linkAndMentionBlue),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.primaryInk,
                      side: BorderSide(color: palette.composerBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: canAttach ? () => Navigator.of(context).pop(parsed) : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.sendButtonActiveBg,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: palette.sendButtonDisabledBg,
                      disabledForegroundColor: palette.sendIconDisabledInk,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text("Attach Table"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Authentic Slack `Preferences` dialog opened from bottom-left Profile avatar (`S01`, `S04`, `S16`).
///
/// Houses Light Aubergine vs. Dark Color Mode and `Format messages with markup` preference
/// with zero invented showcase chrome.
Future<void> showSlackPreferencesDialog(
  BuildContext context,
  SlackWorkspaceController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final palette = controller.palette;
        return SlackTheme(
          palette: palette,
          child: Dialog(
            backgroundColor: palette.popoverBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
              side: BorderSide(color: palette.popoverBorder),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Preferences",
                            style: TextStyle(
                              fontFamily: SlackTypography.primaryFontFamily,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: palette.headerTitleInk,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: Icon(Icons.close_rounded, color: palette.secondaryMutedInk),
                        ),
                      ],
                    ),
                    Divider(color: palette.panelDivider),
                    const SizedBox(height: 10),
                    Text(
                      "Appearance",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Color Mode — Choose if Slack’s appearance should be light or dark.",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 13.5,
                        color: palette.secondaryMutedInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ThemeOptionCard(
                            label: "Light (Aubergine)",
                            previewSidebar: const Color(0xFF4A154B),
                            previewCanvas: const Color(0xFFFFFFFF),
                            isSelected: controller.colorMode == SlackColorMode.light,
                            palette: palette,
                            onTap: () => controller.setColorMode(SlackColorMode.light),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ThemeOptionCard(
                            label: "Dark",
                            previewSidebar: const Color(0xFF19121B),
                            previewCanvas: const Color(0xFF1B1D21),
                            isSelected: controller.colorMode == SlackColorMode.dark,
                            palette: palette,
                            onTap: () => controller.setColorMode(SlackColorMode.dark),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "Advanced — Input options",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => controller.setMarkupMode(enabled: !controller.isMarkupMode),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: controller.isMarkupMode,
                              activeColor: palette.linkAndMentionBlue,
                              onChanged: (v) => controller.setMarkupMode(enabled: v ?? false),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Format messages with markup",
                                    style: TextStyle(
                                      fontFamily: SlackTypography.primaryFontFamily,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.primaryInk,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "The text formatting toolbar won’t show in the composer. Raw markup like *bold*, _italic_, and `code` stays visible until you send.",
                                    style: TextStyle(
                                      fontFamily: SlackTypography.primaryFontFamily,
                                      fontSize: 12.5,
                                      color: palette.secondaryMutedInk,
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
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.label,
    required this.previewSidebar,
    required this.previewCanvas,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final Color previewSidebar;
  final Color previewCanvas;
  final bool isSelected;
  final SlackPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? palette.linkAndMentionBlue : palette.composerBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                width: 44,
                height: 30,
                decoration: BoxDecoration(
                  border: Border.all(color: palette.panelDivider),
                ),
                child: Row(
                  children: [
                    ColoredBox(
                      color: previewSidebar,
                      child: const SizedBox(width: 14, height: 30),
                    ),
                    Expanded(
                      child: ColoredBox(
                        color: previewCanvas,
                        child: const SizedBox(height: 30),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.primaryInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slack `⌘K` Quick Switcher command palette (`S01`, `ux_behaviors.md`).
Future<void> showSlackQuickSwitcherDialog(
  BuildContext context,
  SlackWorkspaceController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => _SlackQuickSwitcherDialog(controller: controller),
  );
}

class _SlackQuickSwitcherDialog extends StatefulWidget {
  const _SlackQuickSwitcherDialog({required this.controller});

  final SlackWorkspaceController controller;

  @override
  State<_SlackQuickSwitcherDialog> createState() => _SlackQuickSwitcherDialogState();
}

class _SlackQuickSwitcherDialogState extends State<_SlackQuickSwitcherDialog> {
  final _queryController = TextEditingController();
  var _query = "";

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final q = _query.trim().toLowerCase();
    final matchedChannels = widget.controller.channels.where((c) {
      if (q.isEmpty) {
        return true;
      }
      return c.name.toLowerCase().contains(q) || c.topic.toLowerCase().contains(q);
    }).toList(growable: false);

    return Dialog(
      backgroundColor: palette.popoverBg,
      alignment: const Alignment(0, -0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: palette.popoverBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
              child: TextField(
                controller: _queryController,
                autofocus: true,
                onChanged: (val) => setState(() => _query = val),
                onSubmitted: (_) {
                  if (matchedChannels.isNotEmpty) {
                    widget.controller.selectChannel(matchedChannels.first.id);
                    Navigator.of(context).pop();
                  }
                },
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 16,
                  color: palette.primaryInk,
                ),
                decoration: InputDecoration(
                  hintText: "Search ${widget.controller.workspaceName} channels and people...",
                  hintStyle: TextStyle(color: palette.tertiaryMutedInk),
                  prefixIcon: Icon(Icons.search_rounded, color: palette.secondaryMutedInk),
                  border: InputBorder.none,
                ),
              ),
            ),
            Divider(height: 1, color: palette.panelDivider),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: matchedChannels.length,
                itemBuilder: (context, index) {
                  final ch = matchedChannels[index];
                  final dmUser = ch.dmUserId != null ? widget.controller.userById(ch.dmUserId!) : null;
                  return ListTile(
                    dense: true,
                    leading: dmUser != null
                        ? SlackAvatar(user: dmUser, size: 22, borderRadius: 4)
                        : Icon(Icons.tag_rounded, size: 18, color: palette.secondaryMutedInk),
                    title: Text(
                      ch.name,
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: palette.primaryInk,
                      ),
                    ),
                    subtitle: ch.topic.isNotEmpty
                        ? Text(
                            ch.topic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: palette.secondaryMutedInk),
                          )
                        : null,
                    onTap: () {
                      widget.controller.selectChannel(ch.id);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows Slack's `Create a channel` modal (`S01`).
Future<void> showSlackCreateChannelDialog(
  BuildContext context,
  SlackWorkspaceController controller,
) {
  final nameCtrl = TextEditingController();
  final topicCtrl = TextEditingController();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = SlackTheme.of(dialogContext);
      return Dialog(
        backgroundColor: palette.popoverBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
          side: BorderSide(color: palette.popoverBorder),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Create a channel",
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: palette.headerTitleInk,
                  ),
                ),
                const SizedBox(height: 14),
                _DialogFieldLabel(label: "Name", palette: palette),
                const SizedBox(height: 6),
                _SlackDialogTextField(
                  controller: nameCtrl,
                  hintText: "e.g. q4-launch",
                  palette: palette,
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                _DialogFieldLabel(label: "Topic (optional)", palette: palette),
                const SizedBox(height: 6),
                _SlackDialogTextField(
                  controller: topicCtrl,
                  hintText: "What is this channel about?",
                  palette: palette,
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.primaryInk,
                        side: BorderSide(color: palette.composerBorder),
                      ),
                      child: const Text("Cancel"),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) {
                          return;
                        }
                        controller.createChannel(nameCtrl.text, topic: topicCtrl.text.trim());
                        Navigator.of(dialogContext).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.sendButtonActiveBg,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text("Create"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Shows Slack's `⌘/` Keyboard Shortcuts reference modal (`ux_behaviors.md` §3).
Future<void> showSlackShortcutsDialog(BuildContext context) {
  const shortcuts = <(String, String)>[
    ("Bold / Italic / Underline", "⌘B / ⌘I / ⌘U"),
    ("Strikethrough", "⌘⇧X"),
    ("Add hyperlink", "⌘⇧U"),
    ("Inline code / Code block", "⌘⇧C / ⌘⌥⇧C"),
    ("Blockquote", "⌘⇧9"),
    ("Ordered / Bulleted list", "⌘⇧7 / ⌘⇧8"),
    ("Apply Markdown formatting", "⌘⇧F"),
    ("Send / New line", "Enter / ⇧Enter"),
    ("Convert to Code Snippet", "⌘⇧Enter"),
    ("Edit last message", "↑ (in empty composer)"),
    ("Quick Switcher", "⌘K"),
    ("Search in channel", "⌘F"),
    ("Previous / Next channel", "⌥↑ / ⌥↓"),
  ];

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = SlackTheme.of(dialogContext);
      return Dialog(
        backgroundColor: palette.popoverBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
          side: BorderSide(color: palette.popoverBorder),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Keyboard shortcuts",
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: palette.headerTitleInk,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: Icon(Icons.close_rounded, color: palette.secondaryMutedInk),
                    ),
                  ],
                ),
                Divider(color: palette.panelDivider),
                for (final (label, keys) in shortcuts)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontFamily: SlackTypography.primaryFontFamily,
                              fontSize: 13.5,
                              color: palette.primaryInk,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: palette.codeBlockBg,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: palette.composerBorder),
                          ),
                          child: Text(
                            keys,
                            style: TextStyle(
                              fontFamily: SlackTypography.monospaceFontFamily,
                              fontSize: 11.5,
                              color: palette.secondaryMutedInk,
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
      );
    },
  );
}

class _DialogFieldLabel extends StatelessWidget {
  const _DialogFieldLabel({required this.label, required this.palette});

  final String label;
  final SlackPalette palette;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontFamily: SlackTypography.primaryFontFamily,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: palette.primaryInk,
      ),
    );
  }
}

class _SlackDialogTextField extends StatelessWidget {
  const _SlackDialogTextField({
    required this.controller,
    required this.hintText,
    required this.palette,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final SlackPalette palette;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        onSubmitted: onSubmitted,
        style: TextStyle(
          fontFamily: SlackTypography.primaryFontFamily,
          fontSize: 14,
          color: palette.primaryInk,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: palette.tertiaryMutedInk, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          filled: true,
          fillColor: palette.composerBg,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.composerBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.linkAndMentionBlue, width: 1.5),
          ),
        ),
      ),
    );
  }
}
