import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Callback invoked when the user clicks an interactive inline Smart Chip.
typedef OnSmartChipTap = void Function(
  DocsSmartChipPlaceholder chip,
  Offset globalPosition,
);

/// Builds the Google Docs stylesheet matching `design_tokens.json` (`S01`–`S16`).
Stylesheet createDocsStylesheet({
  required String? activeCommentThreadId,
  required Set<String> hiddenNodeIds,
  required OnSmartChipTap onSmartChipTap,
  required bool showNonPrintingCharacters,
  bool isPageless = false,
}) {
  return defaultStylesheet.copyWith(
    inlineTextStyler: (attributions, existingStyle) => _docsInlineTextStyler(
      attributions,
      existingStyle,
      activeCommentThreadId: activeCommentThreadId,
    ),
    inlineWidgetBuilders: [
      (context, textStyle, placeholder) => buildDocsSmartChipWidget(
            context: context,
            textStyle: textStyle,
            placeholder: placeholder,
            onTap: onSmartChipTap,
          ),
      ...defaultInlineWidgetBuilderChain,
    ],
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          if (hiddenNodeIds.contains(docNode.id)) {
            return {
              Styles.padding: const CascadingPadding.all(0),
              Styles.opacity: 0.0,
            };
          }

          final leftIndent = (docNode.metadata[DocsNodeMetadata.leftIndentPx] as num?)?.toDouble() ?? 0.0;
          final rightIndent = (docNode.metadata[DocsNodeMetadata.rightIndentPx] as num?)?.toDouble() ?? 0.0;
          final lineSpacing =
              (docNode.metadata[DocsNodeMetadata.lineSpacing] as num?)?.toDouble() ?? DocsThemeData.defaultLineHeight;
          final spaceBeforePt = (docNode.metadata[DocsNodeMetadata.spaceBeforePt] as num?)?.toDouble();
          final spaceAfterPt = (docNode.metadata[DocsNodeMetadata.spaceAfterPt] as num?)?.toDouble();
          final blockType = docNode.metadata["blockType"];
          final isCollapsibleHeading = isPageless &&
              (blockType == header1Attribution ||
                  blockType == header2Attribution ||
                  blockType == header3Attribution ||
                  blockType == header4Attribution ||
                  blockType == header5Attribution ||
                  blockType == header6Attribution);
          final pagelessGutterOffset = isPageless && !isCollapsibleHeading ? 26.0 : 0.0;

          return {
            Styles.maxWidth: double.infinity,
            Styles.padding: CascadingPadding.only(
              left: leftIndent + pagelessGutterOffset,
              right: rightIndent,
              top: spaceBeforePt != null ? DocsThemeData.ptToPx(spaceBeforePt) : 0,
              bottom: spaceAfterPt != null ? DocsThemeData.ptToPx(spaceAfterPt) : 6,
            ),
            Styles.textStyle: TextStyle(
              fontFamily: DocsThemeData.defaultDocumentFontFamily,
              fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
              fontSize: DocsThemeData.normalFontSize,
              fontWeight: FontWeight.w400,
              color: DocsThemeData.bodyTextPrimary,
              height: lineSpacing,
            ),
          };
        },
      ),
      StyleRule(
        const BlockSelector("docs_title"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 0, bottom: 4),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.titleFontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.bodyTextPrimary,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("docs_subtitle"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 0, bottom: 20),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.subtitleFontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.subtitleInk,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header1"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 22, bottom: 8),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.h1FontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.bodyTextPrimary,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header2"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 20, bottom: 8),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.h2FontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.bodyTextPrimary,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header3"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 18, bottom: 6),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.h3FontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.heading3Ink,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header4"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 16, bottom: 5),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.h4FontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.subtitleInk,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header5"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 14, bottom: 5),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.h5FontSize,
            fontWeight: FontWeight.w400,
            color: DocsThemeData.subtitleInk,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("header6"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 14, bottom: 5),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.h6FontSize,
            fontWeight: FontWeight.w400,
            fontStyle: FontStyle.italic,
            color: DocsThemeData.subtitleInk,
            height: 1.15,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("blockquote"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(left: 20, top: 8, bottom: 8),
          Styles.textStyle: const TextStyle(
            fontFamily: DocsThemeData.defaultDocumentFontFamily,
            fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
            fontSize: DocsThemeData.normalFontSize,
            color: DocsThemeData.subtitleInk,
            height: 1.3,
          ),
        },
      ),
      StyleRule(
        const BlockSelector("listItem"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 2, bottom: 3),
        },
      ),
      StyleRule(
        const BlockSelector("task"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.only(top: 3, bottom: 3),
        },
      ),
      StyleRule(
        const BlockSelector("horizontalRule"),
        (doc, docNode) => {
          Styles.padding: const CascadingPadding.symmetric(vertical: 12),
        },
      ),
      StyleRule(
        BlockSelector.all,
        (doc, docNode) {
          if (!hiddenNodeIds.contains(docNode.id)) {
            return const <String, dynamic>{};
          }
          return const {
            Styles.padding: CascadingPadding.all(0),
            Styles.opacity: 0.0,
          };
        },
      ),
    ],
  );
}

