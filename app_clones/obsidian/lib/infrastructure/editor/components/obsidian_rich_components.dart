import "dart:math" as math;

import "package:flutter/gestures.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

// ---------------------------------------------------------------------------
// 1. Interactive Resizable Image Embed (`S15`, v1.13 Keyboard Resize + Lightbox)
// ---------------------------------------------------------------------------

class ObsidianImageComponentBuilder implements ComponentBuilder {
  const ObsidianImageComponentBuilder({
    required this.editor,
    required this.theme,
    required this.onOpenLightbox,
    this.onRequestEditorFocus,
    this.isReadingView = false,
  });

  final Editor editor;
  final ObsidianThemeData theme;
  final ValueChanged<ObsidianImageNode> onOpenLightbox;
  final VoidCallback? onRequestEditorFocus;
  final bool isReadingView;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ObsidianImageNode) {
      return null;
    }
    return _ObsidianImageViewModel(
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
    if (componentViewModel is! _ObsidianImageViewModel) {
      return null;
    }
    return _ObsidianImageComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
      onOpenLightbox: onOpenLightbox,
      onRequestEditorFocus: onRequestEditorFocus,
      isReadingView: isReadingView,
    );
  }
}

class _ObsidianImageViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  _ObsidianImageViewModel({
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

  final ObsidianImageNode node;

  @override
  _ObsidianImageViewModel copy() => _ObsidianImageViewModel(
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
      identical(this, other) ||
      super == other && other is _ObsidianImageViewModel && node == other.node && selection == other.selection;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, node, selection);
}

class _ObsidianImageComponent extends StatefulWidget {
  const _ObsidianImageComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
    required this.onOpenLightbox,
    required this.isReadingView,
    this.onRequestEditorFocus,
  });

  final GlobalKey componentKey;
  final _ObsidianImageViewModel viewModel;
  final Editor editor;
  final ObsidianThemeData theme;
  final ValueChanged<ObsidianImageNode> onOpenLightbox;
  final VoidCallback? onRequestEditorFocus;
  final bool isReadingView;

  @override
  State<_ObsidianImageComponent> createState() => _ObsidianImageComponentState();
}

class _ObsidianImageComponentState extends State<_ObsidianImageComponent> {
  var _isHovering = false;
  double? _dragWidth;
  double? _dragStartWidth;
  double? _dragStartGlobalX;
  DateTime? _lastTapAt;
  late TextEditingController _rawController;
  final _rawFocusNode = FocusNode();

  ObsidianImageNode get _node => widget.viewModel.node;

  bool get _isSelected => widget.viewModel.selection != null;

  @override
  void initState() {
    super.initState();
    _rawController = TextEditingController(text: _node.markdownSyntax);
  }

