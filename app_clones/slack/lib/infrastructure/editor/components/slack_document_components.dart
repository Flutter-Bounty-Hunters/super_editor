// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import "package:flutter/gestures.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/editor/slack_stylesheet.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Custom `SuperEditor` [ComponentBuilder] rendering Slack's composer blocks:
/// - Paragraphs & Big/Medium/Small Headings (with placeholder on empty composer)
/// - Blockquotes (`4 px` rounded `#DDDDDD` left bar + `12 px` inset, `S05`)
/// - Fenced Code Blocks (`#F8F8F8` rounded card + `1 px` `#DDDDDD` border, `S05`)
/// - Nested Bulleted Lists (`•`, `○`, `▪`) & Numbered Lists (`1.`, `a.`, `i.`) (`S05`, `S06`)
/// - Horizontal Dividers (`1 px` `#DDDDDD` line, `S03`, `S14`)
class SlackComposerComponentBuilder implements ComponentBuilder {
  const SlackComposerComponentBuilder({
    required this.palette,
    required this.placeholderText,
    this.isMarkupMode = false,
  });

  final SlackPalette palette;
  final String placeholderText;
  final bool isMarkupMode;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is HorizontalRuleNode) {
      return _SlackDividerViewModel(
        nodeId: node.id,
        palette: palette,
      );
    }

    if (node is ParagraphNode) {
      final blockType = node.getMetadataValue(NodeMetadata.blockType);
      final isBlankDoc = document.nodeCount == 1 && node.text.isEmpty;
      final kind = switch (blockType) {
        codeAttribution => _SlackBlockKind.codeBlock,
        blockquoteAttribution => _SlackBlockKind.blockquote,
        _ => _SlackBlockKind.paragraph,
      };
      var connectQuoteTop = false;
      var connectQuoteBottom = false;
      if (kind == _SlackBlockKind.blockquote) {
        final idx = document.getNodeIndexById(node.id);
        final prev = idx > 0 ? document.getNodeAt(idx - 1) : null;
        final next = idx + 1 < document.nodeCount ? document.getNodeAt(idx + 1) : null;
        connectQuoteTop = prev is ParagraphNode &&
            prev.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
        connectQuoteBottom = next is ParagraphNode &&
            next.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
      }
      return _SlackTextBlockViewModel(
        nodeId: node.id,
        text: node.text,
        textStyleBuilder: noStyleBuilder,
        selectionColor: palette.linkAndMentionBlue.withValues(alpha: 0.25),
        kind: kind,
        palette: palette,
        showPlaceholder: isBlankDoc && kind == _SlackBlockKind.paragraph,
        placeholderText: placeholderText,
        codeLanguage: (node.getMetadataValue(slackCodeLanguageMetadataKey) as String?) ?? "",
        connectQuoteTop: connectQuoteTop,
        connectQuoteBottom: connectQuoteBottom,
      );
    }

    if (node is ListItemNode) {
      final marker = node.type == ListItemType.ordered
          ? _computeOrderedListMarker(document, node)
          : _bulletGlyphForIndent(node.indent);
      return _SlackTextBlockViewModel(
        nodeId: node.id,
        text: node.text,
        textStyleBuilder: noStyleBuilder,
        selectionColor: palette.linkAndMentionBlue.withValues(alpha: 0.25),
        kind: node.type == ListItemType.ordered
            ? _SlackBlockKind.orderedList
            : _SlackBlockKind.bulletList,
        palette: palette,
        indent: node.indent,
        listMarker: marker,
      );
    }

    return null;
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is _SlackDividerViewModel) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: HorizontalRuleComponent(
          componentKey: componentContext.componentKey,
          color: componentViewModel.palette.panelDivider,
          caretColor: componentViewModel.palette.primaryInk,
          selectionColor: componentViewModel.palette.linkAndMentionBlue.withValues(alpha: 0.25),
        ),
      );
    }
    if (componentViewModel is _SlackTextBlockViewModel) {
      return _SlackTextBlockComponent(
        textKey: componentContext.componentKey,
        viewModel: componentViewModel,
      );
    }
    return null;
  }
}

