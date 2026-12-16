import "package:material_ui/material_ui.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Builds the [Stylesheet] for Slack's `SuperEditor` composer (channel, thread, and inline edit).
Stylesheet buildSlackEditorStylesheet(
  SlackPalette palette, {
  bool isMarkupMode = false,
}) {
  return Stylesheet(
    inlineTextStyler: (Set<Attribution> attributions, TextStyle baseStyle) {
      return slackInlineTextStyler(
        attributions: attributions,
        baseStyle: baseStyle,
        palette: palette,
        isMarkupMode: isMarkupMode,
      );
    },
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) => {
          Styles.maxWidth: double.infinity,
          Styles.padding: const CascadingPadding.only(top: 2, bottom: 2),
          Styles.textStyle: TextStyle(
            fontFamily: isMarkupMode
                ? SlackTypography.monospaceFontFamily
                : SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: isMarkupMode ? 14 : SlackTypography.messageBodySize,
            height: SlackTypography.messageLineHeight,
            color: palette.primaryInk,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header1"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 6, bottom: 4),
          Styles.textStyle: TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.bigHeadingSize,
            fontWeight: FontWeight.w900,
            height: 1.3,
            color: palette.headerTitleInk,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header2"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 5, bottom: 3),
          Styles.textStyle: TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.mediumHeadingSize,
            fontWeight: FontWeight.w900,
            height: 1.35,
            color: palette.headerTitleInk,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header3"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 4, bottom: 2),
          Styles.textStyle: TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.smallHeadingSize,
            fontWeight: FontWeight.w900,
            height: 1.4,
            color: palette.headerTitleInk,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("blockquote"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 0, bottom: 0),
          Styles.textStyle: TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.messageBodySize,
            height: SlackTypography.messageLineHeight,
            color: palette.primaryInk,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("code"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 4, bottom: 4),
          Styles.textStyle: TextStyle(
            fontFamily: SlackTypography.monospaceFontFamily,
            fontFamilyFallback: SlackTypography.fontFamilyFallback,
            fontSize: SlackTypography.codeBlockSize,
            height: 1.5,
            color: palette.primaryInk,
          ),
        },
      ),
    ],
  );
}

/// Applies Slack's inline span styling (bold, italic, underline, strike, crimson inline code,
/// blue hyperlinks, `@mention` and `#channel` ink) to a base [TextStyle].
///
/// Rounded pill fills & borders for inline code and mentions inside the composer are painted
/// by `SlackComposerInlinePillUnderlayBuilder`.
TextStyle slackInlineTextStyler({
  required Set<Attribution> attributions,
  required TextStyle baseStyle,
  required SlackPalette palette,
  bool isMarkupMode = false,
}) {
  if (isMarkupMode) {
    return baseStyle;
  }

  var style = baseStyle;
  final decorations = <TextDecoration>[];

  for (final attr in attributions) {
    if (attr == boldAttribution) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    } else if (attr == italicsAttribution) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    } else if (attr == underlineAttribution) {
      decorations.add(TextDecoration.underline);
    } else if (attr == strikethroughAttribution) {
      decorations.add(TextDecoration.lineThrough);
    } else if (attr == codeAttribution) {
      style = style.copyWith(
        fontFamily: SlackTypography.monospaceFontFamily,
        fontSize: SlackTypography.inlineCodeSize,
        color: palette.inlineCodeInk,
      );
    } else if (attr is LinkAttribution) {
      style = style.copyWith(color: palette.linkAndMentionBlue);
    } else if (attr is SlackMentionAttribution) {
      style = style.copyWith(
        color: attr.isBroadcast
            ? (palette.isDark ? palette.emojiMatchHighlightBg : palette.primaryInk)
            : palette.linkAndMentionBlue,
        fontWeight: attr.isBroadcast ? FontWeight.w700 : FontWeight.w500,
      );
    } else if (attr is SlackChannelAttribution) {
      style = style.copyWith(
        color: palette.linkAndMentionBlue,
        fontWeight: FontWeight.w500,
      );
    }
  }

  if (decorations.isNotEmpty) {
    style = style.copyWith(
      decoration: TextDecoration.combine(decorations),
      decorationColor: style.color ?? palette.primaryInk,
    );
  }

  return style;
}
