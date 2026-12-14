import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";

/// Medium's iconic dark charcoal floating selection toolbar (`S01`, `S03`, `S04`, `S05`, `C03`).
///
/// Key fidelity rules:
/// - Vertical gradient `#30302E -> #2A2A29 -> #272726`, `44px` height, `5px` radius, centered downward caret.
/// - `B` and `i` render disabled (`#616160`) when selecting Headings or Pull Quotes (`S03`, `C03`).
/// - Active buttons highlight in `#B5E5A4` (`theme.toolbarActiveGreen`).
/// - Contextual Drop Cap icon appears ONLY when selection begins at char 0 of a normal body paragraph (`S04`, `S05`).
/// - Link (`⌘+K`) transforms the pill inline into `"Paste or type a link..."`.
class MediumFloatingSelectionToolbar extends StatefulWidget {
  const MediumFloatingSelectionToolbar({
    super.key,
    required this.theme,
    required this.role,
    required this.isBold,
    required this.isItalic,
    required this.hasLink,
    required this.existingLinkUrl,
    required this.isHeader,
    required this.isSubheader,
    required this.isQuote,
    required this.showDropCap,
    required this.isDropCapActive,
    required this.hasPrivateNote,
    required this.linkInputMode,
    required this.onToggleBold,
    required this.onToggleItalic,
    required this.onEnterLinkMode,
    required this.onSubmitLink,
    required this.onRemoveLink,
    required this.onCancelLinkMode,
    required this.onToggleHeader,
    required this.onToggleSubheader,
    required this.onCycleQuote,
    required this.onToggleDropCap,
    required this.onOpenPrivateNote,
  });

  final MediumThemeData theme;
  final MediumPositionalRole role;
  final bool isBold;
  final bool isItalic;
  final bool hasLink;
  final String? existingLinkUrl;
  final bool isHeader;
  final bool isSubheader;
  final bool isQuote;
  final bool showDropCap;
  final bool isDropCapActive;
  final bool hasPrivateNote;
  final bool linkInputMode;

  final VoidCallback onToggleBold;
  final VoidCallback onToggleItalic;
  final VoidCallback onEnterLinkMode;
  final ValueChanged<String> onSubmitLink;
  final VoidCallback onRemoveLink;
  final VoidCallback onCancelLinkMode;
  final VoidCallback onToggleHeader;
  final VoidCallback onToggleSubheader;
  final VoidCallback onCycleQuote;
  final VoidCallback onToggleDropCap;
  final VoidCallback onOpenPrivateNote;

  @override
  State<MediumFloatingSelectionToolbar> createState() => _MediumFloatingSelectionToolbarState();
}

