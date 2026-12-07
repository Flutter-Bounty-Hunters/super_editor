---
title: Export Super Editor to Quill Deltas
---
Super Editor supports exporting its document to the Quill Delta format. The process
of going from a Super Editor document to Quill Deltas is known as "serializing" your
Super Editor document.

Quill Delta serialization is built directly into the `super_editor` package — no additional
package is required. `super_editor` provides a `QuillDelta` extension method on `MutableDocument`
to serialize the document to Quill Deltas.

To serialize your document to Quill Deltas, call `toQuillDeltas()` on your document:

```dart
import 'package:super_editor/super_editor.dart';

final MutableDocument mySuperEditorDocument = getMySuperEditorDocument();

final quillDocument = mySuperEditorDocument.toQuillDeltas();
```

## Custom Blocks, Attributes, and Inline Embeds
It's common among Quill use-cases to extend the Quill Delta format to include new types of
blocks, attributes, and inline embeds. Super Editor allows you to provide your own
serializers.

Pass your custom serializers to the `toQuillDeltas()` method:

```dart
final quillDocument = mySuperEditorDocument.toQuillDeltas(
  serializers: [
    const MyMathFormulaSerializer(),
    const MyUserTagSerializer(),
    ...defaultDeltaSerializers,
  ],
);
```

### Custom Block Serializers
To serialize a Super Editor `DocumentNode` into a Quill Delta block, implement
`DeltaSerializer` (importing `Delta` and `Operation` from `package:dart_quill_delta/dart_quill_delta.dart`).

The following hypothetical example implements a Quill serializer for a callout block:

```dart
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:super_editor/super_editor.dart';

class CalloutBlockSerializer implements DeltaSerializer {
  const CalloutBlockSerializer();

  @override
  bool serialize(DocumentNode node, Delta deltas) {
    if (node is! CalloutNode) {
      return false;
    }

    deltas.operations.add(
      Operation.insert({
        'callout': node.calloutType,
      }),
    );

    return true;
  }
}
```

### Custom Inline Serializers
Serializing text includes both the serialization of a block (the paragraph), as well as any number of
inline attributes (e.g., bold, italic, links). Therefore, there are no standalone inline serializers.
Instead, to serialize custom inline attributes, you should extend the existing text serializer.

The following hypothetical example extends `TextBlockDeltaSerializer` and adds support for a user tag:

```dart
class MyAppParagraphSerializer extends TextBlockDeltaSerializer {
  const MyAppParagraphSerializer({
    super.inlineEmbedDeltaSerializers = const [],
  });

  @override
  @protected
  Map<String, dynamic> getInlineAttributesFor(Set<Attribution> superEditorAttributions) {
    // Collect any standard Quill Delta attributes that exist in the current
    // span of text.
    final inlineAttributes = super.getInlineAttributesFor(superEditorAttributions);

    // This hypothetical example assumes that your editor has the concept
    // of a `UserTagAttribution`.
    final userTag = superEditorAttributions.whereType<UserTagAttribution>().firstOrNull;
    if (userTag != null) {
      // This inline span includes a user tag. Configure the Quill Delta attributes
      // based on our custom specifications.
      inlineAttributes['tag'] = {
        'userId': userTag.id,
        'userName': userTag.name,
      };
    }

    return inlineAttributes;
  }
}
```

### Custom Inline Embeds
To serialize inline placeholders or attributed inline embeds within text blocks, implement
`InlineEmbedDeltaSerializer` and pass your serializers via `inlineEmbedDeltaSerializers` on
`ParagraphDeltaSerializer`, `ListItemDeltaSerializer`, `TaskDeltaSerializer`, or your own
`TextBlockDeltaSerializer` subclass:

```dart
final quillDocument = mySuperEditorDocument.toQuillDeltas(
  serializers: [
    const ParagraphDeltaSerializer(
      inlineEmbedDeltaSerializers: [
        MyInlineEmbedSerializer(),
      ],
    ),
    ...defaultDeltaSerializers,
  ],
);
```