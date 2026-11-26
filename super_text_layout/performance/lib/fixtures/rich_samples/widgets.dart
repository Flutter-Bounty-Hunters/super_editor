import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:markdown/markdown.dart' as md;
import 'package:super_text_layout/experimental_flow.dart';
import '../../src/pretext/fixtures.dart';
import '../../src/pretext/paragraph.dart';

const sourceStyle = TextStyle(
    fontFamily: 'FlowBenchmark',
    fontSize: 16,
    height: 1.5,
    color: Color(0xffdce1eb));
const sourceAssets = 'assets/samples/authentic/';

/// Presentation only: all body text still participates in flow layout.
class ChatGptContentStyle extends InheritedWidget {
  const ChatGptContentStyle({super.key, required super.child});
  static bool active(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatGptContentStyle>() != null;
  @override
  bool updateShouldNotify(ChatGptContentStyle oldWidget) => false;
}

/// Block boundaries come from the source document, rather than a fabricated
/// paragraph assembled for a benchmark. Original captures remain in assets.
class SourceBlock {
  const SourceBlock(this.element,
      {this.indent = 0, this.prefix = '', this.quote = false});
  final dom.Element element;
  final double indent;
  final String prefix;
  final bool quote;
  bool get isCode => element.localName == 'pre';
  bool get isImage => element.localName == 'img';
  bool get isHeading => RegExp(r'^h[1-6]$').hasMatch(element.localName ?? '');
  double get bottomGap => isHeading ? 12 : 16;
}

List<SourceBlock> sourceBlocks(String markup, {bool markdown = false}) {
  final root = html.parseFragment(markdown
      ? md.markdownToHtml(markup, extensionSet: md.ExtensionSet.gitHubFlavored)
      : markup);
  final blocks = <SourceBlock>[];
  void visit(dom.Element e, double indent, bool quote, [String prefix = '']) {
    final tag = e.localName;
    if (['style', 'script', 'link'].contains(tag) ||
        e.classes.contains('mw-editsection') ||
        e.attributes['style']?.contains('display:none') == true) {
      return;
    }
    if (tag == 'ul' || tag == 'ol') {
      var i = int.tryParse(e.attributes['start'] ?? '') ?? 1;
      for (final li in e.children.where((c) => c.localName == 'li')) {
        visit(li, indent + 20, quote, tag == 'ol' ? '${i++}. ' : '• ');
      }
    } else if (tag == 'li') {
      final inline = dom.Element.tag('p');
      // A list item's own content is followed by its actual nested lists.
      for (final n in e.nodes) {
        if (n is! dom.Element || !['ul', 'ol', 'p'].contains(n.localName)) {
          inline.append(n.clone(true));
        }
      }
      if (inline.text.trim().isNotEmpty) {
        blocks.add(
            SourceBlock(inline, indent: indent, prefix: prefix, quote: quote));
      }
      var first = inline.text.trim().isEmpty;
      for (final child
          in e.children.where((c) => ['p', 'ul', 'ol'].contains(c.localName))) {
        visit(child, indent, quote, first ? prefix : '');
        first = false;
      }
    } else if (tag == 'blockquote') {
      for (final child in e.children) {
        visit(child, indent + 16, true);
      }
    } else if (tag == 'img') {
      blocks.add(SourceBlock(e, indent: indent, quote: quote));
    } else if (['p', 'pre', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6'].contains(tag)) {
      if (e.text.trim().isNotEmpty) {
        blocks
            .add(SourceBlock(e, indent: indent, prefix: prefix, quote: quote));
      }
      for (final image in e.querySelectorAll('img')) {
        visit(image, indent, quote);
      }
    } else {
      for (final child in e.children) {
        visit(child, indent, quote);
      }
    }
  }

  for (final e in root.children) {
    visit(e, 0, false);
  }
  return blocks;
}

String _imageAsset(dom.Element e) {
  final src = e.attributes['src'] ?? '';
  if (src.contains('Ada_Lovelace.jpg')) {
    return '${sourceAssets}ada-lovelace.jpg';
  }
  if (src.contains('oOPaUD80jAN408-FB8cK1hK5')) {
    return '${sourceAssets}zulip-docs.webp';
  }
  throw StateError('Uncaptured source image: $src');
}

class SourceBlockView extends StatefulWidget {
  const SourceBlockView(
      {super.key,
      required this.block,
      this.regions,
      this.engine = ComparisonEngine.flow});
  final SourceBlock block;
  final ComparisonEngine engine;
  final FlowRegionProvider? regions;
  @override
  State<SourceBlockView> createState() => _SourceBlockViewState();
}

class _SourceBlockViewState extends State<SourceBlockView> {
  final controller = FlowLayoutController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    if (block.isImage) {
      return Image.asset(_imageAsset(block.element),
          key: const ValueKey('source-attachment'),
          fit: BoxFit.contain,
          semanticLabel:
              block.element.attributes['alt'] ?? 'Original message attachment');
    }
    final chatGpt = ChatGptContentStyle.active(context);
    final style = sourceStyle.copyWith(
      color: chatGpt ? const Color(0xffececec) : sourceStyle.color,
      height: chatGpt ? 1.75 : sourceStyle.height,
      fontSize: block.isHeading
          ? (chatGpt ? 20 : 22)
          : block.isCode
              ? 13
              : 16,
      fontFamily: block.isCode ? 'FlowBenchmarkCode' : 'FlowBenchmark',
      fontWeight: block.isHeading ? FontWeight.w600 : FontWeight.normal,
    );
    final children = block.isCode
        ? <Widget>[FlowText(block.element.text, id: 'code')]
        : _InlineSource(context, style)
            .parse(block.element, prefix: block.prefix);
    Widget buildParagraph() {
      if (widget.engine != ComparisonEngine.flow) {
        final runs = [
          for (final child in children)
            if (child is FlowText)
              PretextStyledRun(child.text, child.style)
            else
              throw UnsupportedError(
                  'This block needs a widget/decoration adapter')
        ];
        return PretextParagraph(
            key: ValueKey(widget.engine),
            engine: widget.engine,
            text: runs.map((r) => r.text).join(),
            style: style,
            styledRuns: runs,
            regions: widget.regions);
      }
      return DefaultTextStyle(
          style: style,
          child: FlowParagraph(
              controller: controller,
              regions: widget.regions,
              style: style,
              children: children));
    }

    Widget paragraph = buildParagraph();
    if (block.isCode) {
      paragraph = SourceCodeBlock(
          text: block.element.text, style: style, engine: widget.engine);
    }
    if (block.isCode && chatGpt) {
      paragraph = ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: ColoredBox(
              color: const Color(0xff171717),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                        child: Row(children: [
                          Text(
                              block.element
                                      .querySelector('code')
                                      ?.classes
                                      .where((c) => c.startsWith('language-'))
                                      .map((c) => c.substring(9))
                                      .firstOrNull ??
                                  'code',
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xffb4b4b4))),
                          const Spacer(),
                          TextButton.icon(
                              onPressed: () => Clipboard.setData(
                                  ClipboardData(text: block.element.text)),
                              icon: const Icon(Icons.copy_outlined, size: 14),
                              label: const Text('Copy code',
                                  style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xffb4b4b4))),
                        ])),
                    paragraph,
                  ])));
    }
    return DecoratedBox(
        decoration: BoxDecoration(
            border: block.quote
                ? Border(
                    left: BorderSide(
                        color: chatGpt
                            ? const Color(0xff424242)
                            : const Color(0xff586274),
                        width: 3))
                : null),
        child: Padding(
            padding: EdgeInsets.only(left: block.indent), child: paragraph));
  }
}

