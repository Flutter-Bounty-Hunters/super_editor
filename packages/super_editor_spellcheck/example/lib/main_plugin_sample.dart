import "dart:async";
import "dart:math";
import "dart:ui";

import "package:material_ui/material_ui.dart";
import "package:super_editor_spellcheck/super_editor_spellcheck.dart";

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _superEditorSpellcheckPlugin = SuperEditorSpellCheckerPlugin();
  final _textController = TextEditingController(text: "She go to the store everys day.");

  List<TextSuggestion> _suggestions = [];
  String? _correction;

  TextRange _firstMispelledWord = TextRange.empty;
  List<String> _firstMispelledWordSuggestions = [];
  CheckGrammarResult? _grammarAnalysis;
  int? _wordCount;
  int? _documentTag;
  var _userReplacementsDictionary = <String, String>{};
  List<String> _completionsForLastWord = [];
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();

    _textController.addListener(_onTextChanged);
    _fetchSuggestions();
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    if (_documentTag != null) {
      _superEditorSpellcheckPlugin.macSpellChecker.closeSpellDocumentWithTag(_documentTag!);
    }
    super.dispose();
  }

  void _onTextChanged() {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 300),
      () => setState(_fetchSuggestions),
    );
  }

  void _fetchSuggestions() {
    final textToSearch = _textController.text;
    final locale = PlatformDispatcher.instance.locale;
    final macSpellChecker = _superEditorSpellcheckPlugin.macSpellChecker;

    _documentTag ??= macSpellChecker.uniqueSpellDocumentTag();

    final language = macSpellChecker.convertDartLocaleToMacLanguageCode(locale)!;

    _suggestions = _superEditorSpellcheckPlugin.fetchSuggestions(locale, textToSearch);

    _firstMispelledWord = macSpellChecker.checkSpelling(
      stringToCheck: textToSearch,
      startingOffset: 0,
      language: language,
    );

    _firstMispelledWordSuggestions = _firstMispelledWord.isValid
        ? macSpellChecker.guesses(
            range: _firstMispelledWord,
            text: textToSearch,
            language: language,
          )
        : <String>[];

    _correction = macSpellChecker.correction(
      text: textToSearch,
      range: _firstMispelledWord,
      language: language,
    );

    _grammarAnalysis = macSpellChecker.checkGrammar(
      stringToCheck: textToSearch,
      startingOffset: 0,
      language: language,
    );

    _wordCount = macSpellChecker.countWords(
      text: textToSearch,
      language: language,
    );

    _userReplacementsDictionary = macSpellChecker.userReplacementsDictionary();

    final completionOffset = max(textToSearch.lastIndexOf(" "), 0);
    _completionsForLastWord = macSpellChecker.completions(
      partialWordRange: TextRange(start: completionOffset, end: textToSearch.length),
      text: textToSearch,
      language: language,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text("Plugin example app"),
        ),
        body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              TextField(
                controller: _textController,
              ),
              if (_documentTag != null) //
                Text("Document tag: $_documentTag"),
              if (_wordCount != null) //
                Text("Word count: $_wordCount"),
              if (_firstMispelledWord.isValid)
                Text("First misspelled word: ${_textController.text.substring(
                  _firstMispelledWord.start,
                  _firstMispelledWord.end,
                )}"),
              if (_correction != null) //
                Text("Correction for first misspelled word: $_correction"),
              if (_firstMispelledWordSuggestions.isNotEmpty)
                Text('Suggestions for first misspelled word: ${_firstMispelledWordSuggestions.join(', ')}'),
              const SizedBox(height: 10),
              if (_suggestions.isEmpty)
                const Text("No spelling errors found.")
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _suggestions.map(_buildSuggestions).toList(),
                ),
              if (_grammarAnalysis != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _grammarAnalysis!.details.map(_buildGrammarAnalysis).toList(),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _userReplacementsDictionary.entries.map(_buildReplacement).toList(),
              ),
              if (_completionsForLastWord.isNotEmpty)
                Text('Completions for last word: ${_completionsForLastWord.join(', ')}'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions(TextSuggestion span) {
    return Text(
      '${_textController.text.substring(span.range.start, span.range.end)}: ${span.suggestions.join(', ')}',
    );
  }

  Widget _buildGrammarAnalysis(GrammaticalAnalysisDetail? detail) {
    return Text(
      "${_textController.text.substring(detail!.range.start, detail.range.end)}: ${detail.userDescription}",
    );
  }

  Widget _buildReplacement(MapEntry<String, String> entry) {
    return Text(
      "Replace ${entry.key} with ${entry.value}",
    );
  }
}
