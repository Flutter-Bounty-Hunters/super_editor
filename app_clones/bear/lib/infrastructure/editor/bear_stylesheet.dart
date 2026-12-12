import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Creates the Bear 3.0.7 [Stylesheet] for the active [BearThemeData].
Stylesheet buildBearStylesheet(
  BearThemeData theme, {
  bool isTypewriterMode = false,
  bool isFindBarVisible = false,
}) {
  return Stylesheet(
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          return {
            Styles.maxWidth: BearThemeData.editorMaxWidth,
            Styles.padding: const CascadingPadding.symmetric(horizontal: 56),
            Styles.textStyle: TextStyle(
              color: theme.bodyText,
              fontFamily: BearThemeData.bodyFontFamily,
              fontFamilyFallback: BearThemeData.bodyFontFallback,
              fontSize: BearThemeData.bodyFontSize,
              height: BearThemeData.bodyLineHeight,
              fontWeight: FontWeight.w400,
            ),
            Styles.customUnderlineStyles: CustomUnderlineStyles({
              bearUnderlineType: StraightUnderlineStyle(
                color: theme.accent,
                thickness: 1.5,
                offset: 2.0,
              ),
            }),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header1"),
        (doc, docNode) {
          final isFirst = doc.getNodeIndexById(docNode.id) == 0;
          return {
            Styles.padding: CascadingPadding.only(left: 4, top: isFirst ? 8 : 28, bottom: 6),
            Styles.textStyle: TextStyle(
              color: theme.headingText,
              fontSize: BearThemeData.h1FontSize,
              fontWeight: FontWeight.w700,
              height: 1.28,
              letterSpacing: -0.4,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header2"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(left: 4, top: 24, bottom: 4),
            Styles.textStyle: TextStyle(
              color: theme.headingText,
              fontSize: BearThemeData.h2FontSize,
              fontWeight: FontWeight.w700,
              height: 1.32,
              letterSpacing: -0.2,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header3"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(left: 4, top: 20, bottom: 2),
            Styles.textStyle: TextStyle(
              color: theme.headingText,
              fontSize: BearThemeData.h3FontSize,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header4"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(left: 4, top: 16, bottom: 2),
            Styles.textStyle: TextStyle(
              color: theme.headingText,
              fontSize: BearThemeData.h4FontSize,
              fontWeight: FontWeight.w700,
              height: 1.38,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header5"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(left: 4, top: 14, bottom: 2),
            Styles.textStyle: TextStyle(
              color: theme.headingText,
              fontSize: BearThemeData.h5FontSize,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("header6"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(left: 4, top: 12, bottom: 2),
            Styles.textStyle: TextStyle(
              color: theme.secondaryText,
              fontSize: BearThemeData.h6FontSize,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("paragraph"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 8, bottom: 4),
          };
        },
      ),
      StyleRule(
        const BlockSelector("paragraph").after("header1"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 6, bottom: 4),
          };
        },
      ),
      StyleRule(
        const BlockSelector("blockquote"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 12, bottom: 12),
            Styles.textStyle: TextStyle(
              color: theme.bodyText,
              fontSize: BearThemeData.bodyFontSize,
              height: BearThemeData.bodyLineHeight,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("bearCallout"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 10, bottom: 10),
            Styles.textStyle: TextStyle(
              color: theme.bodyText,
              fontSize: BearThemeData.bodyFontSize,
              height: BearThemeData.bodyLineHeight,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("code"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 12, bottom: 12),
            Styles.textStyle: TextStyle(
              color: theme.bodyText,
              fontFamily: BearThemeData.codeFontFamily,
              fontFamilyFallback: BearThemeData.codeFontFallback,
              fontSize: 13.5,
              height: 1.55,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("listItem"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(left: 34, top: 4, bottom: 4),
          };
        },
      ),
      StyleRule(
        const BlockSelector("task"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 5, bottom: 5),
          };
        },
      ),
      StyleRule(
        const BlockSelector("horizontalRule"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 16, bottom: 16),
          };
        },
      ),
      StyleRule(
        const BlockSelector("bearTable"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 14, bottom: 14),
          };
        },
      ),
      StyleRule(
        const BlockSelector("bearLinkPreview"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 12, bottom: 12),
          };
        },
      ),
      StyleRule(
        const BlockSelector("bearMedia"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 12, bottom: 12),
          };
        },
      ),
      StyleRule(
        const BlockSelector("bearPdfAttachment"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 12, bottom: 12),
          };
        },
      ),
      StyleRule(
        const BlockSelector("bearFootnote"),
        (doc, docNode) {
          return {
            Styles.padding: const CascadingPadding.only(top: 6, bottom: 4),
          };
        },
      ),
      StyleRule(
        BlockSelector.all.first(),
        (doc, docNode) {
          return {
            Styles.padding: CascadingPadding.only(
              top: isTypewriterMode ? 240 : (isFindBarVisible ? 20 : 56),
            ),
          };
        },
      ),
      StyleRule(
        BlockSelector.all.last(),
        (doc, docNode) {
          return {
            Styles.padding: CascadingPadding.only(bottom: isTypewriterMode ? 420 : 260),
          };
        },
      ),
    ],
    inlineTextStyler: (Set<Attribution> attributions, TextStyle existingStyle) {
      return _bearInlineTextStyler(theme, attributions, existingStyle);
    },
  );
}