enum _SlackBlockKind {
  paragraph,
  blockquote,
  codeBlock,
  bulletList,
  orderedList,
}

String _bulletGlyphForIndent(int indent) {
  return switch (indent % 3) {
    0 => "•",
    1 => "◦",
    _ => "▪",
  };
}

String _computeOrderedListMarker(Document document, ListItemNode target) {
  final targetIdx = document.getNodeIndexById(target.id);
  var count = 1;
  for (var i = targetIdx - 1; i >= 0; i--) {
    final n = document.getNodeAt(i);
    if (n is! ListItemNode || n.type != ListItemType.ordered) {
      break;
    }
    if (n.indent < target.indent) {
      break;
    }
    if (n.indent == target.indent) {
      count++;
    }
  }
  if (target.indent.isOdd) {
    final letter = String.fromCharCode(96 + ((count - 1) % 26) + 1);
    return "$letter.";
  }
  return "$count.";
}

class _SlackDividerViewModel extends SingleColumnLayoutComponentViewModel {
  _SlackDividerViewModel({
    required super.nodeId,
    required this.palette,
  }) : super(
          padding: const EdgeInsets.symmetric(vertical: 8),
          createdAt: DateTime.now(),
        );

  final SlackPalette palette;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return _SlackDividerViewModel(nodeId: nodeId, palette: palette);
  }
}

class _SlackTextBlockViewModel extends SingleColumnLayoutComponentViewModel with TextComponentViewModel {
  _SlackTextBlockViewModel({
    required super.nodeId,
    required this.text,
    required this.textStyleBuilder,
    required this.selectionColor,
    required this.kind,
    required this.palette,
    this.indent = 0,
    this.listMarker = "",
    this.showPlaceholder = false,
    this.placeholderText = "",
    this.codeLanguage = "",
    this.connectQuoteTop = false,
    this.connectQuoteBottom = false,
    super.padding = EdgeInsets.zero,
    this.textDirection = TextDirection.ltr,
    this.textAlignment = TextAlign.left,
    this.selection,
    this.highlightWhenEmpty = false,
    this.maxLines,
    this.overflow = TextOverflow.clip,
  }) : super(createdAt: DateTime.now());

  @override
  AttributedText text;
  @override
  AttributionStyleBuilder textStyleBuilder;
  @override
  InlineWidgetBuilderChain inlineWidgetBuilders = const [];
  @override
  TextDirection textDirection;
  @override
  TextAlign textAlignment;
  @override
  int? maxLines;
  @override
  TextOverflow overflow;
  @override
  TextSelection? selection;
  @override
  Color selectionColor;
  @override
  bool highlightWhenEmpty;

