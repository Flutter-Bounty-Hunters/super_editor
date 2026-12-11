import "package:material_ui/material_ui.dart";
import "package:website/elephant/elephant_theme.dart";

/// Minimalist geometric Elephant mascot mark drawn with crisp vector paths.
class ElephantLogoMark extends StatelessWidget {
  const ElephantLogoMark({
    super.key,
    this.size = 36,
    this.color = ElephantTheme.accent,
    this.eyeColor = Colors.white,
  });

  final double size;
  final Color color;
  final Color eyeColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ElephantMarkPainter(
          color: color,
          eyeColor: eyeColor,
        ),
      ),
    );
  }
}

/// Horizontal lockup pairing the [ElephantLogoMark] with the bold Elephant wordmark.
class ElephantWordmark extends StatelessWidget {
  const ElephantWordmark({
    super.key,
    this.markSize = 34,
    this.fontSize = 22,
    this.textColor = ElephantTheme.headingInk,
    this.markColor = ElephantTheme.accent,
  });

  final double markSize;
  final double fontSize;
  final Color textColor;
  final Color markColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElephantLogoMark(size: markSize, color: markColor),
        const SizedBox(width: 10),
        Text(
          "Elephant",
          style: TextStyle(
            fontFamily: "Aeonik",
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: textColor,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

class _ElephantMarkPainter extends CustomPainter {
  const _ElephantMarkPainter({
    required this.color,
    required this.eyeColor,
  });

  final Color color;
  final Color eyeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100.0;
    final sy = size.height / 100.0;
    canvas
      ..save()
      ..scale(sx, sy);

    final mainPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final earDetailPaint = Paint()
      ..color = eyeColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final negativePaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Left broad fan ear
    final leftEar = Path()
      ..moveTo(31, 22)
      ..cubicTo(15, 14, 3, 25, 5, 44)
      ..cubicTo(7, 61, 18, 70, 31, 63)
      ..close();
    canvas.drawPath(leftEar, mainPaint);

    // Right broad fan ear
    final rightEar = Path()
      ..moveTo(69, 22)
      ..cubicTo(85, 14, 97, 25, 95, 44)
      ..cubicTo(93, 61, 82, 70, 69, 63)
      ..close();
    canvas.drawPath(rightEar, mainPaint);

    // Subtle inner ear softness
    final leftInnerEar = Path()
      ..moveTo(27, 30)
      ..cubicTo(18, 27, 13, 35, 14, 46)
      ..cubicTo(15, 55, 22, 58, 27, 54)
      ..close();
    canvas.drawPath(leftInnerEar, earDetailPaint);

    final rightInnerEar = Path()
      ..moveTo(73, 30)
      ..cubicTo(82, 27, 87, 35, 86, 46)
      ..cubicTo(85, 55, 78, 58, 73, 54)
      ..close();
    canvas.drawPath(rightInnerEar, earDetailPaint);

    // Head dome + cheeks + gently curled trunk as one harmonious silhouette
    final headAndTrunk = Path()
      ..moveTo(50, 14)
      ..cubicTo(68, 14, 77, 26, 75, 45)
      ..cubicTo(74, 57, 68, 65, 59, 67)
      // Right edge of trunk sweeping down and curling playfully upward
      ..cubicTo(58, 75, 60, 79, 66, 79)
      ..cubicTo(71, 79, 73, 74, 71, 70)
      ..cubicTo(70, 67, 74, 65, 77, 68)
      ..cubicTo(82, 74, 79, 87, 67, 89)
      ..cubicTo(52, 91, 44, 82, 43, 68)
      // Left cheek back up to crown
      ..cubicTo(32, 65, 26, 57, 25, 45)
      ..cubicTo(23, 26, 32, 14, 50, 14)
      ..close();
    canvas.drawPath(headAndTrunk, mainPaint);

    // Cute subtle white tusks framing the trunk base
    final leftTusk = Path()
      ..moveTo(39, 58)
      ..cubicTo(34, 62, 31, 67, 33, 72)
      ..cubicTo(36, 71, 40, 66, 42, 61)
      ..close();
    canvas.drawPath(leftTusk, negativePaint);

    final rightTusk = Path()
      ..moveTo(61, 58)
      ..cubicTo(66, 62, 69, 67, 67, 72)
      ..cubicTo(64, 71, 60, 66, 58, 61)
      ..close();
    canvas
      ..drawPath(rightTusk, negativePaint)
      // Friendly crisp white eyes
      ..drawCircle(const Offset(39.5, 43), 3.6, negativePaint)
      ..drawCircle(const Offset(60.5, 43), 3.6, negativePaint)
      ..restore();
  }

  @override
  bool shouldRepaint(_ElephantMarkPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.eyeColor != eyeColor;
  }
}