  @override
  void didUpdateWidget(_ObsidianImageComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel.node != _node) {
      _lastTapAt = null;
    }
    final nextSyntax = _node.markdownSyntax;
    if (!_rawFocusNode.hasFocus && _rawController.text != nextSyntax) {
      _rawController.text = nextSyntax;
    }
  }

  @override
  void dispose() {
    _rawController.dispose();
    _rawFocusNode.dispose();
    super.dispose();
  }

  void _handleImageTapDown(TapDownDetails _) {
    final now = DateTime.now();
    final isDoubleTap = _lastTapAt != null && now.difference(_lastTapAt!) < const Duration(milliseconds: 360);
    _lastTapAt = now;
    _selectNode();
    if (isDoubleTap) {
      _lastTapAt = null;
      widget.onOpenLightbox(_node);
    }
  }

  void _selectNode() {
    widget.onRequestEditorFocus?.call();
    widget.editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(nodeId: _node.id, nodePosition: const UpstreamDownstreamNodePosition.upstream()),
          extent: DocumentPosition(nodeId: _node.id, nodePosition: const UpstreamDownstreamNodePosition.downstream()),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  void _commitWidth(double width) {
    _lastTapAt = null;
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: _node.id,
        newNode: _node.copyWithImage(width: width),
      ),
    ]);
  }

  void _toggleRawMarkdown() {
    _lastTapAt = null;
    final nextShow = !_node.showRawMarkdown;
    if (nextShow) {
      _rawController.text = _node.markdownSyntax;
    } else {
      _rawFocusNode.unfocus();
      widget.onRequestEditorFocus?.call();
    }
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: _node.id,
        newNode: _node.copyWithImage(showRawMarkdown: nextShow),
      ),
    ]);
  }

  void _submitRawMarkdown(String raw) {
    final parsed = ObsidianImageNode.parseMarkdownSyntax(raw);
    _rawFocusNode.unfocus();
    widget.onRequestEditorFocus?.call();
    if (parsed != null) {
      final nextWidth = (parsed.width ?? _node.defaultWidth).clamp(
        ObsidianImageNode.minWidth,
        ObsidianImageNode.maxWidth,
      );
      final nextAspect = (parsed.width != null && parsed.height != null && parsed.height! > 20)
          ? (parsed.width! / parsed.height!).clamp(0.5, 3.0)
          : _node.aspectRatio;
      widget.editor.execute([
        ReplaceNodeRequest(
          existingNodeId: _node.id,
          newNode: _node.copyWithImage(
            fileName: parsed.fileName,
            width: nextWidth,
            aspectRatio: nextAspect,
            caption: parsed.caption.isNotEmpty ? parsed.caption : _node.caption,
            showRawMarkdown: false,
          ),
        ),
        ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: _node.id, nodePosition: const UpstreamDownstreamNodePosition.upstream()),
            extent: DocumentPosition(nodeId: _node.id, nodePosition: const UpstreamDownstreamNodePosition.downstream()),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return;
    }
    _rawController.text = _node.markdownSyntax;
    _toggleRawMarkdown();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final showFrame = !widget.isReadingView && (_isSelected || _isHovering || _dragWidth != null);

    return BoxComponent(
      key: widget.componentKey,
      opacity: widget.viewModel.opacity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxAvailable = constraints.hasBoundedWidth
              ? math.max(ObsidianImageNode.minWidth, constraints.maxWidth)
              : ObsidianImageNode.maxWidth;
          final effectiveMax = math.min(ObsidianImageNode.maxWidth, maxAvailable);
          final activeWidth = (_dragWidth ?? _node.width).clamp(ObsidianImageNode.minWidth, effectiveMax);
          final height = activeWidth / _node.aspectRatio;

          return Align(
            alignment: Alignment.centerLeft,
            child: MouseRegion(
              onEnter: (_) => setState(() => _isHovering = true),
              onExit: (_) => setState(() => _isHovering = false),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_node.showRawMarkdown && !widget.isReadingView)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: DecoratedBox(
                        key: Key("obsidian_image_raw_${_node.id}"),
                        decoration: BoxDecoration(
                          color: theme.codeSurface,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: _rawFocusNode.hasFocus ? theme.accentImageBorder : theme.divider,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IntrinsicWidth(
                                child: TextField(
                                  key: Key("obsidian_image_raw_input_${_node.id}"),
                                  controller: _rawController,
                                  focusNode: _rawFocusNode,
                                  style: TextStyle(
                                    fontFamily: ObsidianThemeData.codeFontFamily,
                                    fontFamilyFallback: ObsidianThemeData.codeFontFallback,
                                    fontSize: 13,
                                    color: theme.internalLink,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onSubmitted: _submitRawMarkdown,
                                ),
                              ),
                              const SizedBox(width: 10),
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  key: Key("obsidian_image_raw_close_${_node.id}"),
                                  onTap: _toggleRawMarkdown,
                                  child: Icon(Icons.close_rounded, size: 14, color: theme.mutedText),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: activeWidth + 7,
                    height: height + 7,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          top: 0,
                          width: activeWidth,
                          height: height,
                          child: GestureDetector(
                            key: Key("obsidian_image_${_node.id}"),
                            behavior: HitTestBehavior.opaque,
                            onTapDown: _handleImageTapDown,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: showFrame ? theme.accentImageBorder : theme.divider,
                                  width: showFrame ? 2 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: ObsidianArtworkView(
                                  artworkKey: _node.artworkKey,
                                  isDark: theme.isDark,
                                  accent: theme.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (showFrame)
                          Positioned(
                            top: 8,
                            right: 15,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ImageOverlayButton(
                                  key: Key("obsidian_image_lightbox_btn_${_node.id}"),
                                  tooltip: "Open Lightbox",
                                  icon: Icons.fullscreen_rounded,
                                  theme: theme,
                                  onTap: () => widget.onOpenLightbox(_node),
                                ),
                                const SizedBox(width: 4),
                                _ImageOverlayButton(
                                  key: Key("obsidian_image_code_btn_${_node.id}"),
                                  tooltip: "Edit Markdown (Enter)",
                                  icon: Icons.code_rounded,
                                  theme: theme,
                                  onTap: _toggleRawMarkdown,
                                ),
                              ],
                            ),
                          ),
                        if (showFrame)
                          Positioned(
                            bottom: 15,
                            left: 8,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                key: Key("obsidian_image_dim_badge_${_node.id}"),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.68),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Text(
                                    "${activeWidth.round()} × ${height.round()}",
                                    style: const TextStyle(
                                      fontFamily: ObsidianThemeData.codeFontFamily,
                                      fontSize: 11,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (!widget.isReadingView && showFrame)
                          Positioned(
                            right: 2,
                            bottom: 2,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.resizeUpLeftDownRight,
                              child: GestureDetector(
                                key: Key("obsidian_image_resize_handle_${_node.id}"),
                                behavior: HitTestBehavior.opaque,
                                dragStartBehavior: DragStartBehavior.down,
                                onPanDown: (details) {
                                  _selectNode();
                                  _dragStartWidth = activeWidth;
                                  _dragStartGlobalX = details.globalPosition.dx;
                                  setState(() => _dragWidth = activeWidth);
                                },
                                onPanUpdate: (details) {
                                  final startW = _dragStartWidth ?? activeWidth;
                                  final startX = _dragStartGlobalX ?? details.globalPosition.dx;
                                  setState(() {
                                    _dragWidth = (startW + (details.globalPosition.dx - startX))
                                        .clamp(ObsidianImageNode.minWidth, effectiveMax);
                                  });
                                },
                                onPanEnd: (_) {
                                  final committed = _dragWidth ?? activeWidth;
                                  _dragStartWidth = null;
                                  _dragStartGlobalX = null;
                                  setState(() => _dragWidth = null);
                                  _commitWidth(committed);
                                },
                                onPanCancel: () {
                                  final committed = _dragWidth;
                                  _dragStartWidth = null;
                                  _dragStartGlobalX = null;
                                  setState(() => _dragWidth = null);
                                  if (committed != null) {
                                    _commitWidth(committed);
                                  }
                                },
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: Center(
                                    child: SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: theme.accentImageBorder,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_node.caption.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _node.caption,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: theme.mutedText,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ImageOverlayButton extends StatelessWidget {
  const _ImageOverlayButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.theme,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final ObsidianThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 26,
            height: 26,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.sidebarSurface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: theme.divider),
              ),
              child: Icon(icon, size: 15, color: theme.bodyInk),
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp vector-rendered artwork shared between inline image embeds and the full-screen Lightbox.
class ObsidianArtworkView extends StatelessWidget {
  const ObsidianArtworkView({
    super.key,
    required this.artworkKey,
    required this.isDark,
    required this.accent,
  });

  final String artworkKey;
  final bool isDark;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ObsidianArtworkPainter(
        artworkKey: artworkKey,
        isDark: isDark,
        accent: accent,
      ),
    );
  }
}

/// Resolution-independent vector knowledge-graph artwork for embedded showcase images & Lightbox.
class _ObsidianArtworkPainter extends CustomPainter {
  const _ObsidianArtworkPainter({
    required this.artworkKey,
    required this.isDark,
    required this.accent,
  });

  final String artworkKey;
  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 360.0).clamp(0.55, 2.2);

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF1A1626), Color(0xFF141418), Color(0xFF1F1830)]
            : const [Color(0xFFF5F1FF), Color(0xFFFAF9FE), Color(0xFFEBE4FC)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle concentric orbit rings
    final center = Offset(size.width * 0.52, size.height * 0.48);
    final ringPaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF5D42A8)).withValues(alpha: isDark ? 0.06 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * scale;
    canvas
      ..drawCircle(center, size.width * 0.17, ringPaint)
      ..drawCircle(center, size.width * 0.32, ringPaint);

    // Subtle radial glow behind central node
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: isDark ? 0.30 : 0.18),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.38));
    canvas.drawCircle(center, size.width * 0.38, glowPaint);

    // Knowledge graph nodes & links
    final pts = <Offset>[
      Offset(size.width * 0.52, size.height * 0.48),
      Offset(size.width * 0.28, size.height * 0.32),
      Offset(size.width * 0.74, size.height * 0.28),
      Offset(size.width * 0.22, size.height * 0.68),
      Offset(size.width * 0.78, size.height * 0.66),
      Offset(size.width * 0.48, size.height * 0.20),
      Offset(size.width * 0.60, size.height * 0.78),
      Offset(size.width * 0.36, size.height * 0.76),
      Offset(size.width * 0.14, size.height * 0.46),
      Offset(size.width * 0.86, size.height * 0.45),
    ];

    const edges = [
      (0, 1),
      (0, 2),
      (0, 3),
      (0, 4),
      (0, 5),
      (0, 6),
      (1, 5),
      (1, 8),
      (1, 3),
      (2, 5),
      (2, 9),
      (2, 4),
      (3, 7),
      (4, 6),
      (6, 7),
    ];

    final edgePaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF4C3585)).withValues(alpha: isDark ? 0.20 : 0.22)
      ..strokeWidth = 1.25 * scale;
    for (final (a, b) in edges) {
      canvas.drawLine(pts[a], pts[b], edgePaint);
    }

    for (var i = 0; i < pts.length; i++) {
      final isHero = i == 0;
      final isAccent = i == 1 || i == 2 || i == 4;
      final radius = (isHero ? 9.0 : (isAccent ? 5.8 : 4.2)) * scale;
      final fill = isHero
          ? accent
          : (isAccent ? const Color(0xFF41C7C4) : (isDark ? const Color(0xFFD0C8F2) : const Color(0xFF7C67CC)));
      if (isHero) {
        canvas.drawCircle(
          pts[i],
          radius * 1.55,
          Paint()..color = accent.withValues(alpha: isDark ? 0.22 : 0.16),
        );
      }
      canvas.drawCircle(pts[i], radius, Paint()..color = fill);
    }

    // Subtle hexagonal crystal emblem in bottom-right corner
    final emblemCenter = Offset(size.width - 28 * scale, size.height - 24 * scale);
    final hex = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final p = Offset(
        emblemCenter.dx + 10.5 * scale * math.cos(angle),
        emblemCenter.dy + 10.5 * scale * math.sin(angle),
      );
      if (i == 0) {
        hex.moveTo(p.dx, p.dy);
      } else {
        hex.lineTo(p.dx, p.dy);
      }
    }
    hex.close();
    canvas.drawPath(hex, Paint()..color = accent.withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(_ObsidianArtworkPainter oldDelegate) =>
      oldDelegate.artworkKey != artworkKey || oldDelegate.isDark != isDark || oldDelegate.accent != accent;
}

// ---------------------------------------------------------------------------
// 2. Live Note / Heading / Block Transclusion Embed (`![[Note#Heading]]`, `S16`)
// ---------------------------------------------------------------------------

/// Extracts matching nodes from [note] for whole-note, `#Heading`, or `#^blockId` transclusions/previews.
List<DocumentNode> extractObsidianPreviewNodes(
  ObsidianNote? note, {
  String? headingFragment,
  String? blockId,
  int maxBlocks = 5,
}) {
  if (note == null) {
    return const [];
  }

  // 1. Block-level reference (`![[Note#^blockId]]`)
  if (blockId != null && blockId.isNotEmpty) {
    final targetId = blockId.trim().toLowerCase();
    for (var i = 0; i < note.document.nodeCount; i++) {
      final docNode = note.document.getNodeAt(i);
      if (docNode is! TextNode) {
        continue;
      }
      final idLower = docNode.id.toLowerCase();
      final plain = docNode.text.toPlainText().trim();
      final hasExplicitAnchor = RegExp(r"(?:^|\s)\^" + RegExp.escape(targetId) + r"$", caseSensitive: false).hasMatch(plain);
      if (idLower == targetId || idLower.startsWith(targetId) || hasExplicitAnchor) {
        return [docNode];
      }
    }
    return const [];
  }

  // 2. Heading section or full note excerpt
  final results = <DocumentNode>[];
  var collecting = headingFragment == null || headingFragment.isEmpty;
  int? targetHeadingLevel;

  for (var i = 0; i < note.document.nodeCount; i++) {
    final docNode = note.document.getNodeAt(i);
    if (docNode is! TextNode) {
      continue;
    }
    final level = obsidianHeadingLevelForNode(docNode);
    final plain = docNode.text.toPlainText().trim();
    if (!collecting) {
      if (level != null && plain.toLowerCase() == headingFragment!.trim().toLowerCase()) {
        collecting = true;
        targetHeadingLevel = level;
      }
      continue;
    }
    if (targetHeadingLevel != null && level != null && level <= targetHeadingLevel) {
      break;
    }
    if (plain.isEmpty) {
      continue;
    }
    results.add(docNode);
    if (results.length >= maxBlocks) {
      break;
    }
  }
  return results;
}

/// Converts an Obsidian [AttributedText] into styled [TextSpan] children for transclusions & Page Preview.
TextSpan buildObsidianPreviewTextSpan({
  required AttributedText text,
  required ObsidianThemeData theme,
  required TextStyle baseStyle,
  bool stripBlockIdSuffix = false,
}) {
  var plain = text.toPlainText();
  if (stripBlockIdSuffix) {
    plain = plain.replaceFirst(RegExp(r"\s+\^[A-Za-z0-9_-]+$"), "");
  }
  if (plain.isEmpty) {
    return TextSpan(text: "", style: baseStyle);
  }

  final spans = <InlineSpan>[];
  var runStart = 0;
  Set<Attribution> runAttrs = text.getAllAttributionsAt(0);

  TextStyle styleFor(Set<Attribution> attrs) {
    var style = baseStyle;
    if (attrs.contains(boldAttribution)) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    }
    if (attrs.contains(italicsAttribution)) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    }
    if (attrs.contains(strikethroughAttribution)) {
      style = style.copyWith(decoration: TextDecoration.lineThrough, color: theme.mutedText);
    }
    if (attrs.contains(codeAttribution)) {
      style = style.copyWith(
        fontFamily: ObsidianThemeData.codeFontFamily,
        fontFamilyFallback: ObsidianThemeData.codeFontFallback,
        fontSize: (baseStyle.fontSize ?? 14) * 0.88,
        backgroundColor: theme.codeSurface,
        color: theme.bodyInk,
      );
    }
    if (attrs.contains(obsidianTagAttribution)) {
      style = style.copyWith(
        color: theme.tagPillText,
        backgroundColor: theme.tagPillBackground,
        fontSize: (baseStyle.fontSize ?? 14) * 0.90,
      );
    }
    for (final attr in attrs) {
      if (attr is ObsidianHighlightAttribution) {
        style = style.copyWith(
          backgroundColor: theme.highlightFill(attr.color),
        );
      } else if (attr is ObsidianWikiLinkAttribution) {
        final linkColor = theme.internalLink.withValues(alpha: attr.isResolved ? 1.0 : 0.55);
        style = style.copyWith(
          color: linkColor,
          decoration: TextDecoration.underline,
          decorationColor: linkColor.withValues(alpha: 0.45),
        );
      } else if (attr is ObsidianExternalLinkAttribution) {
        style = style.copyWith(
          color: theme.internalLink,
          decoration: TextDecoration.underline,
        );
      }
    }
    return style;
  }

  bool sameAttrs(Set<Attribution> a, Set<Attribution> b) => a.length == b.length && a.containsAll(b);

  for (var i = 1; i < plain.length; i++) {
    final nextAttrs = text.getAllAttributionsAt(i);
    if (!sameAttrs(runAttrs, nextAttrs)) {
      spans.add(TextSpan(text: plain.substring(runStart, i), style: styleFor(runAttrs)));
      runStart = i;
      runAttrs = nextAttrs;
    }
  }
  spans.add(TextSpan(text: plain.substring(runStart), style: styleFor(runAttrs)));
  return TextSpan(style: baseStyle, children: spans);
}

