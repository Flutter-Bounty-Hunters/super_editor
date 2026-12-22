import "dart:async";
import "dart:math" as math;

import "package:flutter/material.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/editor/messages_editor_engine.dart";
import "package:ios_messenger/theme/messages_theme.dart";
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
      unawaited(_controller.repeat());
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
        unawaited(_controller.repeat());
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
      var idx = 0;
      while (idx < total) {
        final ch = chars[idx];
        if (ch == "\n" || ch == " ") {
          result.add(TextSpan(text: ch, style: runStyle));
          idx++;
          continue;
        }

        // Keep each non-whitespace word in a single WidgetSpan so Flutter's
        // line breaker never splits an animated word across two lines mid-word.
        final wordGlyphs = <Widget>[];
        while (idx < total && chars[idx] != "\n" && chars[idx] != " ") {
          wordGlyphs.add(
            _buildTransformedGlyph(
              glyph: chars[idx],
              style: runStyle,
              effect: effect,
              index: idx,
              total: total,
              t: progress,
              expandLayout: true,
            ),
          );
          idx++;
        }

        result.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: wordGlyphs,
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
    );
    unawaited(_controller.repeat());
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
                isPreviewPill: true,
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
  bool isPreviewPill = false,
  bool expandLayout = false,
}) {
  double dx = 0;
  double dy = 0;
  var scale = 1.0;
  var layoutScaleX = 1.0;
  var anchorAtBaseline = true;
  var opacity = 1.0;
  var effectiveStyle = style;

  // Active animation window (first 72% of loop = ~1.73s animates, last 28% rests cleanly).
  final phase = (t / 0.72).clamp(0.0, 1.0);
  final envelope = math.sin(phase * math.pi); // smooth 0 -> 1 -> 0
  final center = (total - 1) / 2.0;
  final norm = total <= 1 ? 0.0 : (index - center) / math.max(1.0, center);

  switch (effect) {
    case MessagesTextEffect.big:
      // Real iOS Messages `Big`: rests at normal body size, swells cleanly upward from the
      // baseline with a snappy spring bounce, holds briefly, then springs back cleanly.
      final double swell;
      if (phase < 0.24) {
        swell = Curves.easeOutBack.transform((phase / 0.24).clamp(0.0, 1.0));
      } else if (phase < 0.68) {
        final holdT = (phase - 0.24) / 0.44;
        swell = 1.0 + 0.03 * math.sin(holdT * math.pi);
      } else {
        final shrinkT = ((phase - 0.68) / 0.32).clamp(0.0, 1.0);
        swell = 1.0 - Curves.easeInOutCubic.transform(shrinkT);
      }
      final maxBoost = expandLayout ? 0.28 : (isPreviewPill ? 0.18 : 0.18);
      scale = 1.0 + maxBoost * swell;
      if (expandLayout) {
        layoutScaleX = scale;
      } else {
        dx = norm * (isPreviewPill ? 2.4 : 1.2) * swell;
      }

    case MessagesTextEffect.small:
      // Real iOS Messages `Small`: rests at normal size, briefly shrinks down, then springs back.
      final double shrink;
      if (phase < 0.24) {
        shrink = Curves.easeOutCubic.transform((phase / 0.24).clamp(0.0, 1.0));
      } else if (phase < 0.68) {
        shrink = 1.0;
      } else {
        final growT = ((phase - 0.68) / 0.32).clamp(0.0, 1.0);
        shrink = 1.0 - Curves.easeOutBack.transform(growT).clamp(0.0, 1.12);
      }
      final maxDrop = expandLayout ? 0.30 : (isPreviewPill ? 0.24 : 0.26);
      scale = (1.0 - maxDrop * shrink).clamp(0.62, 1.08);
      if (expandLayout) {
        layoutScaleX = scale;
      } else {
        dx = -norm * (isPreviewPill ? 2.0 : 1.4) * shrink;
      }

    case MessagesTextEffect.shake:
      // Rapid horizontal side-to-side shake with Apple's traveling bold emphasis ("Sha" + bold "ke").
      final decay = math.sin(phase * math.pi);
      dx = math.sin(phase * math.pi * 8) * (isPreviewPill ? 3.2 : 4.0) * decay;
      final normIdx = total <= 1 ? 0.5 : index / (total - 1);
      final boldWave = math.exp(-math.pow((normIdx - phase) * 3.2, 2)) * decay;
      if (boldWave > 0.32) {
        effectiveStyle = style.copyWith(fontWeight: FontWeight.w700);
      }

    case MessagesTextEffect.nod:
      // Crisp double vertical head-nod with subtle emphasis.
      final nodWave = math.sin(phase * math.pi * 4) * envelope;
      dy = nodWave * (isPreviewPill ? 3.8 : 4.8);
      scale = 1.0 + nodWave.abs() * 0.05;
      effectiveStyle = style.copyWith(
        fontWeight: style.fontWeight ?? FontWeight.w600,
      );

    case MessagesTextEffect.explode:
      // Crisp upright starburst `Explode` (zero stem-bending rotation, strictly monotonic
      // horizontal expansion so letters ALWAYS separate cleanly and NEVER collide):
      // 1) Brief anticipation swell (0.00 -> 0.12)
      // 2) Fast outward starburst scatter + enlarge + crisp fade out (0.12 -> 0.48)
      // 3) Brief vanished beat (0.48 -> 0.62)
      // 4) Snappy spring pop-in reassembly (0.62 -> 0.92)
      anchorAtBaseline = false;
      final spreadX = isPreviewPill ? 7.2 : (expandLayout ? 6.0 : 4.8);
      final spreadY = isPreviewPill ? 5.2 : (expandLayout ? 7.6 : 5.8);
      // Deterministic starburst vertical directions (alternating high-up, up, down)
      const verticalPattern = [-0.62, -1.0, 0.72, -0.78, 0.85, -0.52, 0.65];
      final vertDir = verticalPattern[index % verticalPattern.length];

      if (phase < 0.12) {
        final prep = Curves.easeOutCubic.transform(phase / 0.12);
        scale = 1.0 + 0.10 * prep;
        dx = norm * 0.8 * prep;
      } else if (phase < 0.48) {
        final blastRaw = (phase - 0.12) / 0.36;
        final blast = Curves.easeOutExpo.transform(blastRaw);
        dx = norm * (0.8 + spreadX * blast);
        dy = vertDir * spreadY * blast;
        scale = 1.10 + 0.16 * blast;
        if (blastRaw > 0.28) {
          final fade = (1.0 - ((blastRaw - 0.28) / 0.64)).clamp(0.0, 1.0);
          opacity = isPreviewPill ? (0.14 + 0.86 * fade) : fade;
        }
      } else if (phase < 0.62) {
        opacity = isPreviewPill ? 0.14 : 0.0;
        scale = 0.82;
      } else if (phase < 0.92) {
        final reform = ((phase - 0.62) / 0.30).clamp(0.0, 1.0);
        final spring = Curves.easeOutBack.transform(reform);
        final fadeIn = Curves.easeOut.transform((reform / 0.45).clamp(0.0, 1.0));
        opacity = isPreviewPill ? (0.14 + 0.86 * fadeIn) : fadeIn;
        scale = 0.82 + 0.18 * spring;
      }

    case MessagesTextEffect.ripple:
      // Real iOS Messages `Ripple`: crisp left-to-right stadium wave hopping across letters.
      final stagger = total <= 1 ? 0.0 : (index / math.max(1, total - 1)) * 0.46;
      final local = ((phase - stagger) / 0.46).clamp(0.0, 1.0);
      if (local > 0.0 && local < 1.0) {
        final double hop;
        if (local < 0.58) {
          hop = math.sin((local / 0.58) * math.pi);
        } else {
          hop = -0.20 * math.sin(((local - 0.58) / 0.42) * math.pi);
        }
        dy = -(isPreviewPill ? 5.6 : 7.6) * hop;
        scale = 1.0 + 0.08 * math.max(0.0, hop);
      }

    case MessagesTextEffect.bloom:
      // Real iOS Messages `Bloom`: letters sequentially pop up and expand left-to-right.
      final stagger = total <= 1 ? 0.0 : (index / math.max(1, total - 1)) * 0.48;
      final local = ((phase - stagger) / 0.46).clamp(0.0, 1.0);
      final bloomCurve = math.sin(local * math.pi);
      scale = 1.0 + (isPreviewPill ? 0.26 : 0.34) * bloomCurve;
      dy = -(isPreviewPill ? 1.8 : 2.6) * bloomCurve;
      if (bloomCurve > 0.45) {
        effectiveStyle = style.copyWith(fontWeight: FontWeight.w600);
      }

    case MessagesTextEffect.jitter:
      // Crisp upright high-frequency micro-tremor across individual glyphs.
      final seed = (index + 1) * 17.3;
      final amp = isPreviewPill ? 1.4 : 1.9;
      dx = math.sin(phase * 30.0 + seed) * amp * envelope;
      dy = math.cos(phase * 34.0 + seed * 1.3) * amp * envelope;
  }

  return _CrispAnimatedGlyph(
    glyph: glyph,
    style: effectiveStyle,
    dx: dx,
    dy: dy,
    scale: scale,
    layoutScaleX: layoutScaleX,
    anchorAtBaseline: anchorAtBaseline,
    opacity: opacity.clamp(0.0, 1.0),
  );
}