  final _SlackBlockKind kind;
  final SlackPalette palette;
  final int indent;
  final String listMarker;
  final bool showPlaceholder;
  final String placeholderText;
  final String codeLanguage;
  final bool connectQuoteTop;
  final bool connectQuoteBottom;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return internalCopy(
      _SlackTextBlockViewModel(
        nodeId: nodeId,
        text: text.copy(),
        textStyleBuilder: textStyleBuilder,
        selectionColor: selectionColor,
        kind: kind,
        palette: palette,
        indent: indent,
        listMarker: listMarker,
        showPlaceholder: showPlaceholder,
        placeholderText: placeholderText,
        codeLanguage: codeLanguage,
        connectQuoteTop: connectQuoteTop,
        connectQuoteBottom: connectQuoteBottom,
        padding: padding,
        textDirection: textDirection,
        textAlignment: textAlignment,
        selection: selection,
        highlightWhenEmpty: highlightWhenEmpty,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _SlackTextBlockViewModel &&
          text == other.text &&
          kind == other.kind &&
          palette.mode == other.palette.mode &&
          indent == other.indent &&
          listMarker == other.listMarker &&
          showPlaceholder == other.showPlaceholder &&
          placeholderText == other.placeholderText &&
          codeLanguage == other.codeLanguage &&
          connectQuoteTop == other.connectQuoteTop &&
          connectQuoteBottom == other.connectQuoteBottom &&
          selection == other.selection &&
          selectionColor == other.selectionColor &&
          highlightWhenEmpty == other.highlightWhenEmpty;

  @override
  int get hashCode => Object.hash(
        super.hashCode,
        text,
        kind,
        palette.mode,
        indent,
        listMarker,
        showPlaceholder,
        placeholderText,
        codeLanguage,
        connectQuoteTop,
        connectQuoteBottom,
        selection,
        selectionColor,
        highlightWhenEmpty,
      );
}

class _SlackTextBlockComponent extends StatelessWidget {
  const _SlackTextBlockComponent({
    required this.textKey,
    required this.viewModel,
  });

  final GlobalKey textKey;
  final _SlackTextBlockViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = viewModel.palette;
    final textWidget = TextComponent(
      key: textKey,
      text: viewModel.text,
      textStyleBuilder: viewModel.textStyleBuilder,
      textAlign: viewModel.textAlignment,
      textDirection: viewModel.textDirection,
      textSelection: viewModel.selection,
      selectionColor: viewModel.selectionColor,
      highlightWhenEmpty: viewModel.highlightWhenEmpty,
      showDebugPaint: false,
    );

    if (viewModel.kind == _SlackBlockKind.codeBlock) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.codeBlockBg,
            borderRadius: BorderRadius.circular(SlackLayout.codeBlockRadius),
            border: Border.all(color: palette.codeBlockBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: SizedBox(width: double.infinity, child: textWidget),
          ),
        ),
      );
    }

    if (viewModel.kind == _SlackBlockKind.blockquote) {
      return Padding(
        padding: EdgeInsets.only(
          top: viewModel.connectQuoteTop ? 0 : 4,
          bottom: viewModel.connectQuoteBottom ? 0 : 4,
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.blockquoteBar,
                  borderRadius: BorderRadius.vertical(
                    top: viewModel.connectQuoteTop
                        ? Radius.zero
                        : const Radius.circular(SlackLayout.blockquoteBarRadius),
                    bottom: viewModel.connectQuoteBottom
                        ? Radius.zero
                        : const Radius.circular(SlackLayout.blockquoteBarRadius),
                  ),
                ),
                child: const SizedBox(width: SlackLayout.blockquoteBarWidth),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: viewModel.connectQuoteTop ? 1 : 2,
                    bottom: viewModel.connectQuoteBottom ? 1 : 2,
                  ),
                  child: textWidget,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (viewModel.kind == _SlackBlockKind.bulletList ||
        viewModel.kind == _SlackBlockKind.orderedList) {
      final leftPad = 6.0 + (viewModel.indent * 20.0);
      return Padding(
        padding: EdgeInsets.only(left: leftPad, top: 1, bottom: 1),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 20,
              child: viewModel.kind == _SlackBlockKind.bulletList
                  ? _SlackBulletMarker(indent: viewModel.indent, color: palette.primaryInk)
                  : Text(
                      viewModel.listMarker,
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: SlackTypography.messageBodySize,
                        height: SlackTypography.messageLineHeight,
                        color: palette.primaryInk,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
            Expanded(child: textWidget),
          ],
        ),
      );
    }

    if (viewModel.showPlaceholder && viewModel.placeholderText.isNotEmpty) {
      return Stack(
        alignment: Alignment.centerLeft,
        children: [
          IgnorePointer(
            child: Text(
              viewModel.placeholderText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: SlackTypography.messageBodySize,
                height: SlackTypography.messageLineHeight,
                color: palette.tertiaryMutedInk,
              ),
            ),
          ),
          textWidget,
        ],
      );
    }

    return textWidget;
  }
}

/// Crisp geometric bullet marker for Slack unordered lists:
/// - Level 0 (`indent % 3 == 0`): solid circle (`•`)
/// - Level 1 (`indent % 3 == 1`): hollow circle (`○`)
/// - Level 2 (`indent % 3 == 2`): solid square (`▪`)
class _SlackBulletMarker extends StatelessWidget {
  const _SlackBulletMarker({
    required this.indent,
    required this.color,
  });