/// Renders rich styled blocks from an [ObsidianNote] inside Transclusions and Page Preview cards.
class ObsidianNoteExcerptView extends StatelessWidget {
  const ObsidianNoteExcerptView({
    super.key,
    required this.nodes,
    required this.theme,
    this.fontSize = 14.0,
    this.compact = false,
  });

  final List<DocumentNode> nodes;
  final ObsidianThemeData theme;
  final double fontSize;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < nodes.length; i++) _buildNode(nodes[i], isLast: i == nodes.length - 1),
      ],
    );
  }

  Widget _buildNode(DocumentNode docNode, {required bool isLast}) {
    final bottomGap = isLast ? 0.0 : (compact ? 4.0 : 5.0);
    if (docNode is! TextNode) {
      return const SizedBox.shrink();
    }

    final level = obsidianHeadingLevelForNode(docNode);
    if (level != null) {
      final headingSize = switch (level) {
        1 => fontSize + 3.0,
        2 => fontSize + 1.5,
        _ => fontSize + 0.5,
      };
      return Padding(
        padding: EdgeInsets.only(top: compact ? 2 : 3, bottom: bottomGap + 1),
        child: Text.rich(
          buildObsidianPreviewTextSpan(
            text: docNode.text,
            theme: theme,
            baseStyle: TextStyle(
              fontSize: headingSize,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: theme.headingInk,
            ),
            stripBlockIdSuffix: true,
          ),
        ),
      );
    }

    if (docNode is TaskNode) {
      final checked = docNode.isComplete;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3, right: 8),
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: checked ? theme.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(3.5),
                  border: Border.all(
                    color: checked ? theme.accent : theme.checkboxBorder,
                    width: 1.25,
                  ),
                ),
                child: checked ? const Icon(Icons.check_rounded, size: 11, color: Colors.white) : null,
              ),
            ),
            Expanded(
              child: Text.rich(
                buildObsidianPreviewTextSpan(
                  text: docNode.text,
                  theme: theme,
                  baseStyle: TextStyle(
                    fontSize: fontSize,
                    height: 1.48,
                    color: checked ? theme.mutedText : theme.bodyInk.withValues(alpha: 0.92),
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
                  stripBlockIdSuffix: true,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (docNode is ListItemNode) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottomGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 7, left: 4, right: 9),
              child: Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  color: theme.faintText,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(
              child: Text.rich(
                buildObsidianPreviewTextSpan(
                  text: docNode.text,
                  theme: theme,
                  baseStyle: TextStyle(
                    fontSize: fontSize,
                    height: 1.48,
                    color: theme.bodyInk.withValues(alpha: 0.92),
                  ),
                  stripBlockIdSuffix: true,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isBlockquote = docNode is ParagraphNode && docNode.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
    final bodyWidget = Text.rich(
      buildObsidianPreviewTextSpan(
        text: docNode.text,
        theme: theme,
        baseStyle: TextStyle(
          fontSize: fontSize,
          height: 1.48,
          color: theme.bodyInk.withValues(alpha: 0.92),
        ),
        stripBlockIdSuffix: true,
      ),
    );

    if (isBlockquote) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottomGap),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: theme.accentBlockquoteBar.withValues(alpha: 0.7), width: 2)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: bodyWidget,
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: bodyWidget,
    );
  }
}

class ObsidianTransclusionComponentBuilder implements ComponentBuilder {
  const ObsidianTransclusionComponentBuilder({
    required this.editor,
    required this.theme,
    required this.allNotes,
    required this.onOpenNoteByTitle,
    this.onRequestEditorFocus,
    this.isReadingView = false,
  });

  final Editor editor;
  final ObsidianThemeData theme;
  final List<ObsidianNote> allNotes;
  final ValueChanged<String> onOpenNoteByTitle;
  final VoidCallback? onRequestEditorFocus;
  final bool isReadingView;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ObsidianTransclusionNode) {
      return null;
    }
    return _ObsidianTransclusionViewModel(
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
    if (componentViewModel is! _ObsidianTransclusionViewModel) {
      return null;
    }
    return _ObsidianTransclusionComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
      allNotes: allNotes,
      onOpenNoteByTitle: onOpenNoteByTitle,
      onRequestEditorFocus: onRequestEditorFocus,
      isReadingView: isReadingView,
    );
  }
}

