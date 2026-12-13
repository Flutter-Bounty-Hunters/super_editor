import "package:material_ui/material_ui.dart";
import "package:website/amber/amber_theme.dart";

/// Sculpted asymmetric Baltic amber resin-crystal brand mark.
///
/// Designed around traditional logo craft: a distinctive asymmetric silhouette
/// composed of four interlocking curved planes with smooth tonal gradients and
/// an internal warm resin glow that stays crisp from 16 px favicons up to
/// 240 px hero tiles. Shares exact `100x100` vector geometry with
/// `web/amber_favicon.svg`.
class AmberLogoMark extends StatelessWidget {
  const AmberLogoMark({
    super.key,
    this.size = 36,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _AmberBrandMarkPainter(),
      ),
    );
  }
}

/// Horizontal lockup pairing [AmberLogoMark] with the refined Amber wordmark.
class AmberWordmark extends StatelessWidget {
  const AmberWordmark({
    super.key,
    this.markSize = 32,
    this.fontSize = 21,
    this.textColor = AmberTheme.headingInk,
  });

  final double markSize;
  final double fontSize;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AmberLogoMark(size: markSize),
        SizedBox(width: markSize * 0.14),
        Text(
          "Amber",
          style: TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.55,
            color: textColor,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

class _AmberBrandMarkPainter extends CustomPainter {
  const _AmberBrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100.0;
    final sy = size.height / 100.0;
    const bounds = Rect.fromLTWH(0, 0, 100, 100);

    canvas
      ..save()
      ..scale(sx, sy);

    // Outer sculpted Baltic amber silhouette (asymmetric, poised, optically centered
    // across x=17.5..82.5, y=6..94 inside the 100x100 canvas).
    final silhouette = Path()
      ..moveTo(53, 6)
      ..cubicTo(37, 18, 20, 38, 18, 59)
      ..cubicTo(16.5, 75, 30, 89, 48, 94)
      ..cubicTo(68, 88, 83.5, 73, 82, 55)
      ..cubicTo(81, 44, 79.5, 36, 77, 30)
      ..cubicTo(71, 18, 62, 11, 53, 6)
      ..close();

    // Clip all internal planes strictly to the outer silhouette for razor-clean edges,
    // and paint a base deep amber undercoat to eliminate sub-pixel anti-aliasing seams.
    canvas
      ..save()
      ..clipPath(silhouette)
      ..drawPath(
        silhouette,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF59E0B),
              Color(0xFFC2550A),
              Color(0xFF6B2204),
            ],
          ).createShader(bounds),
      );

    // Internal sculptural seams meet at two staggered T-junctions along a single
    // C1-continuous S-spine: A(53,6) -> U(54,35) -> D(43,54) -> B(48,94).
    // Two harmonized diagonal creases branch off U -> R_sh(77,30) and D -> L(18,59),
    // eliminating any naive 4-way crosshair while preserving 4 clean, legible planes.

    // 1. Upper-left sunlit crown (sweeping luminous champagne-gold to honey amber).
    final upperLeftCrown = Path()
      ..moveTo(53, 6)
      ..cubicTo(37, 18, 20, 38, 18, 59)
      ..cubicTo(27, 57, 35, 55.5, 43, 54)
      ..cubicTo(46, 48, 52, 44, 54, 35)
      ..cubicTo(56, 26, 55.5, 15, 53, 6)
      ..close();

    canvas.drawPath(
      upperLeftCrown,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.15, -0.92),
          end: Alignment(-0.48, 0.32),
          colors: [
            Color(0xFFFEF3C7),
            Color(0xFFFBBF24),
            Color(0xFFE5820B),
          ],
          stops: [0.0, 0.46, 1.0],
        ).createShader(bounds),
    );

    // 2. Upper-right sculpted shoulder (warm burnished ochre catching oblique light).
    final upperRightShoulder = Path()
      ..moveTo(53, 6)
      ..cubicTo(55.5, 15, 56, 26, 54, 35)
      ..cubicTo(62, 33.5, 70, 31.8, 77, 30)
      ..cubicTo(71, 18, 62, 11, 53, 6)
      ..close();

    canvas.drawPath(
      upperRightShoulder,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(0.08, -0.88),
          end: Alignment(0.68, -0.18),
          colors: [
            Color(0xFFEB8A0A),
            Color(0xFFC85D07),
            Color(0xFF9C3D06),
          ],
          stops: [0.0, 0.54, 1.0],
        ).createShader(bounds),
    );

    // 3. Lower-left deep cognac shadow fold (grounds the mark with rich value depth).
    final lowerLeftFold = Path()
      ..moveTo(18, 59)
      ..cubicTo(16.5, 75, 30, 89, 48, 94)
      ..cubicTo(41, 79, 39, 62, 43, 54)
      ..cubicTo(35, 55.5, 27, 57, 18, 59)
      ..close();

    canvas.drawPath(
      lowerLeftFold,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.22, 0.08),
          end: Alignment(-0.48, 0.94),
          colors: [
            Color(0xFFB34708),
            Color(0xFF812B06),
            Color(0xFF4B1504),
          ],
          stops: [0.0, 0.5, 1.0],
        ).createShader(bounds),
    );

    // 4. Lower-right translucent amber heart (radiating warmth from the diagonal spine).
    final lowerRightHeart = Path()
      ..moveTo(54, 35)
      ..cubicTo(52, 44, 46, 48, 43, 54)
      ..cubicTo(39, 62, 41, 79, 48, 94)
      ..cubicTo(68, 88, 83.5, 73, 82, 55)
      ..cubicTo(81, 44, 79.5, 36, 77, 30)
      ..cubicTo(70, 31.8, 62, 33.5, 54, 35)
      ..close();

    // 5. Whisper-thin specular ridge kissing the upper S-spine crest.
    final crestHighlight = Path()
      ..moveTo(53.1, 6.8)
      ..cubicTo(55.5, 15, 56, 26, 54, 35)
      ..cubicTo(52, 44, 46, 48, 43, 54);

    canvas
      ..drawPath(
        lowerRightHeart,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-0.08, -0.14),
            end: Alignment(0.74, 0.78),
            colors: [
              Color(0xFFFCD34D),
              Color(0xFFE67B09),
              Color(0xFF8A2E06),
            ],
            stops: [0.0, 0.44, 1.0],
          ).createShader(bounds),
      )
      // Subtle internal resin translucency radiating softly from the amber core.
      ..drawCircle(
        const Offset(53, 52),
        28,
        Paint()
          ..shader = const RadialGradient(
            colors: [
              Color(0x30FEF3C7),
              Color(0x14F59E0B),
              Color(0x00F59E0B),
            ],
            stops: [0.0, 0.48, 1.0],
          ).createShader(Rect.fromCircle(center: const Offset(53, 52), radius: 28)),
      )
      ..drawPath(
        crestHighlight,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.05
          ..strokeCap = StrokeCap.round
          ..shader = const LinearGradient(
            begin: Alignment(0.08, -0.88),
            end: Alignment(-0.16, 0.14),
            colors: [
              Color(0x4DFEF9C3),
              Color(0x88FEF3C7),
              Color(0x18FDE68A),
            ],
          ).createShader(bounds),
      )
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_AmberBrandMarkPainter oldDelegate) => false;
}
