import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/editor/medium_embed_resolver.dart";
import "package:super_editor/super_editor.dart";

/// Deterministic Medium Story Editor commands driving [Editor].
abstract final class MediumEditorCommands {
  /// Resolver used for fetching real Open Graph link previews and YouTube/Vimeo oEmbed metadata.
  static MediumEmbedResolver embedResolver = const HttpMediumEmbedResolver();

  /// Future for the most recently triggered asynchronous embed resolution (useful for tests/demos).
  static Future<void>? lastEmbedResolution;

  /// Toggles Bold (`⌘+B` / `B`), strictly respecting Medium's rule disabling Bold
  /// on Titles, Subtitles, Kickers, Headers, Subheaders, Pull Quotes, and Code Blocks (`S03`, `C03`).
  static bool toggleBold(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return false;
    }
    if (!_selectionAllowsBoldAndItalic(editor.document, selection)) {
      return false;
    }
    editor.execute([
      ToggleTextAttributionsRequest(
        documentRange: selection,
        attributions: {boldAttribution},
      ),
    ]);
    return true;
  }

  /// Toggles Italic (`⌘+I` / `i`), disabled on Headings and Pull Quotes (`S03`, `C03`).
  ///
  /// Inside a Blockquote (which is italic by default), toggles [mediumInverseItalicsAttribution]
  /// to render upright roman text (`ux_behaviors.md` §1.4).
  static bool toggleItalic(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return false;
    }
    if (!_selectionAllowsBoldAndItalic(editor.document, selection)) {
      return false;
    }
    final normalized = selection.normalize(editor.document);
    final node = editor.document.getNodeById(normalized.start.nodeId);
    final isBlockquote = node is ParagraphNode &&
        MediumDocumentSemantics.resolveRole(editor.document, node) == MediumPositionalRole.blockquote;

    editor.execute([
      ToggleTextAttributionsRequest(
        documentRange: selection,
        attributions: {if (isBlockquote) mediumInverseItalicsAttribution else italicsAttribution},
      ),
    ]);
    return true;
  }

  /// Applies a hyperlink [rawUrl] to the current text selection (`⌘+K`).
  static bool applyLinkToSelection(Editor editor, String rawUrl) {
    final selection = editor.composer.selection;
    final trimmed = rawUrl.trim();
    if (selection == null || selection.isCollapsed || trimmed.isEmpty) {
      return false;
    }
    final normalizedUrl = trimmed.contains("://") ? trimmed : "https://$trimmed";
    final uri = Uri.tryParse(normalizedUrl);
    if (uri == null) {
      return false;
    }

    // Remove any existing links in the range first so replacement is clean.
    removeLinkFromSelection(editor);

    editor.execute([
      AddTextAttributionsRequest(
        documentRange: selection,
        attributions: {LinkAttribution.fromUri(uri)},
      ),
    ]);
    return true;
  }

  /// Removes any [LinkAttribution] overlapping the current text selection.
  static bool removeLinkFromSelection(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return false;
    }
    final normalized = selection.normalize(editor.document);
    final nodes = editor.document.getNodesInside(normalized.start, normalized.end);
    final toRemove = <Attribution>{};

    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a is LinkAttribution,
        range: SpanRange(0, node.text.length - 1),
      );
      for (final span in spans) {
        toRemove.add(span.attribution);
      }
    }

    if (toRemove.isEmpty) {
      return false;
    }
    editor.execute([
      RemoveTextAttributionsRequest(
        documentRange: selection,
        attributions: toRemove,
      ),
    ]);
    return true;
  }

  /// Returns the existing link URL if the selection contains a [LinkAttribution].
  static String? getSelectedLinkUrl(Document document, DocumentSelection? selection) {
    if (selection == null || selection.isCollapsed) {
      return null;
    }
    final normalized = selection.normalize(document);
    final startNode = document.getNodeById(normalized.start.nodeId);
    if (startNode is! TextNode) {
      return null;
    }
    final startPos = normalized.start.nodePosition;
    if (startPos is! TextNodePosition || startNode.text.isEmpty) {
      return null;
    }
    final offset = startPos.offset.clamp(0, startNode.text.length - 1);
    final attrs = startNode.text.getAllAttributionsAt(offset);
    for (final attr in attrs) {
      if (attr is LinkAttribution) {
        return attr.plainTextUri;
      }
    }
    return null;
  }

  /// Toggles Large `T` (`⌘+Opt+1`): `header1Attribution` (Title on line 1 / Header elsewhere) <-> Paragraph.
  static void toggleHeader(Editor editor) {
    _toggleParagraphBlockType(editor, header1Attribution);
  }

  /// Toggles Small `T` (`⌘+Opt+2`): `header2Attribution` (Kicker above Title / Subtitle below Title / Subheader elsewhere) <-> Paragraph.
  static void toggleSubheader(Editor editor) {
    _toggleParagraphBlockType(editor, header2Attribution);
  }

  /// Two-stage Quote cycling (`⌘+Opt+5` / `"`):
  /// `Normal -> Blockquote -> Pull Quote -> Normal` (`C03`, Help Center `215194537`).
  static void cycleQuote(Editor editor) {
    final node = _activeParagraphNode(editor);
    if (node == null) {
      return;
    }
    final current = node.getMetadataValue(NodeMetadata.blockType);
    final Attribution nextBlockType;
    if (current == blockquoteAttribution) {
      nextBlockType = mediumPullQuoteAttribution;
    } else if (current == mediumPullQuoteAttribution) {
      nextBlockType = paragraphAttribution;
    } else {
      nextBlockType = blockquoteAttribution;
    }

    _setParagraphBlockTypeAndClearDropCap(editor, node, nextBlockType);
  }

  /// Toggles Drop Cap on the active normal body paragraph (`S04`, `S05`, `C03`).
  static bool toggleDropCap(Editor editor) {
    final node = _activeParagraphNode(editor);
    if (node == null) {
      return false;
    }
    final role = MediumDocumentSemantics.resolveRole(editor.document, node);
    if (role != MediumPositionalRole.paragraph) {
      return false;
    }
    final current = node.getMetadataValue(MediumMetadataKeys.dropCap) == true;
    final nextMeta = Map<String, dynamic>.from(node.metadata);
    nextMeta[MediumMetadataKeys.dropCap] = !current;
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: node.text.copy(),
          metadata: nextMeta,
        ),
      ),
    ]);
    return true;
  }

  /// Wraps the current non-collapsed selection in inline code (`codeAttribution`, `C02`).
  static bool wrapSelectionInInlineCode(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return false;
    }
    final normalized = selection.normalize(editor.document);
    final startNode = editor.document.getNodeById(normalized.start.nodeId);
    if (startNode is ParagraphNode &&
        startNode.getMetadataValue(NodeMetadata.blockType) == mediumCodeBlockAttribution) {
      return false;
    }
    editor.execute([
      ToggleTextAttributionsRequest(
        documentRange: selection,
        attributions: {codeAttribution},
      ),
    ]);
    return true;
  }

  /// Inserts (or converts an empty paragraph into) a syntax-highlighted Medium code block (`⌘+Opt+6` / `+ -> { }`).
  static String insertCodeBlock(Editor editor, {String language = MediumCodeLanguages.autoValue, String initialCode = ""}) {
    final selection = editor.composer.selection;
    final targetNode = selection != null ? editor.document.getNodeById(selection.extent.nodeId) : null;

    if (targetNode is ParagraphNode &&
        targetNode.text.isEmpty &&
        targetNode.getMetadataValue(NodeMetadata.blockType) == paragraphAttribution) {
      final newNode = ParagraphNode(
        id: targetNode.id,
        text: AttributedText(initialCode),
        metadata: {
          NodeMetadata.blockType: mediumCodeBlockAttribution,
          MediumMetadataKeys.codeLanguage: language,
        },
      );
      editor.execute([
        ReplaceNodeRequest(existingNodeId: targetNode.id, newNode: newNode),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: newNode.id,
              nodePosition: TextNodePosition(offset: initialCode.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return newNode.id;
    }

    final newId = Editor.createNodeId();
    final newNode = ParagraphNode(
      id: newId,
      text: AttributedText(initialCode),
      metadata: {
        NodeMetadata.blockType: mediumCodeBlockAttribution,
        MediumMetadataKeys.codeLanguage: language,
      },
    );
    final afterId = targetNode?.id ?? editor.document.last.id;
    editor.execute([
      InsertNodeAfterNodeRequest(existingNodeId: afterId, newNode: newNode),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: newId,
            nodePosition: TextNodePosition(offset: initialCode.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    return newId;
  }

  /// Updates the syntax-highlighting language on code block [nodeId] (`C02`).
  static void updateCodeBlockLanguage(Editor editor, String nodeId, String language) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! ParagraphNode) {
      return;
    }
    final nextMeta = Map<String, dynamic>.from(node.metadata);
    nextMeta[MediumMetadataKeys.codeLanguage] = language;
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: ParagraphNode(
          id: nodeId,
          text: node.text.copy(),
          metadata: nextMeta,
        ),
      ),
    ]);
  }

  /// Inserts a centered three-dot section separator (`·  ·  ·`) and moves caret to a fresh paragraph below (`⌘+Enter`).
  static void insertSectionDivider(Editor editor) {
    final dividerId = Editor.createNodeId();
    final divider = MediumSectionDividerNode(id: dividerId);
    _insertBlockAndTrailingParagraph(editor, divider);
  }

  /// Inserts a [MediumImageNode] (e.g. from `+ -> Add an image` or Unsplash search).
  static String insertImage(
    Editor editor, {
    required MediumArtworkScene scene,
    String title = "Editorial photograph",
    String caption = "",
    MediumImagePlacement placement = MediumImagePlacement.columnWidth,
    int intrinsicWidth = 1600,
  }) {
    final imageId = Editor.createNodeId();
    final image = MediumImageNode(
      id: imageId,
      scene: scene,
      title: title,
      caption: caption,
      placement: placement,
      intrinsicWidth: intrinsicWidth,
    );
    _insertBlockAndTrailingParagraph(editor, image);
    return imageId;
  }

  /// Inserts a multi-image [MediumPhotoGridNode] (`S11`).
  static String insertPhotoGrid(
    Editor editor, {
    required List<MediumPhotoGridItem> items,
    String caption = "",
  }) {
    final gridId = Editor.createNodeId();
    final grid = MediumPhotoGridNode(id: gridId, items: items, caption: caption);
    _insertBlockAndTrailingParagraph(editor, grid);
    return gridId;
  }

  /// Inserts a bordered [MediumLinkPreviewNode] (`S10`) from a URL and fetches its real
  /// Open Graph title, description, and thumbnail asynchronously.
  static String insertLinkPreview(
    Editor editor,
    String rawUrl, {
    MediumEmbedResolver? resolver,
  }) {
    final trimmed = rawUrl.trim();
    final uri = HttpMediumEmbedResolver.normalizeUri(trimmed);
    final normalized = uri?.toString() ?? (trimmed.contains("://") ? trimmed : "https://$trimmed");
    final domain = uri?.host.isNotEmpty == true ? uri!.host.replaceFirst(RegExp(r"^www\."), "") : trimmed;
    final nodeId = Editor.createNodeId();

    final preview = MediumLinkPreviewNode(
      id: nodeId,
      url: normalized,
      title: domain,
      description: normalized,
      domain: domain,
      isLoading: true,
    );
    _insertBlockAndTrailingParagraph(editor, preview);

    final activeResolver = resolver ?? embedResolver;
    final resolution = _resolveAndApplyLinkPreview(editor, nodeId, normalized, activeResolver);
    lastEmbedResolution = resolution;
    unawaited(resolution);
    return nodeId;
  }

  static Future<void> _resolveAndApplyLinkPreview(
    Editor editor,
    String nodeId,
    String url,
    MediumEmbedResolver resolver,
  ) async {
    final metadata = await resolver.resolveLinkPreview(url);
    final existing = editor.document.getNodeById(nodeId);
    if (existing is! MediumLinkPreviewNode) {
      return;
    }

    final updated = metadata != null
        ? existing.copyWith(
            url: metadata.url,
            title: metadata.title,
            description: metadata.description,
            domain: metadata.domain,
            thumbnailUrl: metadata.thumbnailUrl,
            thumbnailBytes: metadata.thumbnailBytes,
            isLoading: false,
          )
        : existing.copyWith(isLoading: false);

    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: updated),
    ]);
  }

  /// Inserts a [MediumVideoEmbedNode] from a video URL (`+ -> Add a video`) and fetches
  /// its real oEmbed title, channel, and 16:9 thumbnail asynchronously.
  static String insertVideoEmbed(
    Editor editor,
    String rawUrl, {
    MediumEmbedResolver? resolver,
  }) {
    final trimmed = rawUrl.trim();
    final uri = HttpMediumEmbedResolver.normalizeUri(trimmed);
    final normalized = uri?.toString() ?? (trimmed.contains("://") ? trimmed : "https://$trimmed");
    final lower = normalized.toLowerCase();
    final provider = lower.contains("vimeo") ? "Vimeo" : "YouTube";
    final nodeId = Editor.createNodeId();

    final video = MediumVideoEmbedNode(
      id: nodeId,
      url: normalized,
      title: "",
      provider: provider,
      isLoading: true,
    );
    _insertBlockAndTrailingParagraph(editor, video);

    final activeResolver = resolver ?? embedResolver;
    final resolution = _resolveAndApplyVideoEmbed(editor, nodeId, normalized, activeResolver);
    lastEmbedResolution = resolution;
    unawaited(resolution);
    return nodeId;
  }

  static Future<void> _resolveAndApplyVideoEmbed(
    Editor editor,
    String nodeId,
    String url,
    MediumEmbedResolver resolver,
  ) async {
    final metadata = await resolver.resolveVideoEmbed(url);
    final existing = editor.document.getNodeById(nodeId);
    if (existing is! MediumVideoEmbedNode) {
      return;
    }

    final updated = metadata != null
        ? existing.copyWith(
            title: metadata.title,
            authorName: metadata.authorName,
            provider: metadata.provider,
            thumbnailUrl: metadata.thumbnailUrl,
            thumbnailBytes: metadata.thumbnailBytes,
            isLoading: false,
            loadFailed: false,
          )
        : existing.copyWith(
            isLoading: false,
            loadFailed: true,
          );

    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: updated),
    ]);
  }

  /// Updates placement width on a [MediumImageNode] (`S08`).
  static void setImagePlacement(Editor editor, String nodeId, MediumImagePlacement placement) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! MediumImageNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: node.copyWith(placement: placement)),
    ]);
  }

  /// Updates alt text on a [MediumImageNode] (`S08`).
  static void setImageAltText(Editor editor, String nodeId, String altText) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! MediumImageNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: node.copyWith(altText: altText.trim())),
    ]);
  }

  /// Updates centered caption on a [MediumImageNode] (plain text only — italics unsupported per Help `215679797`).
  static void setImageCaption(Editor editor, String nodeId, String caption) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! MediumImageNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: node.copyWith(caption: caption)),
    ]);
  }

  /// Updates clickable link URL on a [MediumImageNode] (`⌘+K` on selected image).
  static void setImageLink(Editor editor, String nodeId, String linkUrl) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! MediumImageNode) {
      return;
    }
    final trimmed = linkUrl.trim();
    final normalized = trimmed.isEmpty || trimmed.contains("://") ? trimmed : "https://$trimmed";
    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: node.copyWith(linkUrl: normalized)),
    ]);
  }

  /// Marks [nodeId] as the story's sole Featured Image (`Shift+F` / `S14`).
  static void setFeaturedImage(Editor editor, String nodeId) {
    final requests = <EditRequest>[];
    for (var i = 0; i < editor.document.nodeCount; i++) {
      final node = editor.document.getNodeAt(i);
      if (node is! MediumImageNode) {
        continue;
      }
      final shouldBeFeatured = node.id == nodeId;
      if (node.isFeatured != shouldBeFeatured) {
        requests.add(
          ReplaceNodeRequest(
            existingNodeId: node.id,
            newNode: node.copyWith(isFeatured: shouldBeFeatured),
          ),
        );
      }
    }
    if (requests.isNotEmpty) {
      editor.execute(requests);
    }
  }

  /// Sets the normalized focal point `(0..1, 0..1)` on a [MediumImageNode] (`Opt+Click`).
  static void setImageFocalPoint(Editor editor, String nodeId, Offset focalPoint) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! MediumImageNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: node.copyWith(focalPoint: focalPoint, showFocalPoint: true),
      ),
    ]);
  }

  /// Attaches or clears a local Private Note on paragraph [nodeId].
  static void setPrivateNote(Editor editor, String nodeId, String note) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! ParagraphNode) {
      return;
    }
    final nextMeta = Map<String, dynamic>.from(node.metadata);
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      nextMeta.remove(MediumMetadataKeys.privateNote);
    } else {
      nextMeta[MediumMetadataKeys.privateNote] = trimmed;
    }
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: ParagraphNode(id: nodeId, text: node.text.copy(), metadata: nextMeta),
      ),
    ]);
  }

  /// Replaces an active `@query` with a green [MediumMentionAttribution] token.
  static void insertMention(
    Editor editor, {
    required String nodeId,
    required int triggerStart,
    required int triggerEnd,
    required String handle,
    required String displayName,
  }) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }
    final safeStart = triggerStart.clamp(0, node.text.length);
    final safeEnd = triggerEnd.clamp(safeStart, node.text.length);
    final mentionText = AttributedText(
      "$displayName ",
      AttributedSpans(
        attributions: [
          SpanMarker(
            attribution: MediumMentionAttribution(handle: handle, displayName: displayName),
            offset: 0,
            markerType: SpanMarkerType.start,
          ),
          SpanMarker(
            attribution: MediumMentionAttribution(handle: handle, displayName: displayName),
            offset: displayName.length - 1,
            markerType: SpanMarkerType.end,
          ),
        ],
      ),
    );

    editor.execute([
      DeleteContentRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: safeStart)),
          extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: safeEnd)),
        ),
      ),
      InsertAttributedTextRequest(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: safeStart)),
        mentionText,
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nodeId,
            nodePosition: TextNodePosition(offset: safeStart + displayName.length + 1),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  /// Replaces an active `:shortcode` with [emoji].
  static void insertEmoji(
    Editor editor, {
    required String nodeId,
    required int triggerStart,
    required int triggerEnd,
    required String emoji,
  }) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }
    final safeStart = triggerStart.clamp(0, node.text.length);
    final safeEnd = triggerEnd.clamp(safeStart, node.text.length);

    final inserted = "$emoji ";
    editor.execute([
      DeleteContentRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: safeStart)),
          extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: safeEnd)),
        ),
      ),
      InsertAttributedTextRequest(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: safeStart)),
        AttributedText(inserted),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nodeId,
            nodePosition: TextNodePosition(offset: safeStart + inserted.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  static void _toggleParagraphBlockType(Editor editor, Attribution targetBlockType) {
    final node = _activeParagraphNode(editor);
    if (node == null) {
      return;
    }
    final current = node.getMetadataValue(NodeMetadata.blockType);
    final nextBlockType = current == targetBlockType ? paragraphAttribution : targetBlockType;
    _setParagraphBlockTypeAndClearDropCap(editor, node, nextBlockType);
  }

  static void _setParagraphBlockTypeAndClearDropCap(
    Editor editor,
    ParagraphNode node,
    Attribution nextBlockType,
  ) {
    final nextMeta = Map<String, dynamic>.from(node.metadata);
    nextMeta[NodeMetadata.blockType] = nextBlockType;
    if (nextBlockType != paragraphAttribution) {
      nextMeta.remove(MediumMetadataKeys.dropCap);
    }

    // Strip bold/italic attributions when converting to Heading or Pull Quote (`S03`, `C03`).
    var nextText = node.text.copy();
    if (nextBlockType == header1Attribution ||
        nextBlockType == header2Attribution ||
        nextBlockType == mediumPullQuoteAttribution) {
      if (nextText.isNotEmpty) {
        nextText = nextText
          ..removeAttribution(boldAttribution, SpanRange(0, nextText.length - 1))
          ..removeAttribution(italicsAttribution, SpanRange(0, nextText.length - 1))
          ..removeAttribution(mediumInverseItalicsAttribution, SpanRange(0, nextText.length - 1));
      }
    }

    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: node.id, text: nextText, metadata: nextMeta),
      ),
    ]);
  }

  static void _insertBlockAndTrailingParagraph(Editor editor, DocumentNode blockNode) {
    final selection = editor.composer.selection;
    final targetNode = selection != null ? editor.document.getNodeById(selection.extent.nodeId) : null;
    final trailingParagraphId = Editor.createNodeId();
    final trailingParagraph = ParagraphNode(id: trailingParagraphId, text: AttributedText());

    final replaceEmptyParagraph = targetNode is ParagraphNode &&
        targetNode.text.isEmpty &&
        targetNode.getMetadataValue(NodeMetadata.blockType) == paragraphAttribution;

    if (replaceEmptyParagraph) {
      editor.execute([
        ReplaceNodeRequest(existingNodeId: targetNode.id, newNode: blockNode),
        InsertNodeAfterNodeRequest(existingNodeId: blockNode.id, newNode: trailingParagraph),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: trailingParagraphId,
              nodePosition: const TextNodePosition(offset: 0),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return;
    }

    final afterId = targetNode?.id ?? editor.document.last.id;
    editor.execute([
      InsertNodeAfterNodeRequest(existingNodeId: afterId, newNode: blockNode),
      InsertNodeAfterNodeRequest(existingNodeId: blockNode.id, newNode: trailingParagraph),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: trailingParagraphId,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  static ParagraphNode? _activeParagraphNode(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return null;
    }
    final normalized = selection.normalize(editor.document);
    final node = editor.document.getNodeById(normalized.start.nodeId);
    if (node is ParagraphNode) {
      return node;
    }
    return null;
  }

  static bool _selectionAllowsBoldAndItalic(Document document, DocumentSelection selection) {
    final normalized = selection.normalize(document);
    final node = document.getNodeById(normalized.start.nodeId);
    if (node is ListItemNode) {
      return true;
    }
    if (node is! ParagraphNode) {
      return false;
    }
    final role = MediumDocumentSemantics.resolveRole(document, node);
    return MediumDocumentSemantics.allowsBoldAndItalic(role);
  }
}