/// Explicit code lines are document structure, shared by all three engines.
/// This also avoids relying on a package's treatment of embedded hard breaks.
class SourceCodeBlock extends StatelessWidget {
  const SourceCodeBlock(
      {super.key,
      required this.text,
      required this.style,
      required this.engine});
  final String text;
  final TextStyle style;
  final ComparisonEngine engine;
  @override
  Widget build(BuildContext context) => ColoredBox(
      color: ChatGptContentStyle.active(context)
          ? const Color(0xff171717)
          : const Color(0xff11151b),
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(builder: (context, constraints) {
            final painter = TextPainter(
                textDirection: TextDirection.ltr,
                text: TextSpan(text: text, style: style))
              ..layout();
            final width = math.max(
                constraints.maxWidth, painter.width.ceilToDouble() + 1);
            painter.dispose();
            final metrics = TextPainter(
                textDirection: TextDirection.ltr,
                text: TextSpan(text: 'M', style: style))
              ..layout();
            final lineHeight = metrics.height;
            metrics.dispose();
            return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                    width: width,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final line in text.split('\n'))
                            if (line.isEmpty)
                              SizedBox(height: lineHeight)
                            else
                              ConstrainedBox(
                                  constraints:
                                      BoxConstraints(minHeight: lineHeight),
                                  child: _SourceCodeLine(
                                      text: line, style: style, engine: engine))
                        ])));
          })));
}

