import "dart:ffi" as ffi;
import "dart:ui";

import "package:ffi/ffi.dart";
import "package:objective_c/objective_c.dart" as objc;
import "package:super_editor_spellcheck/src/platform/mac/ns_spell_checker.g.dart";

/// Checks spelling and grammar with the native macOS spell checker, `NSSpellChecker`.
///
/// Every method calls `NSSpellChecker` synchronously, through FFI. Dart runs on the
/// macOS main thread, which is where `NSSpellChecker` expects to be called. Because
/// these calls block the UI thread, avoid sending very large strings in a single call.
///
/// These methods only work on macOS.
class SuperEditorSpellCheckerMacPlugin {
  NSSpellChecker get _spellChecker => NSSpellChecker.getSharedSpellChecker();

  /// {@template mac_spell_checker_available_languages}
  /// A list containing all the available spell checking languages.
  ///
  /// The languages are ordered in the user’s preferred order as set in the
  /// system preferences.
  /// {@endtemplate}
  List<String> availableLanguages() {
    return _toDartStrings(_spellChecker.availableLanguages);
  }

  /// {@template mac_spell_checker_unique_spell_document_tag}
  /// Returns a unique tag to partition stateful operations in the spell checking system.
  ///
  /// Use the tag returned by this method in the spell checking methods when there are different
  /// texts being spell checked.
  ///
  /// For example, if there are two texts being spell checked, with tags `1` and `2`,
  /// the spell checker will keep the state of the ignored words separate for each one. If an
  /// ignored word is added to the tag `1`, it won't be seen as misspelled for tag `1`, but it
  /// will be for the tag `2`.
  ///
  /// Call [closeSpellDocumentWithTag] when you are done with the tag to release resources.
  /// {@endtemplate}
  int uniqueSpellDocumentTag() {
    return NSSpellChecker.uniqueSpellDocumentTag();
  }

  /// {@template mac_spell_checker_close_spell_document}
  /// Notifies the spell checking system that the user has finished with the tagged document.
  ///
  /// The spell checker will release any resources associated with the document,
  /// including but not necessarily limited to, ignored words.
  /// {@endtemplate}
  void closeSpellDocumentWithTag(int tag) {
    _spellChecker.closeSpellDocumentWithTag(tag);
  }

  /// Finds all misspelled words in [text] with a single call to the native spell checker.
  ///
  /// This uses `NSSpellChecker`'s unified text checking, which is how native macOS
  /// text views find misspelled words. Finding misspelled words is fast, so it's practical
  /// to check a paragraph synchronously. Suggestions for a misspelled word are comparatively
  /// expensive, so this method doesn't produce any. Call [guesses] for a given misspelled
  /// word when the user wants to see suggestions.
  ///
  /// Unified text checking doesn't report grammar errors when it's called synchronously,
  /// so use [checkGrammar] to find grammar errors.
  ///
  /// - [language]: the language of the [text], e.g., "en" or "pt_BR". When `null`,
  ///   the spell checker identifies the language on its own.
  /// - [inSpellDocumentWithTag]: The (optional) ID of the loaded document that contains
  ///   the given [text], which determines the ignored words. A value of '0' instructs the
  ///   spell checker to consider the [text] in isolation, without connection to any given document.
  List<TextRange> findMisspelledWords({
    required String text,
    String? language,
    int inSpellDocumentWithTag = 0,
  }) {
    if (text.isEmpty) {
      return [];
    }

    return objc.autoReleasePool(() {
      return using((arena) {
        final nsText = objc.NSString(text);
        final options = language != null
            ? objc.NSDictionary.dictionaryWithObject(
                _defaultOrthographyForLanguage(language),
                forKey: _nsTextCheckingOrthographyKey,
              )
            : null;

        final results = _spellChecker.checkString(
          nsText,
          range: _toNSRange(TextRange(start: 0, end: nsText.length), arena),
          types: NSTextCheckingType.NSTextCheckingTypeSpelling,
          options: options,
          inSpellDocumentWithTag: inSpellDocumentWithTag,
          orthography: ffi.nullptr,
          wordCount: ffi.nullptr,
        );

        return results
            .asDart()
            .map(NSTextCheckingResult.as)
            .where((result) => result.resultType == NSTextCheckingType.NSTextCheckingTypeSpelling)
            .map((result) => _toTextRange(result.range))
            .toList();
      });
    });
  }

