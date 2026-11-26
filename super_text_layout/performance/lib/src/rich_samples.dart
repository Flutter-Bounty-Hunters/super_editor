import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../fixtures/rich_samples/catalog.dart';
import '../fixtures/rich_samples/chatgpt_conversation.dart';
import '../fixtures/rich_samples/floating_document.dart';
import '../fixtures/rich_samples/widgets.dart';
import 'pretext/fixtures.dart';

void runRichSamples() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xff58cfa3),
        fontFamily: 'DashboardSans'),
    home: const RichSamplesScreen()));

class RichSamplesScreen extends StatefulWidget {
  const RichSamplesScreen({super.key});
  @override
  State<RichSamplesScreen> createState() => _RichSamplesScreenState();
}

class _RichSamplesScreenState extends State<RichSamplesScreen> {
  final catalog = RichSample.load();
  final scrollController = ScrollController();
  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  // Keep the original shared preview URL working after the scenario rewrite.
  String? selected =
      Uri.base.queryParameters['sample'] == 'chatgpt-museum-label'
          ? 'chatgpt-docs-review'
          : Uri.base.queryParameters['sample'];
  ComparisonEngine engine = ComparisonEngine.flow;
  double width = 820;
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor:
          selected == 'chatgpt-docs-review' ? const Color(0xff212121) : null,
      appBar: AppBar(title: const Text('Real-world layout samples')),
      body: FutureBuilder<List<RichSample>>(
          future: catalog,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: SelectableText('${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final samples = snapshot.data!;
            final sample = samples.firstWhere((s) => s.id == selected,
                orElse: () => samples.first);
            return Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(spacing: 20, runSpacing: 6, children: [
                          SizedBox(
                              width: (MediaQuery.sizeOf(context).width - 48)
                                  .clamp(0.0, 440.0)
                                  .toDouble(),
                              child: DropdownButton<String>(
                                  isExpanded: true,
                                  key: const ValueKey('rich-sample-picker'),
                                  value: sample.id,
                                  items: [
                                    for (final s in samples)
                                      DropdownMenuItem(
                                          value: s.id, child: Text(s.title))
                                  ],
                                  onChanged: (v) =>
                                      setState(() => selected = v))),
                          DropdownButton<ComparisonEngine>(
                              key: const ValueKey('rich-engine-picker'),
                              value: engine,
                              items: [
                                for (final e in [
                                  ComparisonEngine.flow,
                                  ComparisonEngine.flutterPretextCold,
                                  ComparisonEngine.pretextFlutterCold
                                ])
                                  DropdownMenuItem(
                                      value: e,
                                      child: Text(e.label
                                          .replaceAll(' · cold widths', '')))
                              ],
                              onChanged: (v) => setState(() => engine = v!)),
                        ]),
                        Text(sample.description),
                        const SizedBox(height: 8),
                        Text(sample.features.join(' · '),
                            style: const TextStyle(
                                color: Color(0xff80c8af), fontSize: 12)),
                        Row(children: [
                          Text('Width ${width.round()}'),
                          Expanded(
                              child: Slider(
                                  key: const ValueKey('rich-width'),
                                  value: width,
                                  min: 240,
                                  max: 1000,
                                  onChanged: (v) => setState(() => width = v))),
                          IconButton(
                              tooltip: 'Source and rendering details',
                              icon: const Icon(Icons.info_outline),
                              onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                          title: Text(sample.title),
                                          content: SizedBox(
                                              width: 560,
                                              child: SingleChildScrollView(
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                    Text(sample.sourceCase),
                                                    if (engine !=
                                                            ComparisonEngine
                                                                .flow &&
                                                        sample
                                                            .hasPretextAdapter)
                                                      const Padding(
                                                          padding:
                                                              EdgeInsets.only(
                                                                  top: 12),
                                                          child: Text(
                                                              'The selected Pretext package chooses line breaks. This app measures mixed-style segments into its prepared width data and paints matching styled text. Shared Flutter widgets provide block framing and images. Code blocks keep their original explicit source lines.')),
                                                    const SizedBox(height: 12),
                                                    SelectableText(
                                                        sample.source),
                                                    const SizedBox(height: 16),
                                                    for (final note in sample
                                                        .adaptations)
                                                      Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  bottom: 8),
                                                          child:
                                                              Text('• $note')),
                                                  ]))),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Clipboard.setData(
                                                        ClipboardData(
                                                            text:
                                                                sample.source)),
                                                child: const Text(
                                                    'Copy source link')),
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(context),
                                                child: const Text('Close'))
                                          ]))),
                        ]),
                      ])),
              Expanded(
                  child: LayoutBuilder(
                      builder: (context, constraints) => ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context)
                              .copyWith(scrollbars: false),
                          child: Scrollbar(
                              controller: scrollController,
                              thumbVisibility: true,
                              child: SingleChildScrollView(
                                  key: const ValueKey('rich-content-scroll'),
                                  controller: scrollController,
                                  child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                              minWidth: constraints.maxWidth),
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      24, 0, 24, 24),
                                              child: Align(
                                                  alignment:
                                                      Alignment.topCenter,
                                                  child: SizedBox(
                                                      width: width,
                                                      child: RichSampleBody(key: ValueKey(sample.id), sample: sample, engine: engine))))))))))),
            ]);
          }));
}

