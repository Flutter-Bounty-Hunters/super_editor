import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Authentic Antigravity prism `A` emblem rendered via [CustomPainter] (`S01`).
class AntigravityLogoMark extends StatelessWidget {
  const AntigravityLogoMark({
    super.key,
    this.size = 18.0,
    this.monochrome = true,
  });

  final double size;
  final bool monochrome;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AntigravityLogoPainter(monochrome: monochrome),
      ),
    );
  }
}

class _AntigravityLogoPainter extends CustomPainter {
  const _AntigravityLogoPainter({required this.monochrome});

  final bool monochrome;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.50, h * 0.08)
      ..cubicTo(w * 0.63, h * 0.34, w * 0.78, h * 0.65, w * 0.90, h * 0.88)
      ..cubicTo(w * 0.92, h * 0.93, w * 0.85, h * 0.96, w * 0.79, h * 0.91)
      ..cubicTo(w * 0.68, h * 0.80, w * 0.58, h * 0.72, w * 0.50, h * 0.72)
      ..cubicTo(w * 0.42, h * 0.72, w * 0.32, h * 0.80, w * 0.21, h * 0.91)
      ..cubicTo(w * 0.15, h * 0.96, w * 0.08, h * 0.93, w * 0.10, h * 0.88)
      ..cubicTo(w * 0.22, h * 0.65, w * 0.37, h * 0.34, w * 0.50, h * 0.08)
      ..close();

    final paint = Paint()..style = PaintingStyle.fill;
    if (monochrome) {
      paint.color = AntigravityColors.textPrimary;
    } else {
      paint.shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF3B82F6),
          Color(0xFF4F6DF5),
          Color(0xFF60A5FA),
          Color(0xFFEA4335),
          Color(0xFFFBBC05),
        ],
        stops: [0.0, 0.35, 0.62, 0.84, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    }

    canvas.drawPath(path, paint);

    // Cutout inner arch so it forms the iconic Antigravity A arch
    final innerArch = Path()
      ..moveTo(w * 0.50, h * 0.36)
      ..lineTo(w * 0.64, h * 0.66)
      ..quadraticBezierTo(w * 0.50, h * 0.59, w * 0.36, h * 0.66)
      ..close();

    canvas.drawPath(
      innerArch,
      Paint()..color = monochrome ? AntigravityColors.sidebarAndTitlebar : Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _AntigravityLogoPainter oldDelegate) {
    return oldDelegate.monochrome != monochrome;
  }
}

/// Compact inline file-type badge (`JS`, `M↓`, `{}`, `DART`, folder, doc) matching `S03`, `S06`, `S07`, `S15`.
class FileTypeBadge extends StatelessWidget {
  const FileTypeBadge({
    super.key,
    required this.filename,
    this.isFolder = false,
    this.isRule = false,
    this.isPlugin = false,
    this.isConversation = false,
    this.size = 14.0,
  });

  final String filename;
  final bool isFolder;
  final bool isRule;
  final bool isPlugin;
  final bool isConversation;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (isFolder) {
      return Icon(Icons.folder_outlined, size: size, color: AntigravityColors.textMuted);
    }
    if (isRule) {
      return Icon(Icons.book_outlined, size: size, color: AntigravityColors.textSecondary);
    }
    if (isPlugin) {
      return Icon(Icons.local_fire_department_rounded, size: size, color: const Color(0xFFFFA000));
    }
    if (isConversation) {
      return Icon(Icons.chat_bubble_outline_rounded, size: size, color: AntigravityColors.textSecondary);
    }

    final lower = filename.toLowerCase();
    if (lower.endsWith(".js") || lower.endsWith(".ts")) {
      return Text(
        lower.endsWith(".ts") ? "TS" : "JS",
        style: TextStyle(
          color: lower.endsWith(".ts") ? const Color(0xFF4B9CE8) : AntigravityColors.fileBadgeJs,
          fontSize: size * 0.72,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          height: 1.0,
          fontFamily: AntigravityTypography.sansFamily,
        ),
      );
    }
    if (lower.endsWith(".md")) {
      return Text(
        "M↓",
        style: TextStyle(
          color: AntigravityColors.fileBadgeMd,
          fontSize: size * 0.75,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          height: 1.0,
          fontFamily: AntigravityTypography.sansFamily,
        ),
      );
    }
    if (lower.endsWith(".json")) {
      return Text(
        "{}",
        style: TextStyle(
          color: AntigravityColors.fileBadgeJson,
          fontSize: size * 0.78,
          fontWeight: FontWeight.w700,
          height: 1.0,
          fontFamily: AntigravityTypography.monoFamily,
        ),
      );
    }
    if (lower.endsWith(".dart")) {
      return Icon(Icons.code_rounded, size: size, color: AntigravityColors.fileBadgeDart);
    }
    return Icon(Icons.description_outlined, size: size, color: AntigravityColors.textSecondary);
  }
}

