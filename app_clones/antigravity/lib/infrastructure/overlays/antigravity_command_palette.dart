import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

/// Command Palette modal (`⌘K`, `⌘P`, `⌘⇧P`, `⌘⇧K`) matching `S17` and `S18`.
class AntigravityCommandPaletteModal extends StatefulWidget {
  const AntigravityCommandPaletteModal({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  State<AntigravityCommandPaletteModal> createState() => _AntigravityCommandPaletteModalState();
}

class _AntigravityCommandPaletteModalState extends State<AntigravityCommandPaletteModal> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  final _keyboardFocusNode = FocusNode();
  var _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  List<_PaletteEntry> _buildEntries() {
    final category = widget.controller.commandPaletteCategory ?? CommandPaletteCategory.conversations;
    final query = _searchController.text.trim().toLowerCase();
    final entries = <_PaletteEntry>[];

    switch (category) {
      case CommandPaletteCategory.conversations:
        for (final conv in widget.controller.conversations) {
          if (conv.isArchived) {
            continue;
          }
          final project = widget.controller.projectById(conv.projectId);
          final snippet = conv.turns.isNotEmpty
              ? conv.turns.first.markdownText.replaceAll(RegExp(r"\s+"), " ").trim()
              : "";
          if (query.isEmpty ||
              conv.title.toLowerCase().contains(query) ||
              snippet.toLowerCase().contains(query) ||
              (project?.name.toLowerCase().contains(query) ?? false)) {
            entries.add(
              _PaletteEntry(
                title: conv.title,
                projectLabel: project?.name ?? "",
                snippet: snippet,
                trailing: conv.updatedAgo,
                onExecute: () {
                  widget.controller.selectConversation(conv.id);
                  widget.controller.closeCommandPalette();
                },
              ),
            );
          }
        }
      case CommandPaletteCategory.files:
        for (final file in widget.controller.activeProject.files) {
          if (file.isFolder) {
            continue;
          }
          if (query.isEmpty ||
              file.name.toLowerCase().contains(query) ||
              file.path.toLowerCase().contains(query)) {
            entries.add(
              _PaletteEntry(
                title: file.name,
                projectLabel: file.path,
                trailing: widget.controller.activeProject.name,
                icon: FileTypeBadge(filename: file.name),
                onExecute: () {
                  widget.controller.openFileTab(file.path);
                  widget.controller.closeCommandPalette();
                },
              ),
            );
          }
        }
      case CommandPaletteCategory.commands:
        final allCommands = <_PaletteEntry>[
          _PaletteEntry(
            title: "New Conversation",
            trailing: "⌘N",
            icon: const Icon(Icons.edit_square, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.createNewConversation();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Open Conversation Picker",
            trailing: "⌘K",
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.openCommandPalette(CommandPaletteCategory.conversations);
            },
          ),
          _PaletteEntry(
            title: "Split Conversation Horizontally",
            trailing: "⌘D",
            icon: const Icon(Icons.splitscreen_outlined, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.openSplitView(horizontal: true);
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Toggle Left Sidebar",
            trailing: "⌘B",
            icon: const Icon(Icons.view_sidebar_outlined, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.toggleSidebar();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Toggle Overview Panel",
            trailing: "⌘.",
            icon: const Icon(Icons.layers_outlined, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.toggleOverviewPanel();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Toggle Side Panel",
            trailing: "⌘⌥B",
            icon: const Icon(Icons.vertical_split_outlined, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.toggleSidePanel();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Maximize Side Panel",
            trailing: "⌘⇧M",
            icon: const Icon(Icons.fullscreen_rounded, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.toggleMaximizeSidePanel();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Open Review Changes",
            trailing: "⌘⇧R",
            icon: const Icon(Icons.difference_outlined, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.openReviewTab();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Open Terminal",
            trailing: "⌃`",
            icon: const Icon(Icons.terminal_rounded, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.openTerminalTab();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Open Built-in Browser",
            trailing: "",
            icon: const Icon(Icons.public_rounded, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.openBrowserTab();
              widget.controller.closeCommandPalette();
            },
          ),
          _PaletteEntry(
            title: "Find in Pane",
            trailing: "⌘F",
            icon: const Icon(Icons.search_rounded, size: 15, color: AntigravityColors.textSecondary),
            onExecute: () {
              widget.controller.closeCommandPalette();
              widget.controller.openFindBar();
            },
          ),
        ];
        for (final cmd in allCommands) {
          if (query.isEmpty || cmd.title.toLowerCase().contains(query)) {
            entries.add(cmd);
          }
        }
      case CommandPaletteCategory.projects:
        for (final project in widget.controller.projects) {
          if (query.isEmpty ||
              project.name.toLowerCase().contains(query) ||
              project.rootPath.toLowerCase().contains(query)) {
            entries.add(
              _PaletteEntry(
                title: project.name,
                projectLabel: project.rootPath,
                trailing: project.defaultBranch,
                icon: const Icon(Icons.folder_outlined, size: 15, color: AntigravityColors.textSecondary),
                onExecute: () {
                  final firstConv = widget.controller.conversationsForProject(project.id).firstOrNull;
                  if (firstConv != null) {
                    widget.controller.selectConversation(firstConv.id);
                  } else {
                    widget.controller.createNewConversation(projectId: project.id);
                  }
                  widget.controller.closeCommandPalette();
                },
              ),
            );
          }
        }
    }

    return entries;
  }

  String _placeholderFor(CommandPaletteCategory category) => switch (category) {
        CommandPaletteCategory.conversations => "Search conversations…",
        CommandPaletteCategory.files => "Search files in ${widget.controller.activeProject.name}…",
        CommandPaletteCategory.commands => "Type a command…",
        CommandPaletteCategory.projects => "Switch workspace project…",
      };

  TextSpan _highlightQuery(String text, String query, TextStyle baseStyle) {
    if (query.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final spans = <InlineSpan>[];
    var start = 0;
    while (true) {
      final idx = lower.indexOf(q, start);
      if (idx < 0) {
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start), style: baseStyle));
        }
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx), style: baseStyle));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + q.length),
          style: baseStyle.copyWith(
            color: AntigravityColors.primaryBlue,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      start = idx + q.length;
    }
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.controller.commandPaletteCategory ?? CommandPaletteCategory.conversations;
    final query = _searchController.text.trim();
    final entries = _buildEntries();
    final clampedIndex = entries.isEmpty ? 0 : _selectedIndex.clamp(0, entries.length - 1);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.controller.closeCommandPalette,
      child: ColoredBox(
        color: const Color(0x88000000),
        child: Align(
          alignment: const Alignment(0, -0.58),
          child: GestureDetector(
            onTap: () {},
            child: KeyboardListener(
              focusNode: _keyboardFocusNode,
              onKeyEvent: (event) {
                if (event is! KeyDownEvent) {
                  return;
                }
                if (event.logicalKey == LogicalKeyboardKey.escape) {
                  widget.controller.closeCommandPalette();
                } else if (event.logicalKey == LogicalKeyboardKey.arrowDown && entries.isNotEmpty) {
                  setState(() => _selectedIndex = (clampedIndex + 1) % entries.length);
                } else if (event.logicalKey == LogicalKeyboardKey.arrowUp && entries.isNotEmpty) {
                  setState(() => _selectedIndex = (clampedIndex - 1 + entries.length) % entries.length);
                } else if (event.logicalKey == LogicalKeyboardKey.enter && entries.isNotEmpty) {
                  entries[clampedIndex].onExecute();
                }
              },
              child: Container(
                width: 620,
                constraints: const BoxConstraints(maxHeight: 420),
                decoration: BoxDecoration(
                  color: const Color(0xFF101014),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF282830)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xCC000000),
                      blurRadius: 36,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Single-row top bar matching `S17` / `S18`:
                    // `[Conversations ⌄]` pill dropdown + inline search input + filter icon
                    Container(
                      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Color(0xFF22222A)),
                        ),
                      ),
                      child: Row(
                        children: [
                          PopupMenuButton<CommandPaletteCategory>(
                            tooltip: "Switch search category",
                            color: AntigravityColors.elevatedCard,
                            elevation: 10,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: AntigravityColors.hairlineBorder),
                            ),
                            onSelected: (cat) {
                              setState(() => _selectedIndex = 0);
                              widget.controller.openCommandPalette(cat);
                            },
                            itemBuilder: (context) => [
                              for (final cat in CommandPaletteCategory.values)
                                PopupMenuItem<CommandPaletteCategory>(
                                  value: cat,
                                  height: 34,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          cat.label,
                                          style: const TextStyle(
                                            color: AntigravityColors.textPrimary,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      if (cat == category)
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 14,
                                          color: AntigravityColors.primaryBlue,
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF202026),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: const Color(0xFF2E2E36)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    category.label,
                                    style: const TextStyle(
                                      color: AntigravityColors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 15,
                                    color: AntigravityColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              key: const Key("antigravity_command_palette_input"),
                              controller: _searchController,
                              focusNode: _focusNode,
                              onChanged: (_) => setState(() => _selectedIndex = 0),
                              onSubmitted: (_) {
                                if (entries.isNotEmpty) {
                                  entries[clampedIndex].onExecute();
                                }
                              },
                              style: const TextStyle(
                                color: AntigravityColors.textPrimary,
                                fontSize: 14.5,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: _placeholderFor(category),
                                hintStyle: const TextStyle(
                                  color: AntigravityColors.textMuted,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.filter_list_rounded,
                            size: 16,
                            color: AntigravityColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                    // Results list
                    Flexible(
                      child: entries.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                "No matching results",
                                style: TextStyle(color: AntigravityColors.textMuted, fontSize: 13),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              itemCount: entries.length,
                              itemBuilder: (context, index) {
                                final entry = entries[index];
                                final isSelected = index == clampedIndex;
                                final isConversation = category == CommandPaletteCategory.conversations;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  child: InkWell(
                                    key: Key("antigravity_palette_item_$index"),
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: entry.onExecute,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: isConversation ? 9 : 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected ? const Color(0xFF1E1E24) : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          if (entry.icon != null) ...[
                                            SizedBox(width: 20, child: Center(child: entry.icon)),
                                            const SizedBox(width: 10),
                                          ],
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text.rich(
                                                        _highlightQuery(
                                                          entry.title,
                                                          query,
                                                          const TextStyle(
                                                            color: AntigravityColors.textPrimary,
                                                            fontSize: 13.5,
                                                            fontWeight: FontWeight.w500,
                                                          ),
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    if (entry.projectLabel.isNotEmpty) ...[
                                                      const SizedBox(width: 8),
                                                      if (isConversation) ...[
                                                        const Icon(
                                                          Icons.folder_outlined,
                                                          size: 13,
                                                          color: AntigravityColors.textMuted,
                                                        ),
                                                        const SizedBox(width: 4),
                                                      ],
                                                      Flexible(
                                                        child: Text(
                                                          entry.projectLabel,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                            color: AntigravityColors.textMuted,
                                                            fontSize: 12.5,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                if (entry.snippet.isNotEmpty) ...[
                                                  const SizedBox(height: 3),
                                                  Text.rich(
                                                    _highlightQuery(
                                                      entry.snippet,
                                                      query,
                                                      const TextStyle(
                                                        color: AntigravityColors.textMuted,
                                                        fontSize: 12.5,
                                                      ),
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          if (entry.trailing.isNotEmpty) ...[
                                            const SizedBox(width: 12),
                                            ShortcutKeyHint(
                                              entry.trailing,
                                              fontSize: 12,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteEntry {
  const _PaletteEntry({
    required this.title,
    this.projectLabel = "",
    this.snippet = "",
    required this.trailing,
    this.icon,
    required this.onExecute,
  });

  final String title;
  final String projectLabel;
  final String snippet;
  final String trailing;
  final Widget? icon;
  final VoidCallback onExecute;
}