class RichSampleBody extends StatelessWidget {
  const RichSampleBody(
      {super.key, required this.sample, this.engine = ComparisonEngine.flow});
  final RichSample sample;
  final ComparisonEngine engine;
  @override
  Widget build(BuildContext context) {
    if (engine != ComparisonEngine.flow && !sample.hasPretextAdapter) {
      return Padding(
          key: const ValueKey('rich-unsupported'),
          padding: const EdgeInsets.all(20),
          child: Text(
              '${engine.label.replaceAll(' · cold widths', '')} can display the ordinary text in this example, but this gallery still lacks an adapter for its ${sample.kind == 'chatgpt' ? 'inline reference widgets' : sample.id == 'zulip-docs-thread' ? 'inline mention widget' : 'padded inline code decorations'}. Select Flow to view the complete example. No elements have been removed or replaced.'));
    }
    if (sample.kind == 'chatgpt') {
      return ChatGptConversation(sample: sample);
    }
    if (sample.kind == 'document') {
      final blocks = sourceBlocks(sample.data['html'] as String);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (sample.data['heading'] != null) ...[
          Text(sample.data['heading'] as String,
              style: sourceStyle.copyWith(fontSize: 30)),
          const SizedBox(height: 20),
        ],
        if (sample.data['infobox'] != null)
          FloatingSourceDocument(
              infobox: sample.data['infobox'] as String,
              blocks: blocks,
              engine: engine)
        else
          for (final block in blocks)
            Padding(
                padding: EdgeInsets.only(bottom: block.bottomGap),
                child: SourceBlockView(block: block, engine: engine)),
      ]);
    }
    final messages = sample.messages;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final message in messages)
        Container(
            key: ValueKey(message['id'] ?? messages.indexOf(message)),
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: const Color(0xff20252e),
                border: Border.all(color: const Color(0xff353e4b)),
                borderRadius: BorderRadius.circular(8)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 12, children: [
                Text(message['author'] as String,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xff8dd6bc))),
                if (message['timestamp'] != null)
                  Text(message['timestamp'] as String,
                      style: const TextStyle(
                          color: Color(0xff9ca7b7), fontSize: 12)),
              ]),
              const SizedBox(height: 12),
              for (final block in sourceBlocks(
                  (message['html'] ?? message['markdown']) as String,
                  markdown: message['markdown'] != null))
                Padding(
                    padding: EdgeInsets.only(bottom: block.bottomGap),
                    child: SourceBlockView(block: block, engine: engine)),
            ])),
    ]);
  }
}
