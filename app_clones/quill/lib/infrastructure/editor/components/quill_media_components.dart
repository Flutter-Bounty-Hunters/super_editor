// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import "dart:convert";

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

class QuillMediaViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  QuillMediaViewModel({
    required super.nodeId,
    required this.url,
    required this.isVideo,
    required this.alignment,
    super.padding = const EdgeInsets.only(top: 6, bottom: 10),
    super.opacity = 1.0,
    DocumentNodeSelection? selection,
    Color selectionColor = const Color(0x00000000),
  }) : super(createdAt: null) {
    this.selection = selection;
    this.selectionColor = selectionColor;
  }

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
      selection: selection,
      selectionColor: selectionColor,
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
          alignment == other.alignment &&
          selection == other.selection &&
          selectionColor == other.selectionColor;

  @override
  int get hashCode =>
      super.hashCode ^
      url.hashCode ^
      isVideo.hashCode ^
      alignment.hashCode ^
      selection.hashCode ^
      selectionColor.hashCode;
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
    final nodeSelection = viewModel.selection?.nodeSelection;
    return Align(
      alignment: viewModel.alignment,
      child: SelectableBox(
        selection: nodeSelection is UpstreamDownstreamNodeSelection ? nodeSelection : null,
        selectionColor: viewModel.selectionColor,
        child: BoxComponent(
          key: componentKey,
          opacity: viewModel.opacity,
          child: viewModel.isVideo ? _buildVideoBox() : _buildImageBox(),
        ),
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
    if (viewModel.url.startsWith("data:image/")) {
      final commaIndex = viewModel.url.indexOf(",");
      if (commaIndex != -1) {
        try {
          final bytes = base64Decode(viewModel.url.substring(commaIndex + 1));
          return ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300, maxHeight: 169),
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          );
        } catch (_) {
          // Fall through to error fallback box.
        }
      }
    }
    if (viewModel.url.startsWith("assets/")) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300, maxHeight: 169),
        child: Image.asset(
          viewModel.url,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300, maxHeight: 169),
      child: Image.network(
        viewModel.url,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stack) => Container(
          width: 300,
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
      width: 300,
      height: 150,
      color: const Color(0xFF181818),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xDD282828),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0x66FFFFFF)),
            ),
            child: const CustomPaint(
              size: Size(14, 14),
              painter: _PlayTrianglePainter(color: Color(0xFFFFFFFF)),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              viewModel.url,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: QuillTypography.monospaceFamily,
                fontSize: 9.5,
                color: Color(0xFFCCCCCC),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayTrianglePainter extends CustomPainter {
  const _PlayTrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.12)
      ..lineTo(size.width * 0.88, size.height * 0.50)
      ..lineTo(size.width * 0.22, size.height * 0.88)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PlayTrianglePainter oldDelegate) => oldDelegate.color != color;
}
