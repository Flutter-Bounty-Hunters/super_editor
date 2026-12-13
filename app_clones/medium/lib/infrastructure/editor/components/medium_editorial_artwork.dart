import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";

/// Renders crisp, deterministic editorial photography-style scenes for Medium's
/// hero images, Unsplash inserts, photo grids, video embeds, and link preview thumbnails.
class MediumEditorialArtwork extends StatelessWidget {
  const MediumEditorialArtwork({
    super.key,
    required this.scene,
    this.fit = BoxFit.cover,
  });

  final MediumArtworkScene scene;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MediumEditorialArtworkPainter(scene: scene),
      child: const SizedBox.expand(),
    );
  }
}

class _MediumEditorialArtworkPainter extends CustomPainter {
  const _MediumEditorialArtworkPainter({required this.scene});

  final MediumArtworkScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect);

    switch (scene) {
      case MediumArtworkScene.pacificCoast:
        _paintPacificCoast(canvas, size);
      case MediumArtworkScene.minimalistDesk:
        _paintMinimalistDesk(canvas, size);
      case MediumArtworkScene.architecturalLight:
        _paintArchitecturalLight(canvas, size);
      case MediumArtworkScene.alpineMorning:
        _paintAlpineMorning(canvas, size);
      case MediumArtworkScene.urbanTransit:
        _paintUrbanTransit(canvas, size);
      case MediumArtworkScene.botanicalStudy:
        _paintBotanicalStudy(canvas, size);
      case MediumArtworkScene.editorialType:
        _paintEditorialType(canvas, size);
    }

    canvas.restore();
  }

  void _paintPacificCoast(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1F3B52),
          Color(0xFF4F7A94),
          Color(0xFFD99B6C),
          Color(0xFFF3CFA4),
        ],
        stops: [0.0, 0.42, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, skyPaint);

    // Warm sun glow
    final sunCenter = Offset(size.width * 0.68, size.height * 0.56);
    canvas.drawCircle(
      sunCenter,
      size.height * 0.22,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF4DC).withValues(alpha: 0.92),
            const Color(0xFFF5B87A).withValues(alpha: 0.35),
            const Color(0x00F5B87A),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: size.height * 0.24)),
    );

    // Distant headland ridge
    final farRidge = Path()
      ..moveTo(0, size.height * 0.68)
      ..quadraticBezierTo(size.width * 0.22, size.height * 0.52, size.width * 0.48, size.height * 0.62)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.70, size.width, size.height * 0.59)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farRidge, Paint()..color = const Color(0xFF395367));

    // Ocean horizon
    final seaRect = Rect.fromLTWH(0, size.height * 0.68, size.width, size.height * 0.32);
    canvas.drawRect(
      seaRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF284457), Color(0xFF152735)],
        ).createShader(seaRect),
    );

    // Sun reflection ribbons on water
    final shimmerPaint = Paint()..color = const Color(0x55FAD39E);
    for (var i = 0; i < 6; i++) {
      final y = size.height * (0.71 + i * 0.045);
      final w = size.width * (0.16 - i * 0.015);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(sunCenter.dx, y), width: w, height: 3),
          const Radius.circular(2),
        ),
        shimmerPaint,
      );
    }

    // Foreground coastal silhouette
    final cliff = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(size.width * 0.16, size.height * 0.65, size.width * 0.32, size.height * 0.85)
      ..lineTo(size.width * 0.42, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(cliff, Paint()..color = const Color(0xFF13202A));
  }

  void _paintMinimalistDesk(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3EFE8), Color(0xFFE5DDD0)],
        ).createShader(rect),
    );

    // Soft window sunlight stripes
    final sunPath = Path()
      ..moveTo(size.width * 0.05, 0)
      ..lineTo(size.width * 0.48, 0)
      ..lineTo(size.width * 0.25, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(sunPath, Paint()..color = const Color(0x55FFFFFF));

    // Open linen notebook
    final notebook = Rect.fromCenter(
      center: Offset(size.width * 0.44, size.height * 0.56),
      width: size.width * 0.42,
      height: size.height * 0.54,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(notebook.shift(const Offset(6, 10)), const Radius.circular(6)),
        Paint()..color = const Color(0x1F000000),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(notebook, const Radius.circular(5)),
        Paint()..color = const Color(0xFFFCFBF8),
      )
      // Center crease
      ..drawLine(
        Offset(notebook.center.dx, notebook.top),
        Offset(notebook.center.dx, notebook.bottom),
        Paint()
          ..color = const Color(0xFFD8D2C8)
          ..strokeWidth = 1.5,
      );

    // Ruled ink lines inside notebook
    final linePaint = Paint()
      ..color = const Color(0xFFBDB6AA)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 6; i++) {
      final y = notebook.top + 28 + i * 18;
      if (y < notebook.bottom - 20) {
        canvas.drawLine(
          Offset(notebook.left + 20, y),
          Offset(notebook.center.dx - 16, y),
          linePaint,
        );
      }
    }

    // Ceramic coffee cup on right
    final cupCenter = Offset(size.width * 0.77, size.height * 0.42);
    final cupR = math.min(size.width, size.height) * 0.14;
    canvas
      ..drawCircle(cupCenter.translate(5, 8), cupR * 1.15, Paint()..color = const Color(0x1A000000))
      ..drawCircle(cupCenter, cupR * 1.15, Paint()..color = const Color(0xFFF8F6F1))
      ..drawCircle(cupCenter, cupR * 0.85, Paint()..color = const Color(0xFF3E291A))
      ..drawCircle(
        cupCenter.translate(-cupR * 0.2, -cupR * 0.18),
        cupR * 0.18,
        Paint()..color = const Color(0x33FFFFFF),
      )
      // Fountain pen accent
      ..drawLine(
        Offset(notebook.right + 24, notebook.top + 16),
        Offset(notebook.right + 12, notebook.bottom - 10),
        Paint()
          ..color = const Color(0xFF2B2B2A)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
  }

  void _paintArchitecturalLight(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F2429), Color(0xFF343D46), Color(0xFF1A1E22)],
        ).createShader(rect),
    );

    // Warm golden diagonal concrete light beam
    final beam = Path()
      ..moveTo(size.width * 0.35, 0)
      ..lineTo(size.width * 0.88, 0)
      ..lineTo(size.width * 0.58, size.height)
      ..lineTo(size.width * 0.08, size.height)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFE6C89F), Color(0xFFC29B6C), Color(0x448E6D49)],
        ).createShader(rect),
    );

    // Concrete colonnade bars
    final pillarPaint = Paint()..color = const Color(0xFF1E2226);
    for (var i = 0; i < 4; i++) {
      final x = size.width * (0.14 + i * 0.21);
      canvas.drawRect(Rect.fromLTWH(x, 0, size.width * 0.065, size.height), pillarPaint);
    }

    // Horizon floor line
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.78, size.width, size.height * 0.22),
      Paint()..color = const Color(0xAA14171A),
    );
  }

  void _paintAlpineMorning(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9E6F2), Color(0xFFF2E9E1)],
        ).createShader(rect),
    );

    void drawPeak(List<Offset> points, Color color) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
    }

    drawPeak(
      [
        Offset(0, size.height),
        Offset(0, size.height * 0.65),
        Offset(size.width * 0.28, size.height * 0.28),
        Offset(size.width * 0.56, size.height * 0.56),
        Offset(size.width * 0.80, size.height * 0.22),
        Offset(size.width, size.height * 0.45),
        Offset(size.width, size.height),
      ],
      const Color(0xFF7B90A6),
    );

    drawPeak(
      [
        Offset(0, size.height),
        Offset(0, size.height * 0.76),
        Offset(size.width * 0.36, size.height * 0.46),
        Offset(size.width * 0.68, size.height * 0.70),
        Offset(size.width, size.height * 0.50),
        Offset(size.width, size.height),
      ],
      const Color(0xFF3E566E),
    );

    drawPeak(
      [
        Offset(0, size.height),
        Offset(0, size.height * 0.85),
        Offset(size.width * 0.25, size.height * 0.72),
        Offset(size.width * 0.62, size.height * 0.86),
        Offset(size.width, size.height * 0.74),
        Offset(size.width, size.height),
      ],
      const Color(0xFF1F3040),
    );
  }

  void _paintUrbanTransit(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF16202A), Color(0xFF263B4D), Color(0xFF1A252F)],
        ).createShader(rect),
    );

    // Glowing horizontal transit streaks
    final streaks = [
      (y: 0.34, color: const Color(0xFFE7AF0D), width: 3.5),
      (y: 0.48, color: const Color(0xFF5EC2B7), width: 2.5),
      (y: 0.56, color: const Color(0xFFFFFFFF), width: 2.0),
      (y: 0.68, color: const Color(0xFFE67E5A), width: 4.0),
    ];
    for (final s in streaks) {
      canvas.drawLine(
        Offset(size.width * 0.06, size.height * s.y),
        Offset(size.width * 0.94, size.height * (s.y - 0.06)),
        Paint()
          ..color = s.color.withValues(alpha: 0.82)
          ..strokeWidth = s.width
          ..strokeCap = StrokeCap.round,
      );
    }

    // Subtle geometric grid
    final gridPaint = Paint()
      ..color = const Color(0x18FFFFFF)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final x = size.width * i / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
  }

  void _paintBotanicalStudy(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE9EFE7), Color(0xFFD5E1D1)],
        ).createShader(rect),
    );

    final leafPaint = Paint()..color = const Color(0xFF2D5B3E);
    final lightLeafPaint = Paint()..color = const Color(0xFF558864);
    final stemPaint = Paint()
      ..color = const Color(0xFF1F402C)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final stem = Path()
      ..moveTo(size.width * 0.48, size.height)
      ..quadraticBezierTo(size.width * 0.46, size.height * 0.55, size.width * 0.56, size.height * 0.16);
    canvas.drawPath(stem, stemPaint);

    for (var i = 0; i < 5; i++) {
      final t = 0.25 + i * 0.14;
      final cx = size.width * (0.48 + (0.5 - t) * 0.08);
      final cy = size.height * t;
      final dir = i.isEven ? 1.0 : -1.0;
      canvas
        ..save()
        ..translate(cx, cy)
        ..rotate(dir * 0.55)
        ..drawOval(
          Rect.fromCenter(center: Offset(dir * 34, 0), width: 68, height: 24),
          i.isEven ? leafPaint : lightLeafPaint,
        )
        ..restore();
    }
  }

  void _paintEditorialType(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B1C1B), Color(0xFF2E322D)],
          ).createShader(rect),
      )
      // Subtle green editorial accent circle
      ..drawCircle(
        Offset(size.width * 0.72, size.height * 0.34),
        math.min(size.width, size.height) * 0.32,
        Paint()..color = const Color(0xFF1A8917).withValues(alpha: 0.35),
      );

    // Stylized geometric "M" monogram lines
    final stroke = Paint()
      ..color = const Color(0xFFEFECE6)
      ..strokeWidth = math.max(3.0, size.width * 0.025)
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    final mPath = Path()
      ..moveTo(size.width * 0.22, size.height * 0.72)
      ..lineTo(size.width * 0.22, size.height * 0.28)
      ..lineTo(size.width * 0.50, size.height * 0.58)
      ..lineTo(size.width * 0.78, size.height * 0.28)
      ..lineTo(size.width * 0.78, size.height * 0.72);
    canvas.drawPath(mPath, stroke);
  }

  @override
  bool shouldRepaint(covariant _MediumEditorialArtworkPainter oldDelegate) => oldDelegate.scene != scene;
}