/// Returns the monochrome outline icon matching real Antigravity's `/` slash command menu (`S19`, `S21`).
IconData slashCommandIcon(String commandName) {
  switch (commandName) {
    case "btw":
      return Icons.add_comment_outlined;
    case "goal":
      return Icons.timer_outlined;
    case "compact":
      return Icons.unfold_less_rounded;
    case "schedule":
      return Icons.schedule_outlined;
    case "browser":
      return Icons.language_rounded;
    case "plan":
      return Icons.list_alt_rounded;
    case "grill-me":
      return Icons.chat_outlined;
    case "teamwork":
    case "swarm":
      return Icons.account_tree_outlined;
    case "learn":
      return Icons.lightbulb_outline_rounded;
    case "boost":
      return Icons.bolt_rounded;
    case "generative_ui":
      return Icons.auto_awesome_outlined;
    default:
      return Icons.terminal_rounded;
  }
}

/// Borderless, transparent inline token rendered directly inside the composer text flow
/// and sent user prompt bubbles (`S03`, `S07`, `S21`).
class AntigravityInlineTokenWidget extends StatelessWidget {
  const AntigravityInlineTokenWidget({
    super.key,
    required this.label,
    required this.isCommand,
    this.isFolder = false,
    this.isRule = false,
    this.isPlugin = false,
    this.isConversation = false,
    this.fontSize = AntigravityTypography.composerFontSize,
    this.fontWeight = FontWeight.w500,
    this.iconSize = 14.5,
  });

  final String label;
  final bool isCommand;
  final bool isFolder;
  final bool isRule;
  final bool isPlugin;
  final bool isConversation;
  final double fontSize;
  final FontWeight fontWeight;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCommand)
          Icon(
            slashCommandIcon(label),
            size: iconSize,
            color: const Color(0xFF9A9BA5),
          )
        else
          FileTypeBadge(
            filename: label,
            isFolder: isFolder,
            isRule: isRule,
            isPlugin: isPlugin,
            isConversation: isConversation,
            size: iconSize,
          ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: AntigravityColors.textPrimary,
            fontSize: fontSize,
            fontWeight: fontWeight,
            fontFamily: AntigravityTypography.sansFamily,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

/// Circular Voice Mode button icon (waveform bars + sparkle) matching `S05` and `S08`.
class VoiceOrbIcon extends StatelessWidget {
  const VoiceOrbIcon({
    super.key,
    this.size = 18.0,
    this.color = const Color(0xFF0B0B0D),
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VoiceOrbPainter(color: color),
      ),
    );
  }
}

class _VoiceOrbPainter extends CustomPainter {
  const _VoiceOrbPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round;

    // 3 vertical waveform bars
    canvas
      ..drawLine(
        Offset(size.width * 0.24, size.height * 0.44),
        Offset(size.width * 0.24, size.height * 0.66),
        paint,
      )
      ..drawLine(
        Offset(size.width * 0.44, size.height * 0.30),
        Offset(size.width * 0.44, size.height * 0.78),
        paint,
      )
      ..drawLine(
        Offset(size.width * 0.64, size.height * 0.46),
        Offset(size.width * 0.64, size.height * 0.68),
        paint,
      );

    // Small 4-point Gemini sparkle at top-right
    final sx = size.width * 0.76;
    final sy = size.height * 0.25;
    final r = size.width * 0.16;
    final sparkle = Path()
      ..moveTo(sx, sy - r)
      ..quadraticBezierTo(sx, sy, sx + r, sy)
      ..quadraticBezierTo(sx, sy, sx, sy + r)
      ..quadraticBezierTo(sx, sy, sx - r, sy)
      ..quadraticBezierTo(sx, sy, sx, sy - r)
      ..close();
    canvas.drawPath(sparkle, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _VoiceOrbPainter oldDelegate) => oldDelegate.color != color;
}

/// Renders keyboard shortcut hints (e.g. `⌘K`, `Ctrl+↵`, `⌘⇧M`) with crisp vector icons
/// for macOS modifier glyphs so they never render as missing-glyph tofu boxes in FiraMono.
class ShortcutKeyHint extends StatelessWidget {
  const ShortcutKeyHint(
    this.shortcut, {
    super.key,
    this.color = AntigravityColors.textMuted,
    this.fontSize = 11.0,
  });

  final String shortcut;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final buffer = StringBuffer();

    void flushText() {
      if (buffer.isEmpty) {
        return;
      }
      children.add(
        Text(
          buffer.toString(),
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontFamily: AntigravityTypography.monoFamily,
            height: 1.1,
          ),
        ),
      );
      buffer.clear();
    }

    for (final rune in shortcut.runes) {
      final ch = String.fromCharCode(rune);
      IconData? icon;
      switch (ch) {
        case "⌘":
          icon = Icons.keyboard_command_key_rounded;
        case "↵":
          icon = Icons.keyboard_return_rounded;
        case "⌃":
          icon = Icons.keyboard_control_key_rounded;
        case "⌥":
          icon = Icons.keyboard_option_key_rounded;
        case "⇧":
          icon = Icons.north_rounded;
      }
      if (icon != null) {
        flushText();
        children.add(Icon(icon, size: fontSize + 1.0, color: color));
      } else {
        buffer.write(ch);
      }
    }
    flushText();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}
