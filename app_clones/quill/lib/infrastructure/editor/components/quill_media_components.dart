// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Builds Quill image and video embeds with horizontal alignment support (`S12`).
class QuillMediaComponentBuilder implements ComponentBuilder {
  static Alignment _toAlignment(Object? raw) {
    return switch (raw) {
      "center" => Alignment.center,
      "right" => Alignment.centerRight,
      _ => Alignment.centerLeft,
    };
  }

  const QuillMediaComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    final align = _toAlignment(node.getMetadataValue(QuillMetadataKeys.textAlign));
    if (node is ImageNode) {
      return QuillMediaViewModel(
        nodeId: node.id,
        url: node.imageUrl,
        isVideo: false,
        alignment: align,
      );
    }
    if (node is QuillVideoNode) {
      return QuillMediaViewModel(
        nodeId: node.id,
        url: node.videoUrl,
        isVideo: true,
        alignment: align,
      );
    }
    return null;
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! QuillMediaViewModel) {
      return null;
    }
    return _QuillMediaComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
    );
  }
}

class QuillMediaViewModel extends SingleColumnLayoutComponentViewModel {
  QuillMediaViewModel({
    required super.nodeId,
    required this.url,
    required this.isVideo,
    required this.alignment,
    super.padding = const EdgeInsets.symmetric(vertical: 6),
    super.opacity = 1.0,
  }) : super(createdAt: null);

  final String url;
  final bool isVideo;
  final Alignment alignment;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return QuillMediaViewModel(
      nodeId: nodeId,
      url: url,
      isVideo: isVideo,
      alignment: alignment,
      padding: padding,
      opacity: opacity,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is QuillMediaViewModel &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          isVideo == other.isVideo &&
          alignment == other.alignment;

  @override
  int get hashCode => super.hashCode ^ url.hashCode ^ isVideo.hashCode ^ alignment.hashCode;
}

class _QuillMediaComponent extends StatelessWidget {
  const _QuillMediaComponent({
    required this.componentKey,
    required this.viewModel,
  });

  final GlobalKey componentKey;
  final QuillMediaViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: viewModel.alignment,
      child: BoxComponent(
        key: componentKey,
        child: viewModel.isVideo ? _buildVideoBox() : _buildImageBox(),
      ),
    );
  }

  Widget _buildImageBox() {
    if (viewModel.url.startsWith("quill://sample/")) {
      return Container(
        width: 320,
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: QuillColors.activeBlue,
          borderRadius: BorderRadius.circular(3),
        ),
        child: const Text(
          "Quill Image Embed",
          style: TextStyle(
            fontFamily: QuillTypography.sansSerifFamily,
            fontSize: 18,
            color: Color(0xFFFFFFFF),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480, maxHeight: 280),
      child: Image.network(
        viewModel.url,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => Container(
          width: 320,
          height: 120,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: QuillColors.inlineCodeBackground,
            border: Border.all(color: QuillColors.border),
          ),
          child: Text(
            viewModel.url,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: QuillTypography.sansSerifFamily,
              fontSize: 12,
              color: QuillColors.iconDefault,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoBox() {
    return Container(
      width: 480,
      height: 270,
      color: const Color(0xFF000000),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xCC222222),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0x55FFFFFF)),
            ),
            child: const Icon(Icons.play_arrow, color: Color(0xFFFFFFFF), size: 28),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              viewModel.url,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: QuillTypography.monospaceFamily,
                fontSize: 11,
                color: Color(0xFFCCCCCC),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
