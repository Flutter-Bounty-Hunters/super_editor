import "dart:async";
import "dart:math" as math;

import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/material.dart";
import "package:super_editor/super_editor.dart";

// ---------------------------------------------------------------------------
// 1. Link Preview Card Component (`S16` right)
// ---------------------------------------------------------------------------

class BearLinkPreviewComponentBuilder implements ComponentBuilder {
  const BearLinkPreviewComponentBuilder({
    required this.theme,
    required this.onEditLinkPreview,
  });

  final BearThemeData theme;
  final ValueChanged<BearLinkPreviewNode> onEditLinkPreview;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearLinkPreviewNode) {
      return null;
    }
    return _BearLinkPreviewViewModel(
      nodeId: node.id,
      node: node,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _BearLinkPreviewViewModel) {
      return null;
    }

    final node = componentViewModel.node;
    final nodeSelection = componentViewModel.selection?.nodeSelection;
    final isSelected = nodeSelection is UpstreamDownstreamNodeSelection && !nodeSelection.isCollapsed;

    return BoxComponent(
      key: componentContext.componentKey,
      opacity: componentViewModel.opacity,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          key: Key("bear_link_preview_${node.id}"),
          constraints: const BoxConstraints(maxWidth: 340),
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.popoverBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? theme.accent : theme.cardBorder,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: theme.isDark ? 0.24 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Hero preview artwork
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: _LinkHeroBanner(thumbnailKey: node.thumbnailKey, domain: node.displayDomain, theme: theme),
                ),
                // Metadata strip + bottom-right slanted edit pencil (`S16`)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              node.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: BearThemeData.bodyFontFamily,
                                fontFamilyFallback: BearThemeData.bodyFontFallback,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: theme.headingText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              node.displayDomain,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: "Edit Link Preview",
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            key: Key("bear_link_preview_edit_${node.id}"),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onEditLinkPreview(node),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 15,
                                color: theme.secondaryText,
                              ),
                            ),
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
      ),
    );
  }
}

class _BearLinkPreviewViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  _BearLinkPreviewViewModel({
    required super.nodeId,
    required this.node,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
  }) {
    super.selection = selection;
    super.selectionColor = selectionColor;
  }

  final BearLinkPreviewNode node;

  @override
  _BearLinkPreviewViewModel copy() => _BearLinkPreviewViewModel(
        nodeId: nodeId,
        node: node,
        createdAt: createdAt,
        maxWidth: maxWidth,
        padding: padding,
        opacity: opacity,
        selection: selection,
        selectionColor: selectionColor,
      );

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) || super == other && other is _BearLinkPreviewViewModel && node == other.node;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, node);
}

class _LinkHeroBanner extends StatelessWidget {
  const _LinkHeroBanner({
    required this.thumbnailKey,
    required this.domain,
    required this.theme,
  });

  final String thumbnailKey;
  final String domain;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    final isParks = thumbnailKey == "parks" || domain.contains("nps");
    final gradientColors = isParks
        ? const [Color(0xFF28557A), Color(0xFF4D88A8), Color(0xFF9AC2A0)]
        : [
            if (theme.isDark) const Color(0xFF3F4354) else const Color(0xFFF6F7F9),
            if (theme.isDark) const Color(0xFF2B2E3A) else const Color(0xFFE7EAEF),
          ];

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
      ),
      child: Stack(
        children: [
          if (isParks)
            Positioned.fill(
              child: CustomPaint(painter: _MountainBannerPainter()),
            )
          else
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 68,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E3235),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(width: 24, height: 4, color: const Color(0xFFDA5052)),
                          const SizedBox(height: 6),
                          Container(width: 44, height: 3, color: Colors.white30),
                          const SizedBox(height: 4),
                          Container(width: 36, height: 3, color: Colors.white24),
                          const SizedBox(height: 4),
                          Container(width: 40, height: 3, color: Colors.white24),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.isDark ? const Color(0xFF353845) : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: theme.cardBorder),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.pets, size: 14, color: theme.accent),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    domain,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.headingText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(height: 5, width: 120, color: theme.cardBorder),
                            const SizedBox(height: 5),
                            Container(height: 5, width: 92, color: theme.cardBorder.withValues(alpha: 0.7)),
                            const SizedBox(height: 5),
                            Container(height: 5, width: 108, color: theme.cardBorder.withValues(alpha: 0.5)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Resizable Image & Click-to-Play GIF Component (`S17`)
// ---------------------------------------------------------------------------

class BearMediaComponentBuilder implements ComponentBuilder {
  const BearMediaComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearMediaNode) {
      return null;
    }
    final siblingWidths = [
      for (final other in document)
        if (other is BearMediaNode && other.id != node.id) other.displayWidth,
    ];
    return _BearMediaViewModel(
      nodeId: node.id,
      node: node,
      siblingWidths: siblingWidths,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _BearMediaViewModel) {
      return null;
    }
    return _BearMediaComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
    );
  }
}

