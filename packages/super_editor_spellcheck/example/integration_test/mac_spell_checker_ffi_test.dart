import "dart:ffi" as ffi;
import "dart:ui";

import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:super_editor_spellcheck/super_editor_spellcheck.dart";

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group("macOS spell checker FFI >", () {
    final plugin = SuperEditorSpellCheckerPlugin();
    final mac = plugin.macSpellChecker;
    const language = "en";

    test("runs on the macOS main thread", () {
      final isMainThread = ffi.DynamicLibrary.process()
          .lookupFunction<ffi.Int Function(), int Function()>("pthread_main_np");
      expect(isMainThread(), 1);
    });

    test("lists available languages", () {
      expect(mac.availableLanguages(), contains(language));
    });

    test("finds a misspelled word and guesses", () {
      const text = "She go to the store everys day.";
      final range = mac.checkSpelling(stringToCheck: text, startingOffset: 0, language: language);
      expect(text.substring(range.start, range.end), "everys");
      expect(mac.guesses(range: range, text: text, language: language), isNotEmpty);
      expect(mac.correction(text: text, range: range, language: language), isNotNull);
    });

    test("reports no misspelling with an invalid range", () {
      final range = mac.checkSpelling(stringToCheck: "All good here.", startingOffset: 0, language: language);
      expect(range.isValid, isFalse);
    });

    test("finds grammar errors with details", () {
      final result = mac.checkGrammar(stringToCheck: "She go to the store.", startingOffset: 0, language: language);
      expect(result.firstError, isNotNull);
      expect(result.firstError!.isValid, isTrue);
      expect(result.details, isNotEmpty);
      expect(result.details.first.userDescription, isNotEmpty);
    });

    test("findMisspelledWords finds the same words as checkSpelling", () {
      const text = "This sentence is fine. Teh dog go home. Another fine sentence, and she go to the stor.";

      final misspellings = <TextRange>[];
      var offset = 0;
      while (true) {
        final range = mac.checkSpelling(stringToCheck: text, startingOffset: offset, language: language);
        if (!range.isValid) {
          break;
        }
        misspellings.add(range);
        offset = range.end;
      }

      expect(misspellings.map((r) => r.textInside(text)), ["Teh", "stor"]);
      expect(mac.findMisspelledWords(text: text, language: language), misspellings);
    });

    test("MacSpellCheckService finds words now and suggestions on demand", () async {
      final service = MacSpellCheckService();
      const text = "I went to the stor to buy milk.";

      final spans = (await service.fetchSpellCheckSuggestions(const Locale("en"), text))!;
      expect(spans.map((s) => s.range.textInside(text)), ["stor"]);
      expect(spans.single.suggestions, isEmpty);

      // The surrounding sentence makes "store" the top suggestion. On its own, macOS
      // ranks "stop" first.
      expect(service.fetchSuggestionsForWord(const Locale("en"), text, spans.single.range).first, "store");
    });

    test("fetchSuggestions finds every misspelled word", () {
      const text = "Teh dog went to teh stor yesterday.";

      final suggestions = plugin.fetchSuggestions(const Locale("en"), text);

      expect(suggestions.map((s) => s.range.textInside(text)), ["Teh", "teh", "stor"]);
    });

    test("MacGrammarCheckService reports errors in later sentences at their place in the text", () async {
      const text = "This sentence is fine. Teh dog go home.";

      final errors = (await MacGrammarCheckService().checkGrammar(const Locale("en"), text))!;

      expect(errors.map((e) => e.range.textInside(text)), ["go"]);
    });

    test("counts words, completes, and reads replacements", () {
      expect(mac.countWords(text: "one two three", language: language), 3);
      expect(
        mac.completions(partialWordRange: const TextRange(start: 0, end: 4), text: "hous", language: language),
        isNotEmpty,
      );
      expect(mac.userReplacementsDictionary(), isA<Map<String, String>>());
    });

    test("ignores words per document", () {
      final tag = mac.uniqueSpellDocumentTag();
      mac
        ..setIgnoredWords(words: ["flurbo"], documentTag: tag)
        ..ignoreWord(word: "zorbly", documentTag: tag);
      expect(mac.ignoredWords(documentTag: tag), containsAll(["flurbo", "zorbly"]));

      final range = mac.checkSpelling(
        stringToCheck: "flurbo zorbly",
        startingOffset: 0,
        language: language,
        inSpellDocumentWithTag: tag,
      );
      expect(range.isValid, isFalse);
      mac.closeSpellDocumentWithTag(tag);
    });
  });
}
