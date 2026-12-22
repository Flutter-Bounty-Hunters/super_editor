import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Sculptural dual speech-bubble emblem for Super Messenger, synchronized
/// path-for-path with `website/web/super_messenger_favicon.svg`.
///
/// Uses three restrained tonal planes (cobalt squircle, translucent ice-blue
/// echo bubble, pure white primary bubble with poised bottom-left tail) for
/// crisp legibility from `16 px` favicon scale up to `64 px` hero display.
class SuperMessengerLogoMark extends StatelessWidget {
  const SuperMessengerLogoMark({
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
        painter: _SuperMessengerLogoPainter(),
      ),
    );
  }
}

class _SuperMessengerLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas
      ..save()
      ..scale(s, s);

    // 1. Rounded squircle tile with subtle vertical cobalt-to-azure gradient.
    final tileRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 60, 60),
      const Radius.circular(15),
    );
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF34A8FF),
          Color(0xFF0071E3),
        ],
      ).createShader(const Rect.fromLTWH(2, 2, 60, 60));
    canvas.drawRRect(tileRect, bgPaint);

    // Subtle top specular rim inside the squircle.
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2.6, 2.6, 58.8, 58.8),
        const Radius.circular(14.4),
      ),
      rimPaint,
    );

    // 2. Translucent ice-blue echo bubble peeking top-right.
    final backBubble = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(26, 13, 25, 19),
          const Radius.circular(9.5),
        ),
      );
    final backPaint = Paint()..color = Colors.white.withValues(alpha: 0.36);
    canvas.drawPath(backBubble, backPaint);

    // 3. Pure white primary conversation bubble with poised curved bottom-left tail.
    final frontBubble = Path()
      ..moveTo(23.5, 22)
      ..lineTo(39.5, 22)
      ..cubicTo(46.4, 22, 51, 26.7, 51, 33.2)
      ..cubicTo(51, 39.7, 46.4, 44.4, 39.5, 44.4)
      ..lineTo(24.5, 44.4)
      ..cubicTo(20.6, 44.4, 17.8, 47.0, 14.0, 49.4)
      ..cubicTo(13.0, 50.0, 11.9, 49.0, 12.6, 47.9)
      ..cubicTo(14.4, 45.2, 15.1, 42.9, 14.8, 40.9)
      ..cubicTo(13.0, 38.9, 12, 36.2, 12, 33.2)
      ..cubicTo(12, 26.7, 16.6, 22, 23.5, 22)
      ..close();

    final frontPaint = Paint()..color = Colors.white;
    canvas
      ..drawPath(frontBubble, frontPaint)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brand wordmark pairing [SuperMessengerLogoMark] with tight-tracked display text.
class SuperMessengerWordmark extends StatelessWidget {
  const SuperMessengerWordmark({
    super.key,
    this.markSize = 28,
    this.fontSize = 18,
    this.textColor = SuperMessengerTheme.inkStrong,
  });

  final double markSize;
  final double fontSize;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SuperMessengerLogoMark(size: markSize),
        SizedBox(width: markSize * 0.34),
        Text(
          "Super Messenger",
          style: SuperMessengerTheme.sansStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.45,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