  final int indent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const lineHeight = SlackTypography.messageBodySize * SlackTypography.messageLineHeight;
    final level = indent % 3;
    final Widget shape = switch (level) {
      0 => Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      1 => Container(
          width: 5.5,
          height: 5.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.25),
          ),
        ),
      _ => Container(
          width: 4.5,
          height: 4.5,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(0.8),
          ),
        ),
    };
    return SizedBox(
      height: lineHeight,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 3, top: 1),
          child: shape,
        ),
      ),
    );
  }
}

/// Renders a read-only Slack message [Document] inside the message feed or thread panel
/// with pixel-accurate Slack visual polish:
/// - Bordered `#F6F6F6` crimson inline code pills (`1 px` `#DADADA` border, `radius 3 px`)
/// - Atomic `@mention` / `#channel` rounded pills (clickable!)
/// - Adjacent `12×12 px` rounded colored swatches next to inline `#RRGGBB` hex codes (`S14`)
/// - Blockquotes (`4 px` left bar), fenced code blocks (with Copy button), headings, nested lists,
///   task checklists, and horizontal dividers.
class SlackRenderedDocument extends StatelessWidget {
  const SlackRenderedDocument({
    super.key,
    required this.document,
    this.onTapChannel,
    this.onTapLink,
    this.onCopyCodeBlock,
    this.onToggleTask,
  });