class _SourceCodeLine extends StatefulWidget {
  const _SourceCodeLine(
      {required this.text, required this.style, required this.engine});
  final String text;
  final TextStyle style;
  final ComparisonEngine engine;
  @override
  State<_SourceCodeLine> createState() => _SourceCodeLineState();
}

class _SourceCodeLineState extends State<_SourceCodeLine> {
  final controller = FlowLayoutController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.engine == ComparisonEngine.flow
      ? DefaultTextStyle(
          style: widget.style,
          child: FlowParagraph(
              controller: controller,
              style: widget.style,
              children: [FlowText(widget.text, id: 'code')]))
      : PretextParagraph(
          key: ValueKey(widget.engine),
          engine: widget.engine,
          text: widget.text,
          style: widget.style);
}

class _InlineSource {
  _InlineSource(this.context, this.base);
  final BuildContext context;
  final TextStyle base;
  var serial = 0;
  List<Widget> parse(dom.Element e, {String prefix = ''}) => [
        if (prefix.isNotEmpty) FlowText(prefix, id: 'list-marker'),
        ..._nodes(e.nodes, base),
      ];
  List<Widget> _nodes(List<dom.Node> nodes, TextStyle style) {
    final result = <Widget>[];
    for (final node in nodes) {
      final id = 'inline-${serial++}';
      if (node is dom.Text) {
        final text = node.data.replaceAll(RegExp(r'[ \t\n\r\f]+'), ' ');
        if (text.isNotEmpty) result.add(FlowText(text, id: id, style: style));
      } else if (node is dom.Element) {
        final tag = node.localName;
        if (['style', 'script', 'img'].contains(tag) ||
            node.classes.contains('mw-editsection')) {
          continue;
        }
        if (tag == 'br') {
          result.add(FlowText('\n', id: id));
          continue;
        }
        if (node.classes.contains('reference-chip')) {
          result.add(FlowBox(
              id: id,
              child: SourceReferenceChip(
                  title: node.attributes['data-title'] ?? node.text,
                  detail: node.attributes['data-detail'] ?? '',
                  label: node.text.replaceAll(' ↗', ''),
                  style: base)));
          continue;
        }
        if (node.classes.contains('inline-fraction')) {
          result.add(FlowBox(
              id: id,
              child: InlineFraction(
                  numerator: node.attributes['data-numerator']!,
                  denominator: node.attributes['data-denominator']!,
                  tail: node.attributes['data-tail'] ?? '',
                  style: style)));
          continue;
        }
        if (node.classes.contains('user-mention')) {
          // These are genuine mention nodes, with the original user's ID.
          result.add(FlowBox(
              id: id,
              child: Tooltip(
                  message: 'Zulip user ${node.attributes['data-user-id']}',
                  child: Container(
                      key: ValueKey(
                          'mention-${node.attributes['data-user-id']}'),
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                          color: const Color(0xff33485d),
                          borderRadius: BorderRadius.circular(3)),
                      child: Text(node.text,
                          style: base.copyWith(
                              fontSize: base.fontSize! * .95,
                              color: const Color(0xffadd2ff)))))));
          continue;
        }
        var next = style;
        if (['b', 'strong'].contains(tag) || node.classes.contains('bcp14')) {
          next = next.copyWith(fontWeight: FontWeight.bold);
        }
        if (['s', 'del'].contains(tag)) {
          next = next.copyWith(decoration: TextDecoration.lineThrough);
        }
        if (['i', 'em', 'cite'].contains(tag)) {
          next = next.copyWith(fontStyle: FontStyle.italic);
        }
        if (tag == 'sup') next = next.copyWith(fontSize: base.fontSize! * .75);
        if (tag == 'a') {
          next = next.copyWith(
              color: const Color(0xff8bbcff),
              decoration: TextDecoration.underline);
        }
        if (tag == 'code') {
          next = next.copyWith(
              fontFamily: 'FlowBenchmarkCode', fontSize: base.fontSize! * .88);
          result.add(FlowDecoration(
              id: '$id-decoration',
              padding: const EdgeInsets.symmetric(horizontal: 3),
              color: const Color(0xff303641),
              radius: 3,
              child: FlowSequence(children: _nodes(node.nodes, next))));
        } else {
          result.addAll(_nodes(node.nodes, next));
        }
      }
    }
    return result;
  }
}

