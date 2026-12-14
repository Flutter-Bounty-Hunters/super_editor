import "package:material_ui/material_ui.dart";
import "package:website/byline/byline_theme.dart";

/// Traditional architectural print-colophon brand mark for Byline.
///
/// Exact vector parity with `website/web/byline_favicon.svg`:
/// - Crisp solid ink colophon tile (`#191919`, `rx = 12` on a `64x64` grid)
/// - High-contrast newsprint cream (`#F7F4ED`) architectural "B" stem & bowls
/// - Signature editorial green (`#1A8917`) baseline byline rule
class BylineLogoMark extends StatelessWidget {
  const BylineLogoMark({
    super.key,
    this.size = 32,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BylineLogoPainter(),
      ),
    );
  }
}

/// Editorial wordmark pairing [BylineLogoMark] with Byline's serif masthead typography.
class BylineWordmark extends StatelessWidget {
  const BylineWordmark({
    super.key,
    this.iconSize = 30,
    this.fontSize = 26,
    this.textColor = BylineTheme.inkPure,
    this.showMark = true,
  });

  final double iconSize;
  final double fontSize;
  final Color textColor;
  final bool showMark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showMark) ...[
          BylineLogoMark(size: iconSize),
          SizedBox(width: iconSize * 0.34),
        ],
        Text(
          "Byline",
          style: BylineTheme.serifStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            height: 1.0,
            letterSpacing: -0.9,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

class _BylineLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;
    canvas
      ..save()
      ..scale(sx, sy);

    // Outer colophon tile
    final tileRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 60, 60),
      const Radius.circular(12),
    );
    canvas.drawRRect(tileRect, Paint()..color = BylineTheme.inkStrong);

    final creamPaint = Paint()..color = BylineTheme.canvas;

    // Vertical column stem
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 14, 8.5, 36),
        const Radius.circular(1.5),
      ),
      creamPaint,
    );

    // Architectural upper & lower "B" bowls
    final bowls = Path()
      ..moveTo(24.5, 14)
      ..lineTo(36.5, 14)
      ..cubicTo(43.2, 14, 47.5, 17.6, 47.5, 22.8)
      ..cubicTo(47.5, 26.8, 44.8, 29.6, 40.4, 30.8)
      ..cubicTo(45.8, 31.8, 49.0, 35.4, 49.0, 40.6)
      ..cubicTo(49.0, 46.4, 44.2, 50.0, 36.8, 50.0)
      ..lineTo(24.5, 50.0)
      ..lineTo(24.5, 42.2)
      ..lineTo(35.6, 42.2)
      ..cubicTo(38.9, 42.2, 40.6, 40.8, 40.6, 38.6)
      ..cubicTo(40.6, 36.3, 38.8, 34.9, 35.4, 34.9)
      ..lineTo(24.5, 34.9)
      ..lineTo(24.5, 27.6)
      ..lineTo(34.6, 27.6)
      ..cubicTo(37.8, 27.6, 39.4, 26.3, 39.4, 24.3)
      ..cubicTo(39.4, 22.2, 37.8, 21.1, 34.6, 21.1)
      ..lineTo(24.5, 21.1)
      ..close();
    canvas
      ..drawPath(bowls, creamPaint)
      // Signature editorial green byline baseline rule
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 53.5, 32, 3.5),
          const Radius.circular(1.75),
        ),
        Paint()..color = BylineTheme.accent,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _BylineLogoPainter oldDelegate) => false;
}