/// Renders a single animated glyph by painting a 8× scaled [TextPainter] directly
/// onto the canvas inside `canvas.scale(scale / 8.0)`, exceeding Skia's glyph-atlas
/// threshold so every animated stroke is rasterized analytically from TrueType vector
/// paths with zero bitmap stair-stepping, zero bicubic ringing, and zero `saveLayer`.
class _CrispAnimatedGlyph extends LeafRenderObjectWidget {
  const _CrispAnimatedGlyph({
    required this.glyph,
    required this.style,
    required this.dx,
    required this.dy,
    required this.scale,
    required this.layoutScaleX,
    required this.anchorAtBaseline,
    required this.opacity,
  });

  final String glyph;
  final TextStyle style;
  final double dx;
  final double dy;
  final double scale;
  final double layoutScaleX;
  final bool anchorAtBaseline;
  final double opacity;

  @override
  _RenderCrispAnimatedGlyph createRenderObject(BuildContext context) {
    final resolvedStyle = DefaultTextStyle.of(context).style.merge(style);
    return _RenderCrispAnimatedGlyph(
      glyph,
      resolvedStyle,
      Directionality.of(context),
      dx,
      dy,
      scale,
      layoutScaleX,
      anchorAtBaseline,
      opacity,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCrispAnimatedGlyph renderObject,
  ) {
    final resolvedStyle = DefaultTextStyle.of(context).style.merge(style);
    renderObject
      ..glyph = glyph
      ..style = resolvedStyle
      ..textDirection = Directionality.of(context)
      ..dx = dx
      ..dy = dy
      ..scale = scale
      ..layoutScaleX = layoutScaleX
      ..anchorAtBaseline = anchorAtBaseline
      ..opacity = opacity;
  }
}

class _RenderCrispAnimatedGlyph extends RenderBox {
  static const _vectorScale = 8.0;