class _MediumFloatingSelectionToolbarState extends State<MediumFloatingSelectionToolbar> {
  late TextEditingController _linkController;
  final _linkFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _linkController = TextEditingController(text: widget.existingLinkUrl ?? "");
    if (widget.linkInputMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _linkFocusNode.requestFocus());
    }
  }

  @override
  void didUpdateWidget(covariant MediumFloatingSelectionToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.linkInputMode && !oldWidget.linkInputMode) {
      _linkController.text = widget.existingLinkUrl ?? "";
      WidgetsBinding.instance.addPostFrameCallback((_) => _linkFocusNode.requestFocus());
    }
  }

  @override
  void dispose() {
    _linkController.dispose();
    _linkFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final allowBoldItalic = MediumDocumentSemantics.allowsBoldAndItalic(widget.role);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: DecoratedBox(
            key: const Key("medium_floating_toolbar"),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.floatingToolbarTop,
                  theme.floatingToolbarMid,
                  theme.floatingToolbarBottom,
                ],
              ),
              borderRadius: BorderRadius.circular(MediumThemeData.floatingToolbarRadius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: SizedBox(
              height: MediumThemeData.floatingToolbarHeight,
              child: widget.linkInputMode ? _buildLinkInput(theme) : _buildButtons(theme, allowBoldItalic),
            ),
          ),
        ),
        CustomPaint(
          size: const Size(14, MediumThemeData.floatingToolbarCaretSize),
          painter: _DownwardCaretPainter(color: theme.floatingToolbarBottom),
        ),
      ],
    );
  }

  Widget _buildButtons(MediumThemeData theme, bool allowBoldItalic) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolbarGlyphButton(
            key: const Key("medium_tb_bold"),
            tooltip: allowBoldItalic ? "Bold (⌘B)" : "Bold is not available on headings or pull quotes",
            enabled: allowBoldItalic,
            active: allowBoldItalic && widget.isBold,
            theme: theme,
            onTap: allowBoldItalic ? widget.onToggleBold : null,
            child: Text(
              "B",
              style: TextStyle(
                fontFamily: MediumThemeData.sansFontFamily,
                fontFamilyFallback: MediumThemeData.sansFontFallback,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.0,
                color: _iconColor(theme, enabled: allowBoldItalic, active: allowBoldItalic && widget.isBold),
              ),
            ),
          ),
          _ToolbarGlyphButton(
            key: const Key("medium_tb_italic"),
            tooltip: allowBoldItalic ? "Italic (⌘I)" : "Italic is not available on headings or pull quotes",
            enabled: allowBoldItalic,
            active: allowBoldItalic && widget.isItalic,
            theme: theme,
            onTap: allowBoldItalic ? widget.onToggleItalic : null,
            child: Text(
              "i",
              style: TextStyle(
                fontFamily: MediumThemeData.serifFontFamily,
                fontFamilyFallback: MediumThemeData.serifFontFallback,
                fontSize: 19,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                height: 1.0,
                color: _iconColor(theme, enabled: allowBoldItalic, active: allowBoldItalic && widget.isItalic),
              ),
            ),
          ),
          _ToolbarGlyphButton(
            key: const Key("medium_tb_link"),
            tooltip: widget.hasLink ? "Edit or remove link (⌘K)" : "Add link (⌘K)",
            enabled: true,
            active: widget.hasLink,
            theme: theme,
            onTap: widget.hasLink ? widget.onRemoveLink : widget.onEnterLinkMode,
            child: Icon(
              Icons.link_rounded,
              size: 19,
              color: _iconColor(theme, enabled: true, active: widget.hasLink),
            ),
          ),
          _divider(theme),
          _ToolbarGlyphButton(
            key: const Key("medium_tb_header"),
            tooltip: "Title / Header (⌘⌥1)",
            enabled: true,
            active: widget.isHeader,
            theme: theme,
            onTap: widget.onToggleHeader,
            child: Text(
              "T",
              style: TextStyle(
                fontFamily: MediumThemeData.serifFontFamily,
                fontFamilyFallback: MediumThemeData.serifFontFallback,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: _iconColor(theme, enabled: true, active: widget.isHeader),
              ),
            ),
          ),
          _ToolbarGlyphButton(
            key: const Key("medium_tb_subheader"),
            tooltip: "Subtitle / Subheader (⌘⌥2)",
            enabled: true,
            active: widget.isSubheader,
            theme: theme,
            onTap: widget.onToggleSubheader,
            child: Text(
              "T",
              style: TextStyle(
                fontFamily: MediumThemeData.serifFontFamily,
                fontFamilyFallback: MediumThemeData.serifFontFallback,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: _iconColor(theme, enabled: true, active: widget.isSubheader),
              ),
            ),
          ),
          _ToolbarGlyphButton(
            key: const Key("medium_tb_quote"),
            tooltip: "Quote / Pull quote (⌘⌥5)",
            enabled: true,
            active: widget.isQuote,
            theme: theme,
            onTap: widget.onCycleQuote,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                "“",
                style: TextStyle(
                  fontFamily: MediumThemeData.serifFontFamily,
                  fontFamilyFallback: MediumThemeData.serifFontFallback,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 0.72,
                  color: _iconColor(theme, enabled: true, active: widget.isQuote),
                ),
              ),
            ),
          ),
          if (widget.showDropCap)
            _ToolbarGlyphButton(
              key: const Key("medium_tb_dropcap"),
              tooltip: "Drop cap",
              enabled: true,
              active: widget.isDropCapActive,
              theme: theme,
              onTap: widget.onToggleDropCap,
              child: CustomPaint(
                size: const Size(18, 16),
                painter: _DropCapGlyphPainter(
                  color: _iconColor(theme, enabled: true, active: widget.isDropCapActive),
                ),
              ),
            ),
          _divider(theme),
          _ToolbarGlyphButton(
            key: const Key("medium_tb_private_note"),
            tooltip: "Private note",
            enabled: true,
            active: widget.hasPrivateNote,
            theme: theme,
            onTap: widget.onOpenPrivateNote,
            child: CustomPaint(
              size: const Size(18, 17),
              painter: _PrivateNoteBubblePainter(
                bubbleColor: _iconColor(theme, enabled: true, active: widget.hasPrivateNote),
                lockColor: theme.floatingToolbarMid,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkInput(MediumThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 240,
            child: TextField(
              key: const Key("medium_tb_link_input"),
              controller: _linkController,
              focusNode: _linkFocusNode,
              onSubmitted: widget.onSubmitLink,
              style: const TextStyle(
                fontFamily: MediumThemeData.sansFontFamily,
                fontFamilyFallback: MediumThemeData.sansFontFallback,
                fontSize: 13.5,
                color: Colors.white,
              ),
              cursorColor: theme.toolbarActiveGreen,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: "Paste or type a link...",
                hintStyle: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13.5,
                  color: Color(0xFF9E9E9C),
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          InkWell(
            key: const Key("medium_tb_link_close"),
            onTap: widget.onCancelLinkMode,
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 17, color: Color(0xFFBDBDBA)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(MediumThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SizedBox(
        width: 1,
        height: 22,
        child: ColoredBox(color: theme.toolbarDivider),
      ),
    );
  }

  Color _iconColor(MediumThemeData theme, {required bool enabled, required bool active}) {
    if (!enabled) {
      return theme.toolbarIconDisabled;
    }
    if (active) {
      return theme.toolbarActiveGreen;
    }
    return theme.toolbarIconEnabled;
  }
}

/// Dark charcoal floating image toolbar anchored above a selected image (`S08`):
/// Placement width controls (`Left-inset`, `Column-width`, `Outset`, `Full-bleed`) + `Alt text`.
class MediumFloatingImageToolbar extends StatelessWidget {
  const MediumFloatingImageToolbar({
    super.key,
    required this.theme,
    required this.placement,
    required this.hasAltText,
    required this.allowFullBleed,
    required this.onChangePlacement,
    required this.onOpenAltText,
  });

  final MediumThemeData theme;
  final MediumImagePlacement placement;
  final bool hasAltText;
  final bool allowFullBleed;
  final ValueChanged<MediumImagePlacement> onChangePlacement;
  final VoidCallback onOpenAltText;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: DecoratedBox(
            key: const Key("medium_image_toolbar"),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.floatingToolbarTop,
                  theme.floatingToolbarMid,
                  theme.floatingToolbarBottom,
                ],
              ),
              borderRadius: BorderRadius.circular(MediumThemeData.floatingToolbarRadius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: SizedBox(
              height: MediumThemeData.floatingToolbarHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _placementButton(
                      key: const Key("medium_img_left_inset"),
                      tooltip: "Left inset",
                      target: MediumImagePlacement.leftInset,
                    ),
                    _placementButton(
                      key: const Key("medium_img_column"),
                      tooltip: "Column width",
                      target: MediumImagePlacement.columnWidth,
                    ),
                    _placementButton(
                      key: const Key("medium_img_outset"),
                      tooltip: "Outset width",
                      target: MediumImagePlacement.outset,
                    ),
                    if (allowFullBleed)
                      _placementButton(
                        key: const Key("medium_img_full_bleed"),
                        tooltip: "Full screen width",
                        target: MediumImagePlacement.fullBleed,
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: SizedBox(width: 1, height: 22, child: ColoredBox(color: theme.toolbarDivider)),
                    ),
                    InkWell(
                      key: const Key("medium_img_alt_text"),
                      onTap: onOpenAltText,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Text(
                          "Alt text",
                          style: TextStyle(
                            fontFamily: MediumThemeData.sansFontFamily,
                            fontFamilyFallback: MediumThemeData.sansFontFallback,
                            fontSize: 14,
                            fontWeight: hasAltText ? FontWeight.w600 : FontWeight.w400,
                            color: hasAltText ? theme.toolbarActiveGreen : theme.toolbarIconEnabled,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        CustomPaint(
          size: const Size(14, MediumThemeData.floatingToolbarCaretSize),
          painter: _DownwardCaretPainter(color: theme.floatingToolbarBottom),
        ),
      ],
    );
  }

  Widget _placementButton({
    required Key key,
    required String tooltip,
    required MediumImagePlacement target,
  }) {
    final isActive = placement == target;
    final color = isActive ? theme.toolbarActiveGreen : theme.toolbarIconEnabled;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        onTap: () => onChangePlacement(target),
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 38,
          height: 36,
          child: Center(
            child: CustomPaint(
              size: const Size(22, 18),
              painter: _ImagePlacementGlyphPainter(placement: target, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarGlyphButton extends StatelessWidget {
  const _ToolbarGlyphButton({
    super.key,
    required this.tooltip,
    required this.enabled,
    required this.active,
    required this.theme,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final bool enabled;
  final bool active;
  final MediumThemeData theme;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 34,
          height: 36,
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _DownwardCaretPainter extends CustomPainter {
  const _DownwardCaretPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DownwardCaretPainter oldDelegate) => oldDelegate.color != color;
}

class _DropCapGlyphPainter extends CustomPainter {
  const _DropCapGlyphPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Stylized tall "A" on left + wrapped text lines
    final aPath = Path()
      ..moveTo(1.5, 11.5)
      ..lineTo(4.8, 2.5)
      ..lineTo(8.1, 11.5)
      ..moveTo(2.7, 8.6)
      ..lineTo(6.9, 8.6);

    canvas
      ..drawPath(aPath, paint)
      ..drawLine(const Offset(11, 4), const Offset(17, 4), paint)
      ..drawLine(const Offset(11, 8.5), const Offset(17, 8.5), paint)
      ..drawLine(const Offset(1.5, 14.5), const Offset(17, 14.5), paint);
  }

  @override
  bool shouldRepaint(covariant _DropCapGlyphPainter oldDelegate) => oldDelegate.color != color;
}

/// Filled speech bubble with centered padlock cutout matching Medium's Private Note icon (`S03`).
class _PrivateNoteBubblePainter extends CustomPainter {
  const _PrivateNoteBubblePainter({
    required this.bubbleColor,
    required this.lockColor,
  });

  final Color bubbleColor;
  final Color lockColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bubblePaint = Paint()
      ..color = bubbleColor
      ..style = PaintingStyle.fill;

    // Rounded speech bubble body + bottom-left tail
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0.5, 1.0, 17.0, 12.5),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(body, bubblePaint);

    final tail = Path()
      ..moveTo(4.0, 13.0)
      ..lineTo(4.0, 16.5)
      ..lineTo(8.5, 13.0)
      ..close();
    canvas.drawPath(tail, bubblePaint);

    // Centered padlock silhouette inside bubble
    final lockFill = Paint()
      ..color = lockColor
      ..style = PaintingStyle.fill;
    final lockStroke = Paint()
      ..color = lockColor
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    // Shackle arch
    canvas
      ..drawArc(
        const Rect.fromLTWH(7.0, 3.0, 4.0, 4.2),
        3.14159,
        3.14159,
        false,
        lockStroke,
      )
      // Lock body
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(6.0, 6.2, 6.0, 4.6),
          const Radius.circular(0.8),
        ),
        lockFill,
      );
  }

  @override
  bool shouldRepaint(covariant _PrivateNoteBubblePainter oldDelegate) =>
      oldDelegate.bubbleColor != bubbleColor || oldDelegate.lockColor != lockColor;
}

/// Solid-filled image placement icons matching Medium's dark image toolbar (`S08`).
class _ImagePlacementGlyphPainter extends CustomPainter {
  const _ImagePlacementGlyphPainter({required this.placement, required this.color});

  final MediumImagePlacement placement;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final barPaint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    switch (placement) {
      case MediumImagePlacement.leftInset:
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(2, 2.5, 9, 9), const Radius.circular(1)),
            fillPaint,
          )
          ..drawLine(const Offset(13.5, 4), const Offset(20, 4), barPaint)
          ..drawLine(const Offset(13.5, 7.5), const Offset(20, 7.5), barPaint)
          ..drawLine(const Offset(13.5, 11), const Offset(20, 11), barPaint)
          ..drawLine(const Offset(2, 15.5), const Offset(20, 15.5), barPaint);
      case MediumImagePlacement.columnWidth:
        canvas
          ..drawLine(const Offset(4.5, 2), const Offset(17.5, 2), barPaint)
          ..drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(4, 5, 14, 8), const Radius.circular(1)),
            fillPaint,
          )
          ..drawLine(const Offset(4.5, 16), const Offset(17.5, 16), barPaint);
      case MediumImagePlacement.outset:
        canvas
          ..drawLine(const Offset(5.5, 2), const Offset(16.5, 2), barPaint)
          ..drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(2, 5, 18, 8), const Radius.circular(1)),
            fillPaint,
          )
          ..drawLine(const Offset(5.5, 16), const Offset(16.5, 16), barPaint);
      case MediumImagePlacement.fullBleed:
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(1.5, 2, 19, 10.5), const Radius.circular(1)),
            fillPaint,
          )
          ..drawLine(const Offset(5.5, 16), const Offset(16.5, 16), barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ImagePlacementGlyphPainter oldDelegate) =>
      oldDelegate.placement != placement || oldDelegate.color != color;
}