class _BearMediaViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  _BearMediaViewModel({
    required super.nodeId,
    required this.node,
    required this.siblingWidths,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
  }) {
    super.selection = selection;
    super.selectionColor = selectionColor;
  }

  final BearMediaNode node;
  final List<double> siblingWidths;

  @override
  _BearMediaViewModel copy() => _BearMediaViewModel(
        nodeId: nodeId,
        node: node,
        siblingWidths: siblingWidths,
        createdAt: createdAt,
        maxWidth: maxWidth,
        padding: padding,
        opacity: opacity,
        selection: selection,
        selectionColor: selectionColor,
      );

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) || super == other && other is _BearMediaViewModel && node == other.node;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, node);
}

class _BearMediaComponent extends StatefulWidget {
  const _BearMediaComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
  });

  final GlobalKey componentKey;
  final _BearMediaViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;

  @override
  State<_BearMediaComponent> createState() => _BearMediaComponentState();
}

class _BearMediaComponentState extends State<_BearMediaComponent> with SingleTickerProviderStateMixin {
  var _hovered = false;
  var _isPlayingGif = false;
  double? _dragWidth;
  var _isSnapped = false;
  late final AnimationController _gifController;

  @override
  void initState() {
    super.initState();
    _gifController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void dispose() {
    _gifController.dispose();
    super.dispose();
  }

  void _toggleGifPlayback() {
    if (!widget.viewModel.node.isGif) {
      return;
    }
    setState(() {
      _isPlayingGif = !_isPlayingGif;
      if (_isPlayingGif) {
        unawaited(_gifController.repeat());
      } else {
        _gifController.stop();
      }
    });
  }

  void _onDragResize(DragUpdateDetails details) {
    final baseWidth = _dragWidth ?? widget.viewModel.node.displayWidth;
    var candidate = (baseWidth + details.delta.dx).clamp(160.0, 608.0);
    var snapped = false;

    // Auto-snap within 12px of any sibling image width in the note (Bear Mac UX).
    for (final siblingW in widget.viewModel.siblingWidths) {
      if ((candidate - siblingW).abs() > 12.0) {
        continue;
      }
      candidate = siblingW;
      snapped = true;
      break;
    }

    setState(() {
      _dragWidth = candidate;
      _isSnapped = snapped;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final finalWidth = _dragWidth;
    setState(() {
      _dragWidth = null;
      _isSnapped = false;
    });
    if (finalWidth != null) {
      BearEditorCommands.updateMediaWidth(
        widget.editor,
        nodeId: widget.viewModel.nodeId,
        width: finalWidth,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.viewModel.node;
    final theme = widget.theme;
    final width = _dragWidth ?? node.displayWidth;
    final height = width / node.aspectRatio;

    return BoxComponent(
      key: widget.componentKey,
      opacity: widget.viewModel.opacity,
      child: Align(
        alignment: Alignment.centerLeft,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: SizedBox(
            key: Key("bear_media_${node.id}"),
            width: width,
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onTap: node.isGif ? _toggleGifPlayback : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AnimatedBuilder(
                        animation: _gifController,
                        builder: (context, _) {
                          return _BearSampleArtwork(
                            artworkKey: node.artworkKey,
                            caption: node.caption,
                            isGif: node.isGif,
                            isPlaying: _isPlayingGif,
                            phase: _gifController.value,
                            theme: theme,
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Snap alignment guide along right edge when matching sibling image width
                if (_isSnapped)
                  Positioned(
                    right: -1,
                    top: -6,
                    bottom: -6,
                    child: Container(width: 2, color: theme.accent),
                  ),

                // Translucent `GIF` pill badge in bottom-left corner (clear of bottom-right resize handle)
                if (node.isGif)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: GestureDetector(
                      key: Key("bear_gif_badge_${node.id}"),
                      onTap: _toggleGifPlayback,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: _isPlayingGif ? 0.72 : 0.54),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isPlayingGif ? Icons.pause : Icons.play_arrow,
                              size: 11,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 2),
                            const Text(
                              "GIF",
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Bottom-right drag resize handle on hover (`S17` Mac Resize UX), inside bounds for reliable hit-testing
                if (_hovered || _dragWidth != null)
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpLeftDownRight,
                      child: GestureDetector(
                        key: Key("bear_media_resize_${node.id}"),
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: _onDragResize,
                        onPanEnd: _onDragEnd,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: theme.popoverBackground,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.accent, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(Icons.open_in_full, size: 11, color: theme.accent),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BearSampleArtwork extends StatelessWidget {
  const _BearSampleArtwork({
    required this.artworkKey,
    required this.caption,
    required this.isGif,
    required this.isPlaying,
    required this.phase,
    required this.theme,
  });

  final String artworkKey;
  final String caption;
  final bool isGif;
  final bool isPlaying;
  final double phase;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    if (artworkKey == "panda_gif") {
      final bob = isPlaying ? math.sin(phase * math.pi * 2) * 5.0 : 0.0;
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1F3B26), Color(0xFF3E6E3B), Color(0xFF6B9852)],
          ),
        ),
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 338,
            height: 211.25,
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _BambooPainter())),
                Center(
                  child: Transform.translate(
                    offset: Offset(0, bob),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 88,
                          height: 76,
                          child: CustomPaint(
                            painter: _RedPandaIllustrationPainter(phase: isPlaying ? phase : 0),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            caption,
                            style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w500),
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
      );
    }

    if (artworkKey == "spaceship_print") {
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1D1510), Color(0xFF3A2416), Color(0xFF6E3B1F)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _PrintBedGridPainter())),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE88B4D).withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE88B4D).withValues(alpha: 0.55)),
                    ),
                    child: const Icon(
                      Icons.rocket_launch_outlined,
                      size: 34,
                      color: Color(0xFFF3A76A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    caption,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF4DFCE),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Scenic mountain / national park artwork fallback
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E7CB1), Color(0xFF81A4CD), Color(0xFFE0B589)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _MountainBannerPainter())),
          Positioned(
            left: 12,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                caption,
                style: const TextStyle(fontSize: 11.5, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. PDF Attachment Card Component (Compact <-> Full-Page Preview) (`S17`)
// ---------------------------------------------------------------------------

class BearPdfAttachmentComponentBuilder implements ComponentBuilder {
  const BearPdfAttachmentComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearPdfAttachmentNode) {
      return null;
    }
    return _BearPdfViewModel(
      nodeId: node.id,
      node: node,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _BearPdfViewModel) {
      return null;
    }

    final node = componentViewModel.node;
    return BoxComponent(
      key: componentContext.componentKey,
      opacity: componentViewModel.opacity,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Tooltip(
          message: node.isExpandedPreview ? "Click to Hide Preview" : "Click to Show Preview",
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: Key("bear_pdf_${node.id}"),
              onTap: () => BearEditorCommands.togglePdfPreview(editor, node.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: node.isExpandedPreview
                      ? (theme.isDark ? const Color(0xFF2D303C) : Colors.white)
                      : theme.popoverBackground,
                  borderRadius: BorderRadius.circular(node.isExpandedPreview ? 10 : 8),
                  border: Border.all(color: theme.cardBorder),
                  boxShadow: node.isExpandedPreview
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: theme.isDark ? 0.25 : 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : const [],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(node.isExpandedPreview ? 9 : 7),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topLeft,
                    child: node.isExpandedPreview
                        ? _PdfExpandedCard(node: node, theme: theme)
                        : _PdfCompactChip(node: node, theme: theme),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BearPdfViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  _BearPdfViewModel({
    required super.nodeId,
    required this.node,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
  }) {
    super.selection = selection;
    super.selectionColor = selectionColor;
  }

  final BearPdfAttachmentNode node;

  @override
  _BearPdfViewModel copy() => _BearPdfViewModel(
        nodeId: nodeId,
        node: node,
        createdAt: createdAt,
        maxWidth: maxWidth,
        padding: padding,
        opacity: opacity,
        selection: selection,
        selectionColor: selectionColor,
      );

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) || super == other && other is _BearPdfViewModel && node == other.node;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, node);
}

class _PdfCompactChip extends StatelessWidget {
  const _PdfCompactChip({required this.node, required this.theme});

  final BearPdfAttachmentNode node;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            node.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: BearThemeData.bodyFontFamily,
              fontFamilyFallback: BearThemeData.bodyFontFallback,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: theme.headingText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _PdfBadgePill(theme: theme),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "${node.fileSize} · ${node.dateLabel}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.secondaryText),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.unfold_more,
                key: Key("bear_pdf_toggle_${node.id}"),
                size: 15,
                color: theme.mutedSyntaxText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PdfExpandedCard extends StatelessWidget {
  const _PdfExpandedCard({required this.node, required this.theme});

  final BearPdfAttachmentNode node;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      node.fileName,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: theme.headingText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.unfold_less,
                    key: Key("bear_pdf_toggle_${node.id}"),
                    size: 15,
                    color: theme.mutedSyntaxText,
                  ),
                ],
              ),
              if (node.previewSummary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  node.previewSummary,
                  style: TextStyle(fontSize: 10.5, color: theme.secondaryText, height: 1.45),
                ),
              ],
              if (node.previewBullets.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final b in node.previewBullets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("• ", style: TextStyle(fontSize: 10, color: theme.accent)),
                        Expanded(
                          child: Text(
                            b,
                            style: TextStyle(fontSize: 10, color: theme.bodyText, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 112,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF3D77A8), Color(0xFF7CA4C7), Color(0xFF476944)],
                      ),
                    ),
                    child: CustomPaint(painter: _MountainBannerPainter()),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    "${node.fileSize} · ${node.dateLabel}",
                    style: TextStyle(fontSize: 11, color: theme.mutedSyntaxText),
                  ),
                  const Spacer(),
                  _PdfBadgePill(theme: theme),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PdfBadgePill extends StatelessWidget {
  const _PdfBadgePill({required this.theme});

  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.codeBlockBackground,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.cardBorder, width: 0.75),
      ),
      child: Text(
        "PDF",
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: theme.secondaryText,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Editable Footnote Definition Component (`S19`, `⇧⌘E`)
// ---------------------------------------------------------------------------

class BearFootnoteDefinitionComponentBuilder implements ComponentBuilder {
  const BearFootnoteDefinitionComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearFootnoteDefinitionNode) {
      return null;
    }

    final idx = document.getNodeIndexById(node.id);
    final prev = idx > 0 ? document.getNodeAt(idx - 1) : null;
    final isFirstFootnote = prev is! BearFootnoteDefinitionNode;
    final textDirection = getParagraphDirection(node.text.toPlainText());

    return BearFootnoteDefinitionViewModel(
      nodeId: node.id,
      number: node.number,
      isFirstFootnote: isFirstFootnote,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      textDirection: textDirection,
      textAlignment: textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! BearFootnoteDefinitionViewModel) {
      return null;
    }

    return _BearFootnoteDefinitionComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
    );
  }
}