  _RenderCrispAnimatedGlyph(
    this._glyph,
    this._style,
    this._textDirection,
    this._dx,
    this._dy,
    this._scale,
    this._layoutScaleX,
    this._anchorAtBaseline,
    this._opacity,
  );

  String _glyph;
  TextStyle _style;
  TextDirection _textDirection;
  double _dx;
  double _dy;
  double _scale;
  double _layoutScaleX;
  bool _anchorAtBaseline;
  double _opacity;

  TextPainter? _baseTp;
  double _baseWidth = 0;
  double _baseHeight = 0;
  double _baseBaseline = 0;

  set glyph(String value) {
    if (_glyph == value) {
      return;
    }
    _glyph = value;
    _invalidateMetrics();
    markNeedsLayout();
  }

  set style(TextStyle value) {
    if (_style == value) {
      return;
    }
    _style = value;
    _invalidateMetrics();
    markNeedsLayout();
  }

  set textDirection(TextDirection value) {
    if (_textDirection == value) {
      return;
    }
    _textDirection = value;
    _invalidateMetrics();
    markNeedsLayout();
  }

  set dx(double value) {
    if (_dx == value) {
      return;
    }
    _dx = value;
    markNeedsPaint();
  }

  set dy(double value) {
    if (_dy == value) {
      return;
    }
    _dy = value;
    markNeedsPaint();
  }

  set scale(double value) {
    if (_scale == value) {
      return;
    }
    _scale = value;
    markNeedsPaint();
  }

  set layoutScaleX(double value) {
    if (_layoutScaleX == value) {
      return;
    }
    _layoutScaleX = value;
    markNeedsLayout();
  }

  set anchorAtBaseline(bool value) {
    if (_anchorAtBaseline == value) {
      return;
    }
    _anchorAtBaseline = value;
    markNeedsPaint();
  }

  set opacity(double value) {
    if (_opacity == value) {
      return;
    }
    _opacity = value;
    markNeedsPaint();
  }

  void _invalidateMetrics() {
    _baseTp?.dispose();
    _baseTp = null;
  }

  TextPainter _ensureBaseTp() {
    final existing = _baseTp;
    if (existing != null) {
      return existing;
    }
    final tp = TextPainter(
      text: TextSpan(text: _glyph, style: _style),
      textDirection: _textDirection,
      maxLines: 1,
    )..layout();
    _baseWidth = tp.width;
    _baseHeight = tp.height;
    _baseBaseline = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    _baseTp = tp;
    return tp;
  }

