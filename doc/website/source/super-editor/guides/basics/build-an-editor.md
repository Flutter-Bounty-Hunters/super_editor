---
title: Build an Editor
---
In Super Editor, a document is typically represented by an instance of `MutableDocument`. The
easiest way to assemble a `MutableDocument` is by [de-serializing Markdown](/super-editor/guides/markdown/import), or by
[de-serializing Quill Deltas](/super-editor/guides/quill/import). However, there are situations where you might 
need to construct a `MutableDocument` directly. This guide shows you how.

## What is a Document?
In Super Editor, a `Document` is a series of nodes - specifically `DocumentNode`s. Different types of
`DocumentNode`s are available for different types of content, such as `ParagraphNode` and `ImageNode`.

Assembling a `Document` means assembling a list of desired `DocumentNode`s.

## Construct a `MutableDocument` with Content
The `MutableDocument` constructor accepts a list of `DocumentNode`s as initial content.

```dart
final document = MutableDocument(
  nodes: [
    ParagraphNode(
      id: "node1",
      text: AttributedText("Hello, world!"),
    ),
  ],
);
```

## Alter an existing `MutableDocument`
A `MutableDocument` can be altered after construction.

You can insert nodes.

```dart
document.insertNodeAt(
  1,
  ParagraphNode(
    id: Editor.createNodeId(),
    text: AttributedText("New paragraph"),
  ),
);
```

`Editor.createNodeId()` is a convenience method that generates a random UUID string for the node.

You can move nodes.

```dart
document.moveNode(nodeId: "node1", targetIndex: 1);
```

You can remove nodes.

```dart
document.deleteNodeAt(0);
```

In general you shouldn't directly alter a `MutableDocument` because the intention of a 
`MutableDocument` is to power an `Editor`. Once you give a `MutableDocument` to an `Editor`,
it's important that you only alter the document through `EditRequest`s to the `Editor`.
