import "package:feather/infrastructure/editor/components/quill_formula_widget.dart";
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Builds the authentic Quill v2.0.3 Snow/Bubble [Stylesheet] (`13px` body,
/// `1.42` line-height, `#000000` text, `0px` paragraph vertical margin, H1-H6
/// scale, `#F0F0F0` inline code, `#0066CC` links, fonts, sizes, sub/super).
Stylesheet buildQuillStylesheet() {
  return Stylesheet(
    documentPadding: const EdgeInsets.symmetric(
      vertical: QuillMetrics.editorPaddingVertical,
      horizontal: QuillMetrics.editorPaddingHorizontal,
    ),
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          if (docNode is QuillCodeBlockLineNode) {
            return {
              Styles.padding: const CascadingPadding.all(0),
              Styles.textStyle: const TextStyle(
                fontFamily: QuillTypography.monospaceFamily,
                fontSize: QuillTypography.bodyFontSize,
                height: 20 / QuillTypography.bodyFontSize,
                color: QuillColors.codeBlockText,
                fontWeight: FontWeight.w400,
              ),
            };
          }
          return {
            Styles.padding: const CascadingPadding.all(0),
            Styles.textStyle: const TextStyle(
              fontFamily: QuillTypography.sansSerifFamily,
              fontSize: QuillTypography.bodyFontSize,
              height: QuillTypography.bodyLineHeight,
              color: QuillColors.textPrimary,
              fontWeight: FontWeight.w400,
            ),
          };
        },
      ),
      for (final entry in QuillTypography.headingFontSizes.entries)
        StyleRule(
          BlockSelector(_headerBlockName(entry.key)),
          (doc, docNode) => {
            Styles.textStyle: TextStyle(
              fontFamily: QuillTypography.sansSerifFamily,
              fontSize: entry.value,
              height: QuillTypography.bodyLineHeight,
              fontWeight: FontWeight.w700,
              color: QuillColors.textPrimary,
            ),
          },
        ),
    ],
    inlineTextStyler: quillInlineTextStyler,
    inlineWidgetBuilders: const [quillFormulaInlineWidgetBuilder],
  );
}

String _headerBlockName(int level) {
  return switch (level) {
    1 => header1Attribution.name,
    2 => header2Attribution.name,
    3 => header3Attribution.name,
    4 => header4Attribution.name,
    5 => header5Attribution.name,
    6 => header6Attribution.name,
    _ => paragraphAttribution.name,
  };
}

/// Maps Quill inline attributions to Flutter [TextStyle] matching `quill.snow.css`.
TextStyle quillInlineTextStyler(Set<Attribution> attributions, TextStyle baseStyle) {
  var style = baseStyle;
  final decorations = <TextDecoration>[];

  for (final attribution in attributions) {
    if (attribution == boldAttribution) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    } else if (attribution == italicsAttribution) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    } else if (attribution == underlineAttribution) {
      decorations.add(TextDecoration.underline);
    } else if (attribution == strikethroughAttribution) {
      decorations.add(TextDecoration.lineThrough);
    } else if (attribution == codeAttribution) {
      final baseSize = style.fontSize ?? QuillTypography.bodyFontSize;
      style = style.copyWith(
        fontFamily: QuillTypography.monospaceFamily,
        fontSize: baseSize * 0.85,
        backgroundColor: QuillColors.inlineCodeBackground,
      );
    } else if (attribution == subscriptAttribution) {
      final baseSize = style.fontSize ?? QuillTypography.bodyFontSize;
      style = style.copyWith(
        fontSize: baseSize * 0.75,
        fontFeatures: const [FontFeature.subscripts()],
      );
    } else if (attribution == superscriptAttribution) {
      final baseSize = style.fontSize ?? QuillTypography.bodyFontSize;
      style = style.copyWith(
        fontSize: baseSize * 0.75,
        fontFeatures: const [FontFeature.superscripts()],
      );
    } else if (attribution is QuillFontAttribution) {
      if (attribution.font == "serif") {
        style = style.copyWith(fontFamily: QuillTypography.serifFamily);
      } else if (attribution.font == "monospace") {
        style = style.copyWith(fontFamily: QuillTypography.monospaceFamily);
      }
    } else if (attribution is QuillSizeAttribution) {
      if (attribution.size == "small") {
        style = style.copyWith(fontSize: QuillTypography.smallFontSize);
      } else if (attribution.size == "large") {
        style = style.copyWith(fontSize: QuillTypography.largeFontSize);
      } else if (attribution.size == "huge") {
        style = style.copyWith(fontSize: QuillTypography.hugeFontSize);
      }
    } else if (attribution is ColorAttribution) {
      style = style.copyWith(color: attribution.color);
    } else if (attribution is BackgroundColorAttribution) {
      style = style.copyWith(backgroundColor: attribution.color);
    } else if (attribution is LinkAttribution) {
      style = style.copyWith(color: QuillColors.activeBlue);
      decorations.add(TextDecoration.underline);
    } else if (attribution is QuillFormulaAttribution) {
      style = style.copyWith(
        fontFamily: QuillTypography.serifFamily,
        fontStyle: FontStyle.italic,
      );
    }
  }

  if (decorations.isNotEmpty) {
    style = style.copyWith(
      decoration: TextDecoration.combine(decorations),
      decorationColor: style.color,
    );
  }
  return style;
}
