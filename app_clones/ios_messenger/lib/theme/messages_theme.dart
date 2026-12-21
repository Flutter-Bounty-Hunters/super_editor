import "dart:math" as math;
import "dart:ui";

import "package:material_ui/material_ui.dart";

/// Pixel-sampled color tokens for Apple Messages (iOS 26 Liquid Glass),
/// sourced from `doc/clone_spec/design_tokens.json` (`S01`–`S14`).
@immutable
class MessagesPalette {
  /// Light Mode tokens sampled from `S01`, `S02`, `S04`, `S10`, `S12`.
  static const light = MessagesPalette(
    brightness: Brightness.light,
    canvasBackground: Color(0xFFFFFFFF),
    modalSheetBackground: Color(0xFFF2F2F7),
    composerGlassFill: Color(0xF5FFFFFF),
    headerGlassFill: Color(0xF2FFFFFF),
    glassBorder: Color(0x14000000),
    glassShadow: Color(0x14000000),
    incomingBubbleFill: Color(0xFFE9E9EA),
    incomingBubbleOnWallpaperFill: Color(0x8A34343E),
    outgoingIMessageTop: Color(0xFF44B5FB),
    outgoingIMessageBottom: Color(0xFF269FFC),
    outgoingGreenBubble: Color(0xFF4BDD70),
    sendButtonBlue: Color(0xFF0088FF),
    sendButtonGreen: Color(0xFF34C759),
    caretBlue: Color(0xFF0283F4),
    primaryText: Color(0xFF000000),
    onOutgoingBubbleText: Color(0xFFFFFFFF),
    secondaryText: Color(0xFF8E8E93),
    placeholderText: Color(0xFFAEAEB2),
    actionLinkBlue: Color(0xFF0088FF),
    formattingSheetBackground: Color(0xFFE5E6EA),
    formattingCardFill: Color(0xFFFFFFFF),
    formattingActiveChip: Color(0xFFD0D3D8),
    pollActiveFill: Color(0xFFFAA93B),
    pollInactiveFill: Color(0xFFFFF3DF),
    pollInactiveInk: Color(0xFFD9871C),
    sendLaterDashedBorder: Color(0xFF6BC5FB),
    sendLaterPillFill: Color(0xFFE6F4FF),
    separatorColor: Color(0xFFDCDCE0),
    replyConnectorColor: Color(0xFFD1D1D6),
    destructiveRed: Color(0xFFFF3B30),
  );

  /// Dark Mode tokens sampled from `S03`, `S04`, `S10`, `S12`.
  static const dark = MessagesPalette(
    brightness: Brightness.dark,
    canvasBackground: Color(0xFF000000),
    modalSheetBackground: Color(0xFF1C1C1E),
    composerGlassFill: Color(0xCC1A1A1C),
    headerGlassFill: Color(0xCC1C1C1E),
    glassBorder: Color(0xFF2C2C30),
    glassShadow: Color(0x40000000),
    incomingBubbleFill: Color(0xFF262629),
    incomingBubbleOnWallpaperFill: Color(0x8824242A),
    outgoingIMessageTop: Color(0xFF269FFC),
    outgoingIMessageBottom: Color(0xFF0088FF),
    outgoingGreenBubble: Color(0xFF34D85D),
    sendButtonBlue: Color(0xFF0088FF),
    sendButtonGreen: Color(0xFF30D158),
    caretBlue: Color(0xFF0892FA),
    primaryText: Color(0xFFFFFFFF),
    onOutgoingBubbleText: Color(0xFFFFFFFF),
    secondaryText: Color(0xFF8E8E93),
    placeholderText: Color(0xFF727273),
    actionLinkBlue: Color(0xFF0A84FF),
    formattingSheetBackground: Color(0xFF1B1B1D),
    formattingCardFill: Color(0xFF404041),
    formattingActiveChip: Color(0xFF56565A),
    pollActiveFill: Color(0xFFF5A63B),
    pollInactiveFill: Color(0xFF332717),
    pollInactiveInk: Color(0xFFFEBD61),
    sendLaterDashedBorder: Color(0xFF44B5FB),
    sendLaterPillFill: Color(0xFF13293D),
    separatorColor: Color(0xFF2C2C2E),
    replyConnectorColor: Color(0xFF3A3A3C),
    destructiveRed: Color(0xFFFF453A),
  );

