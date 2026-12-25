import "package:attributed_text/attributed_text.dart";
import "package:meta/meta.dart";
import "package:test/test.dart";

void main() {
  group("AttributedAttributed > placeholders >", () {
    group("construction >", () {
      test("reports invalid placeholder positions", () {
        // Index less than zero.
        expect(
          () => AttributedText("Hello, World!", null, const {
            -1: _FakePlaceholder("bad-index"),
          }),
          throwsA(isA<AssertionError>()),
        );

        // Index beyond length.
        expect(
          () => AttributedText("Hello, World!", null, const {
            14: _FakePlaceholder("bad-index"),
          }),
          throwsA(isA<AssertionError>()),
        );
      });

      test("is order agnostic", () {
        // Ensure that constructors don't below up when the placeholder
        // entry order isn't the same as content order, and also ensure that
        // equality doesn't care about the map order.

        final order1 = AttributedText("Hello, World!", null, const {
          3: _FakePlaceholder("first"),
          6: _FakePlaceholder("second"),
          9: _FakePlaceholder("third"),
        });

        final order2 = AttributedText("Hello, World!", null, const {
          6: _FakePlaceholder("second"),
          3: _FakePlaceholder("first"),
          9: _FakePlaceholder("third"),
        });

        final order3 = AttributedText("Hello, World!", null, const {
          6: _FakePlaceholder("second"),
          9: _FakePlaceholder("third"),
          3: _FakePlaceholder("first"),
        });

        final order4 = AttributedText("Hello, World!", null, const {
          9: _FakePlaceholder("third"),
          6: _FakePlaceholder("second"),
          3: _FakePlaceholder("first"),
        });

        expect(order1, equals(order2));
        expect(order1, equals(order3));
        expect(order1, equals(order4));
        expect(order1.hashCode, equals(order2.hashCode));
        expect(order1.hashCode, equals(order3.hashCode));
        expect(order1.hashCode, equals(order4.hashCode));
      });
    });

    group("length >", () {
      test("only a single placeholder", () {
        expect(
          AttributedText(
            "",
            null,
            const {
              0: _FakePlaceholder("only"),
            },
          ).length,
          1,
        );
      });

      test("only multiple placeholders", () {
        expect(
          AttributedText(
            "",
            null,
            const {
              0: _FakePlaceholder("one"),
              1: _FakePlaceholder("two"),
              2: _FakePlaceholder("three"),
            },
          ).length,
          3,
        );
      });

      test("text with a single placeholder", () {
        expect(
          AttributedText(
            "Hello, world! ",
            null,
            const {
              14: _FakePlaceholder("trailing"),
            },
          ).length,
          15,
        );
      });

      test("text with multiple placeholders", () {
        expect(
          AttributedText(
            "Hello, world! ",
            null,
            const {
              0: _FakePlaceholder("leading"),
              6: _FakePlaceholder("middle"),
              16: _FakePlaceholder("trailing"),
            },
          ).length,
          17,
        );
      });
    });

    test("reports characters and placeholders at indices", () {
      final text1 = AttributedText("HelloWorld", null, const {
        0: _FakePlaceholder("one"),
        6: _FakePlaceholder("two"),
        12: _FakePlaceholder("three"),
      });

      expect(text1.first, const _FakePlaceholder("one"));
      expect(text1[1], "H");
      expect(text1[6], const _FakePlaceholder("two"));
      expect(text1[11], "d");
      expect(text1.last, const _FakePlaceholder("three"));

      final text2 = AttributedText("Hello World", null, const {
        0: _FakePlaceholder("one"),
      });
      expect(text2[11], "d");
      expect(text2.last, "d");
    });

    test("reports plain text value", () {
      expect(
        AttributedText("", null, const {
          0: _FakePlaceholder("only"),
        }).toPlainText(replacementCharacter: "�"),
        "�",
      );

      expect(
        AttributedText("", null, const {
          0: _FakePlaceholder("one"),
          1: _FakePlaceholder("two"),
          2: _FakePlaceholder("three"),
        }).toPlainText(replacementCharacter: "�"),
        "���",
      );

      expect(
        AttributedText("HelloWorld", null, const {
          0: _FakePlaceholder("one"),
          6: _FakePlaceholder("two"),
          12: _FakePlaceholder("three"),
        }).toPlainText(replacementCharacter: "�"),
        "�Hello�World�",
      );
    });

    group("plain text substring >", () {
      test("when placeholders are not in range", () {
        expect(
          AttributedText("Hello, world!", null, const {
            0: _FakePlaceholder("leading"),
            6: _FakePlaceholder("middle"),
            15: _FakePlaceholder("trailing"),
          }).substring(1, 6),
          "Hello",
        );
      });

      test("with placeholders in the range", () {
        expect(
          AttributedText("Hello, world!", null, const {
            0: _FakePlaceholder("leading"),
            6: _FakePlaceholder("middle"),
            15: _FakePlaceholder("trailing"),
          }).substring(0, 7),
          "Hello",
        );
      });
    });

    group("equality >", () {
      test("only a single placeholder", () {
        expect(
          AttributedText("", null, const {
            0: _FakePlaceholder("only"),
          }),
          equals(
            AttributedText("", null, const {
              0: _FakePlaceholder("only"),
            }),
          ),
        );

        expect(
          AttributedText("", null, const {
            0: _FakePlaceholder("only"),
          }),
          isNot(
            equals(
              AttributedText("", null),
            ),
          ),
        );

        expect(
          AttributedText("", null),
          isNot(
            equals(
              AttributedText("", null, const {
                0: _FakePlaceholder("only"),
              }),
            ),
          ),
        );
      });

      test("some of multiple placeholders", () {
        expect(
          AttributedText("", null, const {
            0: _FakePlaceholder("one"),
            1: _FakePlaceholder("two"),
            2: _FakePlaceholder("three"),
          }),
          equals(
            AttributedText("", null, const {
              0: _FakePlaceholder("one"),
              1: _FakePlaceholder("two"),
              2: _FakePlaceholder("three"),
            }),
          ),
        );

        expect(
          AttributedText("", null),
          isNot(
            equals(
              AttributedText("", null, const {
                0: _FakePlaceholder("one"),
                1: _FakePlaceholder("two"),
                2: _FakePlaceholder("three"),
              }),
            ),
          ),
        );

        expect(
          AttributedText("", null, const {
            0: _FakePlaceholder("one"),
            1: _FakePlaceholder("two"),
            2: _FakePlaceholder("three"),
          }),
          isNot(
            equals(
              AttributedText("", null),
            ),
          ),
        );
      });

      test("some text and a placeholder", () {
        expect(
          AttributedText("Hello, world!", null, const {
            5: _FakePlaceholder("middle"),
          }),
          equals(
            AttributedText("Hello, world!", null, const {
              5: _FakePlaceholder("middle"),
            }),
          ),
        );

        expect(
          AttributedText("Hello, world!", null),
          isNot(
            equals(
              AttributedText("Hello, world!", null, const {
                5: _FakePlaceholder("middle"),
              }),
            ),
          ),
        );

        expect(
          AttributedText("Hello, world!", null, const {
            5: _FakePlaceholder("middle"),
          }),
          isNot(
            equals(
              AttributedText("Hello, world!", null),
            ),
          ),
        );
      });
    });

    group("attribution queries >", () {
      test("finds spans that exceed plain text length", () {
        final attributedText = AttributedText(
          "Hello world",
          AttributedSpans(
            attributions: const [
              SpanMarker(attribution: ExpectedSpans.bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.bold, offset: 12, markerType: SpanMarkerType.end),
            ],
          ),
          const {
            11: _FakePlaceholder("trailing1"),
            12: _FakePlaceholder("trailing2"),
          },
        );

        final ranges = attributedText.getAttributionSpans({ExpectedSpans.bold});

        expect(ranges.length, 1);
        expect(
          ranges,
          [
            const AttributionSpan(attribution: ExpectedSpans.bold, start: 0, end: 12),
          ],
        );
      });
    });

    group("full copy >", () {
      test("only a single placeholder", () {
        expect(
          AttributedText(
              "",
              AttributedSpans(
                attributions: const [
                  SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.end),
                ],
              ),
              const {
                0: _FakePlaceholder("only"),
              })
              // ignore: deprecated_member_use_from_same_package
              .copy(),
          AttributedText(
              "",
              AttributedSpans(
                attributions: const [
                  SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.end),
                ],
              ),
              const {
                0: _FakePlaceholder("only"),
              }),
        );
      });

      test("some of multiple placeholders", () {
        expect(
          AttributedText(
              "",
              AttributedSpans(
                attributions: const [
                  SpanMarker(attribution: _bold, offset: 1, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: _bold, offset: 2, markerType: SpanMarkerType.end),
                ],
              ),
              const {
                0: _FakePlaceholder("one"),
                1: _FakePlaceholder("two"),
                2: _FakePlaceholder("three"),
              })
              // ignore: deprecated_member_use_from_same_package
              .copy(),
          AttributedText(
              "",
              AttributedSpans(
                attributions: const [
                  SpanMarker(attribution: _bold, offset: 1, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: _bold, offset: 2, markerType: SpanMarkerType.end),
                ],
              ),
              const {
                0: _FakePlaceholder("one"),
                1: _FakePlaceholder("two"),
                2: _FakePlaceholder("three"),
              }),
        );
      });

      test("some text and a placeholder", () {
        expect(
          AttributedText(
              "Hello, world!",
              AttributedSpans(
                attributions: const [
                  SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: _bold, offset: 5, markerType: SpanMarkerType.end),
                ],
              ),
              const {
                5: _FakePlaceholder("middle"),
              })
              // ignore: deprecated_member_use_from_same_package
              .copy(),
          AttributedText(
              "Hello, world!",
              AttributedSpans(
                attributions: const [
                  SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: _bold, offset: 5, markerType: SpanMarkerType.end),
                ],
              ),
              const {
                5: _FakePlaceholder("middle"),
              }),
        );
      });
    });

    group("copy span >", () {
      test("only a single placeholder", () {
        expect(
          AttributedText("", null, const {
            0: _FakePlaceholder("only"),
          }).copyText(0, 1),
          AttributedText("", null, const {
            0: _FakePlaceholder("only"),
          }),
        );
      });

      test("some of multiple placeholders", () {
        expect(
          AttributedText("", null, const {
            0: _FakePlaceholder("one"),
            1: _FakePlaceholder("two"),
            2: _FakePlaceholder("three"),
          }).copyText(1, 3),
          AttributedText("", null, const {
            0: _FakePlaceholder("two"),
            1: _FakePlaceholder("three"),
          }),
        );
      });

      test("some text and a leading placeholder", () {
        expect(
          AttributedText("Hello, world!", null, const {
            0: _FakePlaceholder("leading"),
          }).copyText(0, 6),
          AttributedText("Hello", null, const {
            0: _FakePlaceholder("leading"),
          }),
        );
      });

      test("some text and a middle placeholder", () {
        expect(
          AttributedText("Hello, world!", null, const {
            5: _FakePlaceholder("middle"),
          }).copyText(0, 6),
          AttributedText("Hello", null, const {
            5: _FakePlaceholder("middle"),
          }),
        );
      });

      test("some text and a trailing placeholder", () {
        expect(
          AttributedText("Hello, world!", null, const {
            13: _FakePlaceholder("trailing"),
          }).copyText(7, 14),
          AttributedText("world!", null, const {
            6: _FakePlaceholder("trailing"),
          }),
        );
      });

      test("empty text with leading placeholder (with attributions)", () {
        // Create an empty text containing a placeholder with an attribution around it.
        final text = AttributedText(
          "",
          AttributedSpans(
            attributions: const [
              SpanMarker(
                attribution: _bold,
                offset: 0,
                markerType: SpanMarkerType.start,
              ),
              SpanMarker(
                attribution: _bold,
                offset: 0,
                markerType: SpanMarkerType.end,
              ),
            ],
          ),
          const {
            0: _FakePlaceholder("leading"),
          },
        );

        expect(
          text.copyText(0),
          AttributedText(
            "",
            AttributedSpans(
              attributions: const [
                SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
                SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.end),
              ],
            ),
            const {
              0: _FakePlaceholder("leading"),
            },
          ),
        );
      });
    });

    group("copy and append >", () {
      test("only a single placeholder", () {
        expect(
          AttributedText("Hello").copyAndAppend(
            AttributedText("", null, const {
              0: _FakePlaceholder("only"),
            }),
          ),
          AttributedText("Hello", null, const {
            5: _FakePlaceholder("only"),
          }),
        );
      });

      test("some of multiple placeholders", () {
        expect(
          AttributedText("Hello").copyAndAppend(
            AttributedText("", null, const {
              0: _FakePlaceholder("one"),
              1: _FakePlaceholder("two"),
              2: _FakePlaceholder("three"),
            }),
          ),
          AttributedText("Hello", null, const {
            5: _FakePlaceholder("one"),
            6: _FakePlaceholder("two"),
            7: _FakePlaceholder("three"),
          }),
        );
      });

      test("some text and a leading placeholder", () {
        expect(
          AttributedText("Hello").copyAndAppend(
            AttributedText(", world!", null, const {
              0: _FakePlaceholder("middle"),
            }),
          ),
          AttributedText("Hello, world!", null, const {
            5: _FakePlaceholder("middle"),
          }),
        );
      });

      test("some text and a middle placeholder", () {
        expect(
          AttributedText("Hello").copyAndAppend(
            AttributedText(", world!", null, const {
              2: _FakePlaceholder("middle"),
            }),
          ),
          AttributedText("Hello, world!", null, const {
            7: _FakePlaceholder("middle"),
          }),
        );
      });

      test("some text and a trailing placeholder", () {
        expect(
          AttributedText("Hello").copyAndAppend(
            AttributedText(", world!", null, const {
              8: _FakePlaceholder("trailing"),
            }),
          ),
          AttributedText("Hello, world!", null, const {
            13: _FakePlaceholder("trailing"),
          }),
        );
      });

      test("at end of text (with attributions) with leading placeholder", () {
        // Note: We include attributions in this test because in a client app the presence
        //       of attributions unearthed a bug where we were still using the plain text
        //       length, when we should have been using the text + placeholders length.
        expect(
          AttributedText(
            "Hello",
            AttributedSpans(attributions: const [
              SpanMarker(attribution: ExpectedSpans.bold, offset: 1, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.bold, offset: 5, markerType: SpanMarkerType.end),
            ]),
            const {
              0: _FakePlaceholder("leading"),
            },
          ).copyAndAppend(
            AttributedText(", world!"),
          ),
          AttributedText(
            "Hello, world!",
            AttributedSpans(attributions: const [
              SpanMarker(attribution: ExpectedSpans.bold, offset: 1, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.bold, offset: 5, markerType: SpanMarkerType.end),
            ]),
            const {
              0: _FakePlaceholder("leading"),
            },
          ),
        );
      });

      test("at end of text (with attributions) with trailing placeholder", () {
        // Note: We include attributions in this test because in a client app the presence
        //       of attributions unearthed a bug where we were still using the plain text
        //       length, when we should have been using the text + placeholders length.
        expect(
          AttributedText(
            "Hello",
            AttributedSpans(attributions: const [
              SpanMarker(attribution: ExpectedSpans.bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.bold, offset: 4, markerType: SpanMarkerType.end),
            ]),
            const {
              5: _FakePlaceholder("trailing"),
            },
          ).copyAndAppend(
            AttributedText(", world!"),
          ),
          AttributedText(
            "Hello, world!",
            AttributedSpans(attributions: const [
              SpanMarker(attribution: ExpectedSpans.bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.bold, offset: 4, markerType: SpanMarkerType.end),
            ]),
            const {
              5: _FakePlaceholder("trailing"),
            },
          ),
        );
      });
    });

    test("insert attributed text >", () {
      final empty = AttributedText("");
      final hello = empty.insert(
        textToInsert: AttributedText("Hello", null, const {
          5: _FakePlaceholder("middle"),
        }),
        startOffset: 0,
      );
      final helloWorld = hello.insert(
        textToInsert: AttributedText(", World!", null, const {
          8: _FakePlaceholder("trailing"),
        }),
        startOffset: 6,
      );

      expect(
        hello,
        AttributedText("Hello", null, const {
          5: _FakePlaceholder("middle"),
        }),
      );

      expect(
        helloWorld,
        AttributedText("Hello, World!", null, const {
          5: _FakePlaceholder("middle"),
          14: _FakePlaceholder("trailing"),
        }),
      );
    });

    group("insert placeholders >", () {
      test("multiple placeholders", () {
        expect(
          AttributedText("Hello, World!").insertPlaceholders({
            0: const _FakePlaceholder("leading"),
            6: const _FakePlaceholder("middle"),
            14: const _FakePlaceholder("trailing"),
          }),
          AttributedText("Hello, World!", null, const {
            0: _FakePlaceholder("leading"),
            6: _FakePlaceholder("middle"),
            14: _FakePlaceholder("trailing"),
          }),
        );
      });

      test("individual placeholder", () {
        expect(
          AttributedText().insertPlaceholder(0, const _FakePlaceholder("only")),
          AttributedText("", null, const {
            0: _FakePlaceholder("only"),
          }),
        );

        expect(
          AttributedText("Hello").insertPlaceholder(5, const _FakePlaceholder("only")),
          AttributedText("Hello", null, const {
            5: _FakePlaceholder("only"),
          }),
        );
      });
    });

    test("remove region >", () {
      expect(
        AttributedText(
          "Hello, World!",
          AttributedSpans(
            attributions: const [
              SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: _bold, offset: 4, markerType: SpanMarkerType.end),
            ],
          ),
          const {
            5: _FakePlaceholder("middle"),
          },
        ).removeRegion(startOffset: 0, endOffset: 5),
        AttributedText(
          ", World!",
          null,
          const {
            0: _FakePlaceholder("middle"),
          },
        ),
      );

      expect(
        AttributedText(
          "Hello, World!",
          AttributedSpans(
            attributions: const [
              SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: _bold, offset: 5, markerType: SpanMarkerType.end),
            ],
          ),
          const {
            5: _FakePlaceholder("middle"),
          },
        ).removeRegion(startOffset: 3, endOffset: 10),
        AttributedText(
          "Helrld!",
          AttributedSpans(
            attributions: const [
              SpanMarker(attribution: _bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: _bold, offset: 2, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      );
    });

    group("collapses spans >", () {
      test("when placeholders sit beyond plain text", () {
        final attributedText = AttributedText(
          "Hello world",
          AttributedSpans(
            attributions: const [
              SpanMarker(attribution: ExpectedSpans.bold, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.bold, offset: 11, markerType: SpanMarkerType.end),
              SpanMarker(attribution: ExpectedSpans.underline, offset: 12, markerType: SpanMarkerType.start),
              SpanMarker(attribution: ExpectedSpans.underline, offset: 12, markerType: SpanMarkerType.end),
            ],
          ),
          const {
            11: _FakePlaceholder("trailing1"),
            12: _FakePlaceholder("trailing2"),
          },
        );

        final spans = attributedText.computeAttributionSpans().toList();

        expect(spans.length, 2);

        expect(spans[0].attributions, {ExpectedSpans.bold});
        expect(spans[0].start, 0);
        expect(spans[0].end, 11);

        expect(spans[1].attributions, {ExpectedSpans.underline});
        expect(spans[1].start, 12);
        expect(spans[1].end, 12);
      });
    });
  });
}

const _bold = NamedAttribution("bold");

@immutable
class _FakePlaceholder {
  const _FakePlaceholder(this.name);

  final String name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is _FakePlaceholder && runtimeType == other.runtimeType && name == other.name;

  @override
  int get hashCode => name.hashCode;
}