  /// {@template mac_spell_checker_check_spelling}
  /// Searches for a misspelled word in [stringToCheck], starting at [startingOffset], and returns the
  /// [TextRange] surrounding the misspelled word.
  ///
  /// If no misspelled word is found, a [TextRange] is returned with bounds of `-1`, which can also be
  /// queried more conveniently with [TextRange.isValid].
  ///
  /// To find all (or multiple) misspelled words in a given string, call this
  /// method repeatedly, passing in different values for [startingOffset].
  /// {@endtemplate}
  TextRange checkSpelling({
    required String stringToCheck,
    required int startingOffset,
    String? language,
    bool wrap = false,
    int inSpellDocumentWithTag = 0,
  }) {
    return objc.autoReleasePool(() {
      final range = _spellChecker.checkSpellingOfString(
        objc.NSString(stringToCheck),
        startingAt: startingOffset,
        language: language != null ? objc.NSString(language) : null,
        wrap: wrap,
        inSpellDocumentWithTag: inSpellDocumentWithTag,
        wordCount: ffi.nullptr,
      );

      return _toTextRange(range);
    });
  }

  /// {@template mac_spell_checker_guesses}
  /// Returns possible substitutions for the specified misspelled word at [range] inside the [text].
  ///
  /// - [range]: The range, within the [text], for which possible substitutions should be generated.
  /// - [text]: The string containing the word/text for which substitutions should be generated.
  /// - [inSpellDocumentWithTag]: The (optional) ID of the loaded document that contains the given [text],
  ///   which is used to provide additional context to the substitution guesses. A value of '0' instructs
  ///   the guessing system to consider the [text] in isolation, without connection to any given document.
  /// {@endtemplate}
  List<String> guesses({
    required TextRange range,
    required String text,
    String? language,
    int inSpellDocumentWithTag = 0,
  }) {
    return objc.autoReleasePool(() {
      return using((arena) {
        final guesses = _spellChecker.guessesForWordRange(
          _toNSRange(range, arena),
          inString: objc.NSString(text),
          language: language != null ? objc.NSString(language) : null,
          inSpellDocumentWithTag: inSpellDocumentWithTag,
        );

        return guesses != null ? _toDartStrings(guesses) : <String>[];
      });
    });
  }

  /// {@template mac_spell_checker_correction}
  /// Returns a single proposed correction if a word is mis-spelled.
  ///
  /// - [range]: The range, within the [text], for which a possible should be generated.
  /// - [text]: The string containing the word/text for which the correction should be generated.
  /// - [inSpellDocumentWithTag]: The (optional) ID of the loaded document that contains the given [text],
  ///   which is used to provide additional context to the substitution guesses. A value of '0' instructs
  ///   the guessing system to consider the [text] in isolation, without connection to any given document.
  /// {@endtemplate}
  String? correction({
    required String text,
    required TextRange range,
    required String language,
    int inSpellDocumentWithTag = 0,
  }) {
    return objc.autoReleasePool(() {
      return using((arena) {
        final correction = _spellChecker.correctionForWordRange(
          _toNSRange(range, arena),
          inString: objc.NSString(text),
          language: objc.NSString(language),
          inSpellDocumentWithTag: inSpellDocumentWithTag,
        );

        return correction?.toDartString();
      });
    });
  }

  /// {@template mac_spell_checker_check_grammar}
  /// Performs a grammatical analysis of [stringToCheck], starting at [startingOffset].
  ///
  /// - [stringToCheck]: The string containing the text to be analyzed.
  /// - [startingOffset]: Location within the text at which the analysis should start.
  /// - [wrap]: `true` to specify that the analysis continue to the beginning of the text when
  ///   the end is reached. `false` to have the analysis stop at the end of the text.
  /// - [inSpellDocumentWithTag]: The (optional) ID of the loaded document that contains the given [text],
  ///   which is used to provide additional context to the substitution guesses. A value of '0' instructs
  ///   the guessing system to consider the [stringToCheck] in isolation, without connection to any given document.
  /// {@endtemplate}
  CheckGrammarResult checkGrammar({
    required String stringToCheck,
    required int startingOffset,
    String? language,
    bool wrap = false,
    int inSpellDocumentWithTag = 0,
  }) {
    return objc.autoReleasePool(() {
      return using((arena) {
        final detailsOut = arena<ffi.Pointer<objc.ObjCObjectImpl>>()..value = ffi.nullptr;

        final grammarRange = _spellChecker.checkGrammarOfString(
          objc.NSString(stringToCheck),
          startingAt: startingOffset,
          language: language != null ? objc.NSString(language) : null,
          wrap: wrap,
          inSpellDocumentWithTag: inSpellDocumentWithTag,
          details: detailsOut,
        );

        if (grammarRange.location == _nsNotFound || detailsOut.value == ffi.nullptr) {
          return CheckGrammarResult(firstError: null, details: []);
        }

        final details = objc.NSArray.fromPointer(detailsOut.value, retain: true, release: true);
        return CheckGrammarResult(
          firstError: _toTextRange(grammarRange),
          details: _toGrammarDetails(details, arena),
        );
      });
    });
  }

