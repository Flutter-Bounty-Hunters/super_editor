import "dart:math" as math;

import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/editor/messages_editor_engine.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Renders an [AttributedText] message with full inline formatting (**Bold**, *Italic*,
/// <u>Underline</u>, ~~Strikethrough~~, bold `@mentions`, underlined links/dates) AND
/// live per-glyph animations for all 8 iOS 18/26 Text Effects (`Big`, `Small`, `Shake`,
/// `Nod`, `Explode`, `Ripple`, `Bloom`, `Jitter`, `S04`).
class AnimatedRichMessageText extends StatefulWidget {
  const AnimatedRichMessageText({
    super.key,
    required this.text,
    required this.baseStyle,
    required this.palette,
    this.isOnDarkBubble = false,
    this.animate = true,
  });

  final AttributedText text;
  final TextStyle baseStyle;
  final MessagesPalette palette;
  final bool isOnDarkBubble;
  final bool animate;

  @override
  State<AnimatedRichMessageText> createState() => _AnimatedRichMessageTextState();
}

class _AnimatedRichMessageTextState extends State<AnimatedRichMessageText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  var _hasAnimatedEffect = false;

  @override
  void initState() {
    super.initState();
    _hasAnimatedEffect = _detectHasEffect(widget.text);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (_hasAnimatedEffect && widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedRichMessageText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextHas = _detectHasEffect(widget.text);
    if (nextHas == _hasAnimatedEffect && oldWidget.animate == widget.animate) {
      return;
    }
    _hasAnimatedEffect = nextHas;
    if (_hasAnimatedEffect && widget.animate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _detectHasEffect(AttributedText text) {
    for (final span in text.getAttributionSpansByFilter((a) => a is MessagesTextEffectAttribution)) {
      if (span.attribution is MessagesTextEffectAttribution) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        !widget.animate || MediaQuery.disableAnimationsOf(context);
    if (!_hasAnimatedEffect || disableAnimations) {
      return Text.rich(
        widget.text.computeInlineSpan(
          context,
          (attributions) => messagesInlineTextStyler(
            attributions: attributions,
            baseStyle: widget.baseStyle,
            palette: widget.palette,
            isOnDarkBubble: widget.isOnDarkBubble,
          ),
          const [],
        ),
        style: widget.baseStyle,
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final spans = _buildAnimatedInlineSpans(_controller.value);
        return Text.rich(
          TextSpan(style: widget.baseStyle, children: spans),
        );
      },
    );
  }

  List<InlineSpan> _buildAnimatedInlineSpans(double progress) {
    final plain = widget.text.toPlainText();
    if (plain.isEmpty) {
      return const [];
    }

    // Walk contiguous attribution runs.
    final runs = <({String text, Set<Attribution> attrs})>[];
    var runStart = 0;
    Set<Attribution> runAttrs = widget.text.getAllAttributionsAt(0);

    for (var i = 1; i <= plain.length; i++) {
      final nextAttrs = i < plain.length ? widget.text.getAllAttributionsAt(i) : null;
      if (nextAttrs == null || !_setsEqual(runAttrs, nextAttrs)) {
        runs.add((text: plain.substring(runStart, i), attrs: runAttrs));
        if (nextAttrs != null) {
          runStart = i;
          runAttrs = nextAttrs;
        }
      }
    }

    final result = <InlineSpan>[];
    for (final run in runs) {
      final effect = extractTextEffect(run.attrs);
      final runStyle = messagesInlineTextStyler(
        attributions: run.attrs,
        baseStyle: widget.baseStyle,
        palette: widget.palette,
        isOnDarkBubble: widget.isOnDarkBubble,
      );

      if (effect == null) {
        result.add(TextSpan(text: run.text, style: runStyle));
        continue;
      }

      final chars = run.text.characters.toList();
      final total = chars.length;
      for (var idx = 0; idx < total; idx++) {
        final ch = chars[idx];
        if (ch == "\n" || ch == " ") {
          result.add(TextSpan(text: ch, style: runStyle));
          continue;
        }
        result.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _buildTransformedGlyph(
              glyph: ch,
              style: runStyle,
              effect: effect,
              index: idx,
              total: total,
              t: progress,
            ),
          ),
        );
      }
    }
    return result;
  }

  bool _setsEqual(Set<Attribution> a, Set<Attribution> b) {
    if (a.length != b.length) {
      return false;
    }
    return a.containsAll(b);
  }
}

/// Live animated preview label used inside the 2×4 Text Effects sheet cards (`S04`).
class AnimatedEffectPreviewLabel extends StatefulWidget {
  const AnimatedEffectPreviewLabel({
    super.key,
    required this.effect,
    required this.style,
  });

  final MessagesTextEffect effect;
  final TextStyle style;

  @override
  State<AnimatedEffectPreviewLabel> createState() =>
      _AnimatedEffectPreviewLabelState();
}

class _AnimatedEffectPreviewLabelState extends State<AnimatedEffectPreviewLabel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(widget.effect.label, style: widget.style);
    }

    final chars = widget.effect.label.characters.toList();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            for (int i = 0; i < chars.length; i++)
              _buildTransformedGlyph(
                glyph: chars[i],
                style: widget.style,
                effect: widget.effect,
                index: i,
                total: chars.length,
                t: _controller.value,
              ),
          ],
        );
      },
    );
  }
}

