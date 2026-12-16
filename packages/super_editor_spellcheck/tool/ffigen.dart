// Generates Dart bindings for macOS's NSSpellChecker, along with the Foundation types
// that its unified text checking API uses.
//
// Run from the package root, on macOS with Xcode installed:
//
//     dart run tool/ffigen.dart
import "dart:io";

import "package:ffigen/ffigen.dart";

Future<void> main() async {
  final packageRoot = Directory.current.uri;

  await FfiGenerator(
    output: Output(
      dart: DartOutput(path: packageRoot.resolve("lib/src/platform/mac/ns_spell_checker.g.dart")),
    ),
    input: Input(
      entryPoints: [
        Uri.file("$macSdkPath/System/Library/Frameworks/AppKit.framework/Headers/NSSpellChecker.h"),      ],
    ),
    objectiveC: const ObjectiveC(),
    visitors: [
      Visitor(
        func: (node) => node.isIncluded = false,
        enumClass: (node) {
          if (node.originalName == "NSTextCheckingType") {
            // NSTextCheckingType is declared with NS_OPTIONS(uint64_t, ...), so its integer
            // size is fixed by the declaration, not chosen by the compiler.
            node.silenceWarning = true;
          }
        },
        objCInterface: (node) {
          node.isIncluded = _includedInterfaces.contains(node.originalName);
        },
        objCMethod: (node) {
          // Only bind the selectors that we call. Some other NSSpellChecker selectors take
          // blocks, which would require compiling and bundling native trampolines.
          node.isIncluded = _includedSelectors.contains(node.selector);
        },
      ),
    ],
  ).generate();
}

const _includedInterfaces = {
  "NSSpellChecker",
  // Results of NSSpellChecker's unified text checking.
  "NSTextCheckingResult",
};

const _includedSelectors = {
  // NSSpellChecker
  "sharedSpellChecker",
  "checkString:range:types:options:inSpellDocumentWithTag:orthography:wordCount:",
  "availableLanguages",
  "uniqueSpellDocumentTag",
  "closeSpellDocumentWithTag:",
  "checkSpellingOfString:startingAt:language:wrap:inSpellDocumentWithTag:wordCount:",
  "guessesForWordRange:inString:language:inSpellDocumentWithTag:",
  "correctionForWordRange:inString:language:inSpellDocumentWithTag:",
  "checkGrammarOfString:startingAt:language:wrap:inSpellDocumentWithTag:details:",
  "countWordsInString:language:",
  "learnWord:",
  "hasLearnedWord:",
  "unlearnWord:",
  "ignoreWord:inSpellDocumentWithTag:",
  "ignoredWordsInSpellDocumentWithTag:",
  "setIgnoredWords:inSpellDocumentWithTag:",
  "userReplacementsDictionary",
  "completionsForPartialWordRange:inString:language:inSpellDocumentWithTag:",
  // NSTextCheckingResult
  "resultType",
  "range",
};
