// Official Quill v2.0.3 18x18 SVG toolbar icons (BSD-3-Clause, slab/quill@v2.0.3).
// Compiled directly from packages/quill/src/assets/icons/*.svg.
// ignore_for_file: cascade_invocations

import "package:flutter/widgets.dart";

/// Official Quill v2.0.3 toolbar icon identifiers.
enum QuillIconType {
  alignCenter,
  alignJustify,
  alignLeft,
  alignRight,
  background,
  blockquote,
  bold,
  clean,
  code,
  color,
  directionLtr,
  directionRtl,
  dropdown,
  formula,
  header,
  header2,
  image,
  indent,
  italic,
  link,
  listBullet,
  listCheck,
  listOrdered,
  outdent,
  strike,
  subscript,
  superscript,
  underline,
  video,
}

/// Renders an exact 18x18 Quill v2.0.3 SVG icon with authentic stroke/fill
/// rules and dynamic `.ql-color-label` accent tinting.
class QuillSvgIcon extends StatelessWidget {
  const QuillSvgIcon(
    this.icon, {
    super.key,
    required this.color,
    this.colorLabelColor,
    this.size = 18,
  });

  final QuillIconType icon;
  final Color color;
  final Color? colorLabelColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _QuillSvgIconPainter(
          icon: icon,
          color: color,
          colorLabelColor: colorLabelColor,
        ),
      ),
    );
  }
}

class _QuillSvgIconPainter extends CustomPainter {
  const _QuillSvgIconPainter({
    required this.icon,
    required this.color,
    this.colorLabelColor,
  });

  final QuillIconType icon;
  final Color color;
  final Color? colorLabelColor;

  Paint _strokePaint({bool thin = false, bool transparent = false, bool colorLabel = false}) {
    final baseColor = (colorLabel && colorLabelColor != null) ? colorLabelColor! : color;
    final resolved = (transparent && !(colorLabel && colorLabelColor != null))
        ? baseColor.withValues(alpha: 0.4)
        : baseColor;
    return Paint()
      ..color = resolved
      ..style = PaintingStyle.stroke
      ..strokeWidth = thin ? 1.0 : 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }

