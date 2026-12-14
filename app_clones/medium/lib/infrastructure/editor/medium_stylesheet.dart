import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Builds Medium Web Story Editor's [Stylesheet] for [theme] (`design_tokens.json`, `visual_spec.md`).
///
/// Key fidelity details:
/// - `740 px` centered text column (`700 px` inner measure with `20 px` side padding)
/// - Positional `Kicker` (`20 px` muted sans), `Title` (`42 px` editorial serif), `Subtitle` (`24 px` muted sans)
/// - Body `Header` (`32 px` bold sans) and `Subheader` (`24 px` bold sans)
/// - `21 px` / `1.58` editorial serif body prose (`#292929` light / `#D6D6D6` dark)
/// - Italic `Blockquote` (`21 px` serif with `3 px` left bar) with inverted upright italic support
/// - Large indented `Pull Quote` (`30 px` muted italic serif, no left bar)
/// - Inline code pills (`#F0F0F0` / `#2E2E2E`), green `@mentions` (`#1A8917`), underlined links
Stylesheet buildMediumStylesheet(
  MediumThemeData theme, {
  double columnMaxWidth = MediumThemeData.columnMaxWidth,
}) {
  return Stylesheet(
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          final isBreakoutMedia = docNode is MediumImageNode || docNode is MediumPhotoGridNode;
          return {
            if (!isBreakoutMedia) Styles.maxWidth: columnMaxWidth,
            Styles.padding: isBreakoutMedia
                ? const CascadingPadding.symmetric(horizontal: 0)
                : const CascadingPadding.symmetric(horizontal: 20),
            Styles.textStyle: TextStyle(
              color: theme.primaryInk,
              fontFamily: MediumThemeData.serifFontFamily,
              fontFamilyFallback: MediumThemeData.serifFontFallback,
              fontSize: MediumThemeData.bodyFontSize,
              height: MediumThemeData.bodyLineHeight,
              letterSpacing: -0.06,
              fontWeight: FontWeight.w400,
            ),
          };
        },
      ),
      // Positional styling for all ParagraphNodes (Kicker, Title, Subtitle, Header, Subheader,
      // Blockquote, Pull Quote, Code Block, Paragraph).
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          if (docNode is! ParagraphNode) {
            return {};
          }
          final role = MediumDocumentSemantics.resolveRole(doc, docNode);
          return switch (role) {
            MediumPositionalRole.kicker => {
                Styles.padding: const CascadingPadding.only(top: 12, bottom: 2),
                Styles.textStyle: TextStyle(
                  color: theme.secondaryInk,
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: MediumThemeData.kickerFontSize,
                  height: 1.25,
                  fontWeight: FontWeight.w400,
                ),
              },
            MediumPositionalRole.title => {
                Styles.padding: const CascadingPadding.only(top: 8, bottom: 6),
                Styles.textStyle: TextStyle(
                  color: theme.primaryInk,
                  fontFamily: MediumThemeData.serifFontFamily,
                  fontFamilyFallback: MediumThemeData.serifFontFallback,
                  fontSize: MediumThemeData.titleFontSize,
                  height: 1.22,
                  letterSpacing: -0.4,
                  fontWeight: FontWeight.w400,
                ),
              },
            MediumPositionalRole.subtitle => {
                Styles.padding: const CascadingPadding.only(top: 2, bottom: 16),
                Styles.textStyle: TextStyle(
                  color: theme.secondaryInk,
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: MediumThemeData.subtitleFontSize,
                  height: 1.35,
                  fontWeight: FontWeight.w400,
                ),
              },
            MediumPositionalRole.header => {
                Styles.padding: const CascadingPadding.only(top: 34, bottom: 4),
                Styles.textStyle: TextStyle(
                  color: theme.primaryInk,
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: MediumThemeData.headerFontSize,
                  height: 1.15,
                  letterSpacing: -0.45,
                  fontWeight: FontWeight.w700,
                ),
              },
            MediumPositionalRole.subheader => {
                Styles.padding: const CascadingPadding.only(top: 26, bottom: 2),
                Styles.textStyle: TextStyle(
                  color: theme.primaryInk,
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: MediumThemeData.subheaderFontSize,
                  height: 1.22,
                  letterSpacing: -0.3,
                  fontWeight: FontWeight.w700,
                ),
              },
            MediumPositionalRole.blockquote => {
                Styles.padding: const CascadingPadding.only(top: 18, bottom: 18),
                Styles.textStyle: TextStyle(
                  color: theme.primaryInk,
                  fontFamily: MediumThemeData.serifFontFamily,
                  fontFamilyFallback: MediumThemeData.serifFontFallback,
                  fontSize: MediumThemeData.bodyFontSize,
                  height: MediumThemeData.bodyLineHeight,
                  fontStyle: FontStyle.italic,
                ),
              },
            MediumPositionalRole.pullQuote => {
                Styles.padding: const CascadingPadding.only(top: 24, bottom: 24),
                Styles.textStyle: TextStyle(
                  color: theme.secondaryInk,
                  fontFamily: MediumThemeData.serifFontFamily,
                  fontFamilyFallback: MediumThemeData.serifFontFallback,
                  fontSize: MediumThemeData.pullQuoteFontSize,
                  height: 1.48,
                  letterSpacing: -0.35,
                  fontStyle: FontStyle.italic,
                ),
              },
            MediumPositionalRole.codeBlock => {
                Styles.padding: const CascadingPadding.only(top: 22, bottom: 22),
                Styles.textStyle: TextStyle(
                  color: theme.primaryInk,
                  fontFamily: MediumThemeData.monoFontFamily,
                  fontFamilyFallback: MediumThemeData.monoFontFallback,
                  fontSize: MediumThemeData.codeBlockFontSize,
                  height: 1.48,
                ),
              },
            MediumPositionalRole.paragraph => {
                Styles.padding: const CascadingPadding.only(top: 14, bottom: 14),
              },
          };
        },
      ),
      StyleRule(
        const BlockSelector("listItem"),
        (doc, docNode) {
          if (docNode is! ListItemNode) {
            return {
              Styles.padding: const CascadingPadding.only(top: 6, bottom: 6),
            };
          }
          final index = doc.getNodeIndexById(docNode.id);
          final prev = index > 0 ? doc.getNodeAt(index - 1) : null;
          final next = index >= 0 && index + 1 < doc.nodeCount ? doc.getNodeAt(index + 1) : null;
          final isFirstInGroup = prev is! ListItemNode || prev.type != docNode.type;
          final isLastInGroup = next is! ListItemNode || next.type != docNode.type;
          return {
            Styles.padding: CascadingPadding.only(
              top: isFirstInGroup ? 14 : 5,
              bottom: isLastInGroup ? 14 : 5,
            ),
          };
        },
      ),
      // Wide/breakout media blocks manage their own responsive width up to full viewport.
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          if (docNode is MediumImageNode) {
            return {
              Styles.maxWidth: double.infinity,
              Styles.padding: const CascadingPadding.symmetric(horizontal: 0, vertical: 20),
            };
          }
          if (docNode is MediumPhotoGridNode) {
            return {
              Styles.maxWidth: MediumThemeData.imageOutsetMaxWidth,
              Styles.padding: const CascadingPadding.symmetric(horizontal: 20, vertical: 22),
            };
          }
          return {};
        },
      ),
      StyleRule(
        const BlockSelector("medium_link_preview"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 20, bottom: 20),
        },
      ),
      StyleRule(
        const BlockSelector("medium_video_embed"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 20, bottom: 20),
        },
      ),
      StyleRule(
        const BlockSelector("medium_section_divider"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 26, bottom: 26),
        },
      ),
    ],
    inlineTextStyler: (attributions, existingStyle) {
      var style = existingStyle;

      if (attributions.contains(boldAttribution)) {
        style = style.copyWith(fontWeight: FontWeight.w700);
      }
      if (attributions.contains(italicsAttribution)) {
        style = style.copyWith(fontStyle: FontStyle.italic);
      }
      if (attributions.contains(mediumInverseItalicsAttribution)) {
        style = style.copyWith(fontStyle: FontStyle.normal);
      }
      if (attributions.contains(codeAttribution)) {
        style = style.copyWith(
          fontFamily: MediumThemeData.monoFontFamily,
          fontFamilyFallback: MediumThemeData.monoFontFallback,
          fontSize: MediumThemeData.inlineCodeFontSize,
          backgroundColor: theme.inlineCodeBackground,
          color: theme.primaryInk,
        );
      }
      if (attributions.any((a) => a is LinkAttribution)) {
        style = style.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: style.color ?? theme.primaryInk,
          decorationThickness: 1.0,
        );
      }
      if (attributions.any((a) => a is MediumMentionAttribution)) {
        style = style.copyWith(
          color: theme.publishGreen,
          fontWeight: FontWeight.w400,
        );
      }
      if (attributions.contains(mediumSuperscriptAttribution)) {
        style = style.copyWith(
          fontSize: (style.fontSize ?? MediumThemeData.bodyFontSize) * 0.68,
        );
      }

      return style;
    },
  );
}
