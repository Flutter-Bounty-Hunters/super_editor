import "package:material_ui/material_ui.dart";
import "package:website/feather/feather_theme.dart";

/// Crisp vector Feather emblem + geometric wordmark.
///
/// Built from three restrained tonal planes (luminous upper vane, structural
/// lower vane, and precision nib shaft) so the silhouette remains unmistakable
/// from `16 px` favicon scale up to hero display lockups.
class FeatherLogo extends StatelessWidget {
  const FeatherLogo({
    super.key,
    this.iconSize = 30,
    this.fontSize = 21,
    this.onDark = false,
    this.showVersionBadge = false,
  });

  final double iconSize;
  final double fontSize;
  final bool onDark;
  final bool showVersionBadge;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FeatherLogoMark(size: iconSize, onDark: onDark),
        const SizedBox(width: 10),
        Text(
          "Feather",
          style: FeatherTheme.sansStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.0,
            color: onDark ? FeatherTheme.inkOnDark : FeatherTheme.inkStrong,
          ),
        ),
        if (showVersionBadge) ...[
          const SizedBox(width: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: FeatherTheme.accent,
              borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
            ),
            child: Text(
              "v2.0",
              style: FeatherTheme.sansStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.0,
                letterSpacing: 0.2,
                color: FeatherTheme.navy,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Standalone vector Feather plume mark matching `website/web/feather_favicon.svg`.
class FeatherLogoMark extends StatelessWidget {
  const FeatherLogoMark({
    super.key,
    this.size = 32,
    this.onDark = false,
  });

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FeatherMarkPainter(onDark: onDark),
      ),
    );
  }
}

class _FeatherMarkPainter extends CustomPainter {
  const _FeatherMarkPainter({required this.onDark});

  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas
      ..save()
      ..scale(s, s);

    // 1. Rounded architectural tile (matches favicon badge cleanly on light or dark surfaces).
    final tileRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 60, 60),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      tileRect,
      Paint()..color = onDark ? FeatherTheme.navyElevated : FeatherTheme.navy,
    );
    if (onDark) {
      canvas.drawRRect(
        tileRect,
        Paint()
          ..color = FeatherTheme.darkHairline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // 2. Luminous upper feather vane with a clean classic barb notch.
    final upperVane = Path()
      ..moveTo(50, 13)
      ..cubicTo(42, 13, 33, 16, 26, 23)
      ..lineTo(31, 25)
      ..lineTo(22.5, 27.5)
      ..cubicTo(17.5, 33, 15, 40, 15, 47)
      ..lineTo(48, 15)
      ..close();
    canvas.drawPath(upperVane, Paint()..color = FeatherTheme.accent);

    // 3. Deeper structural lower feather vane forming the pointed quill silhouette.
    final lowerVane = Path()
      ..moveTo(50, 13)
      ..cubicTo(50, 22, 46.5, 31.5, 39, 39)
      ..lineTo(35, 36.5)
      ..lineTo(36, 42)
      ..cubicTo(30.5, 46.5, 23, 48, 15, 47)
      ..lineTo(48, 15)
      ..close();
    canvas.drawPath(lowerVane, Paint()..color = FeatherTheme.accentDeep);

    // 4. Crisp central shaft extending to the precision nib tip.
    final shaftPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(13.5, 50.5), const Offset(44.5, 19.5), shaftPaint)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _FeatherMarkPainter oldDelegate) => oldDelegate.onDark != onDark;
}
