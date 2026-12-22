import "package:material_ui/material_ui.dart";
import "package:website/elemental/elemental_theme.dart";

/// Minimal geometric prism monogram for Elemental — 3 restrained tonal planes
/// forming a clean architectural "E" silhouette legible down to 16 px favicon scale.
///
/// Kept in exact vector parity with `website/web/elemental_favicon.svg`.
class ElementalLogoMark extends StatelessWidget {
  const ElementalLogoMark({
    super.key,
    this.size = 28,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ElementalLogoPainter(),
      ),
    );
  }
}

class _ElementalLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 64.0;
    canvas
      ..save()
      ..scale(scale, scale);

    // Plane 1: Deep Elemental Teal structural spine and lower base bar
    final spineAndBase = Path()
      ..moveTo(14, 16)
      ..lineTo(25, 10)
      ..lineTo(25, 42)
      ..lineTo(52, 42)
      ..lineTo(46, 54)
      ..lineTo(14, 54)
      ..close();

    // Plane 2: Vivid Elemental Teal upper crest bar
    final topCrest = Path()
      ..moveTo(28, 10)
      ..lineTo(52, 10)
      ..lineTo(46, 21)
      ..lineTo(28, 21)
      ..close();

    // Plane 3: Luminous Cyan-Teal center core bar
    final midCore = Path()
      ..moveTo(28, 26.5)
      ..lineTo(46, 26.5)
      ..lineTo(41, 36.5)
      ..lineTo(28, 36.5)
      ..close();

    canvas
      ..drawPath(spineAndBase, Paint()..color = ElementalTheme.accentDeep)
      ..drawPath(topCrest, Paint()..color = ElementalTheme.accentBright)
      ..drawPath(midCore, Paint()..color = ElementalTheme.accentCyan)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brand mark + wordmark lockup for Elemental.
class ElementalWordmark extends StatelessWidget {
  const ElementalWordmark({
    super.key,
    this.markSize = 26,
    this.fontSize = 19,
    this.textColor = ElementalTheme.primaryInk,
  });

  final double markSize;
  final double fontSize;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElementalLogoMark(size: markSize),
        SizedBox(width: markSize * 0.34),
        Text(
          "Elemental",
          style: TextStyle(
            fontFamily: ElementalTheme.fontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.45,
            color: textColor,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}