  Paint _fillPaint({bool transparent = false, bool colorLabel = false}) {
    final baseColor = (colorLabel && colorLabelColor != null) ? colorLabelColor! : color;
    final resolved = (transparent && !(colorLabel && colorLabelColor != null))
        ? baseColor.withValues(alpha: 0.4)
        : baseColor;
    return Paint()
      ..color = resolved
      ..style = PaintingStyle.fill;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 18.0, size.height / 18.0);
    switch (icon) {
      case QuillIconType.alignCenter:
        _paintAlignCenter(canvas);
      case QuillIconType.alignJustify:
        _paintAlignJustify(canvas);
      case QuillIconType.alignLeft:
        _paintAlignLeft(canvas);
      case QuillIconType.alignRight:
        _paintAlignRight(canvas);
      case QuillIconType.background:
        _paintBackground(canvas);
      case QuillIconType.blockquote:
        _paintBlockquote(canvas);
      case QuillIconType.bold:
        _paintBold(canvas);
      case QuillIconType.clean:
        _paintClean(canvas);
      case QuillIconType.code:
        _paintCode(canvas);
      case QuillIconType.color:
        _paintColor(canvas);
      case QuillIconType.directionLtr:
        _paintDirectionLtr(canvas);
      case QuillIconType.directionRtl:
        _paintDirectionRtl(canvas);
      case QuillIconType.dropdown:
        _paintDropdown(canvas);
      case QuillIconType.formula:
        _paintFormula(canvas);
      case QuillIconType.header:
        _paintHeader(canvas);
      case QuillIconType.header2:
        _paintHeader2(canvas);
      case QuillIconType.image:
        _paintImage(canvas);
      case QuillIconType.indent:
        _paintIndent(canvas);
      case QuillIconType.italic:
        _paintItalic(canvas);
      case QuillIconType.link:
        _paintLink(canvas);
      case QuillIconType.listBullet:
        _paintListBullet(canvas);
      case QuillIconType.listCheck:
        _paintListCheck(canvas);
      case QuillIconType.listOrdered:
        _paintListOrdered(canvas);
      case QuillIconType.outdent:
        _paintOutdent(canvas);
      case QuillIconType.strike:
        _paintStrike(canvas);
      case QuillIconType.subscript:
        _paintSubscript(canvas);
      case QuillIconType.superscript:
        _paintSuperscript(canvas);
      case QuillIconType.underline:
        _paintUnderline(canvas);
      case QuillIconType.video:
        _paintVideo(canvas);
    }
    canvas.restore();
  }

  void _paintAlignCenter(Canvas canvas) {
    canvas.drawLine(const Offset(15, 9), const Offset(3, 9), _strokePaint());
    canvas.drawLine(const Offset(14, 14), const Offset(4, 14), _strokePaint());
    canvas.drawLine(const Offset(12, 4), const Offset(6, 4), _strokePaint());
  }

  void _paintAlignJustify(Canvas canvas) {
    canvas.drawLine(const Offset(15, 9), const Offset(3, 9), _strokePaint());
    canvas.drawLine(const Offset(15, 14), const Offset(3, 14), _strokePaint());
    canvas.drawLine(const Offset(15, 4), const Offset(3, 4), _strokePaint());
  }

  void _paintAlignLeft(Canvas canvas) {
    canvas.drawLine(const Offset(3, 9), const Offset(15, 9), _strokePaint());
    canvas.drawLine(const Offset(3, 14), const Offset(13, 14), _strokePaint());
    canvas.drawLine(const Offset(3, 4), const Offset(9, 4), _strokePaint());
  }

  void _paintAlignRight(Canvas canvas) {
    canvas.drawLine(const Offset(15, 9), const Offset(3, 9), _strokePaint());
    canvas.drawLine(const Offset(15, 14), const Offset(5, 14), _strokePaint());
    canvas.drawLine(const Offset(15, 4), const Offset(9, 4), _strokePaint());
  }

  void _paintBackground(Canvas canvas) {
    {
      final p = Path()
        ..moveTo(6, 6.868)
        ..lineTo(6, 6)
        ..lineTo(5, 6)
        ..lineTo(5, 7)
        ..lineTo(5.942, 7)
        ..lineTo(6, 6.868)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(4, 4, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(6.817, 5)
        ..lineTo(6, 5)
        ..lineTo(6, 6)
        ..lineTo(6.38, 6)
        ..lineTo(6.817, 5)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(2, 6, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(3, 5, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(4, 7, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(4, 11.439)
        ..lineTo(4, 11)
        ..lineTo(3, 11)
        ..lineTo(3, 12)
        ..lineTo(3.755, 12)
        ..lineTo(4, 11.439)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(2, 12, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(2, 9, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(2, 15, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(4.63, 10)
        ..lineTo(4, 10)
        ..lineTo(4, 11)
        ..lineTo(4.192, 11)
        ..lineTo(4.63, 10)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(3, 8, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path();
      p.moveTo(10.832, 4.2);
      p.lineTo(11, 4.582);
      p.lineTo(11, 4);
      p.lineTo(10.708, 4);
      p.arcToPoint(const Offset(10.832, 4.2), radius: const Radius.elliptical(1.948, 1.948), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    {
      final p = Path();
      p.moveTo(7, 4.582);
      p.lineTo(7.168, 4.2);
      p.arcToPoint(const Offset(7.292, 4), radius: const Radius.elliptical(1.929, 1.929), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(7, 4);
      p.lineTo(7, 4.582);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    {
      final p = Path();
      p.moveTo(8, 13);
      p.lineTo(7.683, 13);
      p.lineTo(7.332, 13.8);
      p.arcToPoint(const Offset(7.208, 14), radius: const Radius.elliptical(1.933, 1.933), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(8, 14);
      p.lineTo(8, 13);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(12, 2, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(11, 3, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path();
      p.moveTo(9, 3);
      p.lineTo(8, 3);
      p.lineTo(8, 3.282);
      p.arcToPoint(const Offset(9, 3), radius: const Radius.elliptical(1.985, 1.985), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(2, 3, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(6, 2, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(3, 2, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(5, 3, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(9, 2, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(15, 14, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(13.447, 10.174)
        ..lineTo(13.469, 10.225)
        ..lineTo(13.472, 10.232)
        ..lineTo(13.808, 11)
        ..lineTo(14, 11)
        ..lineTo(14, 10)
        ..lineTo(13.37, 10)
        ..lineTo(13.447, 10.174)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(13, 7, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(15, 5, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(14, 6, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(15, 8, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(14, 9, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path();
      p.moveTo(3.775, 14);
      p.lineTo(3, 14);
      p.lineTo(3, 15);
      p.lineTo(4, 15);
      p.lineTo(4, 14.314);
      p.arcToPoint(const Offset(3.775, 14), radius: const Radius.elliptical(1.97, 1.97), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(14, 3, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(12, 6.868)
        ..lineTo(12, 6)
        ..lineTo(11.62, 6)
        ..lineTo(12, 6.868)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(15, 2, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(12, 5, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(13, 4, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(12.933, 9)
        ..lineTo(13, 9)
        ..lineTo(13, 8)
        ..lineTo(12.495, 8)
        ..lineTo(12.933, 9)
        ..close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(9, 14, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(8, 15, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path();
      p.moveTo(6, 14.926);
      p.lineTo(6, 15);
      p.lineTo(7, 15);
      p.lineTo(7, 14.316);
      p.arcToPoint(const Offset(6, 14.926), radius: const Radius.elliptical(1.993, 1.993), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(5, 15, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path();
      p.moveTo(10.668, 13.8);
      p.lineTo(10.317, 13);
      p.lineTo(10, 13);
      p.lineTo(10, 14);
      p.lineTo(10.792, 14);
      p.arcToPoint(const Offset(10.668, 13.8), radius: const Radius.elliptical(1.947, 1.947), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(11, 15, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path();
      p.moveTo(14.332, 12.2);
      p.arcToPoint(const Offset(14.498, 13), radius: const Radius.elliptical(1.99, 1.99), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(15, 13);
      p.lineTo(15, 12);
      p.lineTo(14.245, 12);
      p.close();
      canvas.drawPath(p, _fillPaint(colorLabel: true));
    }
    canvas.drawRect(const Rect.fromLTWH(14, 15, 1, 1), _fillPaint(colorLabel: true));
    canvas.drawRect(const Rect.fromLTWH(15, 11, 1, 1), _fillPaint(colorLabel: true));
    {
      final p = Path()
        ..moveTo(5.5, 13)
        ..lineTo(9, 5)
        ..lineTo(12.5, 13);
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(11.63, 11), const Offset(6.38, 11), _strokePaint());
  }

  void _paintBlockquote(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(4, 5, 3, 3), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(4, 5, 3, 3), _strokePaint());
    canvas.drawRect(const Rect.fromLTWH(11, 5, 3, 3), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(11, 5, 3, 3), _strokePaint());
    {
      final p = Path();
      p.moveTo(7, 8);
      p.cubicTo(7, 12.031, 4, 13, 4, 13);
      canvas.drawPath(p, _strokePaint());
    }
    {
      final p = Path();
      p.moveTo(14, 8);
      p.cubicTo(14, 12.031, 11, 13, 11, 13);
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintBold(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(5, 4);
      p.lineTo(9.5, 4);
      p.arcToPoint(const Offset(12, 6.5), radius: const Radius.elliptical(2.5, 2.5), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(12, 6.5);
      p.arcToPoint(const Offset(9.5, 9), radius: const Radius.elliptical(2.5, 2.5), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(5, 9);
      p.lineTo(5, 9);
      p.lineTo(5, 4);
      p.lineTo(5, 4);
      p.close();
      canvas.drawPath(p, _strokePaint());
    }
    {
      final p = Path();
      p.moveTo(5, 9);
      p.lineTo(10.5, 9);
      p.arcToPoint(const Offset(13, 11.5), radius: const Radius.elliptical(2.5, 2.5), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(13, 11.5);
      p.arcToPoint(const Offset(10.5, 14), radius: const Radius.elliptical(2.5, 2.5), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(5, 14);
      p.lineTo(5, 14);
      p.lineTo(5, 9);
      p.lineTo(5, 9);
      p.close();
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintClean(Canvas canvas) {
    canvas.drawLine(const Offset(5, 3), const Offset(13, 3), _strokePaint());
    canvas.drawLine(const Offset(6, 12), const Offset(9.35, 3), _strokePaint());
    canvas.drawLine(const Offset(11, 11), const Offset(15, 15), _strokePaint());
    canvas.drawLine(const Offset(15, 11), const Offset(11, 15), _strokePaint());
    canvas.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(2, 14, 7, 1), topLeft: const Radius.elliptical(0.5, 0.5), topRight: const Radius.elliptical(0.5, 0.5), bottomLeft: const Radius.elliptical(0.5, 0.5), bottomRight: const Radius.elliptical(0.5, 0.5)), _fillPaint());
  }

  void _paintCode(Canvas canvas) {
    {
      final p = Path()
        ..moveTo(5, 7)
        ..lineTo(3, 9)
        ..lineTo(5, 11);
      canvas.drawPath(p, _strokePaint());
    }
    {
      final p = Path()
        ..moveTo(13, 7)
        ..lineTo(15, 9)
        ..lineTo(13, 11);
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(10, 5), const Offset(8, 13), _strokePaint());
  }

  void _paintColor(Canvas canvas) {
    canvas.drawLine(const Offset(3, 15), const Offset(15, 15), _strokePaint(transparent: true, colorLabel: true));
    {
      final p = Path()
        ..moveTo(5.5, 11)
        ..lineTo(9, 3)
        ..lineTo(12.5, 11);
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(11.63, 9), const Offset(6.38, 9), _strokePaint());
  }

  void _paintDirectionLtr(Canvas canvas) {
    {
      final p = Path()
        ..moveTo(3, 11)
        ..lineTo(5, 9)
        ..lineTo(3, 7)
        ..lineTo(3, 11)
        ..close();
      canvas.drawPath(p, _fillPaint());
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(15, 4), const Offset(11, 4), _strokePaint());
    {
      final p = Path();
      p.moveTo(11, 3);
      p.arcToPoint(const Offset(11, 9), radius: const Radius.elliptical(3, 3), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(12, 9);
      p.lineTo(12, 3);
      p.lineTo(11, 3);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    canvas.drawRect(const Rect.fromLTWH(11, 4, 1, 11), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(13, 4, 1, 11), _fillPaint());
  }

  void _paintDirectionRtl(Canvas canvas) {
    {
      final p = Path()
        ..moveTo(15, 12)
        ..lineTo(13, 10)
        ..lineTo(15, 8)
        ..lineTo(15, 12)
        ..close();
      canvas.drawPath(p, _fillPaint());
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(9, 4), const Offset(5, 4), _strokePaint());
    {
      final p = Path();
      p.moveTo(5, 3);
      p.arcToPoint(const Offset(5, 9), radius: const Radius.elliptical(3, 3), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(6, 9);
      p.lineTo(6, 3);
      p.lineTo(5, 3);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    canvas.drawRect(const Rect.fromLTWH(5, 4, 1, 11), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(7, 4, 1, 11), _fillPaint());
  }

  void _paintDropdown(Canvas canvas) {
    {
      final p = Path()
        ..moveTo(7, 11)
        ..lineTo(9, 13)
        ..lineTo(11, 11)
        ..lineTo(7, 11)
        ..close();
      canvas.drawPath(p, _strokePaint());
    }
    {
      final p = Path()
        ..moveTo(7, 7)
        ..lineTo(9, 5)
        ..lineTo(11, 7)
        ..lineTo(7, 7)
        ..close();
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintFormula(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(11.759, 2.482);
      p.arcToPoint(const Offset(8.229, 3.089), radius: const Radius.elliptical(2.561, 2.561), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(6.8, 6.2), radius: const Radius.elliptical(7.656, 7.656), rotation: 0, largeArc: false, clockwise: false);
      p.cubicTo(6.109, 9.188, 5.275, 14.677, 4.15, 14.927);
      p.arcToPoint(const Offset(2.85, 13.994), radius: const Radius.elliptical(1.545, 1.545), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(2, 15.036), radius: const Radius.elliptical(0.922, 0.922), rotation: 0, largeArc: false, clockwise: false);
      p.cubicTo(2, 15.036, 1.954, 16, 4.119, 16);
      p.cubicTo(6.284, 16, 7.21, 13.309, 7.819, 10.447);
      p.cubicTo(7.996, 9.621, 8.179, 8.721, 8.373, 7.847);
      p.lineTo(8.775, 6.2);
      p.cubicTo(9.156, 4.779, 9.582, 3.679, 10.081, 3.524);
      p.arcToPoint(const Offset(11.101, 4.084), radius: const Radius.elliptical(1.014, 1.014), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(11.759, 2.482), radius: const Radius.elliptical(0.966, 0.966), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    canvas.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(5.15, 6.2, 5, 1.6), topLeft: const Radius.elliptical(0.8, 0.8), topRight: const Radius.elliptical(0.8, 0.8), bottomLeft: const Radius.elliptical(0.8, 0.8), bottomRight: const Radius.elliptical(0.8, 0.8)), _fillPaint());
    {
      final p = Path();
      p.moveTo(13.663, 12.027);
      p.arcToPoint(const Offset(13.929, 11.751), radius: const Radius.elliptical(1.662, 1.662), rotation: 0, largeArc: false, clockwise: true);
      p.quadraticBezierTo(14.122, 11.82, 14.385, 11.889);
      p.arcToPoint(const Offset(14.92, 11.958), radius: const Radius.elliptical(2.1, 2.1), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(15.687, 11.658), radius: const Radius.elliptical(1.075, 1.075), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(16.001, 10.858), radius: const Radius.elliptical(1.044, 1.044), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(15.763, 10.239), radius: const Radius.elliptical(0.84, 0.84), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(15.169, 10), radius: const Radius.elliptical(0.8, 0.8), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(14.388, 10.3), radius: const Radius.elliptical(1.154, 1.154), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(13.607, 11.3), radius: const Radius.elliptical(4.607, 4.607), rotation: 0, largeArc: false, clockwise: false);
      p.quadraticBezierTo(13.516, 11.45, 13.389, 11.646);
      p.lineTo(13.143, 12.026);
      p.cubicTo(13.075, 11.738, 13.006, 11.444, 12.931, 11.141);
      p.cubicTo(12.472, 9.294, 10.437, 10.157, 9.99, 10.341);
      p.cubicTo(9.508, 10.541, 9.637, 10.988, 9.896, 10.87);
      p.arcToPoint(const Offset(11.177, 11.455), radius: const Radius.elliptical(0.869, 0.869), rotation: 0, largeArc: false, clockwise: true);
      p.cubicTo(11.394, 12.206, 11.554, 12.891, 11.704, 13.493);
      p.arcToPoint(const Offset(11.342, 13.96), radius: const Radius.elliptical(5.688, 5.688), rotation: 0, largeArc: false, clockwise: true);
      p.arcToPoint(const Offset(11.078, 14.231), radius: const Radius.elliptical(2.69, 2.69), rotation: 0, largeArc: false, clockwise: true);
      p.quadraticBezierTo(10.857, 14.151, 10.607, 14.084);
      p.arcToPoint(const Offset(10.085, 14.018), radius: const Radius.elliptical(2.029, 2.029), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(9.317, 14.318), radius: const Radius.elliptical(1.079, 1.079), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(9, 15.131), radius: const Radius.elliptical(1.058, 1.058), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(9.832, 15.983), radius: const Radius.elliptical(0.82, 0.82), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(10.619, 15.683), radius: const Radius.elliptical(1.134, 1.134), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(11.395, 14.69), radius: const Radius.elliptical(5.11, 5.11), rotation: 0, largeArc: false, clockwise: false);
      p.quadraticBezierTo(11.536, 14.471, 11.61, 14.35);
      p.cubicTo(11.656, 14.274, 11.732, 14.156, 11.833, 14.004);
      p.arcToPoint(const Offset(12.751, 15.73), radius: const Radius.elliptical(2.786, 2.786), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(15.127, 15.545), radius: const Radius.elliptical(2.582, 2.582), rotation: 0, largeArc: false, clockwise: false);
      p.cubicTo(15.444, 15.364, 15.339, 14.98, 15.127, 15.051);
      p.arcToPoint(const Offset(14.176, 15), radius: const Radius.elliptical(0.807, 0.807), rotation: 0, largeArc: false, clockwise: true);
      p.arcToPoint(const Offset(13.263, 12.554), radius: const Radius.elliptical(5.159, 5.159), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(13.263, 12.554);
      p.quadraticBezierTo(13.487, 12.24, 13.663, 12.027);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintHeader(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(10, 4);
      p.lineTo(10, 14);
      p.arcToPoint(const Offset(8, 14), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(8, 10);
      p.lineTo(3, 10);
      p.lineTo(3, 14);
      p.arcToPoint(const Offset(1, 14), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(1, 4);
      p.arcToPoint(const Offset(3, 4), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(3, 8);
      p.lineTo(8, 8);
      p.lineTo(8, 4);
      p.arcToPoint(const Offset(10, 4), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      p.moveTo(16.0679, 13.209);
      p.lineTo(14.9898, 13.209);
      p.lineTo(14.9898, 7.5986);
      p.arcToPoint(const Offset(14.3848, 6.9932), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(13.7573, 6.9932);
      p.arcToPoint(const Offset(13.0093, 7.29), radius: const Radius.elliptical(1.0112, 1.0112), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(11.645, 8.5664);
      p.arcToPoint(const Offset(11.623, 9.4248), radius: const Radius.elliptical(0.5435, 0.5435), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(11.9091, 9.7324);
      p.arcToPoint(const Offset(12.7563, 9.7656), radius: const Radius.elliptical(0.5386, 0.5386), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(12.8554, 9.6777);
      p.arcToPoint(const Offset(13.0971, 9.3252), radius: const Radius.elliptical(1.2137, 1.2137), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(13.1196, 9.3252);
      p.cubicTo(13.1196, 9.3252, 13.1083, 9.6338, 13.1083, 9.9307);
      p.lineTo(13.1083, 13.209);
      p.lineTo(12.041, 13.209);
      p.arcToPoint(const Offset(11.436, 13.8145), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(11.436, 14.2539);
      p.arcToPoint(const Offset(12.041, 14.8594), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(16.0679, 14.8594);
      p.arcToPoint(const Offset(16.6729, 14.2539), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(16.6729, 13.8145);
      p.arcToPoint(const Offset(16.0679, 13.209), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintHeader2(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(16.7398, 13.8145);
      p.lineTo(16.7398, 14.2539);
      p.arcToPoint(const Offset(16.1348, 14.8594), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(11.855, 14.8594);
      p.arcToPoint(const Offset(11.2061, 14.2539), radius: const Radius.elliptical(0.5839, 0.5839), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(11.2061, 14.0127);
      p.cubicTo(11.2061, 11.1074, 14.6055, 10.5908, 14.6055, 9.458);
      p.arcToPoint(const Offset(13.7583, 8.6768), radius: const Radius.elliptical(0.7768, 0.7768), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.9224, 9.0615), radius: const Radius.elliptical(1.1768, 1.1768), rotation: 0, largeArc: false, clockwise: false);
      p.cubicTo(12.6475, 9.3252, 12.3614, 9.4355, 12.0645, 9.1934);
      p.lineTo(11.6353, 8.8526);
      p.cubicTo(11.3271, 8.6104, 11.25, 8.335, 11.481, 8.0381);
      p.arcToPoint(const Offset(13.9346, 6.8613), radius: const Radius.elliptical(2.9716, 2.9716), rotation: 0, largeArc: false, clockwise: true);
      p.arcToPoint(const Offset(16.6186, 9.2705), radius: const Radius.elliptical(2.4539, 2.4539), rotation: 0, largeArc: false, clockwise: true);
      p.cubicTo(16.6186, 11.7236, 13.4394, 12.1973, 13.3403, 13.209);
      p.lineTo(16.1348, 13.209);
      p.arcToPoint(const Offset(16.7398, 13.8145), radius: const Radius.elliptical(0.5409, 0.5409), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      p.moveTo(9, 3);
      p.arcToPoint(const Offset(8, 4), radius: const Radius.elliptical(0.9997, 0.9997), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(8, 8);
      p.lineTo(3, 8);
      p.lineTo(3, 4);
      p.arcToPoint(const Offset(1, 4), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(1, 14);
      p.arcToPoint(const Offset(3, 14), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(3, 10);
      p.lineTo(8, 10);
      p.lineTo(8, 14);
      p.arcToPoint(const Offset(10, 14), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(10, 4);
      p.arcToPoint(const Offset(9, 3), radius: const Radius.elliptical(0.9997, 0.9997), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintImage(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(3, 4, 12, 10), _strokePaint());
    canvas.drawCircle(const Offset(6, 7), 1, _fillPaint());
    {
      final p = Path()
        ..moveTo(5, 12)
        ..lineTo(5, 11)
        ..lineTo(7, 9)
        ..lineTo(8, 10)
        ..lineTo(11, 7)
        ..lineTo(13, 9)
        ..lineTo(13, 12)
        ..lineTo(5, 12);
      p.fillType = PathFillType.evenOdd;
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintIndent(Canvas canvas) {
    canvas.drawLine(const Offset(3, 14), const Offset(15, 14), _strokePaint());
    canvas.drawLine(const Offset(3, 4), const Offset(15, 4), _strokePaint());
    canvas.drawLine(const Offset(9, 9), const Offset(15, 9), _strokePaint());
    {
      final p = Path()
        ..moveTo(3, 7)
        ..lineTo(3, 11)
        ..lineTo(5, 9)
        ..lineTo(3, 7);
      canvas.drawPath(p, _fillPaint());
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintItalic(Canvas canvas) {
    canvas.drawLine(const Offset(7, 4), const Offset(13, 4), _strokePaint());
    canvas.drawLine(const Offset(5, 14), const Offset(11, 14), _strokePaint());
    canvas.drawLine(const Offset(8, 14), const Offset(10, 4), _strokePaint());
  }

  void _paintLink(Canvas canvas) {
    canvas.drawLine(const Offset(7, 7), const Offset(11, 11), _strokePaint());
    {
      final p = Path();
      p.moveTo(8.9, 4.577);
      p.arcToPoint(const Offset(9.26, 9.256), radius: const Radius.elliptical(3.476, 3.476), rotation: 0, largeArc: false, clockwise: true);
      p.arcToPoint(const Offset(4.577, 8.9), radius: const Radius.elliptical(3.476, 3.476), rotation: 0, largeArc: false, clockwise: true);
      p.cubicTo(3.185, 7.5, 2.035, 6.4, 4.217, 4.217);
      p.cubicTo(6.399, 2.034, 7.5, 3.185, 8.9, 4.577);
      p.close();
      canvas.drawPath(p, _strokePaint());
    }
    {
      final p = Path();
      p.moveTo(13.423, 9.1);
      p.arcToPoint(const Offset(8.744, 8.74), radius: const Radius.elliptical(3.476, 3.476), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(9.104, 13.419), radius: const Radius.elliptical(3.476, 3.476), rotation: 0, largeArc: false, clockwise: false);
      p.cubicTo(10.496, 14.811, 11.604, 15.961, 13.783, 13.779);
      p.cubicTo(15.962, 11.597, 14.815, 10.5, 13.423, 9.1);
      p.close();
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintListBullet(Canvas canvas) {
    canvas.drawLine(const Offset(6, 4), const Offset(15, 4), _strokePaint());
    canvas.drawLine(const Offset(6, 9), const Offset(15, 9), _strokePaint());
    canvas.drawLine(const Offset(6, 14), const Offset(15, 14), _strokePaint());
    canvas.drawLine(const Offset(3, 4), const Offset(3, 4), _strokePaint());
    canvas.drawLine(const Offset(3, 9), const Offset(3, 9), _strokePaint());
    canvas.drawLine(const Offset(3, 14), const Offset(3, 14), _strokePaint());
  }

  void _paintListCheck(Canvas canvas) {
    canvas.drawLine(const Offset(9, 4), const Offset(15, 4), _strokePaint());
    {
      final p = Path()
        ..moveTo(3, 4)
        ..lineTo(4, 5)
        ..lineTo(6, 3);
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(9, 14), const Offset(15, 14), _strokePaint());
    {
      final p = Path()
        ..moveTo(3, 14)
        ..lineTo(4, 15)
        ..lineTo(6, 13);
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawLine(const Offset(9, 9), const Offset(15, 9), _strokePaint());
    {
      final p = Path()
        ..moveTo(3, 9)
        ..lineTo(4, 10)
        ..lineTo(6, 8);
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintListOrdered(Canvas canvas) {
    canvas.drawLine(const Offset(7, 4), const Offset(15, 4), _strokePaint());
    canvas.drawLine(const Offset(7, 9), const Offset(15, 9), _strokePaint());
    canvas.drawLine(const Offset(7, 14), const Offset(15, 14), _strokePaint());
    canvas.drawLine(const Offset(2.5, 5.5), const Offset(4.5, 5.5), _strokePaint(thin: true));
    {
      final p = Path();
      p.moveTo(3.5, 6);
      p.arcToPoint(const Offset(3, 5.5), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(3, 3.085);
      p.lineTo(2.724, 3.223);
      p.arcToPoint(const Offset(2.053, 3), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: true);
      p.cubicTo(1.929, 2.753, 2.03, 2.676, 2.277, 2.553);
      p.lineTo(3.277, 2.053);
      p.arcToPoint(const Offset(4, 2.5), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: true);
      p.lineTo(4, 5.5);
      p.arcToPoint(const Offset(3.5, 6), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: true);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    {
      final p = Path();
      p.moveTo(4.5, 10.5);
      p.lineTo(2.5, 10.5);
      p.cubicTo(2.5, 10.266, 4.35, 9.424, 4.35, 8.266);
      p.arcToPoint(const Offset(2.5, 8.156), radius: const Radius.elliptical(0.959, 0.959), rotation: 0, largeArc: false, clockwise: false);
      canvas.drawPath(p, _strokePaint(thin: true));
    }
    {
      final p = Path();
      p.moveTo(2.5, 14.846);
      p.arcToPoint(const Offset(4.35, 14.737), radius: const Radius.elliptical(0.959, 0.959), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(3.75, 14), radius: const Radius.elliptical(0.7, 0.7), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(4.35, 13.264), radius: const Radius.elliptical(0.688, 0.688), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(2.5, 13.155), radius: const Radius.elliptical(0.959, 0.959), rotation: 0, largeArc: false, clockwise: false);
      canvas.drawPath(p, _strokePaint(thin: true));
    }
  }

  void _paintOutdent(Canvas canvas) {
    canvas.drawLine(const Offset(3, 14), const Offset(15, 14), _strokePaint());
    canvas.drawLine(const Offset(3, 4), const Offset(15, 4), _strokePaint());
    canvas.drawLine(const Offset(9, 9), const Offset(15, 9), _strokePaint());
    {
      final p = Path()
        ..moveTo(5, 7)
        ..lineTo(5, 11)
        ..lineTo(3, 9)
        ..lineTo(5, 7);
      canvas.drawPath(p, _strokePaint());
    }
  }

  void _paintStrike(Canvas canvas) {
    canvas.drawLine(const Offset(15.5, 8.5), const Offset(2.5, 9.5), _strokePaint(thin: true));
    {
      final p = Path();
      p.moveTo(9.007, 8);
      p.cubicTo(6.542, 7.791, 6, 7.519, 6, 6.5);
      p.cubicTo(6, 5.792, 7.283, 5, 9, 5);
      p.cubicTo(10.571, 5, 11.765, 5.679, 11.969, 6.309);
      p.arcToPoint(const Offset(13.869, 5.692), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.cubicTo(13.356, 4.106, 11.354, 3, 9, 3);
      p.cubicTo(6.2, 3, 4, 4.538, 4, 6.5);
      p.arcToPoint(const Offset(4.5, 8.343), radius: const Radius.elliptical(3.2, 3.2), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    {
      final p = Path();
      p.moveTo(8.984, 10);
      p.cubicTo(11.457, 10.208, 12, 10.479, 12, 11.5);
      p.cubicTo(12, 12.208, 10.717, 13, 9, 13);
      p.cubicTo(7.429, 13, 6.235, 12.321, 6.031, 11.691);
      p.arcToPoint(const Offset(4.131, 12.308), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: true, clockwise: false);
      p.cubicTo(4.644, 13.894, 6.646, 15, 9, 15);
      p.cubicTo(11.8, 15, 14, 13.462, 14, 11.5);
      p.arcToPoint(const Offset(13.5, 9.657), radius: const Radius.elliptical(3.2, 3.2), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintSubscript(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(15.5, 15);
      p.lineTo(13.861, 15);
      p.arcToPoint(const Offset(15.775, 12.025), radius: const Radius.elliptical(3.858, 3.858), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(14.175, 10.274), radius: const Radius.elliptical(1.8, 1.8), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.021, 11.7), radius: const Radius.elliptical(1.921, 1.921), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.978, 11.991), radius: const Radius.elliptical(0.5001, 0.5001), rotation: 0, largeArc: true, clockwise: false);
      p.lineTo(12.978, 11.991);
      p.arcToPoint(const Offset(14.031, 11.266), radius: const Radius.elliptical(0.914, 0.914), rotation: 0, largeArc: false, clockwise: true);
      p.arcToPoint(const Offset(14.775, 12.028), radius: const Radius.elliptical(0.81, 0.81), rotation: 0, largeArc: false, clockwise: true);
      p.cubicTo(14.775, 13.104, 13.6053, 13.8978, 12.8353, 14.4588);
      p.arcToPoint(const Offset(12, 15.5), radius: const Radius.elliptical(1.4564, 1.4564), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.5, 16), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(15.5, 16);
      p.arcToPoint(const Offset(15.5, 15), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    {
      final p = Path();
      p.moveTo(9.65, 5.241);
      p.arcToPoint(const Offset(8.241, 5.349), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(6, 7.964);
      p.lineTo(3.759, 5.349);
      p.arcToPoint(const Offset(2.192, 6.5918), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.quadraticBezierTo(2.2154, 6.6213, 2.241, 6.649);
      p.lineTo(4.684, 9.5);
      p.lineTo(2.241, 12.35);
      p.arcToPoint(const Offset(3.71, 13.7072), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.quadraticBezierTo(3.7356, 13.6795, 3.759, 13.65);
      p.lineTo(6, 11.036);
      p.lineTo(8.241, 13.65);
      p.arcToPoint(const Offset(9.808, 12.4072), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: true, clockwise: false);
      p.quadraticBezierTo(9.7846, 12.3777, 9.759, 12.35);
      p.lineTo(7.316, 9.5);
      p.lineTo(9.759, 6.651);
      p.arcToPoint(const Offset(9.65, 5.241), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintSuperscript(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(15.5, 7);
      p.lineTo(13.861, 7);
      p.arcToPoint(const Offset(15.775, 4.025), radius: const Radius.elliptical(4.015, 4.015), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(14.175, 2.274), radius: const Radius.elliptical(1.8, 1.8), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.021, 3.7), radius: const Radius.elliptical(1.922, 1.922), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.978, 3.991), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: true, clockwise: false);
      p.arcToPoint(const Offset(14.031, 3.266), radius: const Radius.elliptical(0.917, 0.917), rotation: 0, largeArc: false, clockwise: true);
      p.arcToPoint(const Offset(14.775, 4.028), radius: const Radius.elliptical(0.81, 0.81), rotation: 0, largeArc: false, clockwise: true);
      p.cubicTo(14.775, 5.105, 13.611, 5.953, 12.841, 6.514);
      p.arcToPoint(const Offset(12, 7.5), radius: const Radius.elliptical(1.423, 1.423), rotation: 0, largeArc: false, clockwise: false);
      p.arcToPoint(const Offset(12.5, 8), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(15.5, 8);
      p.arcToPoint(const Offset(15.5, 7), radius: const Radius.elliptical(0.5, 0.5), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
    {
      final p = Path();
      p.moveTo(9.651, 5.241);
      p.arcToPoint(const Offset(8.241, 5.349), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(6, 7.964);
      p.lineTo(3.759, 5.349);
      p.arcToPoint(const Offset(2.24, 6.649), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: true, clockwise: false);
      p.lineTo(4.683, 9.5);
      p.lineTo(2.241, 12.35);
      p.arcToPoint(const Offset(3.76, 13.65), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: true, clockwise: false);
      p.lineTo(6, 11.036);
      p.lineTo(8.241, 13.65);
      p.arcToPoint(const Offset(9.76, 12.35), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(7.317, 9.5);
      p.lineTo(9.759, 6.651);
      p.arcToPoint(const Offset(9.651, 5.241), radius: const Radius.elliptical(1, 1), rotation: 0, largeArc: false, clockwise: false);
      p.close();
      canvas.drawPath(p, _fillPaint());
    }
  }

  void _paintUnderline(Canvas canvas) {
    {
      final p = Path();
      p.moveTo(5, 3);
      p.lineTo(5, 9);
      p.arcToPoint(const Offset(9, 13), radius: const Radius.elliptical(4.012, 4.012), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(9, 13);
      p.arcToPoint(const Offset(13, 9), radius: const Radius.elliptical(4.012, 4.012), rotation: 0, largeArc: false, clockwise: false);
      p.lineTo(13, 3);
      canvas.drawPath(p, _strokePaint());
    }
    canvas.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(3, 15, 12, 1), topLeft: const Radius.elliptical(0.5, 0.5), topRight: const Radius.elliptical(0.5, 0.5), bottomLeft: const Radius.elliptical(0.5, 0.5), bottomRight: const Radius.elliptical(0.5, 0.5)), _fillPaint());
  }

  void _paintVideo(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(3, 3, 12, 12), _strokePaint());
    canvas.drawRect(const Rect.fromLTWH(5, 3, 1, 12), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(12, 3, 1, 12), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(5, 8, 8, 2), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(3, 5, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(3, 7, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(3, 10, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(3, 12, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(12, 5, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(12, 7, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(12, 10, 3, 1), _fillPaint());
    canvas.drawRect(const Rect.fromLTWH(12, 12, 3, 1), _fillPaint());
  }

  @override
  bool shouldRepaint(covariant _QuillSvgIconPainter oldDelegate) {
    return icon != oldDelegate.icon ||
        color != oldDelegate.color ||
        colorLabelColor != oldDelegate.colorLabelColor;
  }
}
