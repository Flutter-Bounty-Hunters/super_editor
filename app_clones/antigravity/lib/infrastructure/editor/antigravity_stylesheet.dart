import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/infrastructure/editor/antigravity_attributions.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Renders borderless inline `@`-mention and `/` slash-command tokens inside the
/// `SuperEditor` composer text flow (`S03`, `S07`, `S21`).
Widget? antigravityComposerInlineWidgetBuilder(
  BuildContext context,
  TextStyle textStyle,
  Object placeholder,
) {
  if (placeholder is SlashCommandTokenPlaceholder) {
    return Padding(
      padding: const EdgeInsets.only(right: 2.5),
      child: AntigravityInlineTokenWidget(
        key: Key("antigravity_inline_token_${placeholder.id}"),
        label: placeholder.name,
        isCommand: true,
        fontSize: textStyle.fontSize ?? AntigravityTypography.composerFontSize,
        iconSize: 14.5,
      ),
    );
  }
  if (placeholder is MentionTokenPlaceholder) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: AntigravityInlineTokenWidget(
        key: Key("antigravity_inline_token_${placeholder.id}"),
        label: placeholder.label,
        isCommand: false,
        isFolder: placeholder.kind == MentionItemKind.folder,
        isRule: placeholder.kind == MentionItemKind.rule,
        isPlugin: placeholder.kind == MentionItemKind.plugin,
        isConversation: placeholder.kind == MentionItemKind.conversation,
        fontSize: textStyle.fontSize ?? AntigravityTypography.composerFontSize,
        iconSize: 13.5,
      ),
    );
  }
  return null;
}

/// Builds the [Stylesheet] for Antigravity's `SuperEditor` surfaces (Artifact viewer/editor
/// and Prompt Composer).
Stylesheet buildAntigravityEditorStylesheet({
  required bool isComposer,
}) {
  return Stylesheet(
    inlineTextStyler: (Set<Attribution> attributions, TextStyle baseStyle) {
      return antigravityInlineTextStyler(
        attributions: attributions,
        baseStyle: baseStyle,
      );
    },
    inlineWidgetBuilders: isComposer
        ? [
            antigravityComposerInlineWidgetBuilder,
            ...defaultInlineWidgetBuilderChain,
          ]
        : defaultInlineWidgetBuilderChain,
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) => {
          Styles.maxWidth: isComposer ? double.infinity : AntigravityLayout.artifactColumnMaxWidth,
          Styles.padding: isComposer
              ? const CascadingPadding.only(top: 1, bottom: 1)
              : const CascadingPadding.only(top: 5, bottom: 5),
          Styles.textStyle: TextStyle(
            fontFamily: AntigravityTypography.sansFamily,
            fontSize: isComposer
                ? AntigravityTypography.composerFontSize
                : AntigravityTypography.baseBodySize,
            height: AntigravityTypography.bodyLineHeight,
            color: AntigravityColors.textBody,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header1"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 8, bottom: 12),
          Styles.textStyle: const TextStyle(
            fontFamily: AntigravityTypography.sansFamily,
            fontSize: AntigravityTypography.artifactH1Size,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            height: 1.32,
            color: AntigravityColors.textPrimary,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header2"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 16, bottom: 8),
          Styles.textStyle: const TextStyle(
            fontFamily: AntigravityTypography.sansFamily,
            fontSize: AntigravityTypography.artifactH2Size,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            height: 1.35,
            color: AntigravityColors.textPrimary,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header3"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 12, bottom: 6),
          Styles.textStyle: const TextStyle(
            fontFamily: AntigravityTypography.sansFamily,
            fontSize: AntigravityTypography.artifactH3Size,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: AntigravityColors.textPrimary,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("code"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 8, bottom: 8),
          Styles.textStyle: const TextStyle(
            fontFamily: AntigravityTypography.monoFamily,
            fontSize: AntigravityTypography.codeFontSize,
            height: 1.5,
            color: AntigravityColors.textBody,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("blockquote"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 6, bottom: 6),
          Styles.textStyle: const TextStyle(
            fontFamily: AntigravityTypography.sansFamily,
            fontSize: AntigravityTypography.baseBodySize,
            height: AntigravityTypography.bodyLineHeight,
            color: AntigravityColors.textSecondary,
          ),
        },
      ),
    ],
  );
}

TextStyle antigravityInlineTextStyler({
  required Set<Attribution> attributions,
  required TextStyle baseStyle,
}) {
  var style = baseStyle;

  if (attributions.contains(boldAttribution)) {
    style = style.copyWith(
      fontWeight: FontWeight.w600,
      color: AntigravityColors.textPrimary,
    );
  }
  if (attributions.contains(italicsAttribution)) {
    style = style.copyWith(fontStyle: FontStyle.italic);
  }
  if (attributions.contains(strikethroughAttribution)) {
    style = style.copyWith(
      decoration: TextDecoration.lineThrough,
      color: AntigravityColors.textMuted,
    );
  }
  if (attributions.contains(codeAttribution)) {
    final baseSize = style.fontSize ?? AntigravityTypography.baseBodySize;
    style = style.copyWith(
      fontFamily: AntigravityTypography.monoFamily,
      fontSize: baseSize >= 20 ? baseSize * 0.86 : AntigravityTypography.codeFontSize,
      color: AntigravityColors.inlineCode,
      backgroundColor: AntigravityColors.codeBlockBg,
    );
  }

  for (final attribution in attributions) {
    if (attribution is LinkAttribution) {
      style = style.copyWith(
        color: AntigravityColors.linkBlue,
        decoration: TextDecoration.none,
      );
    } else if (attribution is FileReferenceAttribution) {
      style = style.copyWith(
        fontWeight: FontWeight.w600,
        color: AntigravityColors.textPrimary,
      );
    } else if (attribution is ComposerMentionAttribution) {
      style = style.copyWith(
        fontWeight: FontWeight.w600,
        color: AntigravityColors.inlineCode,
        backgroundColor: const Color(0xFF1B2436),
      );
    } else if (attribution is InlineCommentHighlightAttribution) {
      style = style.copyWith(
        backgroundColor: const Color(0xFF132646),
        decoration: TextDecoration.underline,
        decorationColor: const Color(0xFF335CA8),
        decorationThickness: 1.0,
      );
    }
  }

  if (attributions.contains(findMatchAttribution)) {
    style = style.copyWith(
      backgroundColor: const Color(0xFF4A3D12),
      color: AntigravityColors.textPrimary,
    );
  }
  if (attributions.contains(activeFindMatchAttribution)) {
    style = style.copyWith(
      backgroundColor: AntigravityColors.primaryBlue,
      color: AntigravityColors.textPrimary,
    );
  }

  return style;
}
