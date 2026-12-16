import "dart:ui";

import "package:flutter_test/flutter_test.dart";
import "package:super_editor_spellcheck/super_editor_spellcheck.dart";

void main() {
  group("SpellingErrorSuggestions >", () {
    test("fetches pending suggestions when first requested, and only once", () {
      var loadCount = 0;
      final suggestions = SpellingErrorSuggestions()
        ..suggestionsLoader = (spellingError) {
          loadCount += 1;
          return ["${spellingError.word}-fixed"];
        }
        ..putSuggestions("1", {
          const TextRange(start: 0, end: 3): const SpellingError(
            word: "teh",
            nodeId: "1",
            range: TextRange(start: 0, end: 3),
            suggestions: [],
            isPendingSuggestions: true,
          ),
        });
      expect(loadCount, 0);

      final byWord = suggestions.getSuggestionsForWord("1", const TextRange(start: 0, end: 3))!;
      expect(byWord.suggestions, ["teh-fixed"]);
      expect(byWord.isPendingSuggestions, isFalse);

      final byOffset = suggestions.getSuggestionsAtTextOffset("1", 1)!;
      expect(byOffset.suggestions, ["teh-fixed"]);
      expect(loadCount, 1);
    });

    test("returns suggestions as-is when they aren't pending", () {
      final suggestions = SpellingErrorSuggestions()
        ..suggestionsLoader = (_) {
          throw Exception("Shouldn't load suggestions that aren't pending");
        }
        ..putSuggestions("1", {
          const TextRange(start: 0, end: 3): const SpellingError(
            word: "teh",
            nodeId: "1",
            range: TextRange(start: 0, end: 3),
            suggestions: ["the"],
          ),
        });

      expect(suggestions.getSuggestionsAtTextOffset("1", 1)!.suggestions, ["the"]);
    });
  });
}
