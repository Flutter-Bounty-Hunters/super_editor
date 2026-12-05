import 'package:flutter_test/flutter_test.dart';
import 'package:super_editor/super_editor.dart';

void main() {
  group('Markdown > serialization > tables >', () {
    test('keeps column alignment through a parse and serialize round trip', () {
      const markdown = '''| header 1 | header 2 | header 3 |
|:---|:---:|---:|
| data 1 | data 2 | data 3 |''';

      final serialized = serializeDocumentToMarkdown(deserializeMarkdownToDocument(markdown));
      final separator = serialized.split('\n').firstWhere((line) => line.contains('--'));

      final columns = separator.split('|').map((cell) => cell.trim()).where((cell) => cell.isNotEmpty).toList();
      expect(columns, ['---', ':--:', '--:']);
    });
  });
}