class BearFootnoteDefinitionViewModel extends ParagraphComponentViewModel {
  BearFootnoteDefinitionViewModel({
    required super.nodeId,
    required this.number,
    required this.isFirstFootnote,
    super.createdAt,
    super.maxWidth,
    super.padding,
    super.opacity,
    super.blockType,
    required super.text,
    required super.textStyleBuilder,
    super.inlineWidgetBuilders,
    super.textDirection,
    super.textAlignment,
    super.selection,
    required super.selectionColor,
    super.highlightWhenEmpty,
  });

  final int number;
  final bool isFirstFootnote;

  @override
  BearFootnoteDefinitionViewModel copy() {
    return internalCopy(
      BearFootnoteDefinitionViewModel(
        nodeId: nodeId,
        number: number,
        isFirstFootnote: isFirstFootnote,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as BearFootnoteDefinitionViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is BearFootnoteDefinitionViewModel &&
          number == other.number &&
          isFirstFootnote == other.isFirstFootnote;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, number, isFirstFootnote);
}

class _BearFootnoteDefinitionComponent extends StatefulWidget {
  const _BearFootnoteDefinitionComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
  });

  final GlobalKey componentKey;
  final BearFootnoteDefinitionViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;

  @override
  State<_BearFootnoteDefinitionComponent> createState() => _BearFootnoteDefinitionComponentState();
}