  @override
  void dispose() {
    _invalidateMetrics();
    super.dispose();
  }

  @override
  void performLayout() {
    _ensureBaseTp();
    size = constraints.constrain(
      Size(_baseWidth * _layoutScaleX, _baseHeight),
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    _ensureBaseTp();
    return _baseBaseline;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_opacity <= 0.001) {
      return;
    }

    final baseTp = _ensureBaseTp();
    final canvas = context.canvas;

    final isIdentity = _dx.abs() < 0.001 &&
        _dy.abs() < 0.001 &&
        (_scale - 1.0).abs() < 0.001 &&
        (_layoutScaleX - 1.0).abs() < 0.001 &&
        (_opacity - 1.0).abs() < 0.001;
    if (isIdentity) {
      baseTp.paint(canvas, offset);
      return;
    }

    final baseColor = _style.color ?? const Color(0xFF000000);
    final paintColor = baseColor.withValues(alpha: baseColor.a * _opacity);
    final baseFontSize = _style.fontSize ?? 17.0;
    final vectorStyle = _style.copyWith(
      fontSize: baseFontSize * _vectorScale,
      letterSpacing: _style.letterSpacing != null
          ? _style.letterSpacing! * _vectorScale
          : null,
      color: paintColor,
    );

    final hiTp = TextPainter(
      text: TextSpan(text: _glyph, style: vectorStyle),
      textDirection: _textDirection,
      maxLines: 1,
    )..layout();

    final hiWidth = hiTp.width;
    final hiHeight = hiTp.height;
    final hiBaseline = hiTp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final drawScale = _scale / _vectorScale;

    final anchorX = offset.dx + size.width / 2.0 + _dx;
    final anchorY = _anchorAtBaseline
        ? offset.dy + _baseBaseline + _dy
        : offset.dy + _baseHeight / 2.0 + _dy;
    final paintOffset = _anchorAtBaseline
        ? Offset(-hiWidth / 2.0, -hiBaseline)
        : Offset(-hiWidth / 2.0, -hiHeight / 2.0);

    canvas
      ..save()
      ..translate(anchorX, anchorY)
      ..scale(drawScale, drawScale);
    hiTp
      ..paint(canvas, paintOffset)
      ..dispose();
    canvas.restore();
  }
}

/// A `SuperEditor` [SuperEditorLayerBuilder] that renders live per-glyph iOS 26
/// Text Effect animations directly inside the composer on top of `DocumentLayout`
/// glyph bounds, preserving 100% native selection, caret, and iOS teardrop handles.
class MessagesComposerTextEffectsLayerBuilder implements SuperEditorLayerBuilder {
  const MessagesComposerTextEffectsLayerBuilder({
    required this.palette,
    required this.baseStyle,
  });

  final MessagesPalette palette;
  final TextStyle baseStyle;

  @override
  ContentLayerWidget build(BuildContext context, SuperEditorContext editContext) {
    return _ComposerTextEffectsLayer(
      document: editContext.document,
      layout: editContext.documentLayout,
      palette: palette,
      baseStyle: baseStyle,
    );
  }
}

class _ComposerAnimatedGlyph {
  const _ComposerAnimatedGlyph({
    required this.rect,
    required this.glyph,
    required this.style,
    required this.effect,
    required this.index,
    required this.total,
  });

  final Rect rect;
  final String glyph;
  final TextStyle style;
  final MessagesTextEffect effect;
  final int index;
  final int total;
}

class _ComposerTextEffectsLayer
    extends ContentLayerStatefulWidget<List<_ComposerAnimatedGlyph>> {
  const _ComposerTextEffectsLayer({
    required this.document,
    required this.layout,
    required this.palette,
    required this.baseStyle,
  });

  final Document document;
  final DocumentLayout layout;
  final MessagesPalette palette;
  final TextStyle baseStyle;

  @override
  ContentLayerState<_ComposerTextEffectsLayer, List<_ComposerAnimatedGlyph>>
      createState() => _ComposerTextEffectsLayerState();
}

class _ComposerTextEffectsLayerState
    extends ContentLayerState<_ComposerTextEffectsLayer, List<_ComposerAnimatedGlyph>> {
  @override
  void initState() {
    super.initState();
    widget.document.addListener(_onDocumentChange);
  }

  @override
  void didUpdateWidget(covariant _ComposerTextEffectsLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document) {
      oldWidget.document.removeListener(_onDocumentChange);
      widget.document.addListener(_onDocumentChange);
    }
  }