  final Document document;
  final ValueChanged<String>? onTapChannel;
  final ValueChanged<String>? onTapLink;
  final ValueChanged<String>? onCopyCodeBlock;
  final ValueChanged<String>? onToggleTask;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final children = <Widget>[];

    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node == null) {
        continue;
      }

      if (node is HorizontalRuleNode) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ColoredBox(
              color: palette.panelDivider,
              child: const SizedBox(height: 1, width: double.infinity),
            ),
          ),
        );
        continue;
      }

      if (node is TaskNode) {
        children.add(
          Padding(
            padding: EdgeInsets.only(left: 4.0 + node.indent * 20.0, top: 2, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onToggleTask != null ? () => onToggleTask!(node.id) : null,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3, right: 8),
                    child: Container(
                      width: 15,
                      height: 15,
                      decoration: BoxDecoration(
                        color: node.isComplete ? palette.sendButtonActiveBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: node.isComplete
                              ? palette.sendButtonActiveBg
                              : palette.secondaryMutedInk,
                          width: 1.4,
                        ),
                      ),
                      child: node.isComplete
                          ? const Icon(Icons.check, size: 11, color: Colors.white)
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  child: _buildRichText(
                    text: node.text,
                    palette: palette,
                    baseStyle: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: SlackTypography.messageBodySize,
                      height: SlackTypography.messageLineHeight,
                      color: node.isComplete ? palette.secondaryMutedInk : palette.primaryInk,
                      decoration:
                          node.isComplete ? TextDecoration.lineThrough : TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      if (node is ListItemNode) {
        final marker = node.type == ListItemType.ordered
            ? _computeOrderedListMarker(document, node)
            : _bulletGlyphForIndent(node.indent);
        children.add(
          Padding(
            padding: EdgeInsets.only(left: 8.0 + node.indent * 20.0, top: 1, bottom: 1),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 20,
                  child: node.type == ListItemType.unordered
                      ? _SlackBulletMarker(indent: node.indent, color: palette.primaryInk)
                      : Text(
                          marker,
                          style: TextStyle(
                            fontFamily: SlackTypography.primaryFontFamily,
                            fontSize: SlackTypography.messageBodySize,
                            height: SlackTypography.messageLineHeight,
                            color: palette.primaryInk,
                          ),
                        ),
                ),
                Expanded(
                  child: _buildRichText(
                    text: node.text,
                    palette: palette,
                    baseStyle: _bodyStyle(palette),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      if (node is! ParagraphNode) {
        continue;
      }
      final blockType = node.getMetadataValue(NodeMetadata.blockType);
      if (blockType == codeAttribution) {
        final codeText = node.text.toPlainText();
        final lang = (node.getMetadataValue(slackCodeLanguageMetadataKey) as String?) ?? "";
        children.add(
          _SlackFeedCodeBlock(
            code: codeText,
            language: lang,
            palette: palette,
            onCopy: onCopyCodeBlock != null ? () => onCopyCodeBlock!(codeText) : null,
          ),
        );
        continue;
      }

      if (blockType == blockquoteAttribution) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.blockquoteBar,
                      borderRadius: BorderRadius.circular(SlackLayout.blockquoteBarRadius),
                    ),
                    child: const SizedBox(width: SlackLayout.blockquoteBarWidth),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildRichText(
                      text: node.text,
                      palette: palette,
                      baseStyle: _bodyStyle(palette),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        continue;
      }

      final headingLevel = slackHeadingLevelForNode(node);
      final style = switch (headingLevel) {
        SlackHeadingLevel.big => TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.bigHeadingSize,
            fontWeight: FontWeight.w900,
            height: 1.3,
            color: palette.headerTitleInk,
          ),
        SlackHeadingLevel.medium => TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.mediumHeadingSize,
            fontWeight: FontWeight.w900,
            height: 1.35,
            color: palette.headerTitleInk,
          ),
        SlackHeadingLevel.small => TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.smallHeadingSize,
            fontWeight: FontWeight.w900,
            height: 1.4,
            color: palette.headerTitleInk,
          ),
        SlackHeadingLevel.normal => _bodyStyle(palette),
      };

      final isJumboEmoji = headingLevel == SlackHeadingLevel.normal &&
          document.nodeCount == 1 &&
          _isEmojiOnlyMessage(node.text.toPlainText());

      children.add(
        Padding(
          padding: EdgeInsets.only(
            top: headingLevel == SlackHeadingLevel.normal ? 1 : 5,
            bottom: headingLevel == SlackHeadingLevel.normal ? 1 : 3,
          ),
          child: _buildRichText(
            text: node.text,
            palette: palette,
            baseStyle: isJumboEmoji ? style.copyWith(fontSize: 30, height: 1.2) : style,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  TextStyle _bodyStyle(SlackPalette palette) {
    return TextStyle(
      fontFamily: SlackTypography.primaryFontFamily,
      fontFamilyFallback: SlackTypography.fontFamilyFallback,
      fontSize: SlackTypography.messageBodySize,
      height: SlackTypography.messageLineHeight,
      color: palette.primaryInk,
    );
  }

  Widget _buildRichText({
    required AttributedText text,
    required SlackPalette palette,
    required TextStyle baseStyle,
  }) {
    final plain = text.toPlainText();
    if (plain.isEmpty) {
      return const SizedBox(height: 6);
    }

    final spans = <InlineSpan>[];
    var i = 0;
    while (i < plain.length) {
      final attrs = text.getAllAttributionsAt(i);
      var end = i + 1;
      while (end < plain.length && _sameAttrs(attrs, text.getAllAttributionsAt(end))) {
        end++;
      }
      final segment = plain.substring(i, end);

      // 1. Bordered inline code pill (`S05`, `S06`, `S14`)
      if (attrs.contains(codeAttribution)) {
        final isBold = attrs.contains(boldAttribution);
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: palette.inlineCodeBg,
                borderRadius: BorderRadius.circular(SlackLayout.inlineCodeRadius),
                border: Border.all(color: palette.inlineCodeBorder),
              ),
              child: Text(
                segment,
                style: TextStyle(
                  fontFamily: SlackTypography.monospaceFontFamily,
                  fontSize: SlackTypography.inlineCodeSize,
                  fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                  color: palette.inlineCodeInk,
                  height: 1.2,
                ),
              ),
            ),
          ),
        );
        i = end;
        continue;
      }

      // 2. Atomic @mention pill (`S01`, `S06`, `S14`)
      final mention = attrs.whereType<SlackMentionAttribution>().firstOrNull;
      if (mention != null) {
        final bg = (mention.isSelf || mention.isBroadcast)
            ? palette.selfMentionChipBg
            : palette.mentionChipBg;
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                segment,
                style: baseStyle.copyWith(
                  color: mention.isBroadcast
                      ? (palette.isDark ? palette.emojiMatchHighlightBg : palette.primaryInk)
                      : palette.linkAndMentionBlue,
                  fontWeight: mention.isBroadcast ? FontWeight.w700 : FontWeight.w500,
                  height: 1.25,
                ),
              ),
            ),
          ),
        );
        i = end;
        continue;
      }

      // 3. Clickable #channel pill (`S06`)
      final channel = attrs.whereType<SlackChannelAttribution>().firstOrNull;
      if (channel != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onTapChannel != null ? () => onTapChannel!(channel.channelId) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: palette.mentionChipBg,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    segment,
                    style: baseStyle.copyWith(
                      color: palette.linkAndMentionBlue,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        i = end;
        continue;
      }

      // 4. Inline #RRGGBB hex color code + adjacent 12x12 rounded swatch (`S14`)
      final hexAttr = attrs.whereType<SlackHexColorAttribution>().firstOrNull;
      if (hexAttr != null) {
        final hexStyle = slackInlineTextStyler(
          attributions: attrs,
          baseStyle: baseStyle,
          palette: palette,
        );
        spans
          ..add(TextSpan(text: segment, style: hexStyle))
          ..add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(left: 4, right: 2),
                decoration: BoxDecoration(
                  color: hexAttr.color,
                  borderRadius: BorderRadius.circular(2.5),
                  border: Border.all(
                    color: palette.isDark
                        ? Colors.white.withValues(alpha: 0.24)
                        : Colors.black.withValues(alpha: 0.22),
                    width: 0.9,
                  ),
                ),
              ),
            ),
          );
        i = end;
        continue;
      }

      // 5. Standard styled text / hyperlink
      final style = slackInlineTextStyler(
        attributions: attrs,
        baseStyle: baseStyle,
        palette: palette,
      );
      final link = attrs.whereType<LinkAttribution>().firstOrNull;
      spans.add(
        TextSpan(
          text: segment,
          style: style,
          recognizer: link != null && onTapLink != null
              ? (TapGestureRecognizer()..onTap = () => onTapLink!(link.plainTextUri))
              : null,
        ),
      );
      i = end;
    }

    return Text.rich(TextSpan(children: spans));
  }

  bool _sameAttrs(Set<Attribution> a, Set<Attribution> b) {
    if (a.length != b.length) {
      return false;
    }
    for (final item in a) {
      if (!b.contains(item)) {
        return false;
      }
    }
    return true;
  }

  bool _isEmojiOnlyMessage(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.length > 24) {
      return false;
    }
    // Check that there are no ASCII alphanumerics or punctuation.
    return !RegExp(r"[A-Za-z0-9@#*_~`.,!?/\\()\[\]{}\-+=:;<>]").hasMatch(trimmed);
  }
}

