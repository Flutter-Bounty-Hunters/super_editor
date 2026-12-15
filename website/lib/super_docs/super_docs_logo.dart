import "package:material_ui/material_ui.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// Super Docs twin-sheet geometric document emblem (`CustomPainter` matching
/// `website/web/super_docs_favicon.svg` 1:1 on a 64×64 grid).
class SuperDocsLogoMark extends StatelessWidget {
  const SuperDocsLogoMark({
    super.key,
    this.size = 32,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _SuperDocsLogoPainter(),
    );
  }
}

/// Super Docs emblem paired with its clean geometric wordmark.
class SuperDocsWordmark extends StatelessWidget {
  const SuperDocsWordmark({
    super.key,
    this.markSize = 28,
    this.fontSize = 20,
    this.inkColor = SuperDocsTheme.inkStrong,
  });

  final double markSize;
  final double fontSize;
  final Color inkColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SuperDocsLogoMark(size: markSize),
        SizedBox(width: markSize * 0.34),
        Text(
          "Super Docs",
          style: SuperDocsTheme.sansStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            height: 1.0,
            color: inkColor,
          ),
        ),
      ],
    );
  }
}

class _SuperDocsLogoPainter extends CustomPainter {
  const _SuperDocsLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;
    canvas
      ..save()
      ..scale(sx, sy);

    // 1. Back layered sheet plane (suggests multi-tab collaborative documents)
    final backSheet = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6, 10, 40, 50),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      backSheet,
      Paint()..color = SuperDocsTheme.accentLightPlane,
    );

    // 2. Front cobalt document page with notched folded upper-right corner
    final frontSheet = Path()
      ..moveTo(23, 4)
      ..lineTo(44, 4)
      ..lineTo(58, 18)
      ..lineTo(58, 49)
      ..quadraticBezierTo(58, 56, 51, 56)
      ..lineTo(23, 56)
      ..quadraticBezierTo(16, 56, 16, 49)
      ..lineTo(16, 11)
      ..quadraticBezierTo(16, 4, 23, 4)
      ..close();
    canvas.drawPath(
      frontSheet,
      Paint()..color = SuperDocsTheme.accent,
    );

    // 3. Deeper cobalt folded corner plane
    final foldPlane = Path()
      ..moveTo(44, 4)
      ..lineTo(58, 18)
      ..lineTo(48, 18)
      ..quadraticBezierTo(44, 18, 44, 14)
      ..close();
    canvas.drawPath(
      foldPlane,
      Paint()..color = SuperDocsTheme.accentDeep,
    );

    // 4. Three bold white editorial bars (legible down to 16×16 favicon scale)
    final barPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(24, 28), const Offset(50, 28), barPaint)
      ..drawLine(const Offset(24, 37), const Offset(50, 37), barPaint)
      ..drawLine(const Offset(24, 46), const Offset(41, 46), barPaint)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
