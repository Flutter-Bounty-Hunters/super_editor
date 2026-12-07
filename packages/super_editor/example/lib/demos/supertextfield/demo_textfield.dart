import "package:material_ui/material_ui.dart" hide SelectableText;
import "package:super_editor/super_editor.dart";
import "package:super_editor_example/demos/supertextfield/_emojis_demo.dart";
import "package:super_editor_example/demos/supertextfield/_expanding_multi_line_demo.dart";
import "package:super_editor_example/demos/supertextfield/_interactive_demo.dart";
import "package:super_editor_example/demos/supertextfield/_single_line_demo.dart";
import "package:super_editor_example/demos/supertextfield/_static_multi_line_demo.dart";
import "package:super_editor_example/demos/supertextfield/_textfield_demo_screen.dart";
import "package:super_editor_example/demos/supertextfield/textfield_inside_single_child_scroll_view_demo.dart";
import "package:super_editor_example/demos/supertextfield/textfield_inside_slivers_demo.dart";

// TODO: demos:
//   - Single line: typing more than can fit on a single line
//       - auto-scrolls to right while typing
//       - auto-scrolls left when jumping to beginning of line
//       - auto-scrolls left/right when moving characters at boundary
//       - auto-scrolls left/right when moving by word
//   - Multi-line
//       -
//   - Widget going from single-line to multi-line, gracefully handling shift

/// Demo of a variety of [SuperTextField]
class TextFieldDemo extends StatefulWidget {
  const TextFieldDemo({super.key});

  @override
  State<TextFieldDemo> createState() => _TextFieldDemoState();
}

class _TextFieldDemoState extends State<TextFieldDemo> {
  late WidgetBuilder _demoBuilder;

  @override
  void initState() {
    super.initState();

    _demoBuilder = (_) => const InteractiveTextFieldDemo();
  }

  @override
  Widget build(BuildContext context) {
    return TextFieldDemoScreen(
      menuItems: [
        DemoMenuItem(
          label: "Interactive demo",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const InteractiveTextFieldDemo();
            });
          },
        ),
        DemoMenuItem(
          label: "Single-line demo",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const SingleLineTextFieldDemo();
            });
          },
        ),
        DemoMenuItem(
          label: "Static multi-line demo",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const StaticMultiLineTextFieldDemo();
            });
          },
        ),
        DemoMenuItem(
          label: "Expanding multi-line demo",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const ExpandingMultiLineTextFieldDemo();
            });
          },
        ),
        DemoMenuItem(
          label: "Backspace emojis",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const EmojisTextFieldDemo(
                    key: ValueKey("backspace"),
                    direction: TextAffinity.upstream,
                  );
            });
          },
        ),
        DemoMenuItem(
          label: "Delete emojis",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const EmojisTextFieldDemo(
                    key: ValueKey("delete"),
                    direction: TextAffinity.downstream,
                  );
            });
          },
        ),
        DemoMenuItem(
          label: "TextField inside slivers",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const TextFieldInsideSliversDemo();
            });
          },
        ),
        DemoMenuItem(
          label: "TextField inside SingleChildScrollView",
          onPressed: () {
            setState(() {
              _demoBuilder = (_) => const TextFieldInsideSingleChildScrollViewDemo();
            });
          },
        ),
      ],
      child: _demoBuilder(context),
    );
  }
}
