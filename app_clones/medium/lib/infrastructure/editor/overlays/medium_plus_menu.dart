import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/components/medium_editorial_artwork.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";

/// Medium's iconic left-gutter circular `+` button that expands horizontally into
/// 6 green-outlined circular block insertion buttons (`S06`, `visual_spec.md` §3.4).
class MediumPlusInsertMenu extends StatefulWidget {
  const MediumPlusInsertMenu({
    super.key,
    required this.theme,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onInsertImage,
    required this.onInsertPhotoGrid,
    required this.onInsertVideoUrl,
    required this.onInsertEmbedUrl,
    required this.onInsertCodeBlock,
    required this.onInsertSectionDivider,
    this.maxContentWidth = 560,
  });

  final MediumThemeData theme;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final void Function(MediumArtworkScene scene, String title, String caption) onInsertImage;
  final VoidCallback onInsertPhotoGrid;
  final ValueChanged<String> onInsertVideoUrl;
  final ValueChanged<String> onInsertEmbedUrl;
  final VoidCallback onInsertCodeBlock;
  final VoidCallback onInsertSectionDivider;
  final double maxContentWidth;

  @override
  State<MediumPlusInsertMenu> createState() => _MediumPlusInsertMenuState();
}

enum _PlusPromptMode { none, unsplash, video, embed }

class _MediumPlusInsertMenuState extends State<MediumPlusInsertMenu> {
  static const _unsplashCatalog = <(MediumArtworkScene, String, String)>[
    (MediumArtworkScene.pacificCoast, "Pacific Coast Fog", "Photo by Clara Vance on Unsplash"),
    (MediumArtworkScene.minimalistDesk, "Minimalist Studio Desk", "Photo by Henrik Lind on Unsplash"),
    (MediumArtworkScene.architecturalLight, "Brutalist Concrete Light", "Photo by Maya Sato on Unsplash"),
    (MediumArtworkScene.alpineMorning, "Alpine Ridge at Dawn", "Photo by Lucas Weber on Unsplash"),
    (MediumArtworkScene.urbanTransit, "Evening Rail Overpass", "Photo by Devon Brooks on Unsplash"),
    (MediumArtworkScene.botanicalStudy, "Greenhouse Botanical Study", "Photo by Nadia Chen on Unsplash"),
  ];

  _PlusPromptMode _promptMode = _PlusPromptMode.none;
  final _urlController = TextEditingController();
  final _unsplashController = TextEditingController();
  final _promptFocusNode = FocusNode();

  @override
  void didUpdateWidget(covariant MediumPlusInsertMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isExpanded && oldWidget.isExpanded && _promptMode != _PlusPromptMode.none) {
      _promptMode = _PlusPromptMode.none;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _unsplashController.dispose();
    _promptFocusNode.dispose();
    super.dispose();
  }

  void _openPrompt(_PlusPromptMode mode) {
    setState(() {
      _promptMode = mode;
      _urlController.clear();
      _unsplashController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _promptFocusNode.requestFocus());
  }

  void _submitUrlPrompt() {
    final text = _urlController.text.trim();
    if (text.isEmpty) {
      setState(() => _promptMode = _PlusPromptMode.none);
      return;
    }
    final mode = _promptMode;
    setState(() => _promptMode = _PlusPromptMode.none);
    if (mode == _PlusPromptMode.video) {
      widget.onInsertVideoUrl(text);
    } else if (mode == _PlusPromptMode.embed) {
      widget.onInsertEmbedUrl(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Collapsed `+` / Expanded `×` toggle button (`32px` diameter)
            Tooltip(
              message: widget.isExpanded ? "Close menu" : "Add an image, video, embed, or new part",
              child: InkWell(
                key: const Key("medium_plus_button"),
                onTap: () {
                  if (_promptMode != _PlusPromptMode.none) {
                    setState(() => _promptMode = _PlusPromptMode.none);
                  }
                  widget.onToggleExpanded();
                },
                borderRadius: BorderRadius.circular(18),
                child: AnimatedRotation(
                  turns: widget.isExpanded ? 0.125 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.canvasBackground,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.plusButtonStroke.withValues(alpha: 0.65),
                        width: 1,
                      ),
                    ),
                    child: SizedBox(
                      width: MediumThemeData.plusButtonDiameter,
                      height: MediumThemeData.plusButtonDiameter,
                      child: Icon(
                        Icons.add,
                        size: 20,
                        color: theme.plusButtonStroke.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.isExpanded && _promptMode == _PlusPromptMode.none) ...[
              const SizedBox(width: 6),
              DecoratedBox(
                key: const Key("medium_plus_expanded_bar"),
                decoration: BoxDecoration(
                  color: theme.canvasBackground,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 10, right: 8, top: 2, bottom: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                    _PlusActionCircle(
                      key: const Key("medium_plus_add_image"),
                      tooltip: "Add an image",
                      theme: theme,
                      onTap: () => widget.onInsertImage(
                        MediumArtworkScene.pacificCoast,
                        "Pacific Coast Editorial",
                        "Morning fog rolling over the coastal bluff.",
                      ),
                      child: Icon(Icons.image_outlined, size: 17, color: theme.publishGreen),
                    ),
                    const SizedBox(width: 10),
                    _PlusActionCircle(
                      key: const Key("medium_plus_unsplash"),
                      tooltip: "Add an image from Unsplash",
                      theme: theme,
                      onTap: () => _openPrompt(_PlusPromptMode.unsplash),
                      child: Icon(Icons.photo_camera_outlined, size: 17, color: theme.publishGreen),
                    ),
                    const SizedBox(width: 10),
                    _PlusActionCircle(
                      key: const Key("medium_plus_video"),
                      tooltip: "Add a video",
                      theme: theme,
                      onTap: () => _openPrompt(_PlusPromptMode.video),
                      child: Icon(Icons.play_arrow_outlined, size: 19, color: theme.publishGreen),
                    ),
                    const SizedBox(width: 10),
                    _PlusActionCircle(
                      key: const Key("medium_plus_embed"),
                      tooltip: "Add an embed",
                      theme: theme,
                      onTap: () => _openPrompt(_PlusPromptMode.embed),
                      child: Icon(Icons.code_rounded, size: 17, color: theme.publishGreen),
                    ),
                    const SizedBox(width: 10),
                    _PlusActionCircle(
                      key: const Key("medium_plus_code_block"),
                      tooltip: "Add a new code block",
                      theme: theme,
                      onTap: widget.onInsertCodeBlock,
                      child: Text(
                        "{}",
                        style: TextStyle(
                          fontFamily: MediumThemeData.monoFontFamily,
                          fontFamilyFallback: MediumThemeData.monoFontFallback,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.publishGreen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _PlusActionCircle(
                      key: const Key("medium_plus_divider"),
                      tooltip: "Add a new part",
                      theme: theme,
                      onTap: widget.onInsertSectionDivider,
                      child: Icon(Icons.more_horiz_rounded, size: 18, color: theme.publishGreen),
                    ),
                  ],
                ),
                ),
              ),
            ],
            if (widget.isExpanded && (_promptMode == _PlusPromptMode.video || _promptMode == _PlusPromptMode.embed)) ...[
              const SizedBox(width: 6),
              _buildInlineUrlPrompt(theme),
            ],
          ],
        ),
        if (widget.isExpanded && _promptMode == _PlusPromptMode.unsplash)
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 8),
            child: _buildUnsplashDrawer(theme),
          ),
      ],
    );
  }

