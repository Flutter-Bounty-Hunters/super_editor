import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/components/medium_editorial_artwork.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Builds Medium's centered three-dot section separator (`·    ·    ·`).
class MediumSectionDividerComponentBuilder implements ComponentBuilder {
  const MediumSectionDividerComponentBuilder({required this.theme});

  final MediumThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! MediumSectionDividerNode) {
      return null;
    }
    return _MediumSectionDividerViewModel(nodeId: node.id, selectionColor: theme.selectionFill);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _MediumSectionDividerViewModel) {
      return null;
    }
    return _MediumSectionDividerComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
    );
  }
}

class _MediumSectionDividerViewModel extends SingleColumnLayoutComponentViewModel {
  _MediumSectionDividerViewModel({
    required super.nodeId,
    required this.selectionColor,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final Color selectionColor;

  @override
  _MediumSectionDividerViewModel copy() {
    return _MediumSectionDividerViewModel(nodeId: nodeId, selectionColor: selectionColor)
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity;
  }
}

class _MediumSectionDividerComponent extends StatelessWidget {
  const _MediumSectionDividerComponent({
    super.key,
    required this.viewModel,
    required this.theme,
  });

  final _MediumSectionDividerViewModel viewModel;
  final MediumThemeData theme;

  @override
  Widget build(BuildContext context) {
    return BoxComponent(
      child: Center(
        key: Key("medium_divider_${viewModel.nodeId}"),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(),
              const SizedBox(width: 22),
              _dot(),
              const SizedBox(width: 22),
              _dot(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot() {
    return SizedBox(
      width: 4,
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.primaryInk.withValues(alpha: 0.72),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Builds Medium's Image component (`S08`, `S14`, Help `215679797`):
/// - Placement widths: `Left-inset`, `Column-width (700px)`, `Outset (1000px)`, `Full-bleed (100vw)`
/// - `#0F730D` solid green selection ring when tapped + inline dark floating image toolbar trigger
/// - `Opt+Click` focal-point green ring indicator
/// - Centered editable muted caption below (plain text — italics unsupported)
class MediumImageComponentBuilder implements ComponentBuilder {
  const MediumImageComponentBuilder({
    required this.theme,
    required this.selectedImageNodeId,
    required this.onSelectImage,
    required this.onCaptionChanged,
    required this.onSetFocalPoint,
  });

  final MediumThemeData theme;
  final String? selectedImageNodeId;
  final void Function(String nodeId, GlobalKey imageKey) onSelectImage;
  final void Function(String nodeId, String caption) onCaptionChanged;
  final void Function(String nodeId, Offset focalPoint) onSetFocalPoint;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! MediumImageNode) {
      return null;
    }
    return _MediumImageViewModel(
      nodeId: node.id,
      node: node,
      isSelected: node.id == selectedImageNodeId,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _MediumImageViewModel) {
      return null;
    }
    return _MediumImageComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
      onSelectImage: onSelectImage,
      onCaptionChanged: onCaptionChanged,
      onSetFocalPoint: onSetFocalPoint,
    );
  }
}

class _MediumImageViewModel extends SingleColumnLayoutComponentViewModel {
  _MediumImageViewModel({
    required super.nodeId,
    required this.node,
    required this.isSelected,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final MediumImageNode node;
  final bool isSelected;

  @override
  _MediumImageViewModel copy() {
    return _MediumImageViewModel(nodeId: nodeId, node: node.copy(), isSelected: isSelected)
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _MediumImageViewModel &&
          isSelected == other.isSelected &&
          node.hasEquivalentContent(other.node) &&
          node.showFocalPoint == other.node.showFocalPoint &&
          node.focalPoint == other.node.focalPoint;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, node.id, isSelected, node.placement, node.caption, node.isFeatured);
}

class _MediumImageComponent extends StatefulWidget {
  const _MediumImageComponent({
    super.key,
    required this.viewModel,
    required this.theme,
    required this.onSelectImage,
    required this.onCaptionChanged,
    required this.onSetFocalPoint,
  });

  final _MediumImageViewModel viewModel;
  final MediumThemeData theme;
  final void Function(String nodeId, GlobalKey imageKey) onSelectImage;
  final void Function(String nodeId, String caption) onCaptionChanged;
  final void Function(String nodeId, Offset focalPoint) onSetFocalPoint;

  @override
  State<_MediumImageComponent> createState() => _MediumImageComponentState();
}

class _MediumImageComponentState extends State<_MediumImageComponent> {
  final GlobalKey _imageBoxKey = GlobalKey();
  late TextEditingController _captionController;

  @override
  void initState() {
    super.initState();
    _captionController = TextEditingController(text: widget.viewModel.node.caption);
  }

  @override
  void didUpdateWidget(covariant _MediumImageComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel.node.caption != _captionController.text) {
      _captionController.text = widget.viewModel.node.caption;
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  double _resolveImageWidth(double availableWidth, MediumImagePlacement placement) {
    return switch (placement) {
      MediumImagePlacement.leftInset => availableWidth.clamp(240, 420),
      MediumImagePlacement.columnWidth => availableWidth.clamp(240, MediumThemeData.columnTextWidth),
      MediumImagePlacement.outset => availableWidth.clamp(240, MediumThemeData.imageOutsetMaxWidth),
      MediumImagePlacement.fullBleed => availableWidth,
    };
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.viewModel.node;
    final theme = widget.theme;
    final isSelected = widget.viewModel.isSelected;

    return BoxComponent(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 1200.0;
          final targetWidth = _resolveImageWidth(availableWidth, node.placement);
          final horizontalAlign =
              node.placement == MediumImagePlacement.leftInset ? Alignment.centerLeft : Alignment.center;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: horizontalAlign,
                child: Padding(
                  padding: node.placement == MediumImagePlacement.leftInset
                      ? EdgeInsets.only(left: ((availableWidth - MediumThemeData.columnTextWidth) / 2).clamp(20, 400))
                      : EdgeInsets.zero,
                  child: SizedBox(
                    key: _imageBoxKey,
                    width: targetWidth,
                    child: GestureDetector(
                      key: Key("medium_image_${node.id}"),
                      onTapDown: (details) {
                        if (HardwareKeyboard.instance.isAltPressed) {
                          final box = _imageBoxKey.currentContext?.findRenderObject() as RenderBox?;
                          if (box != null && box.size.width > 0 && box.size.height > 0) {
                            final nx = (details.localPosition.dx / box.size.width).clamp(0.05, 0.95);
                            final ny = (details.localPosition.dy / box.size.height).clamp(0.05, 0.95);
                            widget.onSetFocalPoint(node.id, Offset(nx, ny));
                            return;
                          }
                        }
                        widget.onSelectImage(node.id, _imageBoxKey);
                      },
                      child: Container(
                        foregroundDecoration: isSelected
                            ? BoxDecoration(
                                border: Border.all(color: theme.featuredImageGreen, width: 3.5),
                              )
                            : null,
                        child: AspectRatio(
                          aspectRatio: node.aspectRatio,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              MediumEditorialArtwork(scene: node.scene),
                              if (node.showFocalPoint)
                                Align(
                                  alignment: Alignment(node.focalPoint.dx * 2 - 1, node.focalPoint.dy * 2 - 1),
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: theme.toolbarActiveGreen, width: 3),
                                        color: theme.featuredImageGreen.withValues(alpha: 0.25),
                                      ),
                                    ),
                                  ),
                                ),
                              if (isSelected && (node.isFeatured || node.linkUrl.isNotEmpty || node.altText.isNotEmpty))
                                Positioned(
                                  right: 12,
                                  bottom: 12,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (node.isFeatured)
                                        _badge("Featured", theme.featuredImageGreen),
                                      if (node.linkUrl.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        _badge("Linked", theme.floatingToolbarMid),
                                      ],
                                      if (node.altText.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        _badge("ALT", theme.floatingToolbarMid),
                                      ],
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (isSelected || node.caption.isNotEmpty)
                Center(
                  child: SizedBox(
                    width: MediumThemeData.columnTextWidth,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TextField(
                        key: Key("medium_image_caption_${node.id}"),
                        controller: _captionController,
                        textAlign: TextAlign.center,
                        maxLines: null,
                        onChanged: (value) => widget.onCaptionChanged(node.id, value),
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: MediumThemeData.imageCaptionFontSize,
                          color: theme.secondaryInk,
                          height: 1.4,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: "Type caption for image (optional)",
                          hintStyle: TextStyle(
                            fontFamily: MediumThemeData.sansFontFamily,
                            fontFamilyFallback: MediumThemeData.sansFontFallback,
                            fontSize: MediumThemeData.imageCaptionFontSize,
                            color: theme.placeholderInk,
                          ),
                          contentPadding: const EdgeInsets.symmetric(vertical: 2),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _badge(String label, Color bg) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: MediumThemeData.sansFontFamily,
            fontFamilyFallback: MediumThemeData.sansFontFallback,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Builds Medium's multi-image equal-height horizontal photo grid (`S11`).
class MediumPhotoGridComponentBuilder implements ComponentBuilder {
  const MediumPhotoGridComponentBuilder({required this.theme});

  final MediumThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! MediumPhotoGridNode) {
      return null;
    }
    return _MediumPhotoGridViewModel(nodeId: node.id, node: node);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _MediumPhotoGridViewModel) {
      return null;
    }
    final node = componentViewModel.node;
    return BoxComponent(
      key: componentContext.componentKey,
      child: Column(
        key: Key("medium_photo_grid_${node.id}"),
        children: [
          SizedBox(
            height: 220,
            child: Row(
              children: [
                for (var i = 0; i < node.items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: MediumEditorialArtwork(scene: node.items[i].scene),
                  ),
                ],
              ],
            ),
          ),
          if (node.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                node.caption,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: MediumThemeData.imageCaptionFontSize,
                  color: theme.secondaryInk,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MediumPhotoGridViewModel extends SingleColumnLayoutComponentViewModel {
  _MediumPhotoGridViewModel({
    required super.nodeId,
    required this.node,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final MediumPhotoGridNode node;

  @override
  _MediumPhotoGridViewModel copy() {
    return _MediumPhotoGridViewModel(nodeId: nodeId, node: node.copy())
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity;
  }
}

/// Builds Medium's bordered horizontal Link Preview Card (`S10`).
class MediumLinkPreviewComponentBuilder implements ComponentBuilder {
  const MediumLinkPreviewComponentBuilder({required this.theme});

  final MediumThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! MediumLinkPreviewNode) {
      return null;
    }
    return _MediumLinkPreviewViewModel(nodeId: node.id, node: node);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _MediumLinkPreviewViewModel) {
      return null;
    }
    final node = componentViewModel.node;
    return BoxComponent(
      key: componentContext.componentKey,
      child: DecoratedBox(
        key: Key("medium_link_preview_${node.id}"),
        decoration: BoxDecoration(
          color: theme.canvasBackground,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: theme.embedCardBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: theme.isDark ? const Color(0x22000000) : const Color(0x0A000000),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: SizedBox(
          height: MediumThemeData.linkEmbedCardHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        node.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: theme.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        node.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 14,
                          height: 1.35,
                          color: theme.secondaryInk,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        node.domain,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 12,
                          color: theme.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: MediumThemeData.linkEmbedThumbWidth,
                child: MediumEditorialArtwork(scene: node.thumbnailScene),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MediumLinkPreviewViewModel extends SingleColumnLayoutComponentViewModel {
  _MediumLinkPreviewViewModel({
    required super.nodeId,
    required this.node,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final MediumLinkPreviewNode node;

  @override
  _MediumLinkPreviewViewModel copy() {
    return _MediumLinkPreviewViewModel(nodeId: nodeId, node: node.copy())
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity;
  }
}

/// Builds Medium's 16:9 embedded video preview card (`+ -> Add a video`).
class MediumVideoEmbedComponentBuilder implements ComponentBuilder {
  const MediumVideoEmbedComponentBuilder({required this.theme});

  final MediumThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! MediumVideoEmbedNode) {
      return null;
    }
    return _MediumVideoEmbedViewModel(nodeId: node.id, node: node);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _MediumVideoEmbedViewModel) {
      return null;
    }
    final node = componentViewModel.node;
    return BoxComponent(
      key: componentContext.componentKey,
      child: Column(
        key: Key("medium_video_embed_${node.id}"),
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MediumEditorialArtwork(scene: node.scene),
                const ColoredBox(color: Color(0x4D000000)),
                Positioned(
                  left: 16,
                  top: 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xB3000000),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Text(
                        "${node.provider} · ${node.title}",
                        style: const TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xCC1A1A19),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const SizedBox(
                      width: 68,
                      height: 48,
                      child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34),
                    ),
                  ),
                ),
                Positioned(
                  right: 14,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xCC000000),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        node.duration,
                        style: const TextStyle(
                          fontFamily: MediumThemeData.monoFontFamily,
                          fontFamilyFallback: MediumThemeData.monoFontFallback,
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
          if (node.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                node.caption,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: MediumThemeData.imageCaptionFontSize,
                  color: theme.secondaryInk,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MediumVideoEmbedViewModel extends SingleColumnLayoutComponentViewModel {
  _MediumVideoEmbedViewModel({
    required super.nodeId,
    required this.node,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final MediumVideoEmbedNode node;

  @override
  _MediumVideoEmbedViewModel copy() {
    return _MediumVideoEmbedViewModel(nodeId: nodeId, node: node.copy())
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity;
  }
}
