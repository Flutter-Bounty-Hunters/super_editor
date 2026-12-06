import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("Markdown > serialization > tables >", () {
    test("table with alignment", () {
      final markdown = """
| Left | Center | Right |
| --- | :--: | --: |
| 1 | 2 | 3 |""".trim();

      final document = deserializeMarkdownToDocument(markdown);

      expect(serializeDocumentToMarkdown(document), markdown);
    });
  });
}
