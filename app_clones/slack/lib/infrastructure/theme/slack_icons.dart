import "package:material_ui/material_ui.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Slack-authentic formatting toolbar and composer glyph icons matching `S01`–`S05`.
abstract final class SlackIcons {
  static Widget bold({required Color color, double size = 15}) {
    return Text(
      "B",
      style: TextStyle(
        fontFamily: SlackTypography.primaryFontFamily,
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: color,
        height: 1.0,
      ),
    );
  }

  static Widget italic({required Color color, double size = 15}) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ItalicIconPainter(color),
    );
  }

  static Widget underline({required Color color, double size = 14.5}) {
    return Text(
      "U",
      style: TextStyle(
        fontFamily: SlackTypography.primaryFontFamily,
        fontSize: size,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.underline,
        decorationColor: color,
        color: color,
        height: 1.0,
      ),
    );
  }

  static Widget strikethrough({required Color color, double size = 14.5}) {
    return Text(
      "S",
      style: TextStyle(
        fontFamily: SlackTypography.primaryFontFamily,
        fontSize: size,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.lineThrough,
        decorationColor: color,
        color: color,
        height: 1.0,
      ),
    );
  }

  static Widget headingPilcrow({required Color color, double size = 14}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "¶",
          style: TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontSize: size + 1,
            fontWeight: FontWeight.w500,
            color: color,
            height: 1.0,
          ),
        ),
        Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: color),
      ],
    );
  }

  static Widget blockquote({required Color color, double size = 16}) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BlockquoteIconPainter(color),
    );
  }

  static Widget codeBlock({required Color color, double size = 16}) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CodeBlockIconPainter(color),
    );
  }

  static Widget divider({required Color color, double size = 16}) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DividerIconPainter(color),
    );
  }

  static Widget slashShortcut({required Color color, double size = 16}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.25),
        borderRadius: BorderRadius.circular(3.5),
      ),
      alignment: Alignment.center,
      child: Text(
        "/",
        style: TextStyle(
          fontFamily: SlackTypography.monospaceFontFamily,
          fontSize: size * 0.65,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.0,
        ),
      ),
    );
  }

  static Widget formatToggleAa({
    required Color color,
    required bool isActive,
  }) {
    return Text(
      "Aa",
      style: TextStyle(
        fontFamily: SlackTypography.primaryFontFamily,
        fontSize: 13.5,
        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
        color: color,
        decoration: isActive ? TextDecoration.underline : TextDecoration.none,
        decorationColor: color,
        decorationThickness: 1.5,
        height: 1.1,
      ),
    );
  }

  /// Brand workspace emblem rendered in the top-left of the primary nav rail (`S01`).
  static Widget workspaceEmblem({
    double size = 36,
    String label = "A1",
    Color backgroundColor = const Color(0xFF1EC8B5),
    Color foregroundColor = const Color(0xFF1D1C1D),
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: SlackTypography.primaryFontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: foregroundColor,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}

class _BlockquoteIconPainter extends CustomPainter {
  const _BlockquoteIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    // Vertical left bar
    canvas.drawLine(
      Offset(size.width * 0.16, size.height * 0.18),
      Offset(size.width * 0.16, size.height * 0.82),
      paint..strokeWidth = 2.0,
    );

    paint.strokeWidth = 1.4;
    // Three horizontal text lines
    for (final yFactor in [0.26, 0.50, 0.74]) {
      final endX = yFactor == 0.74 ? size.width * 0.68 : size.width * 0.88;
      canvas.drawLine(
        Offset(size.width * 0.38, size.height * yFactor),
        Offset(endX, size.height * yFactor),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BlockquoteIconPainter oldDelegate) => oldDelegate.color != color;
}

class _CodeBlockIconPainter extends CustomPainter {
  const _CodeBlockIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 2.5, size.width - 3, size.height - 5),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(rect, borderPaint);

    final chevronPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cy = size.height * 0.5;
    // Left `<`
    final leftPath = Path()
      ..moveTo(size.width * 0.40, cy - 2.6)
      ..lineTo(size.width * 0.25, cy)
      ..lineTo(size.width * 0.40, cy + 2.6);
    canvas.drawPath(leftPath, chevronPaint);

    // Right `>`
    final rightPath = Path()
      ..moveTo(size.width * 0.60, cy - 2.6)
      ..lineTo(size.width * 0.75, cy)
      ..lineTo(size.width * 0.60, cy + 2.6);
    canvas.drawPath(rightPath, chevronPaint);
  }

  @override
  bool shouldRepaint(_CodeBlockIconPainter oldDelegate) => oldDelegate.color != color;
}

class _DividerIconPainter extends CustomPainter {
  const _DividerIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Top short bar, center full divider, bottom short bar (matches S03/S05 divider icon)
    canvas
      ..drawLine(
        Offset(size.width * 0.26, size.height * 0.24),
        Offset(size.width * 0.74, size.height * 0.24),
        paint,
      )
      ..drawLine(
        Offset(size.width * 0.12, size.height * 0.50),
        Offset(size.width * 0.88, size.height * 0.50),
        paint..strokeWidth = 1.8,
      )
      ..drawLine(
        Offset(size.width * 0.26, size.height * 0.76),
        Offset(size.width * 0.74, size.height * 0.76),
        paint..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_DividerIconPainter oldDelegate) => oldDelegate.color != color;
}

class _ItalicIconPainter extends CustomPainter {
  const _ItalicIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final topY = size.height * 0.22;
    final bottomY = size.height * 0.78;
    // Top serif bar
    canvas
      ..drawLine(
        Offset(size.width * 0.42, topY),
        Offset(size.width * 0.74, topY),
        paint,
      )
      // Slanted italic stem
      ..drawLine(
        Offset(size.width * 0.58, topY),
        Offset(size.width * 0.42, bottomY),
        paint,
      )
      // Bottom serif bar
      ..drawLine(
        Offset(size.width * 0.26, bottomY),
        Offset(size.width * 0.58, bottomY),
        paint,
      );
  }

  @override
  bool shouldRepaint(_ItalicIconPainter oldDelegate) => oldDelegate.color != color;
}