class _ObsidianTransclusionViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  _ObsidianTransclusionViewModel({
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

  final ObsidianTransclusionNode node;

  @override
  _ObsidianTransclusionViewModel copy() => _ObsidianTransclusionViewModel(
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
      identical(this, other) ||
      super == other && other is _ObsidianTransclusionViewModel && node == other.node && selection == other.selection;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, node, selection);
}

class _ObsidianTransclusionComponent extends StatefulWidget {
  const _ObsidianTransclusionComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
    required this.allNotes,
    required this.onOpenNoteByTitle,
    required this.isReadingView,
    this.onRequestEditorFocus,
  });

  final GlobalKey componentKey;
  final _ObsidianTransclusionViewModel viewModel;
  final Editor editor;
  final ObsidianThemeData theme;
  final List<ObsidianNote> allNotes;
  final ValueChanged<String> onOpenNoteByTitle;
  final VoidCallback? onRequestEditorFocus;
  final bool isReadingView;

  @override
  State<_ObsidianTransclusionComponent> createState() => _ObsidianTransclusionComponentState();
}

class _ObsidianTransclusionComponentState extends State<_ObsidianTransclusionComponent> {
  TextEditingController? _rawController;
  FocusNode? _rawFocusNode;

  @override
  void initState() {
    super.initState();
    _syncRawController(widget.viewModel.node);
  }

