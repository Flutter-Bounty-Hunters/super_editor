import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Categorized `340 px` Slack Emoji Picker popover (`S11`, `C03`) for both composer insertion
/// and message reaction picking.
class SlackEmojiPicker extends StatefulWidget {
  const SlackEmojiPicker({
    super.key,
    required this.onSelect,
  });

  final ValueChanged<SlackEmojiItem> onSelect;

  @override
  State<SlackEmojiPicker> createState() => _SlackEmojiPickerState();
}

class _SlackEmojiPickerState extends State<SlackEmojiPicker> {
  static const _categories = <(String, IconData)>[
    ("All", Icons.access_time_rounded),
    ("Smileys", Icons.emoji_emotions_outlined),
    ("Nature", Icons.eco_outlined),
    ("Food", Icons.local_cafe_outlined),
    ("Activities", Icons.celebration_outlined),
    ("Travel", Icons.rocket_launch_outlined),
    ("Objects", Icons.lightbulb_outline_rounded),
    ("Symbols", Icons.favorite_border_rounded),
  ];

  final _searchController = TextEditingController();
  var _selectedCategory = "All";
  var _query = "";
  SlackEmojiItem? _hoveredEmoji;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SlackEmojiItem> get _filteredEmojis {
    final q = _query.trim().toLowerCase();
    return slackEmojiCatalog.where((item) {
      if (_selectedCategory != "All" && item.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return item.shortcode.toLowerCase().contains(q) ||
          item.keywords.any((k) => k.toLowerCase().contains(q));
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final items = _filteredEmojis;
    final handy = slackEmojiCatalog.take(7).toList(growable: false);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: 340,
        height: 360,
        decoration: BoxDecoration(
          color: palette.popoverBg,
          borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
          border: Border.all(color: palette.popoverBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: palette.isDark ? 0.5 : 0.16),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category icon tabs
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: palette.panelDivider)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final (cat, icon) in _categories)
                    Tooltip(
                      message: cat,
                      child: InkWell(
                        onTap: () => setState(() => _selectedCategory = cat),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          width: 34,
                          height: 32,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _selectedCategory == cat
                                    ? palette.sendButtonActiveBg
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            icon,
                            size: 18,
                            color: _selectedCategory == cat
                                ? palette.sendButtonActiveBg
                                : palette.secondaryMutedInk,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Search box
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              child: SizedBox(
                height: 32,
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _query = val),
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 13.5,
                    color: palette.primaryInk,
                  ),
                  decoration: InputDecoration(
                    hintText: "Search emoji",
                    hintStyle: TextStyle(color: palette.tertiaryMutedInk, fontSize: 13.5),
                    prefixIcon: Icon(Icons.search_rounded, size: 17, color: palette.secondaryMutedInk),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    filled: true,
                    fillColor: palette.composerBg,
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
              ),
            ),

            // Section title
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
              child: Text(
                _query.isNotEmpty
                    ? "Search results"
                    : (_selectedCategory == "All" ? "Frequently used" : _selectedCategory),
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ),

            // Scrollable Emoji Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isHovered = _hoveredEmoji == item;
                  return MouseRegion(
                    onEnter: (_) => setState(() => _hoveredEmoji = item),
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => widget.onSelect(item),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: isHovered ? palette.composerActiveFormatPill : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Text(item.emoji, style: const TextStyle(fontSize: 21)),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Bottom Handy Reactions & hover preview bar (`S11`)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: palette.composerToolbarBg,
                border: Border(top: BorderSide(color: palette.panelDivider)),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(SlackLayout.popoverRadius),
                ),
              ),
              child: Row(
                children: [
                  if (_hoveredEmoji != null) ...[
                    Text(_hoveredEmoji!.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ":${_hoveredEmoji!.shortcode}:",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.primaryInk,
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      "Handy:",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.secondaryMutedInk,
                      ),
                    ),
                    const SizedBox(width: 6),
                    for (final item in handy)
                      InkWell(
                        onTap: () => widget.onSelect(item),
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: Text(item.emoji, style: const TextStyle(fontSize: 17)),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
