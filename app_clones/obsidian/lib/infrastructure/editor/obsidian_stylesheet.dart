import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";

/// Builds the Obsidian 1.15.1 [Stylesheet] for the active [ObsidianThemeData].
///
/// Mirrors `design_tokens.json`:
/// - `700 px` centered readable line column (when [readableLineLength] is enabled)
/// - `16 px` / `1.5` body typography
/// - Golden-ratio H1–H6 scale (`25.9 px` → `16.0 px`, weights `700` → `600`, `40 px` top margin)
/// - All 7 v1.14 highlight colors, purple wikilinks, `#tag` purple pills, footnotes, and `%%comments%%`
Stylesheet buildObsidianStylesheet(
  ObsidianThemeData theme, {
  bool readableLineLength = true,
  bool isReadingView = false,
}) {
  final maxWidth = readableLineLength ? ObsidianThemeData.readableLineWidth : double.infinity;

  return Stylesheet(
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          return {
            Styles.maxWidth: maxWidth,
            Styles.padding: const CascadingPadding.symmetric(horizontal: 28),
            Styles.textStyle: TextStyle(
              color: theme.bodyInk,
              fontFamily: ObsidianThemeData.bodyFontFamily,
              fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
              fontSize: ObsidianThemeData.bodyFontSize,
              height: ObsidianThemeData.bodyLineHeight,
              fontWeight: FontWeight.w400,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header1"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 6, top: 32, bottom: 6),
          Styles.textStyle: TextStyle(
            color: theme.headingInk,
            fontSize: ObsidianThemeData.h1FontSize,
            fontWeight: FontWeight.w700,
            height: 1.22,
            letterSpacing: -0.35,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header2"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 6, top: 30, bottom: 6),
          Styles.textStyle: TextStyle(
            color: theme.headingInk,
            fontSize: ObsidianThemeData.h2FontSize,
            fontWeight: FontWeight.w700,
            height: 1.26,
            letterSpacing: -0.25,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header3"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 6, top: 24, bottom: 4),
          Styles.textStyle: TextStyle(
            color: theme.headingInk,
            fontSize: ObsidianThemeData.h3FontSize,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header4"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 6, top: 20, bottom: 4),
          Styles.textStyle: TextStyle(
            color: theme.headingInk,
            fontSize: ObsidianThemeData.h4FontSize,
            fontWeight: FontWeight.w600,
            height: 1.34,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header5"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 6, top: 16, bottom: 2),
          Styles.textStyle: TextStyle(
            color: theme.headingInk,
            fontSize: ObsidianThemeData.h5FontSize,
            fontWeight: FontWeight.w600,
            height: 1.38,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header6"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 6, top: 14, bottom: 2),
          Styles.textStyle: TextStyle(
            color: theme.mutedText,
            fontSize: ObsidianThemeData.h6FontSize,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("paragraph"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 6, bottom: 8),
        },
      ),
      StyleRule(
        const BlockSelector("blockquote"),
        (doc, docNode) {
          final prev = doc.getNodeBeforeById(docNode.id);
          final next = doc.getNodeAfterById(docNode.id);
          final prevIsQuote = prev is ParagraphNode &&
              prev.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
          final nextIsQuote = next is ParagraphNode &&
              next.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
          return {
            Styles.padding: CascadingPadding.only(
              top: prevIsQuote ? 0 : 8,
              bottom: nextIsQuote ? 0 : 8,
            ),
            Styles.textStyle: TextStyle(
              color: theme.bodyInk,
              fontSize: ObsidianThemeData.bodyFontSize,
              height: ObsidianThemeData.bodyLineHeight,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("obsidianCallout"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 8, bottom: 8),
          Styles.textStyle: TextStyle(
            color: theme.bodyInk,
            fontSize: ObsidianThemeData.bodyFontSize,
            height: ObsidianThemeData.bodyLineHeight,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("code"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 10, bottom: 10),
          Styles.textStyle: TextStyle(
            color: theme.bodyInk,
            fontFamily: ObsidianThemeData.codeFontFamily,
            fontFamilyFallback: ObsidianThemeData.codeFontFallback,
            fontSize: ObsidianThemeData.codeFontSize,
            height: 1.55,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("listItem"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 12, top: 3, bottom: 3),
        },
      ),
      StyleRule(
        const BlockSelector("task"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 12, top: 4, bottom: 4),
        },
      ),
      StyleRule(
        const BlockSelector("horizontalRule"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 18, bottom: 18),
        },
      ),
      StyleRule(
        const BlockSelector("obsidianTable"),
        (doc, docNode) => {
          Styles.padding: CascadingPadding.only(
            left: isReadingView ? 28 : 8,
            top: 2,
            bottom: 4,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("obsidianImage"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 12, bottom: 12),
        },
      ),
      StyleRule(
        const BlockSelector("obsidianTransclusion"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 10, bottom: 10),
        },
      ),
      StyleRule(
        const BlockSelector("obsidianFootnoteDefinition"),
        (doc, docNode) {
          final idx = doc.getNodeIndexById(docNode.id);
          final prev = idx > 0 ? doc.getNodeAt(idx - 1) : null;
          final isFirst = prev is! ObsidianFootnoteDefinitionNode;
          return {
            Styles.padding: CascadingPadding.only(top: isFirst ? 14 : 4, bottom: 4),
            Styles.textStyle: TextStyle(
              color: theme.mutedText,
              fontSize: 13.5,
              height: 1.45,
            ),
          };
        },
      ),
    ],
    inlineTextStyler: (Set<Attribution> attributions, TextStyle baseStyle) {
      var style = baseStyle;

      if (attributions.contains(boldAttribution)) {
        style = style.copyWith(fontWeight: FontWeight.w700);
      }
      if (attributions.contains(italicsAttribution)) {
        style = style.copyWith(fontStyle: FontStyle.italic);
      }
      if (attributions.contains(strikethroughAttribution)) {
        style = style.copyWith(
          decoration: TextDecoration.lineThrough,
          decorationColor: theme.mutedText,
        );
      }
      if (attributions.contains(codeAttribution)) {
        style = style.copyWith(
          fontFamily: ObsidianThemeData.codeFontFamily,
          fontFamilyFallback: ObsidianThemeData.codeFontFallback,
          fontSize: (style.fontSize ?? ObsidianThemeData.bodyFontSize) * 0.875,
        );
      }

      // Inline `#tag` purple pill (`S01`, `S07`, `S08`) — capsule bg painted by ObsidianInlinePillUnderlayBuilder
      if (attributions.contains(obsidianTagAttribution)) {
        style = style.copyWith(
          color: theme.tagPillText,
          fontSize: ObsidianThemeData.tagFontSize,
          fontWeight: FontWeight.w500,
        );
      }

      // Internal `[[Wikilink]]` (`S01`, `S02`, `S04`)
      final wikiLink = attributions.whereType<ObsidianWikiLinkAttribution>().firstOrNull;
      if (wikiLink != null) {
        final linkColor = wikiLink.isResolved ? theme.internalLink : theme.internalLink.withValues(alpha: 0.55);
        style = style.copyWith(
          color: linkColor,
          decoration: TextDecoration.underline,
          decorationColor: linkColor.withValues(alpha: 0.6),
          decorationThickness: 1.1,
        );
      }

      // External `[Label](https://...)` (`S14`)
      final externalLink = attributions.whereType<ObsidianExternalLinkAttribution>().firstOrNull;
      if (externalLink != null) {
        style = style.copyWith(
          color: theme.internalLink,
          decoration: TextDecoration.underline,
          decorationColor: theme.internalLink.withValues(alpha: 0.6),
          decorationThickness: 1.1,
        );
      }

      // Footnote reference `[^1]` superscript (`S14`)
      final footnoteRef = attributions.whereType<ObsidianFootnoteRefAttribution>().firstOrNull;
      if (footnoteRef != null) {
        style = style.copyWith(
          color: theme.internalLink,
          fontSize: 12.0,
          fontWeight: FontWeight.w600,
        );
      }

      // Obsidian `%%comments%%` — muted in Editing View, completely hidden in Reading View (`S14`)
      if (attributions.contains(obsidianCommentAttribution)) {
        if (isReadingView) {
          style = style.copyWith(
            color: Colors.transparent,
            fontSize: 0.1,
          );
        } else {
          style = style.copyWith(
            color: theme.faintText,
            fontStyle: FontStyle.italic,
          );
        }
      }

      // Trailing block ID `^block-id`
      if (attributions.contains(obsidianBlockIdAttribution)) {
        style = style.copyWith(
          color: theme.faintText,
          fontFamily: ObsidianThemeData.codeFontFamily,
          fontSize: 12.0,
        );
      }

      // Temporary revealed Markdown delimiters (`**`, `*`, `==`, `## `)
      final syntax = attributions.whereType<ObsidianMarkdownSyntaxAttribution>().firstOrNull;
      if (syntax != null) {
        style = style.copyWith(
          color: theme.faintText,
          fontWeight: FontWeight.w400,
          fontStyle: FontStyle.normal,
          decoration: TextDecoration.none,
          backgroundColor: Colors.transparent,
        );
      }

      // In-note Find & Replace match highlights
      if (attributions.contains(obsidianActiveFindMatchAttribution)) {
        style = style.copyWith(
          backgroundColor: theme.activeFindMatchFill,
          color: theme.isDark ? const Color(0xFF141414) : theme.bodyInk,
        );
      } else if (attributions.contains(obsidianFindMatchAttribution)) {
        style = style.copyWith(backgroundColor: theme.findMatchFill);
      }

      return style;
    },
  );
}
