import "dart:math" as math;

import "package:ios_messenger/domain/messages_models.dart";
import "package:material_ui/material_ui.dart";

/// Renders bespoke, crisp procedural photographic artwork for a [PhotoAttachment]
/// across the Photos picker grid, composer staging strip, message bubbles,
/// fanned multi-photo stacks, and full-screen Lightbox (`S08`).
class PhotoArtworkCard extends StatelessWidget {
  const PhotoArtworkCard({
    super.key,
    required this.photo,
    this.width,
    this.height,
    this.borderRadius = 18,
    this.showCaption = true,
    this.compactCaption = false,
    this.badgeLabel,
    this.showShadow = true,
  });

  final PhotoAttachment photo;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showCaption;
  final bool compactCaption;
  final String? badgeLabel;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: photo.gradientColors,
        ),
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _BespokePhotoPainter(
              photoId: photo.id,
              accentColor: photo.accentColor,
              gradientColors: photo.gradientColors,
            ),
          ),
          if (showCaption || badgeLabel != null)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: compactCaption ? const [0.52, 1.0] : const [0.46, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: compactCaption ? 0.48 : 0.44),
                  ],
                ),
              ),
            ),
          if (showCaption || badgeLabel != null)
            Positioned(
              left: compactCaption ? 8 : 12,
              right: compactCaption ? 8 : 12,
              bottom: compactCaption ? 7 : 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (showCaption)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            photo.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compactCaption ? 10.5 : 13.5,
                              fontWeight: FontWeight.w700,
                              shadows: const [
                                Shadow(color: Color(0x66000000), blurRadius: 4),
                              ],
                            ),
                          ),
                          if (!compactCaption)
                            Text(
                              photo.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.90),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  if (badgeLabel != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        badgeLabel!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BespokePhotoPainter extends CustomPainter {
  const _BespokePhotoPainter({
    required this.photoId,
    required this.accentColor,
    required this.gradientColors,
  });

  final String photoId;
  final Color accentColor;
  final List<Color> gradientColors;

  @override
  void paint(Canvas canvas, Size size) {
    switch (photoId) {
      case "photo_espresso":
        _paintCortado(canvas, size);
      case "photo_yosemite":
        _paintYosemite(canvas, size);
      case "photo_bakery":
        _paintBakery(canvas, size);
      case "photo_botanical":
        _paintBotanical(canvas, size);
      case "photo_vinyl":
        _paintVinyl(canvas, size);
      case "photo_coastal":
      default:
        _paintCoastal(canvas, size);
    }
  }

  void _paintCoastal(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Golden-hour sun glow above Pacific horizon.
    final sunCenter = Offset(w * 0.74, h * 0.28);
    final sunHalo = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFF8DF).withValues(alpha: 0.78),
          const Color(0xFFFFD88A).withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: w * 0.40));
    canvas
      ..drawCircle(sunCenter, w * 0.40, sunHalo)
      ..drawCircle(
        sunCenter,
        w * 0.085,
        Paint()..color = const Color(0xFFFFFBE8).withValues(alpha: 0.92),
      );

    // Ocean band below horizon.
    final seaRect = Rect.fromLTWH(0, h * 0.56, w, h * 0.44);
    canvas.drawRect(
      seaRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2874B8), Color(0xFF164A82)],
        ).createShader(seaRect),
    );

    // Distant hazy Big Sur headland meeting the Pacific horizon seamlessly.
    final farRidge = Path()
      ..moveTo(0, h * 0.56)
      ..lineTo(0, h * 0.50)
      ..quadraticBezierTo(w * 0.22, h * 0.36, w * 0.46, h * 0.51)
      ..quadraticBezierTo(w * 0.58, h * 0.56, w * 0.72, h * 0.56)
      ..close();
    canvas.drawPath(
      farRidge,
      Paint()..color = const Color(0xFF2C5F92).withValues(alpha: 0.72),
    );

    // Secondary lower coastal ridge hugging the horizon.
    final midRidge = Path()
      ..moveTo(0, h * 0.56)
      ..lineTo(0, h * 0.53)
      ..quadraticBezierTo(w * 0.16, h * 0.45, w * 0.34, h * 0.54)
      ..quadraticBezierTo(w * 0.44, h * 0.56, w * 0.54, h * 0.56)
      ..close();
    canvas.drawPath(
      midRidge,
      Paint()..color = const Color(0xFF1F4773).withValues(alpha: 0.75),
    );

    // Sweeping turquoise cove surf line.
    final surfPath = Path()
      ..moveTo(w * 0.14, h * 0.86)
      ..quadraticBezierTo(w * 0.45, h * 0.69, w * 0.86, h * 0.78);
    canvas.drawPath(
      surfPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.8, w * 0.015)
        ..strokeCap = StrokeCap.round,
    );

    // Closer dramatic coastal cliff silhouette on left.
    final nearCliff = Path()
      ..moveTo(0, h * 0.54)
      ..quadraticBezierTo(w * 0.20, h * 0.50, w * 0.38, h * 0.69)
      ..quadraticBezierTo(w * 0.52, h * 0.84, w * 0.30, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      nearCliff,
      Paint()..color = const Color(0xFF153152).withValues(alpha: 0.86),
    );

    // Warm sunlight reflection shimmer across water.
    final shimmerPaint = Paint()
      ..color = const Color(0xFFFFF2C8).withValues(alpha: 0.46)
      ..strokeWidth = math.max(1.2, h * 0.012)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = h * (0.61 + i * 0.048);
      final halfLen = w * (0.14 - i * 0.022);
      canvas.drawLine(
        Offset(w * 0.74 - halfLen, y),
        Offset(w * 0.74 + halfLen, y),
        shimmerPaint,
      );
    }
  }

  void _paintYosemite(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Warm alpine sunset glow along horizon.
    final glowRect = Rect.fromLTWH(0, h * 0.28, w, h * 0.45);
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.25, 0.35),
          radius: 0.9,
          colors: [
            const Color(0xFFFF9A76).withValues(alpha: 0.58),
            const Color(0xFFD86B86).withValues(alpha: 0.22),
            Colors.transparent,
          ],
        ).createShader(glowRect),
    );

    // Crescent moon & twilight stars.
    final moonCenter = Offset(w * 0.24, h * 0.24);
    final moonR = math.min(w, h) * 0.075;
    canvas
      ..drawCircle(
        moonCenter,
        moonR * 2.2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.35),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: moonCenter, radius: moonR * 2.2),
          ),
      )
      ..drawCircle(
        moonCenter,
        moonR,
        Paint()..color = const Color(0xFFFFF8E5).withValues(alpha: 0.94),
      );
    const stars = <(double, double, double)>[
      (0.14, 0.14, 1.3),
      (0.42, 0.16, 1.1),
      (0.64, 0.13, 1.4),
      (0.82, 0.20, 1.2),
      (0.54, 0.25, 1.0),
    ];
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (final (sx, sy, sr) in stars) {
      canvas.drawCircle(Offset(w * sx, h * sy), sr, starPaint);
    }

    // Iconic Half Dome granite silhouette.
    final halfDome = Path()
      ..moveTo(w * 0.46, h * 0.72)
      ..lineTo(w * 0.53, h * 0.38)
      ..quadraticBezierTo(w * 0.56, h * 0.34, w * 0.65, h * 0.36)
      ..quadraticBezierTo(w * 0.80, h * 0.40, w * 0.92, h * 0.64)
      ..lineTo(w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(w * 0.40, h)
      ..close();
    canvas.drawPath(
      halfDome,
      Paint()..color = const Color(0xFF3A2959).withValues(alpha: 0.84),
    );

    // Distant Sierra ridge on left.
    final leftRidge = Path()
      ..moveTo(0, h * 0.56)
      ..lineTo(w * 0.18, h * 0.46)
      ..lineTo(w * 0.36, h * 0.59)
      ..lineTo(w * 0.56, h * 0.66)
      ..lineTo(w * 0.56, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      leftRidge,
      Paint()..color = const Color(0xFF281D45).withValues(alpha: 0.82),
    );

    // Foreground valley shadow.
    final valley = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.45, h * 0.69, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      valley,
      Paint()..color = const Color(0xFF17102B).withValues(alpha: 0.90),
    );
  }

  void _paintCortado(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.52, h * 0.46);
    final cupR = math.min(w, h) * 0.28;

    // Soft warm cafe table shadow, ceramic saucer, handle, rim & rich espresso crema.
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: center.translate(cupR * 0.18, cupR * 0.22),
          width: cupR * 2.55,
          height: cupR * 2.45,
        ),
        Paint()..color = const Color(0xFF2B1810).withValues(alpha: 0.28),
      )
      ..drawCircle(
        center,
        cupR * 1.28,
        Paint()..color = const Color(0xFFF3E9DE).withValues(alpha: 0.92),
      )
      ..drawArc(
        Rect.fromCenter(
          center: center.translate(cupR * 0.98, 0),
          width: cupR * 0.62,
          height: cupR * 0.46,
        ),
        -math.pi * 0.45,
        math.pi * 0.9,
        false,
        Paint()
          ..color = const Color(0xFFFDF8F2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(3.0, cupR * 0.16)
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(center, cupR, Paint()..color = const Color(0xFFFFFBF7))
      ..drawCircle(
        center,
        cupR * 0.85,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.2, -0.2),
            colors: [Color(0xFFC48B56), Color(0xFF7B4A28)],
          ).createShader(Rect.fromCircle(center: center, radius: cupR * 0.85)),
      );

    // Latte art rosetta heart.
    final heart = Path()
      ..moveTo(center.dx, center.dy + cupR * 0.36)
      ..cubicTo(
        center.dx - cupR * 0.44,
        center.dy + cupR * 0.08,
        center.dx - cupR * 0.42,
        center.dy - cupR * 0.38,
        center.dx,
        center.dy - cupR * 0.12,
      )
      ..cubicTo(
        center.dx + cupR * 0.42,
        center.dy - cupR * 0.38,
        center.dx + cupR * 0.44,
        center.dy + cupR * 0.08,
        center.dx,
        center.dy + cupR * 0.36,
      )
      ..close();
    canvas.drawPath(
      heart,
      Paint()..color = const Color(0xFFFFF5E6).withValues(alpha: 0.92),
    );
  }

  void _paintBakery(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Warm morning bakery window bokeh circles.
    final bokehPaint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    canvas
      ..drawCircle(Offset(w * 0.22, h * 0.24), w * 0.16, bokehPaint)
      ..drawCircle(Offset(w * 0.78, h * 0.20), w * 0.12, bokehPaint)
      ..drawCircle(Offset(w * 0.65, h * 0.36), w * 0.08, bokehPaint);

    // Ceramic plate arc.
    final plateCenter = Offset(w * 0.50, h * 0.52);
    final plateR = math.min(w, h) * 0.35;
    canvas.drawCircle(
      plateCenter,
      plateR,
      Paint()..color = const Color(0xFFFFFAF2).withValues(alpha: 0.86),
    );

    // Golden laminated croissant crescent.
    final crescent = Path()
      ..moveTo(w * 0.24, h * 0.58)
      ..quadraticBezierTo(w * 0.50, h * 0.22, w * 0.76, h * 0.58)
      ..quadraticBezierTo(w * 0.50, h * 0.48, w * 0.24, h * 0.58)
      ..close();
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE0943A), Color(0xFFB5621B)],
        ).createShader(Rect.fromLTWH(w * 0.22, h * 0.28, w * 0.56, h * 0.35)),
    );

    // Flaky crust highlight ribs.
    final ribPaint = Paint()
      ..color = const Color(0xFFFFE2B0).withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, w * 0.015)
      ..strokeCap = StrokeCap.round;
    for (final dx in [-0.11, 0.0, 0.11]) {
      canvas.drawLine(
        Offset(w * (0.50 + dx), h * 0.39),
        Offset(w * (0.50 + dx * 1.15), h * 0.50),
        ribPaint,
      );
    }
  }

  void _paintBotanical(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Glass conservatory arched mullions.
    final archPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, w * 0.012);
    for (var i = 0; i < 3; i++) {
      final inset = w * (0.10 + i * 0.13);
      canvas.drawArc(
        Rect.fromLTWH(inset, h * 0.06, w - inset * 2, h * 0.95),
        math.pi,
        math.pi,
        false,
        archPaint,
      );
    }

    // Diagonal sunbeams.
    final beam = Path()
      ..moveTo(w * 0.10, 0)
      ..lineTo(w * 0.42, 0)
      ..lineTo(w * 0.85, h)
      ..lineTo(w * 0.48, h)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = const Color(0xFFE8FFD9).withValues(alpha: 0.16),
    );

    // Layered palm fronds from bottom corners.
    void drawFrond(Offset base, double angle, double len, Color color) {
      canvas
        ..save()
        ..translate(base.dx, base.dy)
        ..rotate(angle);
      final stem = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.45, -len * 0.14, len, -len * 0.04);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, len * 0.03)
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(stem, paint);
      for (var i = 1; i <= 7; i++) {
        final t = i / 8.0;
        final px = len * t;
        final py = -len * 0.08 * math.sin(t * math.pi);
        final leafLen = len * (0.26 * (1.0 - (t - 0.45).abs()));
        canvas
          ..drawLine(
            Offset(px, py),
            Offset(px + leafLen * 0.5, py - leafLen),
            paint,
          )
          ..drawLine(
            Offset(px, py),
            Offset(px + leafLen * 0.4, py + leafLen * 0.9),
            paint,
          );
      }
      canvas.restore();
    }

    drawFrond(
      Offset(0, h * 0.88),
      -0.68,
      w * 0.72,
      const Color(0xFF103E19).withValues(alpha: 0.72),
    );
    drawFrond(
      Offset(w, h * 0.92),
      -2.48,
      w * 0.68,
      const Color(0xFF185322).withValues(alpha: 0.78),
    );
  }

  void _paintVinyl(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.48, h * 0.48);
    final discR = math.min(w, h) * 0.36;

    // Vinyl disc body.
    canvas.drawCircle(
      center,
      discR,
      Paint()..color = const Color(0xFF16151E),
    );

    // Glossy concentric grooves & subtle light sheen.
    final groovePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var frac = 0.48; frac <= 0.90; frac += 0.10) {
      canvas.drawCircle(center, discR * frac, groovePaint);
    }

    // Center record label.
    canvas
      ..drawCircle(
        center,
        discR * 0.34,
        Paint()..color = const Color(0xFFE57C58),
      )
      ..drawCircle(
        center,
        discR * 0.08,
        Paint()..color = const Color(0xFFF6F4F0),
      );

    // Tonearm silhouette from top-right.
    final pivot = Offset(w * 0.84, h * 0.22);
    canvas
      ..drawCircle(
        pivot,
        discR * 0.14,
        Paint()..color = const Color(0xFFD2D5DC).withValues(alpha: 0.85),
      )
      ..drawLine(
        pivot,
        Offset(w * 0.74, h * 0.56),
        Paint()
          ..color = const Color(0xFFE4E7EE).withValues(alpha: 0.90)
          ..strokeWidth = math.max(2.0, discR * 0.07)
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(covariant _BespokePhotoPainter oldDelegate) =>
      oldDelegate.photoId != photoId || oldDelegate.accentColor != accentColor;
}
