import "dart:async";

import "package:antigravity/infrastructure/editor/antigravity_attributions.dart";
import "package:antigravity/infrastructure/editor/antigravity_stylesheet.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Custom `SuperEditor` [ComponentBuilder] for Antigravity Markdown artifacts & composer:
/// - Fenced Code & Diff blocks with language header, Copy button, and green/red diff lines (`S03`, `S13`)
/// - GitHub-style Callout Alerts (`NOTE`, `TIP`, `IMPORTANT`, `WARNING`) with `#1F6FEB` vertical bar (`S14`)
/// - GFM Markdown Tables with dark bordered headers & inline code support
/// - Embedded Screenshots with rounded preview frame and centered italic caption (`S14`)
/// - Horizontal Dividers (`1 px` `#1C1C20`, `S14`)
class AntigravityDocumentComponentBuilder implements ComponentBuilder {
  const AntigravityDocumentComponentBuilder({
    this.onCopyCode,
    this.onTapFileReference,
  });

  final ValueChanged<String>? onCopyCode;
  final void Function(String target, {required bool isArtifact})? onTapFileReference;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is AntigravityTableNode) {
      return _AntigravityTableViewModel(
        nodeId: node.id,
        headers: node.headers,
        rows: node.rows,
      );
    }

    if (node is AntigravityEmbeddedImageNode) {
      return _AntigravityImageViewModel(
        nodeId: node.id,
        sourceUri: node.sourceUri,
        caption: node.caption,
      );
    }

    if (node is HorizontalRuleNode) {
      return _AntigravityDividerViewModel(nodeId: node.id);
    }

    if (node is ParagraphNode) {
      final blockType = node.getMetadataValue(NodeMetadata.blockType);
      if (blockType == codeAttribution) {
        return _AntigravityCodeBlockViewModel(
          nodeId: node.id,
          text: node.text,
          language: (node.getMetadataValue(AntigravityNodeMetadata.codeLanguage) as String?) ?? "text",
          textStyleBuilder: noStyleBuilder,
          selectionColor: AntigravityColors.selectionHighlightBg,
        );
      }
      if (blockType == calloutBlockAttribution) {
        return _AntigravityCalloutViewModel(
          nodeId: node.id,
          text: node.text,
          calloutKind: (node.getMetadataValue(AntigravityNodeMetadata.calloutKind) as String?) ?? "NOTE",
          textStyleBuilder: noStyleBuilder,
          selectionColor: AntigravityColors.selectionHighlightBg,
        );
      }
      if (blockType == blockquoteAttribution) {
        return _AntigravityBlockquoteViewModel(
          nodeId: node.id,
          text: node.text,
          textStyleBuilder: noStyleBuilder,
          selectionColor: AntigravityColors.selectionHighlightBg,
        );
      }
    }

    return null;
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is _AntigravityDividerViewModel) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: HorizontalRuleComponent(
          componentKey: componentContext.componentKey,
          color: AntigravityColors.dividerSubtle,
          caretColor: AntigravityColors.textPrimary,
          selectionColor: AntigravityColors.selectionHighlightBg,
        ),
      );
    }

    if (componentViewModel is _AntigravityCodeBlockViewModel) {
      return _AntigravityCodeBlockComponent(
        textKey: componentContext.componentKey,
        viewModel: componentViewModel,
        onCopyCode: onCopyCode,
      );
    }

    if (componentViewModel is _AntigravityCalloutViewModel) {
      return _AntigravityCalloutComponent(
        textKey: componentContext.componentKey,
        viewModel: componentViewModel,
      );
    }

    if (componentViewModel is _AntigravityBlockquoteViewModel) {
      return _AntigravityBlockquoteComponent(
        textKey: componentContext.componentKey,
        viewModel: componentViewModel,
      );
    }

    if (componentViewModel is _AntigravityTableViewModel) {
      return _AntigravityTableComponent(
        componentKey: componentContext.componentKey,
        viewModel: componentViewModel,
      );
    }

    if (componentViewModel is _AntigravityImageViewModel) {
      return _AntigravityImageComponent(
        componentKey: componentContext.componentKey,
        viewModel: componentViewModel,
      );
    }

    return null;
  }
}

// -----------------------------------------------------------------------------
// Divider ViewModel
// -----------------------------------------------------------------------------