TextStyle _docsInlineTextStyler(
  Set<Attribution> attributions,
  TextStyle existingStyle, {
  required String? activeCommentThreadId,
}) {
  var style = existingStyle;
  final decorations = <TextDecoration>[];
  if (style.decoration != null && style.decoration != TextDecoration.none) {
    decorations.add(style.decoration!);
  }

  for (final attribution in attributions) {
    if (attribution == boldAttribution) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    } else if (attribution == italicsAttribution) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    } else if (attribution == underlineAttribution) {
      decorations.add(TextDecoration.underline);
    } else if (attribution == strikethroughAttribution) {
      decorations.add(TextDecoration.lineThrough);
    } else if (attribution == superscriptAttribution) {
      style = style.copyWith(
        fontSize: (style.fontSize ?? DocsThemeData.normalFontSize) * 0.72,
        fontFeatures: const [FontFeature.superscripts()],
      );
    } else if (attribution == subscriptAttribution) {
      style = style.copyWith(
        fontSize: (style.fontSize ?? DocsThemeData.normalFontSize) * 0.72,
        fontFeatures: const [FontFeature.subscripts()],
      );
    } else if (attribution is FontFamilyAttribution) {
      style = style.copyWith(
        fontFamily: attribution.fontFamily,
        fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
      );
    } else if (attribution is FontSizeAttribution) {
      style = style.copyWith(fontSize: attribution.fontSize);
    } else if (attribution is ColorAttribution) {
      style = style.copyWith(color: attribution.color);
    } else if (attribution is BackgroundColorAttribution) {
      style = style.copyWith(backgroundColor: attribution.color);
    } else if (attribution is LinkAttribution) {
      style = style.copyWith(
        color: DocsThemeData.linkBlue,
        decorationColor: DocsThemeData.linkBlue,
      );
      decorations.add(TextDecoration.underline);
    } else if (attribution == docsInlineCodeAttribution) {
      style = style.copyWith(
        fontFamily: DocsThemeData.monoFontFamily,
        fontFamilyFallback: DocsThemeData.monoFontFallback,
        color: DocsThemeData.inlineCodeGreen,
        fontSize: (style.fontSize ?? DocsThemeData.normalFontSize) * 0.92,
      );
    } else if (attribution is DocsCommentAttribution) {
      final isActive = attribution.threadId == activeCommentThreadId;
      style = style.copyWith(
        backgroundColor: isActive ? DocsThemeData.commentHighlightActive : DocsThemeData.commentHighlightInactive,
      );
    } else if (attribution is DocsSuggestedInsertionAttribution) {
      style = style.copyWith(
        color: DocsThemeData.suggestingGreen,
        fontWeight: style.fontWeight ?? FontWeight.w500,
      );
    } else if (attribution is DocsSuggestedDeletionAttribution) {
      style = style.copyWith(
        color: DocsThemeData.suggestingGreen,
        decorationColor: DocsThemeData.suggestingGreen,
      );
      decorations.add(TextDecoration.lineThrough);
    }
  }

  if (decorations.isNotEmpty) {
    style = style.copyWith(decoration: TextDecoration.combine(decorations));
  }
  return style;
}

/// Renders any [DocsSmartChipPlaceholder] as a crisp interactive inline pill widget (`S03`, `S09`, `S12`, `C02`).
Widget? buildDocsSmartChipWidget({
  required BuildContext context,
  required TextStyle textStyle,
  required Object placeholder,
  required OnSmartChipTap onTap,
}) {
  if (placeholder is! DocsSmartChipPlaceholder) {
    return null;
  }

  final fontSize = (textStyle.fontSize ?? DocsThemeData.normalFontSize).clamp(11.0, 22.0);

  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapUp: (details) => onTap(placeholder, details.globalPosition),
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: _buildChipBody(placeholder, fontSize),
    ),
  );
}

