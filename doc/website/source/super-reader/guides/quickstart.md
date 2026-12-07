---
title: Super Reader Quickstart
contentRenderers: ["jinja", "markdown"]
---
Super Reader comes with sane defaults to help you get started with a reading experience quickly. These defaults include support for images, list items, blockquotes, and horizontal rules, as well as selection gestures and various keyboard shortcuts.

Drop in the default reader and start viewing documents.

## Add `super_editor` to your project

To use `SuperReader`, add a dependency in your `pubspec.yaml`.

```yaml
dependencies:
  super_editor: {{ package.dev_version }}
```

## Display a reader

A `SuperReader` displays a `Document` through an `Editor`. Users cannot edit the document directly through `SuperReader`, but passing an `Editor` lets your app update the document programmatically (for example, streaming AI output or syncing remote changes) and observe or update selection through the `DocumentComposer`.

Initialize the `MutableDocument`, `MutableDocumentComposer`, and `Editor` in your `State`, and dispose of them when done.

```dart
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final MutableDocument _document;
  late final MutableDocumentComposer _composer;
  late final Editor _editor;

  @override
  void initState() {
    super.initState();
    _document = MutableDocument.empty();
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
    );
  }

  @override
  void dispose() {
    _editor.dispose();
    _composer.dispose();
    _document.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SuperReader(
      editor: _editor,
    );
  }
}
```

To observe selection changes in the reader, listen to `_composer.selectionNotifier`.
