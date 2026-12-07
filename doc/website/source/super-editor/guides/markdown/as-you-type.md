---
title: As You Type
---
Not only can Super Editor import and export Markdown, but it can also recognize and
apply Markdown as the user types.

Markdown-as-you-type functionality is built directly into the `super_editor` package — no
additional package is required.

## Block Markdown (enabled by default)
When you create an editor with `createDefaultDocumentEditor()`, block-level Markdown
conversions are already included in `defaultEditorReactions`:

* Type `# ` (through `###### `) to convert a paragraph into a header.
* Type `> ` to convert a paragraph into a blockquote.
* Type `- ` or `* ` to convert a paragraph into an unordered list item.
* Type `1. ` to convert a paragraph into an ordered list item.
* Type `--- ` to convert a paragraph into a horizontal rule.

## Inline Markdown plugin
To also convert inline Markdown syntax as the user types, add `MarkdownInlineUpstreamSyntaxPlugin`.
This plugin monitors the position of the user's caret, looks upstream for inline Markdown
syntax, and converts the text into attributed styles.

Keep a reference to the plugin in your `State` and pass it to your `SuperEditor` widget:

```dart
class _MyEditorState extends State<MyEditor> {
  // ...
  final _markdownPlugin = MarkdownInlineUpstreamSyntaxPlugin();

  @override
  Widget build(BuildContext context) {
    return SuperEditor(
      editor: _editor,
      plugins: {
        _markdownPlugin,
      },
    );
  }
}
```

## Verify the results
Run your editor experience and try out the automatic conversions:

* Type `# ` to convert your paragraph to a Header 1.
* Type `> ` to convert your paragraph to a blockquote.
* Type `This is *italic*` to italicize "italic".
* Type `This is **bold**` to bold "bold".
* Type `This is ~strikethrough~` to strike through "strikethrough".
* Type `This is a [link](https://flutterbountyhunters.com)` to linkify "link".