Widget _buildChipBody(DocsSmartChipPlaceholder chip, double fontSize) {
  switch (chip) {
    case PeopleChipPlaceholder():
      return Tooltip(
        waitDuration: const Duration(milliseconds: 900),
        exitDuration: Duration.zero,
        message: "${chip.name}\n${chip.email} • ${chip.role}",
        child: Container(
          key: Key("docs_chip_${chip.id}"),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
          decoration: BoxDecoration(
            color: DocsThemeData.smartChipPillBg,
            borderRadius: BorderRadius.circular(DocsThemeData.smartChipRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 15,
                height: 15,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: chip.avatarColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  chip.initials,
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  chip.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DocsThemeData.uiTextStyle(
                    fontSize: fontSize * 0.9,
                    color: DocsThemeData.chromeTitleInk,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

    case DateChipPlaceholder():
      return Container(
        key: Key("docs_chip_${chip.id}"),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
        decoration: BoxDecoration(
          color: DocsThemeData.smartChipPillBg,
          borderRadius: BorderRadius.circular(DocsThemeData.smartChipRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_outlined, size: fontSize * 0.84, color: DocsThemeData.chromeMutedInk),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                chip.formatted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DocsThemeData.uiTextStyle(
                  fontSize: fontSize * 0.9,
                  fontWeight: FontWeight.w500,
                  color: DocsThemeData.chromeTitleInk,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      );

    case DropdownChipPlaceholder():
      final opt = chip.selectedOption;
      return Container(
        key: Key("docs_chip_${chip.id}"),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.fromLTRB(8, 1.5, 4, 1.5),
        decoration: BoxDecoration(
          color: opt.background,
          borderRadius: BorderRadius.circular(DocsThemeData.dropdownChipRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                opt.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DocsThemeData.uiTextStyle(
                  fontSize: fontSize * 0.88,
                  fontWeight: FontWeight.w500,
                  color: opt.ink,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: fontSize * 1.08, color: opt.ink),
          ],
        ),
      );

    case FileChipPlaceholder():
      final (icon, iconColor) = switch (chip.kind) {
        FileChipKind.doc => (Icons.description, DocsThemeData.docsBrandBlue),
        FileChipKind.sheet => (Icons.grid_on, const Color(0xFF0F9D58)),
        FileChipKind.slide => (Icons.slideshow, const Color(0xFFF4B400)),
        FileChipKind.pdf => (Icons.picture_as_pdf, const Color(0xFFEA4335)),
        FileChipKind.figma => (Icons.design_services, const Color(0xFFA259FF)),
        FileChipKind.jira => (Icons.bug_report, const Color(0xFF2684FF)),
        FileChipKind.confluence => (Icons.hub, const Color(0xFF0052CC)),
      };
      return Tooltip(
        waitDuration: const Duration(milliseconds: 900),
        exitDuration: Duration.zero,
        message: "${chip.title}\n${chip.url}",
        child: Container(
          key: Key("docs_chip_${chip.id}"),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
          decoration: BoxDecoration(
            color: DocsThemeData.smartChipPillBg,
            borderRadius: BorderRadius.circular(DocsThemeData.smartChipRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: fontSize * 0.92, color: iconColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  chip.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DocsThemeData.uiTextStyle(
                    fontSize: fontSize * 0.9,
                    color: DocsThemeData.chromeTitleInk,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

    case VotingChipPlaceholder():
      final voteInk = chip.votedByMe ? DocsThemeData.primaryBlue : DocsThemeData.chromeTitleInk;
      final Widget voteGlyph = switch (chip.emoji) {
        "👍" => Icon(
            chip.votedByMe ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
            size: fontSize * 0.88,
            color: chip.votedByMe ? DocsThemeData.primaryBlue : DocsThemeData.chromeMutedInk,
          ),
        "❤️" => Icon(
            chip.votedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: fontSize * 0.88,
            color: const Color(0xFFD93025),
          ),
        "⭐" => Icon(
            chip.votedByMe ? Icons.star_rounded : Icons.star_outline_rounded,
            size: fontSize * 0.92,
            color: const Color(0xFFF9AB00),
          ),
        _ => Text(chip.emoji, style: TextStyle(fontSize: fontSize * 0.88, height: 1.15)),
      };
      return Container(
        key: Key("docs_chip_${chip.id}"),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.5),
        decoration: BoxDecoration(
          color: chip.votedByMe ? DocsThemeData.activeTabPillFill : DocsThemeData.smartChipPillBg,
          borderRadius: BorderRadius.circular(DocsThemeData.smartChipRadius),
          border: Border.all(
            color: chip.votedByMe ? DocsThemeData.primaryBlue.withValues(alpha: 0.7) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            voteGlyph,
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                "${chip.count}",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DocsThemeData.uiTextStyle(
                  fontSize: fontSize * 0.88,
                  fontWeight: FontWeight.w600,
                  color: voteInk,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      );

    case SlotPlaceholderChip():
      final icon = switch (chip.slotKind) {
        "person" => Icons.person_outline,
        "file" => Icons.insert_drive_file_outlined,
        "date" => Icons.calendar_today_outlined,
        _ => Icons.arrow_drop_down_circle_outlined,
      };
      return Container(
        key: Key("docs_chip_${chip.id}"),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
        decoration: BoxDecoration(
          color: DocsThemeData.smartChipPillBg,
          borderRadius: BorderRadius.circular(DocsThemeData.smartChipRadius),
          border: Border.all(color: const Color(0xFFBDC1C6), width: 0.75),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: fontSize * 0.86, color: DocsThemeData.chromeMutedInk),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                chip.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DocsThemeData.uiTextStyle(
                  fontSize: fontSize * 0.88,
                  color: DocsThemeData.chromeMutedInk,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      );

    case FootnoteRefPlaceholder():
      return Tooltip(
        message: "Footnote ${chip.number}: ${chip.footnoteText}",
        child: Transform.translate(
          offset: const Offset(0, -4),
          child: Container(
            key: Key("docs_chip_${chip.id}"),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              "${chip.number}",
              style: DocsThemeData.uiTextStyle(
                fontSize: fontSize * 0.72,
                fontWeight: FontWeight.w600,
                color: DocsThemeData.linkBlue,
                height: 1.0,
              ),
            ),
          ),
        ),
      );
  }
}