  /// {@template mac_spell_checker_completions}
  /// Provides a list of complete words that the user might be trying to type based on a partial word
  /// at [partialWordRange] in the given [text].
  ///
  /// - [partialWordRange] - The range, within the [text], for which possible completions should be generated.
  /// - [text] - The string containing the partial word for which completions should be generated.
  /// - [inSpellDocumentWithTag]: The (optional) ID of the loaded document that contains the given [text],
  ///   which is used to provide additional context to the substitution guesses. A value of '0' instructs
  ///   the guessing system to consider the [text] in isolation, without connection to any given document.
  ///
  /// The items of the list are in the order they should be presented to the user.
  /// {@endtemplate}
  List<String> completions({
    required TextRange partialWordRange,
    required String text,
    required String language,
    int inSpellDocumentWithTag = 0,
  }) {
    return objc.autoReleasePool(() {
      return using((arena) {
        final completions = _spellChecker.completionsForPartialWordRange(
          _toNSRange(partialWordRange, arena),
          inString: objc.NSString(text),
          language: objc.NSString(language),
          inSpellDocumentWithTag: inSpellDocumentWithTag,
        );

        return completions != null ? _toDartStrings(completions) : <String>[];
      });
    });
  }

  /// {@template mac_spell_checker_count_words}
  /// Returns the number of words in the specified string.
  /// {@endtemplate}
  int countWords({required String text, required String language}) {
    return objc.autoReleasePool(() {
      return _spellChecker.countWordsInString(
        objc.NSString(text),
        language: objc.NSString(language),
      );
    });
  }

  /// {@template mac_spell_checker_learn_word}
  /// Adds the [word] to the spell checker dictionary.
  /// {@endtemplate}
  void learnWord(String word) {
    _spellChecker.learnWord(objc.NSString(word));
  }

  /// {@template mac_spell_checker_has_learned_word}
  /// Indicates whether the spell checker has learned a given word.
  /// {@endtemplate}
  bool hasLearnedWord(String word) {
    return _spellChecker.hasLearnedWord(objc.NSString(word));
  }

  /// {@template mac_spell_checker_unlearn_word}
  /// Tells the spell checker to unlearn a given word.
  /// {@endtemplate}
  void unlearnWord(String word) {
    _spellChecker.unlearnWord(objc.NSString(word));
  }

  /// {@template mac_spell_checker_ignore_word}
  /// Instructs the spell checker to ignore all future occurrences of [word] in the document
  /// identified by [documentTag].
  /// {@endtemplate}
  void ignoreWord({required String word, required int documentTag}) {
    _spellChecker.ignoreWord(objc.NSString(word), inSpellDocumentWithTag: documentTag);
  }

  /// {@template mac_spell_checker_ignored_words}
  /// Returns the array of ignored words for a document identified by [documentTag].
  /// {@endtemplate}
  List<String> ignoredWords({required int documentTag}) {
    return objc.autoReleasePool(() {
      final words = _spellChecker.ignoredWordsInSpellDocumentWithTag(documentTag);
      return words != null ? _toDartStrings(words) : <String>[];
    });
  }

  /// {@template mac_spell_checker_set_ignored_words}
  /// Updates the ignored-words document (a dictionary identified by [documentTag] with [words])
  /// with a list of [words] to ignore.
  /// {@endtemplate}
  void setIgnoredWords({required List<String> words, required int documentTag}) {
    _spellChecker.setIgnoredWords(words.toNSArray(), inSpellDocumentWithTag: documentTag);
  }

  /// {@template mac_spell_checker_user_replacements_dictionary}
  /// Returns the dictionary used when replacing words, as defined by the user in the system preferences.
  ///
  /// This can be used to create an UI with replacement options when the user types a certain
  /// combination of characters. For example, the user might want to automatically replace
  /// "omw" with "on my way". When the user types "omw", an UI should display "on my way" as
  /// a possible replacement.
  /// {@endtemplate}
  Map<String, String> userReplacementsDictionary() {
    return objc.autoReleasePool(() {
      final replacements = <String, String>{};
      for (final entry in _spellChecker.userReplacementsDictionary.toDartMap().entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is String && value is String) {
          replacements[key] = value;
        }
      }
      return replacements;
    });
  }

  /// Converts the dart locale to macOS language code.
  ///
  /// For example, converts "pt-BR" to "pt_BR".
  ///
  /// Returns `null` if the [locale] is `null`.
  String? convertDartLocaleToMacLanguageCode(Locale? locale) {
    if (locale == null) {
      return null;
    }

    return locale.toLanguageTag().replaceAll("-", "_");
  }
}