Widget _buildTransformedGlyph({
  required String glyph,
  required TextStyle style,
  required MessagesTextEffect effect,
  required int index,
  required int total,
  required double t,
}) {
  double dx = 0;
  double dy = 0;
  var scale = 1.0;
  double angle = 0;
  var effectiveStyle = style;

  // Active pulse window (first 65% of loop animates, remaining 35% rests cleanly at baseline).
  final phase = (t / 0.65).clamp(0.0, 1.0);
  final envelope = math.sin(phase * math.pi); // smooth 0 -> 1 -> 0

  switch (effect) {
    case MessagesTextEffect.big:
      scale = 1.0 + 0.24 * envelope;
      effectiveStyle = style.copyWith(fontWeight: FontWeight.w500);

    case MessagesTextEffect.small:
      scale = 1.0 - 0.24 * envelope;

    case MessagesTextEffect.shake:
      dx = math.sin(phase * math.pi * 6) * 3.0 * envelope;
      effectiveStyle = style.copyWith(
        fontWeight: envelope > 0.3 ? FontWeight.w700 : style.fontWeight,
      );

    case MessagesTextEffect.nod:
      dy = math.sin(phase * math.pi * 4) * 3.4 * envelope;
      effectiveStyle = style.copyWith(fontWeight: FontWeight.w600);

    case MessagesTextEffect.explode:
      final center = (total - 1) / 2.0;
      final norm = total <= 1 ? 0.0 : (index - center) / math.max(1.0, center);
      dx = norm * 4.2 * envelope;
      dy = -((1.0 - norm.abs() * 0.65) * 4.0) * envelope;
      angle = norm * 0.22 * envelope;
      scale = 1.0 + 0.14 * envelope;

    case MessagesTextEffect.ripple:
      final wave = math.sin((phase * 2 * math.pi) - index * 0.55) * envelope;
      dy = wave * 3.2;
      scale = 1.0 + (wave * 0.08);

    case MessagesTextEffect.bloom:
      final stagger = total <= 1 ? 0.0 : index / (total + 2);
      final local = ((phase - stagger * 0.5) / 0.55).clamp(0.0, 1.0);
      final bloomCurve = math.sin(local * math.pi);
      scale = 1.0 + 0.28 * bloomCurve;
      dy = -1.8 * bloomCurve;

    case MessagesTextEffect.jitter:
      final seed = (index + 1) * 17.3;
      dx = math.sin(phase * 24.0 + seed) * 1.4 * envelope;
      dy = math.cos(phase * 28.0 + seed * 1.3) * 1.4 * envelope;
      angle = math.sin(phase * 18.0 + seed) * 0.07 * envelope;
  }

  return Transform.translate(
    offset: Offset(dx, dy),
    child: Transform.rotate(
      angle: angle,
      child: Transform.scale(
        scale: scale,
        child: Text(
          glyph,
          style: effectiveStyle,
        ),
      ),
    ),
  );
}
