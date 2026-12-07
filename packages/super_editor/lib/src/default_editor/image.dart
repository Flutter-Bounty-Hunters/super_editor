import "dart:typed_data" show Uint8List;

import "package:attributed_text/attributed_text.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/default_editor/box_component.dart";
import "package:super_editor/src/default_editor/layout_single_column/layout_single_column.dart";
import "package:super_editor/src/default_editor/layout_single_column/selection_aware_viewmodel.dart";
import "package:super_editor/src/default_editor/selection_upstream_downstream.dart";

/// [DocumentNode] that represents an image at a URL.
@immutable
class ImageNode extends BlockNode {
  ImageNode({
    required this.id,
    required this.imageUrl,
    this.expectedBitmapSize,
    this.altText = "",
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: const NamedAttribution("image")});
  }

  @override
  final String id;

  final String imageUrl;

  /// The expected size of the image.
  ///
  /// Used to size the component while the image is still being loaded,
  /// so the content don't shift after the image is loaded.
  ///
  /// It's technically permissible to provide only a single expected dimension,
  /// however providing only a single dimension won't provide enough information
  /// to size an image component before the image is loaded. Providing only a
  /// width in a vertical layout won't have any visual effect. Providing only a height
  /// in a vertical layout will likely take up more space or less space than the final
  /// image because the final image will probably be scaled. Therefore, to take
  /// advantage of [ExpectedSize], you should try to provide both dimensions.
  final ExpectedSize? expectedBitmapSize;

  final String altText;

  @override
  String? copyContent(dynamic selection) {
    if (selection is! UpstreamDownstreamNodeSelection) {
      throw Exception("ImageNode can only copy content from a UpstreamDownstreamNodeSelection.");
    }

    return !selection.isCollapsed ? imageUrl : null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is ImageNode && imageUrl == other.imageUrl && altText == other.altText;
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return ImageNode(
      id: id,
      imageUrl: imageUrl,
      expectedBitmapSize: expectedBitmapSize,
      altText: altText,
      metadata: {
        ...metadata,
        ...newProperties,
      },
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return ImageNode(
      id: id,
      imageUrl: imageUrl,
      expectedBitmapSize: expectedBitmapSize,
      altText: altText,
      metadata: newMetadata,
    );
  }

  ImageNode copy() {
    return ImageNode(
      id: id,
      imageUrl: imageUrl,
      expectedBitmapSize: expectedBitmapSize,
      altText: altText,
      metadata: Map.from(metadata),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageNode &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          imageUrl == other.imageUrl &&
          altText == other.altText;

  @override
  int get hashCode => id.hashCode ^ imageUrl.hashCode ^ altText.hashCode;
}

class ImageComponentBuilder implements ComponentBuilder {
  const ImageComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ImageNode) {
      return null;
    }

    return ImageComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      imageUrl: node.imageUrl,
      expectedSize: node.expectedBitmapSize,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
      SingleColumnDocumentComponentContext componentContext, SingleColumnLayoutComponentViewModel componentViewModel) {
    if (componentViewModel is! ImageComponentViewModel) {
      return null;
    }

    return ImageComponent(
      componentKey: componentContext.componentKey,
      imageUrl: componentViewModel.imageUrl,
      expectedSize: componentViewModel.expectedSize,
      selection: componentViewModel.selection?.nodeSelection as UpstreamDownstreamNodeSelection?,
      selectionColor: componentViewModel.selectionColor,
      opacity: componentViewModel.opacity,
    );
  }
}

class ImageComponentViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  ImageComponentViewModel({
    required super.nodeId,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    required this.imageUrl,
    this.expectedSize,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
  }) {
    this.selection = selection;
    this.selectionColor = selectionColor;
  }

  String imageUrl;
  ExpectedSize? expectedSize;

  @override
  ImageComponentViewModel copy() {
    return ImageComponentViewModel(
      nodeId: nodeId,
      createdAt: createdAt,
      maxWidth: maxWidth,
      padding: padding,
      opacity: opacity,
      imageUrl: imageUrl,
      expectedSize: expectedSize,
      selection: selection,
      selectionColor: selectionColor,
    );
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is ImageComponentViewModel &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          createdAt == other.createdAt &&
          imageUrl == other.imageUrl &&
          selection == other.selection &&
          selectionColor == other.selectionColor;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode =>
      super.hashCode ^
      nodeId.hashCode ^
      createdAt.hashCode ^
      imageUrl.hashCode ^
      selection.hashCode ^
      selectionColor.hashCode;
}