  static MessagesPalette of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.dark ? dark : light;
  }

  const MessagesPalette({
    required this.brightness,
    required this.canvasBackground,
    required this.modalSheetBackground,
    required this.composerGlassFill,
    required this.headerGlassFill,
    required this.glassBorder,
    required this.glassShadow,
    required this.incomingBubbleFill,
    required this.incomingBubbleOnWallpaperFill,
    required this.outgoingIMessageTop,
    required this.outgoingIMessageBottom,
    required this.outgoingGreenBubble,
    required this.sendButtonBlue,
    required this.sendButtonGreen,
    required this.caretBlue,
    required this.primaryText,
    required this.onOutgoingBubbleText,
    required this.secondaryText,
    required this.placeholderText,
    required this.actionLinkBlue,
    required this.formattingSheetBackground,
    required this.formattingCardFill,
    required this.formattingActiveChip,
    required this.pollActiveFill,
    required this.pollInactiveFill,
    required this.pollInactiveInk,
    required this.sendLaterDashedBorder,
    required this.sendLaterPillFill,
    required this.separatorColor,
    required this.replyConnectorColor,
    required this.destructiveRed,
  });

  final Brightness brightness;
  final Color canvasBackground;
  final Color modalSheetBackground;
  final Color composerGlassFill;
  final Color headerGlassFill;
  final Color glassBorder;
  final Color glassShadow;
  final Color incomingBubbleFill;
  final Color incomingBubbleOnWallpaperFill;
  final Color outgoingIMessageTop;
  final Color outgoingIMessageBottom;
  final Color outgoingGreenBubble;
  final Color sendButtonBlue;
  final Color sendButtonGreen;
  final Color caretBlue;
  final Color primaryText;
  final Color onOutgoingBubbleText;
  final Color secondaryText;
  final Color placeholderText;
  final Color actionLinkBlue;
  final Color formattingSheetBackground;
  final Color formattingCardFill;
  final Color formattingActiveChip;
  final Color pollActiveFill;
  final Color pollInactiveFill;
  final Color pollInactiveInk;
  final Color sendLaterDashedBorder;
  final Color sendLaterPillFill;
  final Color separatorColor;
  final Color replyConnectorColor;
  final Color destructiveRed;

  bool get isDark => brightness == Brightness.dark;
}

/// Shared typography metrics matching `doc/clone_spec/design_tokens.json`.
abstract final class MessagesTypography {
  static const bodySize = 17.0;
  static const bodyLineHeight = 1.26;
  static const contactPillSize = 15.0;
  static const senderLabelSize = 12.0;
  static const timestampSize = 11.5;
  static const receiptSize = 11.5;
  static const standaloneEmojiSize = 46.0;
  static const inboxLargeTitleSize = 34.0;

  static const fontFallback = <String>[
    ".SF Pro Text",
    "SF Pro Text",
    "Roboto",
    "sans-serif",
    "Apple Color Emoji",
    "Noto Color Emoji",
  ];
}

/// iOS 26 synced conversation backgrounds (`S11`).
enum ConversationBackgroundStyle {
  none("None"),
  sunset("Sunset"),
  aurora("Aurora"),
  ocean("Water"),
  meadow("Sky"),
  midnight("Midnight");

  ConversationBackgroundStyle(this.label);
  final String label;

  bool get hasArtwork => this != ConversationBackgroundStyle.none;
}

