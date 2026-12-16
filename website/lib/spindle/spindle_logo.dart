import "package:material_ui/material_ui.dart";
import "package:website/spindle/spindle_theme.dart";

/// Traditional vector identity mark and horizontal wordmark for Spindle.
///
/// Built as an architectural geometric "S" wound from two interlocking thread
/// curves—pure white above and emerald mint below—inside a crisp rounded square,
/// instantly legible from 16 px favicon scale up to large display sizes. Matches
/// `website/web/spindle_favicon.svg`.
class SpindleLogo extends StatelessWidget {
  const SpindleLogo({
    super.key,
    this.iconSize = 32,
    this.fontSize = 22,
    this.onDark = false,
  });

  final double iconSize;
  final double fontSize;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SpindleLogoMark(size: iconSize, onDark: onDark),
        SizedBox(width: iconSize * 0.30),
        Text(
          "Spindle",
          style: TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.0,
            color: onDark ? SpindleTheme.inkOnDark : SpindleTheme.inkPrimary,
          ),
        ),
      ],
    );
  }
}

/// Standalone geometric emblem matching `website/web/spindle_favicon.svg`.
class SpindleLogoMark extends StatelessWidget {
  const SpindleLogoMark({
    super.key,
    this.size = 32,
    this.onDark = false,
  });

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SpindleLogoPainter(onDark: onDark),
      ),
    );
  }
}

class _SpindleLogoPainter extends CustomPainter {
  const _SpindleLogoPainter({required this.onDark});

  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    final bgColor = onDark ? SpindleTheme.accent : SpindleTheme.brandDeep;
    final baseRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 60, 60),
      const Radius.circular(15),
    );

    // Lower woven thread (emerald mint)
    final lowerThread = Path()
      ..moveTo(28.5, 32)
      ..lineTo(36.5, 32)
      ..arcToPoint(
        const Offset(36.5, 46.5),
        radius: const Radius.circular(7.25),
        clockwise: true,
      )
      ..lineTo(22.5, 46.5);

    // Upper woven thread (pure white)
    final upperThread = Path()
      ..moveTo(41.5, 17.5)
      ..lineTo(27.5, 17.5)
      ..arcToPoint(
        const Offset(27.5, 32),
        radius: const Radius.circular(7.25),
        clockwise: false,
      )
      ..lineTo(34.5, 32);

    canvas
      ..save()
      ..scale(s, s)
      // Base rounded square container
      ..drawRRect(
        baseRect,
        Paint()..color = bgColor,
      )
      // Lower emerald thread curve
      ..drawPath(
        lowerThread,
        Paint()
          ..color = SpindleTheme.emeraldBright
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      )
      // Clean knockout channel creating a crisp woven seam in the waist of the S
      ..drawLine(
        const Offset(27.5, 32),
        const Offset(34.5, 32),
        Paint()
          ..color = bgColor
          ..strokeWidth = 11.2
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      )
      // Upper white thread curve
      ..drawPath(
        upperThread,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SpindleLogoPainter oldDelegate) => oldDelegate.onDark != onDark;
}