TextStyle _bearInlineTextStyler(
  BearThemeData theme,
  Set<Attribution> attributions,
  TextStyle existingStyle,
) {
  var style = existingStyle;

  // Revealed Markdown syntax delimiters (**, _, ~, ~~, ==, `) and wikilink brackets (`[[`, `]]`)
  // always render muted gray, regular weight, without decoration bleed.
  if (attributions.any((a) => a is BearMarkdownSyntaxAttribution) ||
      attributions.contains(bearWikiBracketAttribution)) {
    return style.copyWith(
      color: theme.mutedSyntaxText,
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      decoration: TextDecoration.none,
    );
  }

  if (attributions.any((a) => a is BearFootnoteRefAttribution)) {
    return style.copyWith(
      color: theme.accent,
      fontWeight: FontWeight.w700,
      fontSize: (style.fontSize ?? BearThemeData.bodyFontSize) * 0.88,
    );
  }

  if (attributions.contains(boldAttribution)) {
    style = style.copyWith(fontWeight: FontWeight.w700);
  }

  if (attributions.contains(italicsAttribution)) {
    style = style.copyWith(fontStyle: FontStyle.italic);
  }

  if (attributions.contains(strikethroughAttribution)) {
    style = style.copyWith(
      color: theme.checkedTodoText,
      decoration: TextDecoration.lineThrough,
      decorationColor: theme.checkedTodoText,
    );
  }

  if (attributions.contains(underlineAttribution)) {
    style = style.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: theme.accent,
    );
  }

  if (attributions.contains(codeAttribution)) {
    style = style.copyWith(
      fontFamily: BearThemeData.codeFontFamily,
      fontFamilyFallback: BearThemeData.codeFontFallback,
      fontSize: (style.fontSize ?? BearThemeData.bodyFontSize) * 0.90,
    );
  }

  if (attributions.any((a) => a is LinkAttribution || a is BearWikiLinkAttribution)) {
    style = style.copyWith(
      color: theme.accent,
    );
  }

  if (attributions.contains(bearTagAttribution)) {
    style = style.copyWith(
      color: theme.isDark ? theme.bodyText : const Color(0xFF555555),
      fontWeight: FontWeight.w500,
      fontSize: (style.fontSize ?? BearThemeData.bodyFontSize) * 0.92,
    );
  }

  for (final attr in attributions) {
    if (attr is ColorAttribution) {
      style = style.copyWith(color: attr.color);
    } else if (attr is BackgroundColorAttribution) {
      style = style.copyWith(backgroundColor: attr.color);
    }
  }

  return style;
}
