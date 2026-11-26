import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'catalog.dart';
import 'widgets.dart';

/// A read-only desktop conversation. Attachments belong to a user turn, outside
/// its text bubble; assistant body content remains in the flow layout system.
class ChatGptConversation extends StatelessWidget {
  const ChatGptConversation({super.key, required this.sample});
  final RichSample sample;

  @override
  Widget build(BuildContext context) => ChatGptContentStyle(
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final message in sample.messages) _Message(message: message),
          ])));
}

class _Message extends StatelessWidget {
  const _Message({required this.message});
  final Map<String, dynamic> message;

  @override
  Widget build(BuildContext context) {
    final user = message['author'] == 'user';
    final blocks = sourceBlocks(message['html'] as String);
    final images = blocks.where((b) => b.isImage).toList();
    final attachments = user
        ? blocks
            .expand((b) => b.element.querySelectorAll('.file-attachment'))
            .toList()
        : null;
    final body = user
        ? blocks
            .where((b) =>
                !b.isImage &&
                b.element.querySelector('.file-attachment') == null)
            .toList()
        : blocks;

    Widget content({required bool bubble}) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < body.length; i++)
            Padding(
                padding: EdgeInsets.only(
                    top: !bubble && body[i].isHeading && i > 0 ? 12 : 0,
                    bottom: body[i].element.classes.contains('artwork-credit')
                        ? 0
                        : i == body.length - 1
                            ? 0
                            : body[i].prefix.isNotEmpty
                                ? 8
                                : 16),
                child: SourceBlockView(block: body[i])),
        ]);

    return Padding(
        key: ValueKey(message['id']),
        padding: EdgeInsets.only(bottom: user ? 40 : 48),
        child: LayoutBuilder(builder: (context, constraints) {
          if (user) {
            final maxBubbleWidth = constraints.maxWidth * .7;
            return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final image in images)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(
                                key: ValueKey('image-${message['id']}'),
                                width: maxBubbleWidth.clamp(0.0, 400.0),
                                child: AspectRatio(
                                    aspectRatio: (double.tryParse(image.element
                                                    .attributes['width'] ??
                                                '') ??
                                            250) /
                                        (double.tryParse(image.element
                                                    .attributes['height'] ??
                                                '') ??
                                            397),
                                    child: SourceBlockView(block: image))))),
                  for (final attachment in attachments!)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ConstrainedBox(
                            key: ValueKey('file-${message['id']}'),
                            constraints: BoxConstraints(
                                maxWidth: constraints.maxWidth.clamp(0, 300)),
                            child: SourceReferenceChip(
                                title: attachment.attributes['data-title'] ??
                                    attachment.text,
                                detail:
                                    attachment.attributes['data-detail'] ?? '',
                                label: attachment.text,
                                attachment: true))),
                  Container(
                      key: ValueKey('bubble-${message['id']}'),
                      constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                          color: const Color(0xff303030),
                          borderRadius: BorderRadius.circular(24)),
                      child: content(bubble: true)),
                ]);
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                content(bubble: false),
                const SizedBox(height: 12),
                _ResponseActions(
                    text: blocks.map((b) => b.element.text).join('\n\n')),
              ]);
        }));
  }
}

class _ResponseActions extends StatefulWidget {
  const _ResponseActions({required this.text});
  final String text;
  @override
  State<_ResponseActions> createState() => _ResponseActionsState();
}

class _ResponseActionsState extends State<_ResponseActions> {
  bool copied = false;
  bool? positive;
  @override
  Widget build(BuildContext context) {
    Widget action(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
            tooltip: tooltip,
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            iconSize: 18,
            color: const Color(0xffb4b4b4),
            onPressed: onPressed,
            icon: Icon(icon));
    return Wrap(spacing: 2, children: [
      action(copied ? 'Copied' : 'Copy response',
          copied ? Icons.check : Icons.copy_outlined, () async {
        await Clipboard.setData(ClipboardData(text: widget.text));
        if (mounted) setState(() => copied = true);
      }),
      action(
          'Good response',
          positive == true ? Icons.thumb_up_alt : Icons.thumb_up_outlined,
          () => setState(() => positive = positive == true ? null : true)),
      action(
          'Bad response',
          positive == false ? Icons.thumb_down_alt : Icons.thumb_down_outlined,
          () => setState(() => positive = positive == false ? null : false)),
      // This is a saved transcript: generation, voice and network actions are
      // intentionally unavailable rather than pretending to call ChatGPT.
      action('Read aloud unavailable in this saved example',
          Icons.volume_up_outlined, null),
      action(
          'Share response',
          Icons.ios_share_outlined,
          () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                      title: const Text('Share response'),
                      content: const Text(
                          'Copy this response to share it. This example has no public conversation link.'),
                      actions: [
                        TextButton(
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: widget.text));
                              Navigator.pop(context);
                            },
                            child: const Text('Copy response'))
                      ]))),
      action(
          'Regenerate unavailable in this saved example', Icons.refresh, null),
    ]);
  }
}