  @override
  void didUpdateWidget(covariant _ObsidianTransclusionComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncRawController(widget.viewModel.node);
  }

  @override
  void dispose() {
    _rawController?.dispose();
    _rawFocusNode?.dispose();
    super.dispose();
  }

  void _syncRawController(ObsidianTransclusionNode node) {
    if (node.showRawMarkdown && !widget.isReadingView) {
      if (_rawController == null) {
        _rawController = TextEditingController(text: node.syntax);
        _rawFocusNode = FocusNode();
      } else if (_rawController!.text != node.syntax && !(_rawFocusNode?.hasFocus ?? false)) {
        _rawController!.text = node.syntax;
      }
    } else {
      _rawController?.dispose();
      _rawFocusNode?.dispose();
      _rawController = null;
      _rawFocusNode = null;
    }
  }

  void _selectTransclusion() {
    if (widget.isReadingView) {
      return;
    }
    widget.onRequestEditorFocus?.call();
    widget.editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(
            nodeId: widget.viewModel.node.id,
            nodePosition: const UpstreamDownstreamNodePosition.upstream(),
          ),
          extent: DocumentPosition(
            nodeId: widget.viewModel.node.id,
            nodePosition: const UpstreamDownstreamNodePosition.downstream(),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  void _toggleRawMarkdown() {
    final node = widget.viewModel.node;
    _selectTransclusion();
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithTransclusion(showRawMarkdown: !node.showRawMarkdown),
      ),
    ]);
  }

  void _commitRawMarkdown(String raw) {
    final node = widget.viewModel.node;
    final parsed = ObsidianTransclusionNode.parseMarkdownSyntax(raw);
    if (parsed != null) {
      widget.editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: node.copyWithTransclusion(
            targetNoteTitle: parsed.targetNoteTitle,
            headingFragment: parsed.headingFragment,
            clearHeadingFragment: parsed.headingFragment == null,
            blockId: parsed.blockId,
            clearBlockId: parsed.blockId == null,
            showRawMarkdown: false,
          ),
        ),
      ]);
    } else {
      widget.editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: node.copyWithTransclusion(showRawMarkdown: false),
        ),
      ]);
    }
    _selectTransclusion();
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.viewModel.node;
    final theme = widget.theme;
    final isSelected = !widget.isReadingView && widget.viewModel.selection != null;
    final targetNote =
        widget.allNotes.where((n) => n.title.toLowerCase() == node.targetNoteTitle.toLowerCase()).firstOrNull;
    final excerptNodes = extractObsidianPreviewNodes(
      targetNote,
      headingFragment: node.headingFragment,
      blockId: node.blockId,
      maxBlocks: 4,
    );

    final isBlockEmbed = node.blockId != null && node.blockId!.isNotEmpty;
    final isHeadingEmbed = node.headingFragment != null && node.headingFragment!.isNotEmpty;

    return BoxComponent(
      key: widget.componentKey,
      opacity: widget.viewModel.opacity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (node.showRawMarkdown && !widget.isReadingView && _rawController != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.codeSurface,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: theme.divider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IntrinsicWidth(
                          child: TextField(
                            key: Key("obsidian_transclusion_raw_input_${node.id}"),
                            controller: _rawController,
                            focusNode: _rawFocusNode,
                            style: TextStyle(
                              fontFamily: ObsidianThemeData.codeFontFamily,
                              fontFamilyFallback: ObsidianThemeData.codeFontFallback,
                              fontSize: 12.5,
                              color: theme.internalLink,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              isCollapsed: true,
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onSubmitted: _commitRawMarkdown,
                          ),
                        ),
                        const SizedBox(width: 8),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            key: Key("obsidian_transclusion_raw_close_${node.id}"),
                            onTap: _toggleRawMarkdown,
                            child: Icon(Icons.close_rounded, size: 13, color: theme.mutedText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _selectTransclusion(),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(6),
                bottomRight: Radius.circular(6),
              ),
              child: DecoratedBox(
                key: Key("obsidian_transclusion_${node.id}"),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.accent.withValues(alpha: theme.isDark ? 0.08 : 0.06)
                      : (theme.isDark ? Colors.white.withValues(alpha: 0.025) : Colors.black.withValues(alpha: 0.018)),
                  border: Border.all(
                    color: isSelected ? theme.accent.withValues(alpha: 0.42) : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: isSelected ? 2.5 : 2,
                        color: isSelected ? theme.accent : theme.accentBlockquoteBar,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 9, 10, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: isHeadingEmbed
                              ? Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: "${node.targetNoteTitle}  ›  ",
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: theme.mutedText,
                                        ),
                                      ),
                                      TextSpan(
                                        text: node.headingFragment ?? "",
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: theme.headingInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : isBlockEmbed
                                  ? Text(
                                      "${node.targetNoteTitle}  ›  ^${node.blockId}",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: theme.mutedText,
                                      ),
                                    )
                                  : Text(
                                      node.targetNoteTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: theme.headingInk,
                                      ),
                                    ),
                        ),
                        if (!widget.isReadingView)
                          Tooltip(
                            message: "Edit embed syntax (Enter)",
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                key: Key("obsidian_transclusion_code_btn_${node.id}"),
                                onTap: _toggleRawMarkdown,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  child: Icon(
                                    Icons.code_rounded,
                                    size: 14,
                                    color: node.showRawMarkdown ? theme.accent : theme.mutedText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Tooltip(
                          message: "Open ${node.targetNoteTitle}",
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              key: Key("obsidian_transclusion_open_${node.id}"),
                              onTap: () => widget.onOpenNoteByTitle(node.targetNoteTitle),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                child: Icon(Icons.link_rounded, size: 15, color: theme.mutedText),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (excerptNodes.isEmpty)
                      Text(
                        targetNote == null
                            ? 'Note "${node.targetNoteTitle}" not found in vault.'
                            : 'Referenced section not found in "${node.targetNoteTitle}".',
                        style: TextStyle(fontSize: 13.5, color: theme.mutedText, fontStyle: FontStyle.italic),
                      )
                    else
                      ObsidianNoteExcerptView(
                        nodes: excerptNodes,
                        theme: theme,
                        fontSize: 13.8,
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
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Footnote Definition Component (`[^1]: ...`, `S14`)
// ---------------------------------------------------------------------------

class ObsidianFootnoteDefinitionComponentBuilder implements ComponentBuilder {
  const ObsidianFootnoteDefinitionComponentBuilder({
    required this.theme,
    this.onReturnToReference,
  });

  final ObsidianThemeData theme;
  final ValueChanged<String>? onReturnToReference;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ObsidianFootnoteDefinitionNode) {
      return null;
    }
    final idx = document.getNodeIndexById(node.id);
    final prevNode = idx > 0 ? document.getNodeAt(idx - 1) : null;
    final showTopDivider = prevNode is! ObsidianFootnoteDefinitionNode;
    final textDirection = getParagraphDirection(node.text.toPlainText());
    return _ObsidianFootnoteViewModel(
      nodeId: node.id,
      label: node.label,
      showTopDivider: showTopDivider,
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
    if (componentViewModel is! _ObsidianFootnoteViewModel) {
      return null;
    }
    return _ObsidianFootnoteComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
      onReturnToReference: onReturnToReference,
    );
  }
}

class _ObsidianFootnoteViewModel extends ParagraphComponentViewModel {
  _ObsidianFootnoteViewModel({
    required super.nodeId,
    required this.label,
    required this.showTopDivider,
    super.createdAt,
    super.opacity,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
  });

  final String label;
  final bool showTopDivider;

  @override
  _ObsidianFootnoteViewModel copy() {
    return internalCopy(
      _ObsidianFootnoteViewModel(
        nodeId: nodeId,
        label: label,
        showTopDivider: showTopDivider,
        createdAt: createdAt,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        opacity: opacity,
        selectionColor: selectionColor,
      ),
    ) as _ObsidianFootnoteViewModel;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _ObsidianFootnoteViewModel &&
          label == other.label &&
          showTopDivider == other.showTopDivider;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, label, showTopDivider);
}

class _ObsidianFootnoteComponent extends StatefulWidget {
  const _ObsidianFootnoteComponent({
    required this.componentKey,
    required this.viewModel,
    required this.theme,
    this.onReturnToReference,
  });

  final GlobalKey componentKey;
  final _ObsidianFootnoteViewModel viewModel;
  final ObsidianThemeData theme;
  final ValueChanged<String>? onReturnToReference;

  @override
  State<_ObsidianFootnoteComponent> createState() => _ObsidianFootnoteComponentState();
}

class _ObsidianFootnoteComponentState extends State<_ObsidianFootnoteComponent> {
  final GlobalKey _textKey = GlobalKey();
  var _isHoveringReturn = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = widget.theme;
    return ProxyTextDocumentComponent(
      key: widget.componentKey,
      textComponentKey: _textKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (vm.showTopDivider) Divider(height: 16, thickness: 1, color: theme.horizontalRule),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${vm.label}. ",
                style: TextStyle(
                  fontFamily: ObsidianThemeData.bodyFontFamily,
                  fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                  fontSize: 13.5,
                  height: 1.45,
                  color: theme.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: TextComponent(
                  key: _textKey,
                  text: vm.text,
                  textStyleBuilder: vm.textStyleBuilder,
                  textAlign: vm.textAlignment,
                  textDirection: vm.textDirection,
                  textSelection: vm.selection,
                  selectionColor: vm.selectionColor,
                  highlightWhenEmpty: vm.highlightWhenEmpty,
                ),
              ),
              const SizedBox(width: 6),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _isHoveringReturn = true),
                onExit: (_) => setState(() => _isHoveringReturn = false),
                child: GestureDetector(
                  key: Key("obsidian_footnote_return_${vm.label}"),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onReturnToReference?.call(vm.label),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _isHoveringReturn ? theme.sidebarHoverPill : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      child: Icon(
                        Icons.keyboard_return_rounded,
                        size: 14,
                        color: _isHoveringReturn ? theme.accent : theme.internalLink,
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
