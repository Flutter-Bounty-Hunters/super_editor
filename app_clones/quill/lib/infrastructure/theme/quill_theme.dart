import "package:material_ui/material_ui.dart";

/// Supported Quill v2.0.3 theme configurations (headless configuration enum,
/// mirroring `new Quill('#editor', { theme: 'snow' | 'bubble' })`).
enum QuillThemeMode {
  snowFull,
  snowCompact,
  bubble,
}

/// Exact pixel-sampled color palette for Quill v2.0.3 (grounded in `design_tokens.json`).
abstract final class QuillColors {
  static const pageBackground = Color(0xFFFFFFFF);
  static const toolbarBackground = Color(0xFFFFFFFF);
  static const editorBackground = Color(0xFFFFFFFF);
  static const border = Color(0xFFCCCCCC);
  static const activeBlue = Color(0xFF0066CC);
  static const iconDefault = Color(0xFF444444);
  static const textPrimary = Color(0xFF000000);
  static const placeholder = Color(0x99000000);
  static const checklistMarker = Color(0xFF777777);
  static const inlineCodeBackground = Color(0xFFF0F0F0);
  static const tooltipShadow = Color(0xFFDDDDDD);
  static const tableBorder = Color(0xFF000000);

  // Code block (Atom One Dark + Quill #23241F surface)
  static const codeBlockBackground = Color(0xFF23241F);
  static const codeBlockText = Color(0xFFF8F8F2);
  static const syntaxComment = Color(0xFF5C6370);
  static const syntaxKeyword = Color(0xFFC678DD);
  static const syntaxString = Color(0xFF98C379);
  static const syntaxNumber = Color(0xFFD19A66);
  static const syntaxTitle = Color(0xFF61AEEE);
  static const syntaxLiteral = Color(0xFF56B6C2);

  // Bubble theme
  static const bubbleBackground = Color(0xFF444444);
  static const bubbleIconDefault = Color(0xFFCCCCCC);
  static const bubbleIconActive = Color(0xFFFFFFFF);

  /// Exact 35-color (7x5) Quill v2.0.3 Snow/Bubble swatch palette (`S06`).
  static const palette35 = <Color>[
    // Row 1: Saturated primaries
    Color(0xFF000000),
    Color(0xFFE60000),
    Color(0xFFFF9900),
    Color(0xFFFFFF00),
    Color(0xFF008A00),
    Color(0xFF0066CC),
    Color(0xFF9933FF),
    // Row 2: Pastels
    Color(0xFFFFFFFF),
    Color(0xFFFACCCC),
    Color(0xFFFFEBCC),
    Color(0xFFFFFFCC),
    Color(0xFFCCE8CC),
    Color(0xFFCCE0F5),
    Color(0xFFEBD6FF),
    // Row 3: Mid-light
    Color(0xFFBBBBBB),
    Color(0xFFF06666),
    Color(0xFFFFC266),
    Color(0xFFFFFF66),
    Color(0xFF66B966),
    Color(0xFF66A3E0),
    Color(0xFFC285FF),
    // Row 4: Dark
    Color(0xFF888888),
    Color(0xFFA10000),
    Color(0xFFB26B00),
    Color(0xFFB2B200),
    Color(0xFF006100),
    Color(0xFF0047B2),
    Color(0xFF6B24B2),
    // Row 5: Very dark
    Color(0xFF444444),
    Color(0xFF5C0000),
    Color(0xFF663D00),
    Color(0xFF666600),
    Color(0xFF003700),
    Color(0xFF002966),
    Color(0xFF3D1466),
  ];

  static String toHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, "0");
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, "0");
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, "0");
    return "#$r$g$b";
  }

  static Color? tryParseHex(String? raw) {
    if (raw == null) {
      return null;
    }
    var hex = raw.trim();
    if (hex.startsWith("#")) {
      hex = hex.substring(1);
    }
    if (hex.length == 3) {
      hex = "${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}";
    }
    if (hex.length != 6) {
      return null;
    }
    final value = int.tryParse(hex, radix: 16);
    if (value == null) {
      return null;
    }
    return Color(0xFF000000 | value);
  }
}

/// Exact Quill v2.0.3 typography tokens (`design_tokens.json`).
abstract final class QuillTypography {
  static const sansSerifFamily = "Sans Serif";
  static const serifFamily = "Serif";
  static const monospaceFamily = "Monospace";

  static const bodyFontSize = 13.0;
  static const bodyLineHeight = 1.42;
  static const double inlineCodeFontSize = bodyFontSize * 0.85;

  static const double smallFontSize = bodyFontSize * 0.75;
  static const double largeFontSize = bodyFontSize * 1.5;
  static const double hugeFontSize = bodyFontSize * 2.5;

  static const Map<int, double> headingFontSizes = {
    1: bodyFontSize * 2.0,
    2: bodyFontSize * 1.5,
    3: bodyFontSize * 1.17,
    4: bodyFontSize * 1.0,
    5: bodyFontSize * 0.83,
    6: bodyFontSize * 0.67,
  };
}

/// Exact Quill v2.0.3 layout geometry (`design_tokens.json`).
abstract final class QuillMetrics {
  static const toolbarPadding = 8.0;
  static const toolbarGroupGap = 15.0;
  static const toolbarButtonWidth = 28.0;
  static const toolbarButtonHeight = 24.0;
  static const toolbarIconSize = 18.0;
  static const fontPickerWidth = 108.0;
  static const sizePickerWidth = 98.0;
  static const headerPickerWidth = 98.0;

  static const editorPaddingVertical = 12.0;
  static const editorPaddingHorizontal = 15.0;

  static const blockquoteBarWidth = 4.0;
  static const blockquotePaddingLeft = 16.0;
  static const indentStepPx = 39.0; // 3em at 13px
  static const listBaseIndentPx = 19.5; // 1.5em at 13px
  static const maxIndentLevel = 8;

  static const bubblePillHeight = 40.0;
  static const bubblePillRadius = 25.0;
  static const bubbleArrowSize = 6.0;
}