  @override
  void dispose() {
    widget.document.removeListener(_onDocumentChange);
    super.dispose();
  }

  void _onDocumentChange(DocumentChangeLog changeLog) {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  List<_ComposerAnimatedGlyph>? computeLayoutData(
    Element? contentElement,
    RenderObject? contentLayout,
  ) {
    final glyphs = <_ComposerAnimatedGlyph>[];

    for (final node in widget.document) {
      if (node is! TextNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      if (plain.isEmpty) {
        continue;
      }

      // Walk contiguous attribution runs.
      var runStart = 0;
      var runAttrs = node.text.getAllAttributionsAt(0);
      for (var i = 1; i <= plain.length; i++) {
        final nextAttrs = i < plain.length ? node.text.getAllAttributionsAt(i) : null;
        if (nextAttrs == null || !_attributionSetsEqual(runAttrs, nextAttrs)) {
          final effect = extractTextEffect(runAttrs);
          if (effect != null) {
            final runText = plain.substring(runStart, i);
            final runChars = runText.characters.toList();
            final totalChars = runChars.length;
            final runStyle = messagesInlineTextStyler(
              attributions: runAttrs,
              baseStyle: widget.baseStyle,
              palette: widget.palette,
              isComposer: true,
              hideAnimatedEffectGlyphs: false,
            );

            var utf16Offset = runStart;
            for (var charIdx = 0; charIdx < totalChars; charIdx++) {
              final ch = runChars[charIdx];
              final nextUtf16 = utf16Offset + ch.length;
              if (ch != " " && ch != "\n") {
                final rect = widget.layout.getRectForSelection(
                  DocumentPosition(
                    nodeId: node.id,
                    nodePosition: TextNodePosition(offset: utf16Offset),
                  ),
                  DocumentPosition(
                    nodeId: node.id,
                    nodePosition: TextNodePosition(offset: nextUtf16),
                  ),
                );
                if (rect != null && !rect.isEmpty) {
                  glyphs.add(
                    _ComposerAnimatedGlyph(
                      rect: rect,
                      glyph: ch,
                      style: runStyle,
                      effect: effect,
                      index: charIdx,
                      total: totalChars,
                    ),
                  );
                }
              }
              utf16Offset = nextUtf16;
            }
          }

          if (nextAttrs != null) {
            runStart = i;
            runAttrs = nextAttrs;
          }
        }
      }
    }

    return glyphs;
  }

  @override
  Widget doBuild(BuildContext context, List<_ComposerAnimatedGlyph>? layoutData) {
    if (layoutData == null || layoutData.isEmpty) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: _ComposerAnimatedGlyphsOverlay(glyphs: layoutData),
    );
  }
}

class _ComposerAnimatedGlyphsOverlay extends StatefulWidget {
  const _ComposerAnimatedGlyphsOverlay({required this.glyphs});

  final List<_ComposerAnimatedGlyph> glyphs;

  @override
  State<_ComposerAnimatedGlyphsOverlay> createState() =>
      _ComposerAnimatedGlyphsOverlayState();
}

class _ComposerAnimatedGlyphsOverlayState
    extends State<_ComposerAnimatedGlyphsOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    unawaited(_controller.repeat());
  }

  @override
  void didUpdateWidget(covariant _ComposerAnimatedGlyphsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_glyphSignatureChanged(oldWidget.glyphs, widget.glyphs)) {
      _controller.reset();
      unawaited(_controller.repeat());
    }
  }

  bool _glyphSignatureChanged(
    List<_ComposerAnimatedGlyph> a,
    List<_ComposerAnimatedGlyph> b,
  ) {
    if (a.length != b.length) {
      return true;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i].glyph != b[i].glyph || a[i].effect != b[i].effect) {
        return true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final g in widget.glyphs)
            Positioned(
              left: g.rect.left,
              top: g.rect.top,
              child: Text(
                g.glyph,
                style: g.style,
                softWrap: false,
                maxLines: 1,
              ),
            ),
        ],
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final g in widget.glyphs)
              Positioned(
                left: g.rect.left,
                top: g.rect.top,
                child: _buildTransformedGlyph(
                  glyph: g.glyph,
                  style: g.style,
                  effect: g.effect,
                  index: g.index,
                  total: g.total,
                  t: t,
                ),
              ),
          ],
        );
      },
    );
  }
}

bool _attributionSetsEqual(Set<Attribution> a, Set<Attribution> b) {
  if (a.length != b.length) {
    return false;
  }
  return a.containsAll(b);
}
