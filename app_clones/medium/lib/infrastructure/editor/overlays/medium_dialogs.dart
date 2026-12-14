import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/components/medium_editorial_artwork.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";

/// Medium's `...` Header Overflow Menu (`S12`, `248px` wide white/dark floating dropdown).
class MediumOverflowMenu extends StatelessWidget {
  const MediumOverflowMenu({
    super.key,
    required this.theme,
    required this.isDarkMode,
    required this.isUnlisted,
    required this.onShareDraftLink,
    required this.onChangeFeaturedImage,
    required this.onChangeDisplayMeta,
    required this.onToggleUnlisted,
    required this.onShowRevisionHistory,
    required this.onToggleShortcutsBar,
    required this.onToggleDarkMode,
    required this.onNewBlankDraft,
    required this.onLoadShowcaseStory,
  });

  final MediumThemeData theme;
  final bool isDarkMode;
  final bool isUnlisted;
  final VoidCallback onShareDraftLink;
  final VoidCallback onChangeFeaturedImage;
  final VoidCallback onChangeDisplayMeta;
  final VoidCallback onToggleUnlisted;
  final VoidCallback onShowRevisionHistory;
  final VoidCallback onToggleShortcutsBar;
  final VoidCallback onToggleDarkMode;
  final VoidCallback onNewBlankDraft;
  final VoidCallback onLoadShowcaseStory;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: const Offset(0, 1),
            child: CustomPaint(
              size: const Size(16, 8),
              painter: _UpwardPopoverCaretPainter(
                fillColor: theme.popoverSurface,
                borderColor: theme.popoverBorder,
              ),
            ),
          ),
          DecoratedBox(
            key: const Key("medium_overflow_menu"),
            decoration: BoxDecoration(
              color: theme.popoverSurface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: theme.popoverBorder),
              boxShadow: [
                BoxShadow(
                  color: theme.popoverShadow,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: SizedBox(
              width: MediumThemeData.overflowMenuWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _menuItem("Add to publication", onTap: onChangeDisplayMeta),
                _menuItem("Share draft link", key: const Key("medium_menu_share_draft"), onTap: onShareDraftLink),
                _menuItem("Share to X", onTap: onShareDraftLink),
                _menuItem(
                  isUnlisted ? "Unlisted: On" : "Manage unlisted setting",
                  key: const Key("medium_menu_unlisted"),
                  onTap: onToggleUnlisted,
                ),
                _menuItem(
                  "Change featured image",
                  key: const Key("medium_menu_featured_image"),
                  onTap: onChangeFeaturedImage,
                ),
                _menuItem(
                  "Change display title / subtitle",
                  key: const Key("medium_menu_display_meta"),
                  onTap: onChangeDisplayMeta,
                ),
                _menuItem("Change topics", onTap: onChangeDisplayMeta),
                _menuItem(
                  "See revision history",
                  key: const Key("medium_menu_revisions"),
                  onTap: onShowRevisionHistory,
                ),
                _menuItem("More settings", onTap: onChangeDisplayMeta),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1, color: theme.gutterHairline),
                ),
                _menuItem(
                  "Hints and keyboard shortcuts",
                  key: const Key("medium_menu_shortcuts"),
                  onTap: onToggleShortcutsBar,
                ),
                _menuItem(
                  isDarkMode ? "Switch to Light mode" : "Switch to Dark mode",
                  key: const Key("medium_menu_dark_mode"),
                  onTap: onToggleDarkMode,
                  trailing: Icon(
                    isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    size: 16,
                    color: theme.secondaryInk,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1, color: theme.gutterHairline),
                ),
                _menuItem(
                  "New blank story",
                  key: const Key("medium_menu_blank_story"),
                  onTap: onNewBlankDraft,
                ),
                _menuItem(
                  "Load editorial showcase",
                  key: const Key("medium_menu_showcase_story"),
                  onTap: onLoadShowcaseStory,
                ),
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _menuItem(String label, {Key? key, required VoidCallback onTap, Widget? trailing}) {
    return InkWell(
      key: key,
      onTap: onTap,
      hoverColor: theme.popoverHoverFill,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8.5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13.5,
                  color: theme.secondaryInk,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Full-canvas 2-column Story Preview & Publishing Modal (`S13`).
class MediumPublishModal extends StatefulWidget {
  const MediumPublishModal({
    super.key,
    required this.theme,
    required this.authorName,
    required this.initialTitle,
    required this.initialSubtitle,
    required this.initialTopics,
    required this.featuredImage,
    required this.onChooseFeaturedImage,
    required this.onPublish,
    required this.onClose,
  });

  final MediumThemeData theme;
  final String authorName;
  final String initialTitle;
  final String initialSubtitle;
  final List<String> initialTopics;
  final MediumImageNode? featuredImage;
  final VoidCallback onChooseFeaturedImage;
  final void Function({
    required String displayTitle,
    required String displaySubtitle,
    required List<String> topics,
    required bool notifySubscribers,
  }) onPublish;
  final VoidCallback onClose;

  @override
  State<MediumPublishModal> createState() => _MediumPublishModalState();
}

class _MediumPublishModalState extends State<MediumPublishModal> {
  late TextEditingController _titleController;
  late TextEditingController _subtitleController;
  final _topicController = TextEditingController();
  late List<String> _topics;
  var _notifySubscribers = false;
  var _meterStory = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _subtitleController = TextEditingController(text: widget.initialSubtitle);
    _topics = List<String>.from(widget.initialTopics);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  void _addTopic(String raw) {
    final cleaned = raw.replaceAll(",", "").trim();
    if (cleaned.isEmpty || _topics.length >= 5 || _topics.contains(cleaned)) {
      _topicController.clear();
      return;
    }
    setState(() {
      _topics.add(cleaned);
      _topicController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return Material(
      key: const Key("medium_publish_modal"),
      color: theme.canvasBackground,
      child: Stack(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 64),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 780;
                    final left = _buildPreviewColumn(theme);
                    final right = _buildPublishingColumn(theme);
                    if (isNarrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [left, const SizedBox(height: 40), right],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: 72),
                        Expanded(child: right),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Positioned(
            top: 24,
            right: 32,
            child: IconButton(
              key: const Key("medium_publish_modal_close"),
              onPressed: widget.onClose,
              icon: Icon(Icons.close_rounded, color: theme.secondaryInk, size: 24),
              tooltip: "Close",
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewColumn(MediumThemeData theme) {
    final featured = widget.featuredImage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Story Preview",
          style: TextStyle(
            fontFamily: MediumThemeData.sansFontFamily,
            fontFamilyFallback: MediumThemeData.sansFontFallback,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: theme.primaryInk,
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          key: const Key("medium_publish_preview_image"),
          onTap: widget.onChooseFeaturedImage,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.publishInputBackground,
                border: Border.all(color: theme.embedCardBorder),
              ),
              child: featured != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        MediumEditorialArtwork(scene: featured.scene),
                        Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xB3000000),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0x55FFFFFF)),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: Text(
                                "Change preview image",
                                style: TextStyle(
                                  fontFamily: MediumThemeData.sansFontFamily,
                                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                                  fontSize: 13.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          "Include a high-quality image in your story to make it more inviting to readers.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: MediumThemeData.sansFontFamily,
                            fontFamilyFallback: MediumThemeData.sansFontFallback,
                            fontSize: 13.5,
                            color: theme.secondaryInk,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          key: const Key("medium_publish_title_field"),
          controller: _titleController,
          maxLines: null,
          maxLength: 100,
          style: TextStyle(
            fontFamily: MediumThemeData.sansFontFamily,
            fontFamilyFallback: MediumThemeData.sansFontFallback,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: theme.primaryInk,
          ),
          decoration: InputDecoration(
            counterText: "",
            hintText: "Write a preview title",
            hintStyle: TextStyle(color: theme.placeholderInk),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.gutterHairline)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.primaryInk)),
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key("medium_publish_subtitle_field"),
          controller: _subtitleController,
          maxLines: null,
          maxLength: 140,
          style: TextStyle(
            fontFamily: MediumThemeData.sansFontFamily,
            fontFamilyFallback: MediumThemeData.sansFontFallback,
            fontSize: 14.5,
            height: 1.4,
            color: theme.secondaryInk,
          ),
          decoration: InputDecoration(
            counterText: "",
            hintText: "Write a preview subtitle...",
            hintStyle: TextStyle(color: theme.placeholderInk),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.gutterHairline)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.primaryInk)),
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
        const SizedBox(height: 16),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: MediumThemeData.sansFontFamily,
              fontFamilyFallback: MediumThemeData.sansFontFallback,
              fontSize: 12.5,
              height: 1.45,
              color: theme.secondaryInk,
            ),
            children: const [
              TextSpan(text: "Note: ", style: TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(
                text: "Changes here will affect how your story appears in public places like Medium’s homepage and in subscribers’ inboxes — not the contents of the story itself.",
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPublishingColumn(MediumThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: MediumThemeData.sansFontFamily,
              fontFamilyFallback: MediumThemeData.sansFontFallback,
              fontSize: 17,
              color: theme.primaryInk,
            ),
            children: [
              const TextSpan(text: "Publishing to: "),
              TextSpan(
                text: widget.authorName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          "Add or change topics (up to 5) so readers know what your story is about",
          style: TextStyle(
            fontFamily: MediumThemeData.sansFontFamily,
            fontFamilyFallback: MediumThemeData.sansFontFallback,
            fontSize: 13.5,
            color: theme.secondaryInk,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.publishInputBackground,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: theme.publishInputBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final topic in _topics)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.popoverSurface,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: theme.gutterHairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            topic,
                            style: TextStyle(
                              fontFamily: MediumThemeData.sansFontFamily,
                              fontFamilyFallback: MediumThemeData.sansFontFallback,
                              fontSize: 13,
                              color: theme.primaryInk,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => setState(() => _topics.remove(topic)),
                            child: Icon(Icons.close_rounded, size: 14, color: theme.secondaryInk),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_topics.length < 5)
                  SizedBox(
                    width: 170,
                    child: TextField(
                      key: const Key("medium_publish_topic_field"),
                      controller: _topicController,
                      onSubmitted: _addTopic,
                      onChanged: (value) {
                        if (value.endsWith(",")) {
                          _addTopic(value);
                        }
                      },
                      style: theme.uiTextStyle.copyWith(fontSize: 13.5),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: "Add a topic...",
                        hintStyle: theme.uiTextStyle.copyWith(color: theme.placeholderInk, fontSize: 13.5),
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                key: const Key("medium_publish_subscribers_checkbox"),
                value: _notifySubscribers,
                activeColor: theme.publishCheckboxGreen,
                onChanged: (v) => setState(() => _notifySubscribers = v ?? false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Email a link to my subscribers",
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13.5,
                  color: theme.primaryInk,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                key: const Key("medium_publish_meter_checkbox"),
                value: _meterStory,
                activeColor: theme.publishCheckboxGreen,
                onChanged: (v) => setState(() => _meterStory = v ?? true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Meter my story so it is eligible to earn money.",
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13.5,
                  color: theme.primaryInk,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: MediumThemeData.sansFontFamily,
              fontFamilyFallback: MediumThemeData.sansFontFallback,
              fontSize: 13.5,
              color: theme.secondaryInk,
            ),
            children: const [
              TextSpan(
                text: "Learn more",
                style: TextStyle(decoration: TextDecoration.underline),
              ),
              TextSpan(text: " about what happens to your post when you publish."),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Wrap(
          spacing: 16,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              key: const Key("medium_publish_now_button"),
              onPressed: () => widget.onPublish(
                displayTitle: _titleController.text.trim(),
                displaySubtitle: _subtitleController.text.trim(),
                topics: _topics,
                notifySubscribers: _notifySubscribers,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: theme.publishGreen,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text(
                "Publish now",
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton(
              onPressed: widget.onClose,
              child: Text(
                "Schedule for later",
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 14,
                  color: theme.secondaryInk,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Featured Image Picker dialog (`S14`) with `#0F730D` solid green selection border.
class MediumFeaturedImageDialog extends StatefulWidget {
  const MediumFeaturedImageDialog({
    super.key,
    required this.theme,
    required this.images,
    required this.onSelectFeatured,
  });

  final MediumThemeData theme;
  final List<MediumImageNode> images;
  final ValueChanged<String> onSelectFeatured;

  @override
  State<MediumFeaturedImageDialog> createState() => _MediumFeaturedImageDialogState();
}

class _MediumFeaturedImageDialogState extends State<MediumFeaturedImageDialog> {
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    for (final img in widget.images) {
      if (!img.isFeatured) {
        continue;
      }
      _selectedId = img.id;
      break;
    }
    _selectedId ??= widget.images.isNotEmpty ? widget.images.first.id : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Dialog(
      key: const Key("medium_featured_image_dialog"),
      backgroundColor: theme.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Change featured image",
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: theme.primaryInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Select an image from your story to serve as the featured preview on Medium.",
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13.5,
                  color: theme.secondaryInk,
                ),
              ),
              const SizedBox(height: 20),
              if (widget.images.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      "Add at least one image to your story first.",
                      style: theme.uiTextStyle.copyWith(color: theme.secondaryInk),
                    ),
                  ),
                )
              else
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  shrinkWrap: true,
                  children: [
                    for (final img in widget.images)
                      GestureDetector(
                        key: Key("medium_featured_choice_${img.id}"),
                        onTap: () => setState(() => _selectedId = img.id),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: _selectedId == img.id ? theme.featuredImageGreen : theme.gutterHairline,
                              width: _selectedId == img.id ? 3 : 1,
                            ),
                          ),
                          child: MediumEditorialArtwork(scene: img.scene),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text("Cancel", style: TextStyle(color: theme.secondaryInk)),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    key: const Key("medium_featured_save_button"),
                    onPressed: _selectedId == null
                        ? null
                        : () {
                            widget.onSelectFeatured(_selectedId!);
                            Navigator.of(context).pop();
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.publishGreen,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text("Save and close"),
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

/// Fixed bottom Keyboard Shortcuts Help Bar toggled via `⌘+?` or `... -> Hints and keyboard shortcuts`.
class MediumShortcutsHelpBar extends StatelessWidget {
  static const _shortcuts = <(String, String)>[
    ("Bold", "⌘B"),
    ("Italic", "⌘I"),
    ("Link", "⌘K"),
    ("Header", "⌘⌥1"),
    ("Subheader", "⌘⌥2"),
    ("Quote", "⌘⌥5"),
    ("Code block", "⌘⌥6"),
    ("Separator", "⌘ Enter"),
    ("TK reminder", "TK"),
    ("Featured img", "⇧F"),
  ];

  const MediumShortcutsHelpBar({
    super.key,
    required this.theme,
    required this.onClose,
  });

  final MediumThemeData theme;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key("medium_shortcuts_bar"),
      color: theme.floatingToolbarMid,
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 18,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final pair in _shortcuts)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          pair.$1,
                          style: const TextStyle(
                            fontFamily: MediumThemeData.sansFontFamily,
                            fontFamilyFallback: MediumThemeData.sansFontFallback,
                            fontSize: 12,
                            color: Color(0xFFBDBDBA),
                          ),
                        ),
                        const SizedBox(width: 6),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFF3E3E3C),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Text(
                              pair.$2,
                              style: const TextStyle(
                                fontFamily: MediumThemeData.monoFontFamily,
                                fontFamilyFallback: MediumThemeData.monoFontFallback,
                                fontSize: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            IconButton(
              key: const Key("medium_shortcuts_bar_close"),
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFFBDBDBA)),
              tooltip: "Close shortcuts",
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple Medium-styled text prompt dialog used for Alt Text, Image Link, and Private Notes.
class MediumTextPromptDialog extends StatefulWidget {
  const MediumTextPromptDialog({
    super.key,
    required this.theme,
    required this.title,
    required this.subtitle,
    required this.hintText,
    required this.initialValue,
    required this.confirmLabel,
    required this.onConfirm,
  });

  final MediumThemeData theme;
  final String title;
  final String subtitle;
  final String hintText;
  final String initialValue;
  final String confirmLabel;
  final ValueChanged<String> onConfirm;

  @override
  State<MediumTextPromptDialog> createState() => _MediumTextPromptDialogState();
}

class _MediumTextPromptDialogState extends State<MediumTextPromptDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Dialog(
      backgroundColor: theme.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.primaryInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.subtitle,
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13.5,
                  color: theme.secondaryInk,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key("medium_prompt_dialog_field"),
                controller: _controller,
                autofocus: true,
                maxLines: 3,
                minLines: 1,
                style: theme.uiTextStyle.copyWith(fontSize: 14.5),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: theme.uiTextStyle.copyWith(color: theme.placeholderInk),
                  filled: true,
                  fillColor: theme.publishInputBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide(color: theme.publishInputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide(color: theme.publishGreen),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text("Cancel", style: TextStyle(color: theme.secondaryInk)),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key("medium_prompt_dialog_save"),
                    onPressed: () {
                      widget.onConfirm(_controller.text);
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.publishGreen,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(widget.confirmLabel),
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

class _UpwardPopoverCaretPainter extends CustomPainter {
  const _UpwardPopoverCaretPainter({
    required this.fillColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = fillColor);

    final borderPath = Path()
      ..moveTo(0.5, size.height)
      ..lineTo(size.width / 2, 0.5)
      ..lineTo(size.width - 0.5, size.height);
    canvas.drawPath(
      borderPath,
      Paint()
        ..color = borderColor
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _UpwardPopoverCaretPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.borderColor != borderColor;
}