/// The value of `NSNotFound` on 64-bit platforms, which `NSSpellChecker` reports as the
/// location of a range when it doesn't find anything.
const _nsNotFound = 0x7FFFFFFFFFFFFFFF;

/// Converts grammar `details`, an array of dictionaries that each describe one
/// grammatical issue, to [GrammaticalAnalysisDetail]s.
List<GrammaticalAnalysisDetail> _toGrammarDetails(objc.NSArray details, Arena arena) {
  final analysisDetails = <GrammaticalAnalysisDetail>[];
  for (final item in details.asDart()) {
    final detail = objc.NSDictionary.as(item);

    final rangeValue = detail.objectForKey(objc.NSString("NSGrammarRange"));
    final userDescription = detail.objectForKey(objc.NSString("NSGrammarUserDescription"));
    if (rangeValue == null || userDescription == null) {
      continue;
    }

    analysisDetails.add(
      GrammaticalAnalysisDetail(
        range: _toTextRange(_nsValueToNSRange(objc.NSValue.as(rangeValue), arena)),
        userDescription: objc.NSString.as(userDescription).toDartString(),
      ),
    );
  }
  return analysisDetails;
}

/// The `NSTextCheckingOrthographyKey` options key, which tells unified text checking
/// which language to check.
final _nsTextCheckingOrthographyKey = objc.NSString.fromPointer(
  ffi.DynamicLibrary.process().lookup<ffi.Pointer<objc.ObjCObjectImpl>>("NSTextCheckingOrthographyKey").value,
  retain: true,
  release: true,
);

/// Returns `[NSOrthography defaultOrthographyForLanguage:language]`.
///
/// FFIgen doesn't generate this class method, so we send the message ourselves.
objc.ObjCObject _defaultOrthographyForLanguage(String language) {
  final orthography = _msgSendObjectWithObject(
    objc.getClass("NSOrthography"),
    objc.registerName("defaultOrthographyForLanguage:"),
    objc.NSString(language).ref.pointer,
  );
  return objc.ObjCObject(orthography, retain: true, release: true);
}

final ffi.Pointer<objc.ObjCObjectImpl> Function(
  ffi.Pointer<objc.ObjCObjectImpl>,
  ffi.Pointer<objc.ObjCSelector>,
  ffi.Pointer<objc.ObjCObjectImpl>,
) _msgSendObjectWithObject = objc.msgSendPointer
    .cast<
        ffi.NativeFunction<
            ffi.Pointer<objc.ObjCObjectImpl> Function(
              ffi.Pointer<objc.ObjCObjectImpl>,
              ffi.Pointer<objc.ObjCSelector>,
              ffi.Pointer<objc.ObjCObjectImpl>,
            )>>()
    .asFunction<
        ffi.Pointer<objc.ObjCObjectImpl> Function(
          ffi.Pointer<objc.ObjCObjectImpl>,
          ffi.Pointer<objc.ObjCSelector>,
          ffi.Pointer<objc.ObjCObjectImpl>,
        )>();

List<String> _toDartStrings(objc.NSArray array) {
  return array.asDart().where(objc.NSString.isA).map((e) => objc.NSString.as(e).toDartString()).toList();
}

objc.NSRange _toNSRange(TextRange range, Arena arena) {
  final nsRange = arena<objc.NSRange>();
  nsRange.ref
    ..location = range.start
    ..length = range.end - range.start;
  return nsRange.ref;
}

objc.NSRange _nsValueToNSRange(objc.NSValue value, Arena arena) {
  final nsRange = arena<objc.NSRange>();
  value.getValue(nsRange.cast(), size: ffi.sizeOf<objc.NSRange>());
  return nsRange.ref;
}

TextRange _toTextRange(objc.NSRange range) {
  if (range.location == _nsNotFound) {
    return TextRange.empty;
  }

  return TextRange(start: range.location, end: range.location + range.length);
}

class CheckGrammarResult {
  CheckGrammarResult({
    this.firstError,
    required this.details,
  });

  final TextRange? firstError;
  final List<GrammaticalAnalysisDetail> details;
}

class GrammaticalAnalysisDetail {
  GrammaticalAnalysisDetail({
    required this.range,
    required this.userDescription,
  });

  final TextRange range;

  /// The description of the grammatical error that should be displayed to the user.
  final String userDescription;
}

/// A range containing a misspelled word and its suggestions.
class TextSuggestion {
  TextSuggestion({
    required this.range,
    required this.suggestions,
  });

  final TextRange range;
  final List<String?> suggestions;
}