class _BearFootnoteDefinitionComponentState extends State<_BearFootnoteDefinitionComponent> {
  final GlobalKey _innerTextKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final number = widget.viewModel.number;

    return ProxyTextDocumentComponent(
      key: widget.componentKey,
      textComponentKey: _innerTextKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.viewModel.isFirstFootnote)
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 12),
              child: Divider(height: 1, thickness: 1, color: theme.paneDivider),
            ),
          Row(
            key: Key("bear_footnote_def_$number"),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tooltip(
                message: "Jump back to footnote $number",
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: Key("bear_footnote_back_$number"),
                    onTap: () => BearEditorCommands.jumpToFootnoteReference(widget.editor, number),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1, right: 8),
                      child: Text(
                        "$number.",
                        style: TextStyle(
                          fontFamily: BearThemeData.bodyFontFamily,
                          fontFamilyFallback: BearThemeData.bodyFontFallback,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextComponent(
                  key: _innerTextKey,
                  text: widget.viewModel.text,
                  textDirection: widget.viewModel.textDirection,
                  textAlign: widget.viewModel.textAlignment,
                  textStyleBuilder: (attributions) => widget.viewModel.textStyleBuilder(attributions).copyWith(
                        fontSize: 13.5,
                        color: theme.secondaryText,
                      ),
                  inlineWidgetBuilders: widget.viewModel.inlineWidgetBuilders,
                  textSelection: widget.viewModel.selection,
                  selectionColor: widget.viewModel.selectionColor,
                  highlightWhenEmpty: widget.viewModel.highlightWhenEmpty,
                  underlines: widget.viewModel.createUnderlines(),
                ),
              ),
              Tooltip(
                message: "Back to reference",
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: Key("bear_footnote_return_$number"),
                    onTap: () => BearEditorCommands.jumpToFootnoteReference(widget.editor, number),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, top: 2),
                      child: Icon(
                        Icons.keyboard_return,
                        size: 13,
                        color: theme.accent.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Procedural offline vector artwork painters for sample images/previews
// ---------------------------------------------------------------------------

class _MountainBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final backPeak = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.28, size.height * 0.34)
      ..lineTo(size.width * 0.56, size.height * 0.68)
      ..lineTo(size.width * 0.78, size.height * 0.28)
      ..lineTo(size.width, size.height * 0.62)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(backPeak, Paint()..color = const Color(0xFF2B465F).withValues(alpha: 0.78));

    final frontRidge = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * 0.18, size.height * 0.58)
      ..lineTo(size.width * 0.45, size.height * 0.78)
      ..lineTo(size.width * 0.72, size.height * 0.54)
      ..lineTo(size.width, size.height * 0.74)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(frontRidge, Paint()..color = const Color(0xFF213A2A).withValues(alpha: 0.88));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PrintBedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE88B4D).withValues(alpha: 0.10)
      ..strokeWidth = 1;
    const step = 24.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BambooPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stalk = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 8;
    for (final frac in [0.12, 0.24, 0.82, 0.91]) {
      canvas.drawLine(Offset(size.width * frac, 0), Offset(size.width * frac + 8, size.height), stalk);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RedPandaIllustrationPainter extends CustomPainter {
  const _RedPandaIllustrationPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.48;
    final cy = size.height * 0.54;

    final rust = Paint()..color = const Color(0xFFC85A2B);
    final deepRust = Paint()..color = const Color(0xFF7D3018);
    final cream = Paint()..color = const Color(0xFFF6EFE6);
    final dark = Paint()..color = const Color(0xFF231814);

    // Outer ears (cream rims + dark inner triangles)
    canvas
      ..drawCircle(Offset(cx - 24, cy - 22), 11, cream)
      ..drawCircle(Offset(cx + 24, cy - 22), 11, cream)
      ..drawCircle(Offset(cx - 24, cy - 22), 7, rust)
      ..drawCircle(Offset(cx + 24, cy - 22), 7, rust)
      // Head
      ..drawOval(Rect.fromCenter(center: Offset(cx, cy), width: 62, height: 50), rust)
      // White cheek tufts
      ..drawOval(Rect.fromCenter(center: Offset(cx - 19, cy + 7), width: 22, height: 15), cream)
      ..drawOval(Rect.fromCenter(center: Offset(cx + 19, cy + 7), width: 22, height: 15), cream)
      // Eyebrow dots
      ..drawOval(Rect.fromCenter(center: Offset(cx - 11, cy - 11), width: 9, height: 5), cream)
      ..drawOval(Rect.fromCenter(center: Offset(cx + 11, cy - 11), width: 9, height: 5), cream)
      // Tear stripes
      ..drawOval(Rect.fromCenter(center: Offset(cx - 12, cy + 6), width: 7, height: 14), deepRust)
      ..drawOval(Rect.fromCenter(center: Offset(cx + 12, cy + 6), width: 7, height: 14), deepRust)
      // Muzzle
      ..drawOval(Rect.fromCenter(center: Offset(cx, cy + 10), width: 24, height: 17), cream)
      // Eyes + specular highlights
      ..drawCircle(Offset(cx - 11, cy - 2), 3.6, dark)
      ..drawCircle(Offset(cx + 11, cy - 2), 3.6, dark)
      ..drawCircle(Offset(cx - 12, cy - 3.2), 1.2, cream)
      ..drawCircle(Offset(cx + 10, cy - 3.2), 1.2, cream)
      // Nose
      ..drawOval(Rect.fromCenter(center: Offset(cx, cy + 7), width: 8, height: 5.5), dark);

    // Swaying bamboo shoot held to the right
    final sway = math.sin(phase * math.pi * 2) * 3.0;
    final stemPaint = Paint()
      ..color = const Color(0xFF9ED466)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset(cx + 26, cy + 22), Offset(cx + 32 + sway, cy - 16), stemPaint)
      ..drawOval(
        Rect.fromCenter(center: Offset(cx + 37 + sway, cy - 10), width: 13, height: 6),
        Paint()..color = const Color(0xFFB5E67A),
      );
  }

  @override
  bool shouldRepaint(covariant _RedPandaIllustrationPainter oldDelegate) => oldDelegate.phase != phase;
}
