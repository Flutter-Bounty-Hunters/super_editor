---
title: Import Quill Delta Documents
---
Super Editor supports parsing of [Quill Delta documents](https://quilljs.com/docs/delta/) into Super Editor documents.

Quill Delta parsing is built directly into the `super_editor` package — no additional package
is required.

A Quill Delta document is a JSON object, which contains a list of `ops`. You can parse
a full document, or you can parse just a list of `ops`. Global functions are provided
for both cases.

Parse a complete Quill Delta document with `parseQuillDeltaDocument()`:

```dart
import 'package:super_editor/super_editor.dart';

final quillDocument = getMyQuillDocument();

final superEditorDocument = parseQuillDeltaDocument(quillDocument);
```

Parse a list of Quill Delta operations with `parseQuillDeltaOps()`:

```dart
final quillOps = getMyQuillOps();

final superEditorDocument = parseQuillDeltaOps(quillOps);
```

Both parsing methods produce a `MutableDocument`, which you can then use within
a logical `Editor`, and then within a visual `SuperEditor` widget.

## Custom Parsing
Super Editor supports multiple customizations for Quill Delta document parsing.

### Custom Blocks, Attributes, and Embeds
It's common among Quill-based editors to use custom inline attributes, custom
inline embeds, and custom block formats. Super Editor supports custom
parsing behaviors within each of the global parsing methods.

Add support for your custom blocks, attributes, and embeds by passing those
formats to the parser methods:

```dart
final superEditorDocument = parseQuillDeltaDocument(
  quillDocument,
  blockFormats: [
    const MyCalloutBlockFormat(),
    ...defaultBlockFormats,
  ],
  inlineFormats: [
    const MyUserTagFormat(),
    ...defaultInlineFormats,
  ],
  inlineEmbedFormats: [
    const MyMathFormulaFormat(),
  ],
);
```

#### Custom Blocks
A "block" is a standalone unit within a document, e.g., a paragraph, image, callout, etc.

To parse a custom block format, implement `BlockDeltaFormat` (importing `Operation` from
`package:dart_quill_delta/dart_quill_delta.dart`).

The following hypothetical example implements a callout block format:

```dart
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:super_editor/super_editor.dart';

class CalloutBlockFormat implements BlockDeltaFormat {
  const CalloutBlockFormat();

  @override
  List<EditRequest>? applyTo(Operation operation, Editor editor) {
    // Pull out the data based on your custom callout Delta format.
    if (!operation.hasAttribute('callout')) {
      return null;
    }
    final calloutType = operation.attributes?['callout'];
    if (calloutType is! String) {
      return null;
    }

    // This example assumes your editor handles a custom `ConvertToCalloutRequest`.
    return [
      ConvertToCalloutRequest(
        nodeId: editor.composer.selection!.extent.nodeId,
        calloutType: calloutType,
      ),
    ];
  }
}
```

For block-level embeds (such as custom media embeds), you can also subclass
`StandardEmbedBlockDeltaFormat` and pass it via `embedBlockFormats`.

#### Custom Inline Attributes
Inline attributes are metadata that applies to spans of text. Typically this metadata represents styles,
such as bold, italic, and underline. These attributes can also mix styling with logical information,
such as for links.

To parse a custom inline attribute, implement `InlineDeltaFormat`.

The following example implements a hypothetical user tag inline style:

```dart
class UserTagFormat implements InlineDeltaFormat {
  const UserTagFormat();

  @override
  Attribution? from(Operation operation) {
    // Pull out the data based on your custom user tag Delta attribute format.
    if (!operation.hasAttribute('tag')) {
      return null;
    }
    final tag = operation.attributes?['tag'];
    if (tag is! Map<String, dynamic>) {
      return null;
    }

    final userId = tag['userId'];
    final userName = tag['userName'];
    if (userId is! String || userName is! String) {
      return null;
    }

    // Return a custom `Attribution` to apply to this span of text.
    return UserTagAttribution(
      id: userId,
      name: userName,
    );
  }
}
```

#### Custom Inline Embeds
Inline embeds are pieces of non-text content that are placed within lines of text, for example,
a math formula or a tiny bitmap image.

To parse a custom inline embed, implement `InlineEmbedFormat`.

The following hypothetical example parses an inline bitmap image:

```dart
class InlineImageFormat implements InlineEmbedFormat {
  const InlineImageFormat();

  @override
  bool insert(Editor editor, DocumentComposer composer, Map<String, dynamic> embed) {
    // Pull out the data based on your custom Delta inline image format.
    final url = embed['image'];
    if (url is! String) {
      return false;
    }

    // Execute whatever `EditRequest`s your editor uses for this inline embed.
    return true;
  }
}
```

### Custom Editor
When Super Editor parses a Quill document, it internally creates an `Editor`, `MutableDocument`,
and `MutableDocumentComposer`, which are then used to run every content insertion listed in the Quill
document.

Apps with custom formats might need to take unusual actions to insert those blocks, attributes, and
inline embeds through an `Editor` and into the `MutableDocument`. For this reason, the global
parsers allow you to pass your own `Editor`, with custom request handlers and editables. The
`customEditor`'s document must be empty (a single empty `ParagraphNode`).

```dart
final superEditorDocument = MutableDocument.empty();
final editor = Editor(
  editables: {
    Editor.documentKey: superEditorDocument,
    Editor.composerKey: MutableDocumentComposer(),
  },
  requestHandlers: [
    ...defaultRequestHandlers,
    // Add your custom request handlers here.
  ],
);

final quillDocument = getQuillDocument();

// Parse the `quillDocument` into the given `customEditor`, which will use
// the request handlers that you chose to register with your `editor`.
parseQuillDeltaDocument(
  quillDocument,
  customEditor: editor,
);
```