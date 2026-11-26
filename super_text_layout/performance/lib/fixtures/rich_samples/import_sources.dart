// Regenerate the gallery from its checked-in source captures:
// dart run lib/fixtures/rich_samples/import_sources.dart
import 'dart:convert';
import 'dart:io';
import 'package:html/parser.dart' as html;

void main() {
  const root = 'assets/samples/authentic';
  String read(String name) => File('$root/$name').readAsStringSync();
  final wiki = html.parse(read('wikipedia.html'));
  final article = wiki.querySelector('.mw-parser-output')!;
  final sections =
      article.children.where((e) => e.localName == 'section').toList();
  final wikiHtml = [
    for (final p in sections.first.children
        .where((e) => e.localName == 'p' && e.text.trim().isNotEmpty))
      p.outerHtml,
    sections[1].querySelector('h2')!.outerHtml,
    sections[1].querySelector('.mw-references-wrap')!.outerHtml,
    sections[2].querySelector('h2')!.outerHtml,
    sections[2].querySelector('ul')!.outerHtml,
  ].join('\n');
  final rfc =
      html.parse(read('rfc9110.html')).querySelector('#section-9\\.3\\.1')!;
  final archive =
      html.parse(read('zulip.html')).querySelector('.article-content')!;
  final messages = <Map<String, dynamic>>[];
  const ids = ['571712464', '571712677', '572369490'];
  for (final id in ids) {
    final anchor = archive.querySelector('a[name="$id"]')!;
    final header = anchor.nextElementSibling!;
    final body = <String>[];
    for (var e = header.nextElementSibling;
        e != null;
        e = e.nextElementSibling) {
      if (e.localName == 'a' && e.attributes.containsKey('name')) break;
      body.add(e.outerHtml);
    }
    final date = header.querySelector('a:last-child')!.text;
    messages.add({
      'id': id,
      'author': header.nodes
          .map((n) => n.nodeType == 3 ? n.text : '')
          .join()
          .trim()
          .replaceAll(RegExp(r':$'), '')
          .trim(),
      'timestamp': date,
      'html': body.join('\n'),
      'url': header.querySelector('a:last-child')!.attributes['href'],
    });
  }
  Map<String, dynamic> chat(int index, String title, String description) {
    final data =
        jsonDecode(read('wildchat-$index.json')) as Map<String, dynamic>;
    return {
      'id': 'wildchat-$index',
      'title': title,
      'category': 'GPT conversation',
      'kind': 'conversation',
      'description': description,
      'source':
          'https://huggingface.co/datasets/allenai/WildChat-1M/viewer/default/train?row=$index',
      'sourceCase':
          'Complete conversation ${data['conversation_hash']} · ${data['model']} · ${data['timestamp']}',
      'features': index == 63
          ? ['6 original messages', 'Nested lists', 'Inline code', 'Bold text']
          : ['4 original messages', 'C# code blocks', 'Lists', 'Inline code'],
      'adaptations': [
        'All user and assistant messages are preserved verbatim, including mistakes in the historical responses.',
        'Markdown blocks use the selected layout engine. Fenced code keeps its explicit source lines and scrolls horizontally.',
        'Message bubbles, fonts and colors are Flutter presentation choices; the dataset has no original chat UI.',
        'Only roles, content and conversation identity are retained. Network and location metadata are excluded.',
      ],
      'messages': [
        for (final m in data['conversation'])
          {'author': m['role'], 'markdown': m['content']}
      ],
      'capture': 'wildchat-$index.json',
    };
  }

  final cases = [
    {
      'id': 'wikipedia-ada-portrait',
      'title': 'Document · Portrait of Ada Lovelace',
      'category': 'Document',
      'kind': 'document',
      'description':
          'The published article, references and bibliography, with its actual painting and right-floating infobox.',
      'source':
          'https://en.wikipedia.org/w/index.php?title=Portrait_of_Ada_Lovelace&oldid=1362383547',
      'sourceCase':
          'Wikipedia revision 1362383547 · article body, references, bibliography and infobox',
      'features': [
        'Real image obstacle',
        'Infobox table',
        'Links',
        'Citation markers',
        'Bold and italic'
      ],
      'adaptations': [
        'The article body, references, bibliography and infobox retain their original content and markup. Wikipedia navigation and the stub notice are outside the selected content.',
        'The real infobox is measured as a Flutter widget. Text flows around its complete bounds, including the metadata beneath the painting. Below 640 px it stacks above the body.',
        'Fonts and dark colors follow this app. Citation markers retain their source text and a smaller type size; superscript positioning is not reproduced.',
        'The original painting is public domain; article text is CC BY-SA 4.0. See the captured source and attribution file.',
      ],
      'heading': 'Portrait of Ada Lovelace',
      'html': wikiHtml,
      'infobox': article.querySelector('.infobox')!.outerHtml,
      'capture': 'wikipedia.html',
    },
    {
      'id': 'rfc9110-get',
      'title': 'Document · HTTP GET specification',
      'category': 'Document',
      'kind': 'document',
      'description':
          'The complete GET method section of RFC 9110, with its actual cross-references and requirement keywords.',
      'source': 'https://www.rfc-editor.org/rfc/rfc9110.html#section-9.3.1',
      'sourceCase': 'RFC 9110 (June 2022), section 9.3.1 in full',
      'features': [
        '8 full paragraphs',
        'Cross-reference links',
        'Requirement keywords',
        'Section heading'
      ],
      'adaptations': [
        'The complete section is retained, with original paragraph boundaries, links and requirement markup.',
        'Fonts and colors follow this app. Requirement keywords use bold text. Paragraph anchor symbols remain in the source.',
        'Other RFC sections are linked, not copied into this example.'
      ],
      'html': rfc.outerHtml,
      'capture': 'rfc9110.html',
    },
    chat(63, 'GPT · Planning a TrueNAS server',
        'A real six-message GPT-4 conversation about disk topology, including the user questioning the answer.'),
    chat(170, 'GPT · AutoCAD integration in C#',
        'A real four-message conversation with code, numbered instructions and follow-up questions.'),
    {
      'id': 'zulip-docs-thread',
      'title': 'Chat · Lean API documentation',
      'category': 'Short chat',
      'kind': 'conversation',
      'description':
          'Three consecutive public Zulip messages: inline code, a real user mention, a quoted reply and the actual attached screenshot.',
      'source':
          'https://leanprover-community.github.io/archive/stream/113488-general/topic/Tactics.20are.20now.20available.20in.20the.20API.20docs.html#571712464',
      'sourceCase':
          'Lean community general stream · message IDs ${ids.join(', ')}',
      'features': [
        'Real mention chip',
        'Quoted reply',
        'Inline code',
        'Actual screenshot',
        'Author and timestamps'
      ],
      'adaptations': [
        'Three consecutive messages are copied in full, including the quotation and image attachment. Other messages remain in the captured thread and linked archive.',
        'Mention padding (3 px), radius (3 px), no-wrap behavior and font scale (0.95 em) follow Zulip rendered_markdown.css. Dark colors follow this app.',
        'The archive preserves mention markup but does not include the production chat styling. This renderer combines that markup with the captured Zulip mention rules.',
        'Author names and timestamps are original. Message card framing follows this app.'
      ],
      'messages': messages,
      'capture': 'zulip.html',
    },
  ];
  File('assets/samples/cases.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(cases)}\n');
}