class _SlackFeedCodeBlock extends StatefulWidget {
  const _SlackFeedCodeBlock({
    required this.code,
    required this.language,
    required this.palette,
    this.onCopy,
  });

  final String code;
  final String language;
  final SlackPalette palette;
  final VoidCallback? onCopy;

  @override
  State<_SlackFeedCodeBlock> createState() => _SlackFeedCodeBlockState();
}

class _SlackFeedCodeBlockState extends State<_SlackFeedCodeBlock> {
  var _hovered = false;
  var _copied = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Stack(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.codeBlockBg,
                borderRadius: BorderRadius.circular(SlackLayout.codeBlockRadius),
                border: Border.all(color: palette.codeBlockBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.language.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            widget.language,
                            style: TextStyle(
                              fontFamily: SlackTypography.primaryFontFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: palette.tertiaryMutedInk,
                            ),
                          ),
                        ),
                      SelectableText(
                        widget.code,
                        style: TextStyle(
                          fontFamily: SlackTypography.monospaceFontFamily,
                          fontSize: SlackTypography.codeBlockSize,
                          height: 1.5,
                          color: palette.primaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_hovered && widget.onCopy != null)
              Positioned(
                top: 6,
                right: 6,
                child: InkWell(
                  onTap: () {
                    widget.onCopy!();
                    setState(() => _copied = true);
                    Future<void>.delayed(const Duration(seconds: 2), () {
                      if (mounted) {
                        setState(() => _copied = false);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.popoverBg,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: palette.popoverBorder),
                    ),
                    child: Text(
                      _copied ? "Copied" : "Copy",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.secondaryMutedInk,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