class SourceInfobox extends StatelessWidget {
  const SourceInfobox(
      {super.key, required this.markup, this.engine = ComparisonEngine.flow});
  final String markup;
  final ComparisonEngine engine;
  @override
  Widget build(BuildContext context) {
    final box = html.parseFragment(markup);
    final title = box.querySelector('.infobox-above')!.text;
    final image = box.querySelector('img')!;
    return Container(
        key: const ValueKey('source-infobox'),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: const Color(0xff20252d),
            border: Border.all(color: const Color(0xff444d5b))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title,
              style: sourceStyle.copyWith(
                  fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Image.asset(_imageAsset(image),
              width: 250,
              height: 397,
              fit: BoxFit.contain,
              semanticLabel: title),
          const SizedBox(height: 8),
          for (final row in box
              .querySelectorAll('tr')
              .where((e) => e.querySelector('.infobox-label') != null))
            Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                          width: 80,
                          child: Text(row.querySelector('.infobox-label')!.text,
                              style: sourceStyle.copyWith(
                                  fontSize: 13, fontWeight: FontWeight.bold))),
                      Expanded(
                          child: _InfoboxCell(
                              element: row.querySelector('.infobox-data')!,
                              engine: engine)),
                    ])),
        ]));
  }
}

class _InfoboxCell extends StatelessWidget {
  const _InfoboxCell({required this.element, required this.engine});
  final dom.Element element;
  final ComparisonEngine engine;
  @override
  Widget build(BuildContext context) {
    final cleaned = element.clone(true);
    for (final e in cleaned.querySelectorAll('style,script')) {
      e.remove();
    }
    return SourceBlockView(block: SourceBlock(cleaned), engine: engine);
  }
}

/// An anchored source preview, rather than a modal interrupting the transcript.
class SourceReferenceChip extends StatelessWidget {
  const SourceReferenceChip(
      {super.key,
      required this.title,
      required this.detail,
      required this.label,
      this.style = sourceStyle,
      this.attachment = false});
  final String title;
  final String detail;
  final String label;
  final TextStyle style;
  final bool attachment;
  @override
  Widget build(BuildContext context) => MenuAnchor(
      style: const MenuStyle(
          backgroundColor: WidgetStatePropertyAll(Color(0xff303030))),
      menuChildren: [
        SizedBox(
            width: 280,
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xffececec))),
                      const SizedBox(height: 8),
                      SelectableText(detail,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: Color(0xffb4b4b4))),
                      if (detail.startsWith('https://'))
                        TextButton.icon(
                            onPressed: () =>
                                Clipboard.setData(ClipboardData(text: detail)),
                            icon: const Icon(Icons.copy_outlined, size: 14),
                            label: const Text('Copy link')),
                    ])))
      ],
      builder: (context, menu, child) => MouseRegion(
          onEnter: (_) {
            if (!attachment) menu.open();
          },
          child: Material(
              color: const Color(0xff303030),
              shape: attachment
                  ? RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xff424242)))
                  : const StadiumBorder(),
              child: InkWell(
                  borderRadius: BorderRadius.circular(attachment ? 16 : 20),
                  onTap: () => menu.isOpen ? menu.close() : menu.open(),
                  child: Padding(
                      padding: attachment
                          ? const EdgeInsets.all(12)
                          : const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 1),
                      child: attachment
                          ? Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                  width: 36,
                                  height: 40,
                                  decoration: BoxDecoration(
                                      color: const Color(0xffe67852),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.description_outlined,
                                      color: Colors.white, size: 22)),
                              const SizedBox(width: 10),
                              Flexible(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                    Text(label,
                                        overflow: TextOverflow.ellipsis,
                                        style: style.copyWith(
                                            fontSize: 14,
                                            height: 1.4,
                                            fontWeight: FontWeight.w600)),
                                    Text('Text document',
                                        style: style.copyWith(
                                            fontSize: 12,
                                            height: 1.5,
                                            color: const Color(0xffb4b4b4))),
                                  ])),
                            ])
                          : Text(label,
                              style: style.copyWith(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: const Color(0xffb4b4b4))))))));
}

/// A taller inline math widget tests baseline and line-height participation.
/// Explicit numerator/denominator data keeps the fixture independent of a math
/// parsing library. Its semantic label preserves the spoken expression.
class InlineFraction extends StatelessWidget {
  const InlineFraction(
      {super.key,
      required this.numerator,
      required this.denominator,
      required this.tail,
      required this.style});
  final String numerator;
  final String denominator;
  final String tail;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => Semantics(
      label: '$numerator divided by $denominator $tail',
      excludeSemantics: true,
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(numerator,
                      style: style.copyWith(fontSize: 12, height: 1.1)),
                  Container(
                      width: 32,
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: style.color),
                  Text(denominator,
                      style: style.copyWith(fontSize: 12, height: 1.1)),
                ]),
                Text(' $tail',
                    style: style.copyWith(fontStyle: FontStyle.italic)),
              ])));
}
