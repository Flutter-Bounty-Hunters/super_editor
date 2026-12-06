import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("AttributedText markdown serializes", () {
    test("un-styled text", () {
      expect(
        AttributedText("This is unstyled text.").toMarkdown(),
        "This is unstyled text.",
      );
    });

    test("single character styles", () {
      expect(
        attributedTextFromMarkdown(
          "This is **s**ingle characte*r* styles.",
        ).toMarkdown(),
        "This is **s**ingle characte*r* styles.",
      );
    });

    test("bold text", () {
      expect(
        attributedTextFromMarkdown(
          "This is **bold** text.",
        ).toMarkdown(),
        "This is **bold** text.",
      );
    });

    test("italics text", () {
      expect(
        attributedTextFromMarkdown(
          "This is *italics* text.",
        ).toMarkdown(),
        "This is *italics* text.",
      );
    });

    test("multiple styles across the same span", () {
      expect(
        attributedTextFromMarkdown(
          "This is ***multiple styled*** text.",
        ).toMarkdown(),
        "This is ***multiple styled*** text.",
      );
    });

    test("partially overlapping styles", () {
      // This test needs to manually configure attributed spans because it
      // turns out that Markdown doesn't know how to parse overlapping styles,
      // so we can't parse this text from Markdown, but we can still test our
      // ability to serialize overlapping styles.
      expect(
        AttributedText(
          "This is overlapping styles.",
          AttributedSpans(
            attributions: [
              const SpanMarker(attribution: boldAttribution, offset: 8, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: boldAttribution, offset: 13, markerType: SpanMarkerType.end),
              const SpanMarker(attribution: italicsAttribution, offset: 11, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: italicsAttribution, offset: 18, markerType: SpanMarkerType.end),
            ],
          ),
        ).toMarkdown(),
        "This is **ove*rla**pping* styles.",
      );
    });

    group("styles that start or end with whitespace >", () {
      test("places syntax after whitespace at the start of the style", () {
        expect(
          _styledText("This is bold text.", {boldAttribution: const SpanRange(7, 11)}).toMarkdown(),
          "This is **bold** text.",
        );
      });

      test("places syntax before whitespace at the end of the style", () {
        expect(
          _styledText("This is bold text.", {boldAttribution: const SpanRange(8, 12)}).toMarkdown(),
          "This is **bold** text.",
        );
      });

      test("keeps whitespace between styled words within the style", () {
        expect(
          _styledText("This is bold text.", {boldAttribution: const SpanRange(7, 16)}).toMarkdown(),
          "This is **bold text**.",
        );
      });

      test("places syntax around words for multiple styles with the same whitespace", () {
        expect(
          _styledText("This is bold text.", {
            boldAttribution: const SpanRange(7, 12),
            italicsAttribution: const SpanRange(7, 12),
          }).toMarkdown(),
          "This is ***bold*** text.",
        );
      });

      test("places syntax around words for multiple styles with different whitespace", () {
        expect(
          _styledText("This is bold text.", {
            boldAttribution: const SpanRange(8, 11),
            italicsAttribution: const SpanRange(7, 12),
          }).toMarkdown(),
          "This is ***bold*** text.",
        );
      });

      test("places syntax around words for strikethrough and underline", () {
        expect(
          _styledText("This is struck and underlined text.", {
            strikethroughAttribution: const SpanRange(7, 14),
            underlineAttribution: const SpanRange(18, 29),
          }).toMarkdown(),
          "This is ~struck~ and ¬underlined¬ text.",
        );
      });

      test("doesn't add syntax for a style that only covers whitespace", () {
        expect(
          _styledText("This is bold text.", {boldAttribution: const SpanRange(12, 12)}).toMarkdown(),
          "This is bold text.",
        );
      });

      test("keeps whitespace within code, because it's part of the code", () {
        expect(
          _styledText("This is code text.", {codeAttribution: const SpanRange(7, 12)}).toMarkdown(),
          "This is` code `text.",
        );
      });

      test("produces Markdown that parses back to the same style", () {
        final markdown = _styledText("This is bold text.", {boldAttribution: const SpanRange(7, 12)}).toMarkdown();

        expect(
          attributedTextFromMarkdown(markdown).getAttributionSpansByFilter((attribution) => true),
          {const AttributionSpan(attribution: boldAttribution, start: 8, end: 11)},
        );
      });
    });
  });
}

/// Returns [text] with each attribution in [styles] applied to its [SpanRange].
AttributedText _styledText(String text, Map<Attribution, SpanRange> styles) {
  final attributedText = AttributedText(text);
  for (final entry in styles.entries) {
    attributedText.addAttribution(entry.key, entry.value);
  }
  return attributedText;
}