  Widget _buildInlineUrlPrompt(MediumThemeData theme) {
    final hint = _promptMode == _PlusPromptMode.video
        ? "Paste a YouTube, Vimeo, or other video link, and press Enter"
        : "Paste a link to embed content from another site (e.g. Twitter) and press Enter";
    return Material(
      color: theme.canvasBackground,
      child: Padding(
        padding: const EdgeInsets.only(left: 10, top: 7, bottom: 7),
        child: SizedBox(
          width: widget.maxContentWidth,
          child: TextField(
            key: Key("medium_plus_prompt_${_promptMode.name}"),
            controller: _urlController,
            focusNode: _promptFocusNode,
            onSubmitted: (_) => _submitUrlPrompt(),
            style: TextStyle(
              fontFamily: MediumThemeData.serifFontFamily,
              fontFamilyFallback: MediumThemeData.serifFontFallback,
              fontSize: 19,
              color: theme.primaryInk,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(
                fontFamily: MediumThemeData.serifFontFamily,
                fontFamilyFallback: MediumThemeData.serifFontFallback,
                fontSize: 19,
                color: theme.placeholderInk,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnsplashDrawer(MediumThemeData theme) {
    final query = _unsplashController.text.trim().toLowerCase();
    final filtered = _unsplashCatalog.where((item) {
      if (query.isEmpty) {
        return true;
      }
      return item.$2.toLowerCase().contains(query) || item.$3.toLowerCase().contains(query);
    }).toList();

    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        key: const Key("medium_unsplash_picker"),
        decoration: BoxDecoration(
          color: theme.popoverSurface,
          borderRadius: BorderRadius.circular(6),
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
          width: widget.maxContentWidth,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key("medium_unsplash_search_field"),
                        controller: _unsplashController,
                        focusNode: _promptFocusNode,
                        onChanged: (_) => setState(() {}),
                        style: theme.uiTextStyle.copyWith(fontSize: 15),
                        decoration: InputDecoration(
                          isDense: true,
                          border: UnderlineInputBorder(borderSide: BorderSide(color: theme.popoverBorder)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.publishGreen)),
                          hintText: "Type keywords to search Unsplash, and press Enter",
                          hintStyle: theme.uiTextStyle.copyWith(color: theme.placeholderInk, fontSize: 14),
                          contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      key: const Key("medium_unsplash_insert_grid"),
                      onPressed: () {
                        setState(() => _promptMode = _PlusPromptMode.none);
                        widget.onInsertPhotoGrid();
                      },
                      child: Text(
                        "Insert 3-photo grid",
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 12.5,
                          color: theme.publishGreen,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.45,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final item in filtered)
                      InkWell(
                        key: Key("medium_unsplash_item_${item.$1.name}"),
                        onTap: () {
                          setState(() => _promptMode = _PlusPromptMode.none);
                          widget.onInsertImage(item.$1, item.$2, item.$3);
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              MediumEditorialArtwork(scene: item.$1),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0x00000000), Color(0xAA000000)],
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                    child: Text(
                                      item.$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: MediumThemeData.sansFontFamily,
                                        fontFamilyFallback: MediumThemeData.sansFontFallback,
                                        fontSize: 11,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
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
      ),
    );
  }
}

class _PlusActionCircle extends StatelessWidget {
  const _PlusActionCircle({
    super.key,
    required this.tooltip,
    required this.theme,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final MediumThemeData theme;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.canvasBackground,
            shape: BoxShape.circle,
            border: Border.all(color: theme.publishGreen, width: 1),
          ),
          child: SizedBox(
            width: MediumThemeData.plusButtonDiameter,
            height: MediumThemeData.plusButtonDiameter,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