/// Renders an authentic iOS 26 Liquid Glass pill/circle surface with
/// backdrop blur, translucent tinted fill, specular hairline rim, and soft elevation (`S01`–`S04`, `S11`).
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
    this.padding,
    this.width,
    this.height,
    this.minHeight,
    this.blurSigma = 20,
    this.tintColor,
    this.borderColor,
    this.hasWallpaper = false,
    this.allowOverflow = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final double? minHeight;
  final double blurSigma;
  final Color? tintColor;
  final Color? borderColor;
  final bool hasWallpaper;
  final bool allowOverflow;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final fill = tintColor ??
        (hasWallpaper
            ? (palette.isDark
                ? const Color(0x991C1C22)
                : const Color(0xCCFFFFFF))
            : palette.headerGlassFill);
    final rim = borderColor ??
        (hasWallpaper
            ? Colors.white.withValues(alpha: palette.isDark ? 0.22 : 0.72)
            : palette.glassBorder);
    final topHighlight = Color.alphaBlend(
      Colors.white.withValues(alpha: palette.isDark ? 0.08 : 0.35),
      fill,
    );

    final surfaceDecoration = BoxDecoration(
      borderRadius: borderRadius,
      border: Border.all(
        color: rim,
        width: 0.75,
      ),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topHighlight, fill],
      ),
    );

    return Container(
      width: width,
      height: height,
      constraints: minHeight != null ? BoxConstraints(minHeight: minHeight!) : null,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: palette.glassShadow,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: allowOverflow
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: borderRadius,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                      child: DecoratedBox(decoration: surfaceDecoration),
                    ),
                  ),
                ),
                Padding(
                  padding: padding ?? EdgeInsets.zero,
                  child: child,
                ),
              ],
            )
          : ClipRRect(
              borderRadius: borderRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: Container(
                  padding: padding,
                  decoration: surfaceDecoration,
                  child: child,
                ),
              ),
            ),
    );
  }
}

/// Full-bleed painted iOS 26 Conversation Background (`S11`).
class ConversationBackgroundLayer extends StatelessWidget {
  const ConversationBackgroundLayer({
    super.key,
    required this.style,
    this.animate = true,
  });

  final ConversationBackgroundStyle style;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final Widget surface = !style.hasArtwork
        ? ColoredBox(
            key: ValueKey("bg_${style.name}_${palette.isDark}"),
            color: palette.canvasBackground,
            child: const SizedBox.expand(),
          )
        : CustomPaint(
            key: ValueKey("bg_${style.name}_${palette.isDark}"),
            painter: _WallpaperMeshPainter(style: style, isDark: palette.isDark),
            child: const SizedBox.expand(),
          );

    if (!animate) {
      return surface;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: surface,
    );
  }
}

class _WallpaperMeshPainter extends CustomPainter {
  const _WallpaperMeshPainter({
    required this.style,
    required this.isDark,
  });

  final ConversationBackgroundStyle style;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = switch (style) {
      ConversationBackgroundStyle.sunset => const [
          Color(0xFFF6A5C0),
          Color(0xFFFFBC6B),
          Color(0xFFCBB8E8),
          Color(0xFFFFB25E),
        ],
      ConversationBackgroundStyle.aurora => const [
          Color(0xFF0E2A47),
          Color(0xFF1D6F7A),
          Color(0xFF47B39C),
          Color(0xFF282052),
        ],
      ConversationBackgroundStyle.ocean => const [
          Color(0xFF56B4E9),
          Color(0xFF2E86C1),
          Color(0xFF76D7EA),
          Color(0xFF1B4F72),
        ],
      ConversationBackgroundStyle.meadow => const [
          Color(0xFFA8E6CF),
          Color(0xFF81C7D4),
          Color(0xFFDCEDC1),
          Color(0xFF6BAED6),
        ],
      ConversationBackgroundStyle.midnight => const [
          Color(0xFF0F172A),
          Color(0xFF1E293B),
          Color(0xFF312E81),
          Color(0xFF090D16),
        ],
      ConversationBackgroundStyle.none => const [
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
        ],
    };

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors[0], colors[1], colors[2]],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Soft glowing organic orbs mimicking Apple's iOS 26 dynamic mesh wallpapers (S11).
    void drawOrb(Offset center, double radius, Color color, double opacity) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    final minDim = math.min(size.width, size.height);
    drawOrb(Offset(size.width * 0.85, size.height * 0.18), minDim * 0.85, colors[1], 0.72);
    drawOrb(Offset(size.width * 0.15, size.height * 0.45), minDim * 0.78, colors[2], 0.65);
    drawOrb(Offset(size.width * 0.25, size.height * 0.88), minDim * 0.80, colors[3], 0.78);
    drawOrb(Offset(size.width * 0.85, size.height * 0.72), minDim * 0.65, colors[0], 0.55);

    if (isDark) {
      canvas.drawRect(rect, Paint()..color = Colors.black.withValues(alpha: 0.26));
    }
  }

  @override
  bool shouldRepaint(covariant _WallpaperMeshPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.isDark != isDark;
}
