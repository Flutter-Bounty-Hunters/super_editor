import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";

/// SuperEditor [InlineWidgetBuilder] that renders [QuillFormulaPlaceholder]
/// tokens as KaTeX-styled inline math widgets.
Widget? quillFormulaInlineWidgetBuilder(
  BuildContext context,
  TextStyle textStyle,
  Object placeholder,
) {
  if (placeholder is! QuillFormulaPlaceholder) {
    return null;
  }
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: QuillFormulaWidget(
      expression: placeholder.expression,
      fontSize: textStyle.fontSize ?? QuillTypography.bodyFontSize,
      color: textStyle.color ?? QuillColors.textPrimary,
    ),
  );
}

/// Renders a KaTeX-styled inline mathematical formula (`e=mc^2`, stacked
/// `\frac{a}{b}` fractions, `\sqrt{...}` radicals with overbar, Greek symbols,
/// and superscripts/subscripts) matching `S03` & `S12`.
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
    final nodes = _parseMathNodes(expression.trim());
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final node in nodes) _buildMathNode(node, fontSize),
      ],
    );
  }

  Widget _buildMathNode(_MathNode node, double size) {
    if (node is _FracNode) {
      final subSize = (size * 0.84).clamp(9.0, 40.0);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final child in node.numerator) _buildMathNode(child, subSize),
                ],
              ),
              Container(
                height: 0.9,
                margin: const EdgeInsets.symmetric(vertical: 1.5),
                color: color,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final child in node.denominator) _buildMathNode(child, subSize),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (node is _SqrtNode) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CustomPaint(
            size: Size(size * 0.58, size * 1.15),
            painter: _RadicalHookPainter(color: color),
          ),
          Container(
            padding: const EdgeInsets.only(top: 1.5, left: 1.5, right: 2),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: color, width: 0.9),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (final child in node.radicand) _buildMathNode(child, size),
              ],
            ),
          ),
        ],
      );
    }

    final textNode = node as _TextRunNode;
    final parts = _parseScriptRuns(_replaceTexSymbols(textNode.raw));
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: QuillTypography.serifFamily,
          fontSize: size * 1.12,
          color: color,
          height: 1.15,
        ),
        children: [
          for (final part in parts)
            if (part.isSuper)
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: Transform.translate(
                  offset: Offset(0, -size * 0.14),
                  child: Text(
                    part.text,
                    style: TextStyle(
                      fontFamily: QuillTypography.serifFamily,
                      fontSize: size * 0.78,
                      fontStyle: _isMathLetter(part.text) ? FontStyle.italic : FontStyle.normal,
                      color: color,
                      height: 1.0,
                    ),
                  ),
                ),
              )
            else if (part.isSub)
              WidgetSpan(
                alignment: PlaceholderAlignment.bottom,
                child: Transform.translate(
                  offset: Offset(0, size * 0.16),
                  child: Text(
                    part.text,
                    style: TextStyle(
                      fontFamily: QuillTypography.serifFamily,
                      fontSize: size * 0.78,
                      fontStyle: _isMathLetter(part.text) ? FontStyle.italic : FontStyle.normal,
                      color: color,
                      height: 1.0,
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

class _RadicalHookPainter extends CustomPainter {
  const _RadicalHookPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeJoin = StrokeJoin.miter
      ..strokeCap = StrokeCap.square;

    final path = Path()
      ..moveTo(0, size.height * 0.56)
      ..lineTo(size.width * 0.24, size.height * 0.48)
      ..lineTo(size.width * 0.50, size.height * 0.94)
      ..lineTo(size.width, 0.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RadicalHookPainter oldDelegate) => oldDelegate.color != color;
}

sealed class _MathNode {
  const _MathNode();
}

class _TextRunNode extends _MathNode {
  const _TextRunNode(this.raw);
  final String raw;
}

class _FracNode extends _MathNode {
  const _FracNode(this.numerator, this.denominator);
  final List<_MathNode> numerator;
  final List<_MathNode> denominator;
}

class _SqrtNode extends _MathNode {
  const _SqrtNode(this.radicand);
  final List<_MathNode> radicand;
}

List<_MathNode> _parseMathNodes(String input) {
  final nodes = <_MathNode>[];
  final buf = StringBuffer();

  void flushText() {
    if (buf.isNotEmpty) {
      nodes.add(_TextRunNode(buf.toString()));
      buf.clear();
    }
  }

  var i = 0;
  while (i < input.length) {
    if (input.startsWith(r"\frac", i)) {
      final first = _readBraceGroup(input, i + 5);
      if (first != null) {
        final second = _readBraceGroup(input, first.nextIndex);
        if (second != null) {
          flushText();
          nodes.add(
            _FracNode(
              _parseMathNodes(first.content),
              _parseMathNodes(second.content),
            ),
          );
          i = second.nextIndex;
          continue;
        }
      }
    }
    if (input.startsWith(r"\sqrt", i)) {
      final group = _readBraceGroup(input, i + 5);
      if (group != null) {
        flushText();
        nodes.add(_SqrtNode(_parseMathNodes(group.content)));
        i = group.nextIndex;
        continue;
      }
    }
    buf.write(input[i]);
    i++;
  }
  flushText();
  return nodes;
}

({String content, int nextIndex})? _readBraceGroup(String s, int start) {
  var i = start;
  while (i < s.length && s[i] == " ") {
    i++;
  }
  if (i >= s.length || s[i] != "{") {
    return null;
  }
  var depth = 0;
  final contentStart = i + 1;
  while (i < s.length) {
    if (s[i] == "{") {
      depth++;
    } else if (s[i] == "}") {
      depth--;
      if (depth == 0) {
        return (content: s.substring(contentStart, i), nextIndex: i + 1);
      }
    }
    i++;
  }
  return null;
}

bool _isMathLetter(String s) => RegExp(r"^[A-Za-z\u03B1-\u03C9]+$").hasMatch(s);

String _replaceTexSymbols(String raw) {
  var out = raw;
  const replacements = {
    r"\pm": " \u00B1 ",
    r"\times": " \u00D7 ",
    r"\cdot": " \u00B7 ",
    r"\div": " \u00F7 ",
    r"\le": " \u2264 ",
    r"\ge": " \u2265 ",
    r"\neq": " \u2260 ",
    r"\approx": " \u2248 ",
    r"\infty": "\u221E",
    r"\pi": "\u03C0",
    r"\alpha": "\u03B1",
    r"\beta": "\u03B2",
    r"\gamma": "\u03B3",
    r"\delta": "\u03B4",
    r"\theta": "\u03B8",
    r"\lambda": "\u03BB",
    r"\sigma": "\u03C3",
    r"\sum": "\u2211",
    r"\int": "\u222B",
  };
  for (final entry in replacements.entries) {
    out = out.replaceAll(entry.key, entry.value);
  }
  // Normalize binary operators for clean KaTeX spacing without double-spacing.
  return out
      .replaceAll(RegExp(r"\s*=\s*"), " = ")
      .replaceAll(RegExp(r"\s*\+\s*"), " + ")
      .replaceAll(RegExp(r"(?<=\S)\s*-\s*(?=\S)"), " \u2212 ")
      .replaceAll(RegExp(r"^\s*-"), "\u2212")
      .replaceAll(RegExp(" {2,}"), " ");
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
      runs.add(_ScriptRun(_replaceTexSymbols(scriptText).trim(), isSuper: isSuper, isSub: !isSuper));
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
