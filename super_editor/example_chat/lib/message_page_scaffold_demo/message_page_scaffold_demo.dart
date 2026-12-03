import "package:example_chat/message_page_scaffold_demo/demo_chaos_monkey_message_page.dart";
import "package:example_chat/message_page_scaffold_demo/demo_super_editor_message_page.dart";
import "package:example_chat/message_page_scaffold_demo/demo_textfield_message_page.dart";
import "package:material_ui/material_ui.dart";

class MessagePageScaffoldDemo extends StatefulWidget {
  const MessagePageScaffoldDemo({super.key});

  @override
  State<MessagePageScaffoldDemo> createState() => _MessagePageScaffoldDemoState();
}

class _MessagePageScaffoldDemoState extends State<MessagePageScaffoldDemo> {
  _Demo _demo = _Demo.superEditor;

  void _showChaosMonkeyDemo() {
    setState(() {
      _demo = _Demo.chaosMonkey;
    });
  }

  void _showTextFieldDemo() {
    setState(() {
      _demo = _Demo.textfield;
    });
  }

  void _showSuperEditorDemo() {
    setState(() {
      _demo = _Demo.superEditor;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red,
        elevation: 0,
        actions: [
          IconButton(onPressed: _showChaosMonkeyDemo, icon: const Icon(Icons.pets)),
          IconButton(onPressed: _showTextFieldDemo, icon: const Icon(Icons.format_line_spacing)),
          IconButton(onPressed: _showSuperEditorDemo, icon: const Icon(Icons.edit)),
        ],
      ),
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth / constraints.maxHeight <= 1) {
            // Show phone experience.
            return _buildDemo();
          }

          // Show the tablet experience.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 64,
              ),
              Container(
                width: 1,
                color: Colors.black.withValues(alpha: 0.1),
              ),
              const Spacer(),
              Container(
                width: 1,
                color: Colors.black.withValues(alpha: 0.1),
              ),
              SizedBox(
                width: 450,
                child: _buildDemo(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDemo() {
    return switch (_demo) {
      _Demo.chaosMonkey => const ChaosMonkeyMessagePageDemo(),
      _Demo.textfield => const TextFieldMessagePageDemo(),
      _Demo.superEditor => const SuperEditorMessagePageDemo(),
    };
  }
}

enum _Demo {
  chaosMonkey,
  textfield,
  superEditor;
}
