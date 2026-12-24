import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_spellcheck/super_editor_spellcheck.dart";

void main() {
  group("SuperEditor spellcheck > on-demand suggestions >", () {
    testWidgetsOnArbitraryDesktop("fetches suggestions with the word's paragraph as context", (tester) async {
      const paragraph = "I went to the stor to buy milk.";
      const wordRange = TextRange(start: 14, end: 18);
      final spellCheckService = _FakeOnDemandSpellChecker({"stor": "store"});

      final editor = await _pumpTestApp(
        tester,
        document: MutableDocument(
          nodes: [ParagraphNode(id: "1", text: AttributedText(paragraph))],
        ),
        spellCheckService: spellCheckService,
      );
      await tester.pump();

      // Ensure the misspelled word was found without fetching its suggestions.
      final suggestions = editor.context.spellingErrorSuggestions;
      expect(suggestions.getSuggestionsForNode("1")[wordRange]!.isPendingSuggestions, isTrue);
      expect(spellCheckService.suggestionQueries, isEmpty);

      // Ensure that requesting the word's suggestions passes the spell checker the
      // whole paragraph, so it can rank suggestions by the surrounding words.
      expect(suggestions.getSuggestionsForWord("1", wordRange)!.suggestions, ["store"]);
      expect(spellCheckService.suggestionQueries, [(paragraph, wordRange)]);
    });
  });
}

Future<Editor> _pumpTestApp(
  WidgetTester tester, {
  required MutableDocument document,
  required SpellCheckService spellCheckService,
}) async {
  final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SuperEditor(
          editor: editor,
          plugins: {
            SpellingAndGrammarPlugin(spellCheckService: spellCheckService, spellCheckDelayAfterEdit: Duration.zero),
          },
        ),
      ),
    ),
  );

  return editor;
}

/// An [OnDemandSuggestionsSpellCheckService] that reports each word in
/// [_corrections] as misspelled, and records the suggestion requests it receives.
class _FakeOnDemandSpellChecker implements OnDemandSuggestionsSpellCheckService {
  _FakeOnDemandSpellChecker(this._corrections);

  /// A map from a misspelled word to its correction.
  final Map<String, String> _corrections;

  /// The text and word range of each request for suggestions.
  final suggestionQueries = <(String, TextRange)>[];

  @override
  Future<List<SuggestionSpan>?> fetchSpellCheckSuggestions(Locale locale, String text) async {
    return [
      for (final word in _corrections.keys)
        for (final match in word.allMatches(text))
          SuggestionSpan(TextRange(start: match.start, end: match.end), const []),
    ];
  }

  @override
  List<String> fetchSuggestionsForWord(Locale locale, String text, TextRange wordRange) {
    suggestionQueries.add((text, wordRange));
    return [_corrections[wordRange.textInside(text)]!];
  }
}
