import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";

/// Renders a KaTeX-styled inline mathematical formula (`e=mc^2`, fractions,
/// radicals, Greek symbols, superscripts/subscripts) matching `S03` & `S12`.
class QuillFormulaWidget extends StatelessWidget {
  const QuillFormulaWidget({
    super.key,
    required this.expression,
    this.fontSize = QuillTypography.bodyFontSize,
    this.color = QuillColors.textPrimary,
  });

  final String expression;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pretty = _prettifyTex(expression);
    final parts = _parseScriptRuns(pretty);
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: QuillTypography.serifFamily,
          fontSize: fontSize * 1.05,
          color: color,
          height: 1.2,
        ),
        children: [
          for (final part in parts)
            if (part.isSuper)
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: Transform.translate(
                  offset: Offset(0, -fontSize * 0.14),
                  child: Text(
                    part.text,
                    style: TextStyle(
                      fontFamily: QuillTypography.serifFamily,
                      fontSize: fontSize * 0.72,
                      color: color,
                    ),
                  ),
                ),
              )
            else if (part.isSub)
              WidgetSpan(
                alignment: PlaceholderAlignment.bottom,
                child: Transform.translate(
                  offset: Offset(0, fontSize * 0.14),
                  child: Text(
                    part.text,
                    style: TextStyle(
                      fontFamily: QuillTypography.serifFamily,
                      fontSize: fontSize * 0.72,
                      color: color,
                    ),
                  ),
                ),
              )
            else
              TextSpan(
                text: part.text,
                style: TextStyle(
                  fontStyle: _isMathLetter(part.text) ? FontStyle.italic : FontStyle.normal,
                ),
              ),
        ],
      ),
    );
  }
}

bool _isMathLetter(String s) => RegExp(r"^[A-Za-z]+$").hasMatch(s);

String _prettifyTex(String raw) {
  var out = raw.trim();
  // Simple \frac{a}{b} -> (a)/(b)
  out = out.replaceAllMapped(
    RegExp(r"\\frac\{([^}]*)\}\{([^}]*)\}"),
    (m) => "(${m.group(1)})/(${m.group(2)})",
  );
  out = out.replaceAllMapped(
    RegExp(r"\\sqrt\{([^}]*)\}"),
    (m) => "√(${m.group(1)})",
  );
  const replacements = {
    r"\pm": " ± ",
    r"\times": " × ",
    r"\cdot": " · ",
    r"\div": " ÷ ",
    r"\le": " ≤ ",
    r"\ge": " ≥ ",
    r"\neq": " ≠ ",
    r"\approx": " ≈ ",
    r"\infty": "∞",
    r"\pi": "π",
    r"\alpha": "α",
    r"\beta": "β",
    r"\gamma": "γ",
    r"\delta": "δ",
    r"\theta": "θ",
    r"\lambda": "λ",
    r"\sigma": "σ",
    r"\sum": "∑",
    r"\int": "∫",
  };
  for (final entry in replacements.entries) {
    out = out.replaceAll(entry.key, entry.value);
  }
  return out.replaceAll("=", " = ");
}

List<_ScriptRun> _parseScriptRuns(String input) {
  final runs = <_ScriptRun>[];
  final buf = StringBuffer();

  void flushNormal() {
    if (buf.isNotEmpty) {
      runs.add(_ScriptRun(buf.toString()));
      buf.clear();
    }
  }

  var i = 0;
  while (i < input.length) {
    final ch = input[i];
    if ((ch == "^" || ch == "_") && i + 1 < input.length) {
      flushNormal();
      final isSuper = ch == "^";
      i++;
      String scriptText;
      if (input[i] == "{") {
        final close = input.indexOf("}", i + 1);
        if (close != -1) {
          scriptText = input.substring(i + 1, close);
          i = close + 1;
        } else {
          scriptText = input.substring(i + 1);
          i = input.length;
        }
      } else {
        scriptText = input[i];
        i++;
      }
      runs.add(_ScriptRun(scriptText, isSuper: isSuper, isSub: !isSuper));
      continue;
    }
    if (RegExp("[A-Za-z]").hasMatch(ch)) {
      if (buf.isNotEmpty && !RegExp(r"^[A-Za-z]+$").hasMatch(buf.toString())) {
        flushNormal();
      }
      buf.write(ch);
    } else {
      if (buf.isNotEmpty && RegExp(r"^[A-Za-z]+$").hasMatch(buf.toString())) {
        flushNormal();
      }
      buf.write(ch);
    }
    i++;
  }
  flushNormal();
  return runs;
}

class _ScriptRun {
  const _ScriptRun(
    this.text, {
    this.isSuper = false,
    this.isSub = false,
  });

  final String text;
  final bool isSuper;
  final bool isSub;
}