class _AntigravityDividerViewModel extends SingleColumnLayoutComponentViewModel {
  _AntigravityDividerViewModel({
    required super.nodeId,
    super.padding = EdgeInsets.zero,
  }) : super(createdAt: null);

  @override
  SingleColumnLayoutComponentViewModel copy() => _AntigravityDividerViewModel(
        nodeId: nodeId,
        padding: padding,
      );
}

// -----------------------------------------------------------------------------
// Code / Diff Block Component (`S03`, `S13`)
// -----------------------------------------------------------------------------

class _AntigravityCodeBlockViewModel extends SingleColumnLayoutComponentViewModel
    with TextComponentViewModel {
  _AntigravityCodeBlockViewModel({
    required super.nodeId,
    required this.text,
    required this.language,
    required this.textStyleBuilder,
    required this.selectionColor,
    this.inlineWidgetBuilders = const [],
    this.textDirection = TextDirection.ltr,
    this.textAlignment = TextAlign.left,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.selection,
    this.highlightWhenEmpty = false,
    super.padding = EdgeInsets.zero,
  }) : super(createdAt: null);

  @override
  AttributedText text;

  final String language;

  @override
  AttributionStyleBuilder textStyleBuilder;

  @override
  InlineWidgetBuilderChain inlineWidgetBuilders;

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

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return _AntigravityCodeBlockViewModel(
      nodeId: nodeId,
      text: text.copy(),
      language: language,
      textStyleBuilder: textStyleBuilder,
      inlineWidgetBuilders: inlineWidgetBuilders,
      selectionColor: selectionColor,
      textDirection: textDirection,
      textAlignment: textAlignment,
      maxLines: maxLines,
      overflow: overflow,
      selection: selection,
      highlightWhenEmpty: highlightWhenEmpty,
      padding: padding,
    );
  }
}

class _AntigravityCodeBlockComponent extends StatelessWidget {
  const _AntigravityCodeBlockComponent({
    required this.textKey,
    required this.viewModel,
    this.onCopyCode,
  });

  final GlobalKey textKey;
  final _AntigravityCodeBlockViewModel viewModel;
  final ValueChanged<String>? onCopyCode;

  AttributedText _buildSyntaxStyledText() {
    final plain = viewModel.text.toPlainText();
    final styled = viewModel.text.copy();
    if (viewModel.language.toLowerCase() != "diff") {
      return styled;
    }

    var offset = 0;
    for (final line in plain.split("\n")) {
      if (line.isNotEmpty) {
        if (line.startsWith("+")) {
          styled.addAttribution(
            const ColorAttribution(AntigravityColors.diffAddedText),
            SpanRange(offset, offset + line.length - 1),
          );
        } else if (line.startsWith("-")) {
          styled.addAttribution(
            const ColorAttribution(AntigravityColors.diffRemovedText),
            SpanRange(offset, offset + line.length - 1),
          );
        }
      }
      offset += line.length + 1;
    }
    return styled;
  }