/// Displays an image in a document.
class ImageComponent extends StatelessWidget {
  const ImageComponent({
    super.key,
    required this.componentKey,
    required this.imageUrl,
    this.expectedSize,
    this.selectionColor = Colors.blue,
    this.selection,
    this.opacity = 1.0,
    this.imageBuilder,
  });

  final GlobalKey componentKey;
  final String imageUrl;
  final ExpectedSize? expectedSize;
  final Color selectionColor;
  final UpstreamDownstreamNodeSelection? selection;

  final double opacity;

  /// Called to obtain the inner image for the given [imageUrl].
  ///
  /// This builder is used in tests to 'mock' an [Image], avoiding accessing the network.
  ///
  /// If [imageBuilder] is `null` an [Image] is used.
  final Widget Function(BuildContext context, String imageUrl)? imageBuilder;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      hitTestBehavior: HitTestBehavior.translucent,
      child: IgnorePointer(
        child: Center(
          child: SelectableBox(
            selection: selection,
            selectionColor: selectionColor,
            child: BoxComponent(
              key: componentKey,
              opacity: opacity,
              child: imageBuilder != null
                  ? imageBuilder!(context, imageUrl)
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                        if (frame != null) {
                          // The image is already loaded. Use the image as is.
                          return child;
                        }

                        if (expectedSize != null && expectedSize!.width != null && expectedSize!.height != null) {
                          // Both width and height were provide.
                          // Preserve the aspect ratio of the original image.
                          return AspectRatio(
                            aspectRatio: expectedSize!.aspectRatio,
                            child: SizedBox(
                              width: expectedSize!.width!.toDouble(),
                              height: expectedSize!.height!.toDouble(),
                            ),
                          );
                        }

                        // The image is still loading and only one dimension was provided.
                        // Use the given dimension.
                        return SizedBox(
                          width: expectedSize?.width?.toDouble(),
                          height: expectedSize?.height?.toDouble(),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The expected size of a piece of content, such as an image that's loading.
@immutable
class ExpectedSize {
  const ExpectedSize(this.width, this.height);

  final int? width;
  final int? height;

  double get aspectRatio => height != null //
      ? (width ?? 0) / height!
      : throw UnsupportedError("Can't compute the aspect ratio with a null height");

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpectedSize && //
          runtimeType == other.runtimeType &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => width.hashCode ^ height.hashCode;
}

/// A [ComponentBuilder] that builds [BitmapImageComponent]s based on [BitmapImageNode]s.
///
/// These nodes and components work specifically with bitmap images, whose data is available in-memory
/// as a [Uint8List].
class BitmapImageComponentBuilder implements ComponentBuilder {
  const BitmapImageComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BitmapImageNode) {
      return null;
    }

    return BitmapImageComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      imageData: node.imageData,
      expectedSize: node.expectedBitmapSize,
      selectionColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! BitmapImageComponentViewModel) {
      return null;
    }

    return BitmapImageComponent(
      componentKey: componentContext.componentKey,
      imageData: componentViewModel.imageData,
      expectedSize: componentViewModel.expectedSize,
      selection: componentViewModel.selection?.nodeSelection as UpstreamDownstreamNodeSelection?,
      selectionColor: componentViewModel.selectionColor,
      opacity: componentViewModel.opacity,
    );
  }
}

class BitmapImageComponentViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  BitmapImageComponentViewModel({
    required super.nodeId,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    required this.imageData,
    this.expectedSize,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
  }) {
    this.selection = selection;
    this.selectionColor = selectionColor;
  }

  Uint8List imageData;
  ExpectedSize? expectedSize;

  @override
  BitmapImageComponentViewModel copy() {
    return BitmapImageComponentViewModel(
      nodeId: nodeId,
      createdAt: createdAt,
      maxWidth: maxWidth,
      padding: padding,
      opacity: opacity,
      imageData: imageData,
      expectedSize: expectedSize,
      selection: selection,
      selectionColor: selectionColor,
    );
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is BitmapImageComponentViewModel &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          createdAt == other.createdAt &&
          selection == other.selection &&
          selectionColor == other.selectionColor &&
          imageData.isSameAs(other.imageData);

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode =>
      super.hashCode ^
      nodeId.hashCode ^
      createdAt.hashCode ^
      imageData.hashCode ^
      selection.hashCode ^
      selectionColor.hashCode;
}

/// Displays an image in a document.
class BitmapImageComponent extends StatelessWidget {
  const BitmapImageComponent({
    super.key,
    required this.componentKey,
    required this.imageData,
    this.expectedSize,
    this.selectionColor = Colors.blue,
    this.selection,
    this.opacity = 1.0,
  });

  final GlobalKey componentKey;
  final Uint8List imageData;
  final ExpectedSize? expectedSize;
  final Color selectionColor;
  final UpstreamDownstreamNodeSelection? selection;

  final double opacity;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      hitTestBehavior: HitTestBehavior.translucent,
      child: IgnorePointer(
        child: Center(
          child: SelectableBox(
            selection: selection,
            selectionColor: selectionColor,
            child: BoxComponent(
              key: componentKey,
              opacity: opacity,
              child: Image.memory(
                imageData,
                fit: BoxFit.contain,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (frame != null) {
                    // The image is already loaded. Use the image as is.
                    return child;
                  }

                  if (expectedSize != null && expectedSize!.width != null && expectedSize!.height != null) {
                    // Both width and height were provide.
                    // Preserve the aspect ratio of the original image.
                    return AspectRatio(
                      aspectRatio: expectedSize!.aspectRatio,
                      child: SizedBox(width: expectedSize!.width!.toDouble(), height: expectedSize!.height!.toDouble()),
                    );
                  }

                  // The image is still loading and only one dimension was provided.
                  // Use the given dimension.
                  return SizedBox(width: expectedSize?.width?.toDouble(), height: expectedSize?.height?.toDouble());
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [DocumentNode] that represents an image at a URL.
@immutable
class BitmapImageNode extends BlockNode {
  BitmapImageNode({
    required this.id,
    required this.imageData,
    this.expectedBitmapSize,
    this.altText = "",
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: const NamedAttribution("image")});
  }

  @override
  final String id;

  final Uint8List imageData;

  /// The expected size of the image.
  ///
  /// Used to size the component while the image is still being loaded,
  /// so the content don't shift after the image is loaded.
  ///
  /// It's technically permissible to provide only a single expected dimension,
  /// however providing only a single dimension won't provide enough information
  /// to size an image component before the image is loaded. Providing only a
  /// width in a vertical layout won't have any visual effect. Providing only a height
  /// in a vertical layout will likely take up more space or less space than the final
  /// image because the final image will probably be scaled. Therefore, to take
  /// advantage of [ExpectedSize], you should try to provide both dimensions.
  final ExpectedSize? expectedBitmapSize;

  final String altText;

  @override
  String? copyContent(dynamic selection) {
    // There's no obvious String serialization for a bitmap image.
    return null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is BitmapImageNode && altText == other.altText && imageData.isSameAs(other.imageData);
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return BitmapImageNode(
      id: id,
      imageData: imageData,
      expectedBitmapSize: expectedBitmapSize,
      altText: altText,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return BitmapImageNode(
      id: id,
      imageData: imageData,
      expectedBitmapSize: expectedBitmapSize,
      altText: altText,
      metadata: newMetadata,
    );
  }

  BitmapImageNode copy() {
    return BitmapImageNode(
      id: id,
      imageData: imageData,
      expectedBitmapSize: expectedBitmapSize,
      altText: altText,
      metadata: Map.from(metadata),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BitmapImageNode &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          altText == other.altText &&
          imageData.isSameAs(other.imageData);

  @override
  int get hashCode => id.hashCode ^ imageData.hashCode ^ altText.hashCode;
}

extension on Uint8List {
  /// Returns `true` if this [Uint8List] is identical in data to [other].
  bool isSameAs(Uint8List other) {
    if (identical(this, other)) {
      return true;
    }

    if (lengthInBytes != other.lengthInBytes) {
      return false;
    }

    // Treat the underlying buffer as a list of 64-bit integers
    // to compare 8 bytes at a time.
    final words1 = buffer.asUint64List();
    final words2 = other.buffer.asUint64List();

    for (var i = 0; i < words1.length; i++) {
      if (words1[i] != words2[i]) {
        return false;
      }
    }

    // Compare any remaining bytes (if length wasn't a multiple of 8)
    for (var i = words1.lengthInBytes; i < lengthInBytes; i++) {
      if (this[i] != other[i]) {
        return false;
      }
    }

    return true;
  }
}
