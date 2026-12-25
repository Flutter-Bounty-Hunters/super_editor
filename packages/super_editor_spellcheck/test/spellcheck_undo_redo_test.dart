import "package:flutter/services.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_spellcheck/super_editor_spellcheck.dart";

void main() {
  group("SuperEditor spellcheck > undo and redo >", () {
    testWidgetsOnMac("clears stale spelling errors on undo and re-checks restored nodes on redo", (tester) async {
      final spellCheckService = _FakeSpellCheckService(
        misspellings: {
          "Helo": const ["Hello"],
        },
      );
      final testClock = SpellcheckClock.forTesting(tester);
      final plugin = SpellingAndGrammarPlugin(
        spellCheckService: spellCheckService,
        isGrammarCheckEnabled: false,
        clock: testClock,
      );

      final document = MutableDocument(
        nodes: [
          ParagraphNode(id: "1", text: AttributedText("Hello")),
        ],
      );
      final composer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 5)),
        ),
      );
      final editor = createDefaultDocumentEditor(
        document: document,
        composer: composer,
        isHistoryEnabled: true,
        historyGroupingPolicy: neverMergePolicy,
      );
      plugin.attach(editor);
      addTearDown(() {
        plugin.detach(editor);
        testClock.dispose();
        editor.dispose();
      });

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(plugin.styler.getErrorsForNode("1"), isEmpty);

      // Edit "Hello" -> "Helo" (a misspelling).
      editor.execute([
        DeleteContentRequest(
          documentRange: const DocumentRange(
            start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
            end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 4)),
          ),
        ),
      ]);
      await tester.pumpAndSettle();

      expect((document.getNodeById("1")! as ParagraphNode).text.toPlainText(), "Helo");
      expect(plugin.styler.getErrorsForNode("1"), hasLength(1));
      expect(plugin.styler.getErrorsForNode("1").first.value, "Helo");
      expect(editor.context.spellingErrorSuggestions.getSuggestionsForNode("1"), hasLength(1));

      // Undo back to "Hello": stale error underline and suggestions must be cleared.
      editor.undo();
      await tester.pumpAndSettle();

      expect((document.getNodeById("1")! as ParagraphNode).text.toPlainText(), "Hello");
      expect(plugin.styler.getErrorsForNode("1"), isEmpty);
      expect(editor.context.spellingErrorSuggestions.getSuggestionsForNode("1"), isEmpty);

      // Redo back to "Helo": spell check runs again and restores the error underline.
      editor.redo();
      await tester.pumpAndSettle();

      expect((document.getNodeById("1")! as ParagraphNode).text.toPlainText(), "Helo");
      expect(plugin.styler.getErrorsForNode("1"), hasLength(1));
      expect(plugin.styler.getErrorsForNode("1").first.value, "Helo");
      expect(editor.context.spellingErrorSuggestions.getSuggestionsForNode("1"), hasLength(1));
    });

    testWidgetsOnMac("clears spelling errors for a node removed by undo", (tester) async {
      final spellCheckService = _FakeSpellCheckService(
        misspellings: {
          "wrng": const ["wrong"],
        },
      );
      final testClock = SpellcheckClock.forTesting(tester);
      final plugin = SpellingAndGrammarPlugin(
        spellCheckService: spellCheckService,
        isGrammarCheckEnabled: false,
        clock: testClock,
      );

      final document = MutableDocument(
        nodes: [
          ParagraphNode(id: "1", text: AttributedText("First")),
        ],
      );
      final composer = MutableDocumentComposer();
      final editor = createDefaultDocumentEditor(
        document: document,
        composer: composer,
        isHistoryEnabled: true,
        historyGroupingPolicy: neverMergePolicy,
      );
      plugin.attach(editor);
      addTearDown(() {
        plugin.detach(editor);
        testClock.dispose();
        editor.dispose();
      });

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      // Insert a second paragraph with a misspelled word.
      editor.execute([
        InsertNodeAtIndexRequest(
          nodeIndex: 1,
          newNode: ParagraphNode(id: "2", text: AttributedText("")),
        ),
        InsertTextRequest(
          documentPosition: const DocumentPosition(nodeId: "2", nodePosition: TextNodePosition(offset: 0)),
          textToInsert: "wrng",
          attributions: const {},
        ),
      ]);
      await tester.pumpAndSettle();

      expect(plugin.styler.getErrorsForNode("2"), hasLength(1));
      expect(editor.context.spellingErrorSuggestions.getSuggestionsForNode("2"), hasLength(1));

      // Undo removes node "2": errors and suggestions for node "2" must be cleared.
      editor.undo();
      await tester.pumpAndSettle();

      expect(document.getNodeById("2"), isNull);
      expect(plugin.styler.getErrorsForNode("2"), isEmpty);
      expect(editor.context.spellingErrorSuggestions.getSuggestionsForNode("2"), isEmpty);
    });
  });
}

class _FakeSpellCheckService implements SpellCheckService {
  _FakeSpellCheckService({required this.misspellings});

  final Map<String, List<String>> misspellings;

  @override
  Future<List<SuggestionSpan>?> fetchSpellCheckSuggestions(Locale locale, String text) async {
    final spans = <SuggestionSpan>[];
    for (final entry in misspellings.entries) {
      var searchStart = 0;
      while (true) {
        final index = text.indexOf(entry.key, searchStart);
        if (index < 0) {
          break;
        }
        spans.add(
          SuggestionSpan(
            TextRange(start: index, end: index + entry.key.length),
            entry.value,
          ),
        );
        searchStart = index + entry.key.length;
      }
    }
    return spans;
  }
}
