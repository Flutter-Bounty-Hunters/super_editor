import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_text_layout/experimental_flow.dart';

class _Reference extends FlowParagraph {
  const _Reference(
      {required super.key,
      required super.controller,
      required super.style,
      required super.children,
      required this.exact});
  final bool exact;
  @override
  RenderFlowParagraph createRenderObject(BuildContext context) =>
      super.createRenderObject(context)
        ..debugUseNativeParagraphLayout = false
        ..debugUseExhaustiveTextFitting = exact;
}

void main() {
  testWidgets('audit actual admission across text and style classes',
      (tester) async {
    await (FontLoader('AdmissionAudit')
          ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf')))
        .load();
    const base = TextStyle(
        fontFamily: 'AdmissionAudit', fontSize: 16, color: Colors.black);
    final cases = <(String, String, TextStyle)>[
      ('ascii', 'ordinary words with enough spaces for wrapping', base),
      ('latin1', 'café naïve señor smørrebrød © ¶', base),
      ('latin_extended', 'Łódź œuvre Český İstanbul', base),
      (
        'typographic_punctuation',
        '“Typography” isn’t plain ASCII — it uses… punctuation.',
        base
      ),
      ('nonbreaking_space', 'one\u00a0two protected words', base),
      ('hard_breaks', 'first line\nsecond line\n\nlast line', base),
      ('tabs', 'name\tvalue other\tfields', base),
      ('soft_hyphen', 'discre\u00adtionary hyphenation words', base),
      ('combining_marks', 'cafe\u0301 nai\u0308ve A\u030a', base),
      ('greek', 'Ελληνική γλώσσα και κείμενο', base),
      ('cyrillic', 'Русский текст для проверки', base),
      ('arabic_width_only', 'السلام عليكم ورحمة الله', base),
      ('devanagari', 'नमस्ते दुनिया श्रद्धा प्रार्थना', base),
      ('thai', 'ภาษาไทยเป็นภาษาที่สวยงาม', base),
      ('cjk', '中文排版（标点）测试。文字可以换行。', base),
      ('emoji_clusters', '👩‍👩‍👧‍👦 👨🏽‍💻 🇯🇵 ❤️ 🏳️‍🌈', base),
      ('math_symbols', 'x ∈ ℝ and α ≤ β → ∞', base),
      (
        'positive_spacing',
        'ordinary words and spacing',
        base.copyWith(letterSpacing: 1)
      ),
      (
        'negative_spacing',
        'Wi WiWi iiiiiii WWW AVATAR',
        base.copyWith(letterSpacing: -5)
      ),
      (
        'font_features',
        'office affinity final words',
        base.copyWith(fontFeatures: const [FontFeature.disable('liga')])
      ),
      (
        'font_variations',
        'ordinary variable font words',
        base.copyWith(fontVariations: const [FontVariation('wght', 500)])
      ),
      (
        'mutable_paint',
        'ordinary words with paint',
        base.copyWith(color: null, foreground: Paint()..color = Colors.black)
      ),
    ];
    final report = <Map<String, Object>>[];
    for (final entry in cases) {
      final fast = FlowLayoutController(), exact = FlowLayoutController();
      final text =
          'Layout before ${entry.$2} and ordinary wrapping words after the content.';
      for (final width in [180.0, 240.0, 200.0]) {
        await tester.pumpWidget(MaterialApp(
            home: SingleChildScrollView(
                child: Column(children: [
          for (final reference in [false, true])
            SizedBox(
                width: width,
                child: _Reference(
                    key: ValueKey(reference),
                    exact: reference,
                    controller: reference ? exact : fast,
                    style: entry.$3,
                    children: [FlowText(text, id: 'text', style: entry.$3)])),
        ]))));
        expect(tester.takeException(), isNull, reason: entry.$1);
        expect(
            fast.layout!.fragments
                .map((f) => (f.range, f.bounds, f.baseline, f.line)),
            orderedEquals(exact.layout!.fragments
                .map((f) => (f.range, f.bounds, f.baseline, f.line))),
            reason: entry.$1);
      }
      final render = tester
          .renderObject<RenderFlowParagraph>(find.byKey(const ValueKey(false)));
      report.add({
        'case': entry.$1,
        'text': text,
        'modelBuilds': render.debugCompactBuilds,
        'calibrationFailures': render.debugCompactCalibrationFailures,
        'numericRejections': render.debugCompactRejections,
        'route': render.debugCompactBuilds == 0
            ? 'not admitted'
            : render.debugCompactCalibrationFailures > 0
                ? 'calibration fallback'
                : 'model admitted'
      });
      await tester.pumpWidget(const SizedBox.shrink());
      fast.dispose();
      exact.dispose();
    }
    // This records today's gaps; it deliberately does not require those gaps
    // to stay blocked as the implementation becomes more capable.
    final path = Platform.environment['COMPACT_ADMISSION_AUDIT_OUTPUT'] ??
        'build/profile/compact-eligibility-audit.json';
    final output = File(path);
    output.parent.createSync(recursive: true);
    output.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
          'scope':
              'actual production routing; headless; bundled Roboto with platform fallback; no script/font certification',
          'cases': report
        })}\n');
  });
}