  @override
  Widget build(BuildContext context) {
    final styledText = _buildSyntaxStyledText();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AntigravityColors.codeBlockBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AntigravityColors.hairlineBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AntigravityColors.dividerSubtle),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    viewModel.language,
                    style: const TextStyle(
                      fontFamily: AntigravityTypography.sansFamily,
                      fontSize: 12,
                      color: AntigravityColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Tooltip(
                    message: "Copy code",
                    child: InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () {
                        final raw = viewModel.text.toPlainText();
                        unawaited(Clipboard.setData(ClipboardData(text: raw)));
                        onCopyCode?.call(raw);
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(2),
                        child: Icon(
                          Icons.content_copy_rounded,
                          size: 14,
                          color: AntigravityColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: TextComponent(
                key: textKey,
                text: styledText,
                textStyleBuilder: (attributions) {
                  var style = const TextStyle(
                    fontFamily: AntigravityTypography.monoFamily,
                    fontSize: AntigravityTypography.codeFontSize,
                    height: 1.55,
                    color: AntigravityColors.textBody,
                  );
                  for (final a in attributions) {
                    if (a is ColorAttribution) {
                      style = style.copyWith(color: a.color);
                    }
                  }
                  return antigravityInlineTextStyler(
                    attributions: attributions,
                    baseStyle: style,
                  );
                },
                textSelection: viewModel.selection,
                selectionColor: viewModel.selectionColor,
                highlightWhenEmpty: viewModel.highlightWhenEmpty,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// GitHub-style Callout Alert Component (`S14`)
// -----------------------------------------------------------------------------

class _AntigravityCalloutViewModel extends SingleColumnLayoutComponentViewModel
    with TextComponentViewModel {
  _AntigravityCalloutViewModel({
    required super.nodeId,
    required this.text,
    required this.calloutKind,
    required this.textStyleBuilder,
    required this.selectionColor,
    this.inlineWidgetBuilders = const [],
    this.textDirection = TextDirection.ltr,
    this.textAlignment = TextAlign.left,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.selection,
    this.highlightWhenEmpty = false,
    super.padding = EdgeInsets.zero,
  }) : super(createdAt: null);

  @override
  AttributedText text;

  final String calloutKind;

  @override
  AttributionStyleBuilder textStyleBuilder;

  @override
  InlineWidgetBuilderChain inlineWidgetBuilders;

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

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return _AntigravityCalloutViewModel(
      nodeId: nodeId,
      text: text.copy(),
      calloutKind: calloutKind,
      textStyleBuilder: textStyleBuilder,
      inlineWidgetBuilders: inlineWidgetBuilders,
      selectionColor: selectionColor,
      textDirection: textDirection,
      textAlignment: textAlignment,
      maxLines: maxLines,
      overflow: overflow,
      selection: selection,
      highlightWhenEmpty: highlightWhenEmpty,
      padding: padding,
    );
  }
}

class _AntigravityCalloutComponent extends StatelessWidget {
  const _AntigravityCalloutComponent({
    required this.textKey,
    required this.viewModel,
  });

  final GlobalKey textKey;
  final _AntigravityCalloutViewModel viewModel;

  Color get _barColor => switch (viewModel.calloutKind.toUpperCase()) {
        "TIP" => AntigravityColors.calloutTipBar,
        "WARNING" || "CAUTION" => AntigravityColors.calloutWarningBar,
        "IMPORTANT" => AntigravityColors.calloutImportantBar,
        _ => AntigravityColors.calloutNoteBar,
      };

  @override
  Widget build(BuildContext context) {
    final color = _barColor;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: color, width: 3),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              viewModel.calloutKind.toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 4),
            TextComponent(
              key: textKey,
              text: viewModel.text,
              textStyleBuilder: (attributions) => antigravityInlineTextStyler(
                attributions: attributions,
                baseStyle: const TextStyle(
                  fontFamily: AntigravityTypography.sansFamily,
                  fontSize: AntigravityTypography.baseBodySize,
                  height: AntigravityTypography.bodyLineHeight,
                  color: AntigravityColors.textBody,
                ),
              ),
              textSelection: viewModel.selection,
              selectionColor: viewModel.selectionColor,
              highlightWhenEmpty: viewModel.highlightWhenEmpty,
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Blockquote Component
// -----------------------------------------------------------------------------

class _AntigravityBlockquoteViewModel extends SingleColumnLayoutComponentViewModel
    with TextComponentViewModel {
  _AntigravityBlockquoteViewModel({
    required super.nodeId,
    required this.text,
    required this.textStyleBuilder,
    required this.selectionColor,
    this.inlineWidgetBuilders = const [],
    this.textDirection = TextDirection.ltr,
    this.textAlignment = TextAlign.left,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.selection,
    this.highlightWhenEmpty = false,
    super.padding = EdgeInsets.zero,
  }) : super(createdAt: null);

  @override
  AttributedText text;

  @override
  AttributionStyleBuilder textStyleBuilder;

  @override
  InlineWidgetBuilderChain inlineWidgetBuilders;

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

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return _AntigravityBlockquoteViewModel(
      nodeId: nodeId,
      text: text.copy(),
      textStyleBuilder: textStyleBuilder,
      inlineWidgetBuilders: inlineWidgetBuilders,
      selectionColor: selectionColor,
      textDirection: textDirection,
      textAlignment: textAlignment,
      maxLines: maxLines,
      overflow: overflow,
      selection: selection,
      highlightWhenEmpty: highlightWhenEmpty,
      padding: padding,
    );
  }
}

class _AntigravityBlockquoteComponent extends StatelessWidget {
  const _AntigravityBlockquoteComponent({
    required this.textKey,
    required this.viewModel,
  });

  final GlobalKey textKey;
  final _AntigravityBlockquoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: Color(0xFF3A3A44), width: 3),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(14, 2, 8, 2),
        child: TextComponent(
          key: textKey,
          text: viewModel.text,
          textStyleBuilder: (attributions) => antigravityInlineTextStyler(
            attributions: attributions,
            baseStyle: const TextStyle(
              fontFamily: AntigravityTypography.sansFamily,
              fontSize: AntigravityTypography.baseBodySize,
              height: AntigravityTypography.bodyLineHeight,
              color: AntigravityColors.textSecondary,
            ),
          ),
          textSelection: viewModel.selection,
          selectionColor: viewModel.selectionColor,
          highlightWhenEmpty: viewModel.highlightWhenEmpty,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// GFM Markdown Table Component
// -----------------------------------------------------------------------------

class _AntigravityTableViewModel extends SingleColumnLayoutComponentViewModel {
  _AntigravityTableViewModel({
    required super.nodeId,
    required this.headers,
    required this.rows,
    super.padding = EdgeInsets.zero,
  }) : super(createdAt: null);

  final List<String> headers;
  final List<List<String>> rows;

  @override
  SingleColumnLayoutComponentViewModel copy() => _AntigravityTableViewModel(
        nodeId: nodeId,
        headers: List<String>.from(headers),
        rows: rows.map(List<String>.from).toList(growable: false),
        padding: padding,
      );
}

class _AntigravityTableComponent extends StatelessWidget {
  const _AntigravityTableComponent({
    required this.componentKey,
    required this.viewModel,
  });

  final GlobalKey componentKey;
  final _AntigravityTableViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: BoxComponent(
        key: componentKey,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Table(
            border: TableBorder.all(color: AntigravityColors.hairlineBorder),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AntigravityColors.elevatedCard),
                children: [
                  for (final header in viewModel.headers)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(
                        header,
                        style: const TextStyle(
                          color: AntigravityColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              for (final row in viewModel.rows)
                TableRow(
                  decoration: const BoxDecoration(color: AntigravityColors.canvasPrimary),
                  children: [
                    for (var c = 0; c < viewModel.headers.length; c++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: _InlineCodeCellText(text: c < row.length ? row[c] : ""),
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

class _InlineCodeCellText extends StatelessWidget {
  const _InlineCodeCellText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    final regex = RegExp("`([^`]+)`");
    var cursor = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > cursor) {
        spans.add(
          TextSpan(
            text: text.substring(cursor, m.start),
            style: const TextStyle(color: AntigravityColors.textBody, fontSize: 13),
          ),
        );
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: AntigravityColors.codeBlockBg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              m.group(1)!,
              style: const TextStyle(
                fontFamily: AntigravityTypography.monoFamily,
                fontSize: 12,
                color: AntigravityColors.inlineCode,
              ),
            ),
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(cursor),
          style: const TextStyle(color: AntigravityColors.textBody, fontSize: 13),
        ),
      );
    }

    return Text.rich(TextSpan(children: spans));
  }
}

// -----------------------------------------------------------------------------
// Embedded Walkthrough Screenshot Card Component (`S14`)
// -----------------------------------------------------------------------------

class _AntigravityImageViewModel extends SingleColumnLayoutComponentViewModel {
  _AntigravityImageViewModel({
    required super.nodeId,
    required this.sourceUri,
    required this.caption,
    super.padding = EdgeInsets.zero,
  }) : super(createdAt: null);

  final String sourceUri;
  final String caption;

  @override
  SingleColumnLayoutComponentViewModel copy() => _AntigravityImageViewModel(
        nodeId: nodeId,
        sourceUri: sourceUri,
        caption: caption,
        padding: padding,
      );
}

class _AntigravityImageComponent extends StatelessWidget {
  const _AntigravityImageComponent({
    required this.componentKey,
    required this.viewModel,
  });

  final GlobalKey componentKey;
  final _AntigravityImageViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: BoxComponent(
        key: componentKey,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 220),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AntigravityColors.hairlineBorder),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AntigravityLogoMark(size: 20, monochrome: false),
                      SizedBox(width: 8),
                      Text(
                        "Google Antigravity",
                        style: TextStyle(
                          color: Color(0xFF111114),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Experience liftoff with the\nnext-gen agent platform",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF111114),
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.6,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          "Open web app",
                          style: TextStyle(color: Color(0xFF111114), fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111114),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          "Download",
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (viewModel.caption.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                viewModel.caption,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AntigravityColors.textMuted,
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
