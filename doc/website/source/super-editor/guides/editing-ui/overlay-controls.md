---
title: Overlay Controls
---
The `SuperEditor` widget includes a number of viewport "overlay builders", which construct
editor controls that sit on top of the viewport. These controls include, for example, the
caret (on desktop), drag handles (on mobile), magnifier (on mobile), and a popover toolbar.

`SuperEditor` includes a default collection of overlay builders (`defaultSuperEditorDocumentOverlayBuilders`).
If you want a different collection of overlay builders, or if you'd like to adjust the configuration
of those builders, you can provide your own list of overlay builders to `documentOverlayBuilders`.

## Caret Color and Shape
By default, the caret is rendered with a `DefaultCaretOverlayBuilder`. This builder can be
replaced for a completely custom caret. It can also be configured via `caretStyle` to change
the standard caret color, width, and border radius.

To change the default configuration, copy the default list of overlay builders and
adjust the `CaretStyle` given to `DefaultCaretOverlayBuilder`:

```dart
SuperEditor(
  editor: _editor,
  documentOverlayBuilders: [
    // Include the other standard overlay builders.
    const SuperEditorIosToolbarFocalPointDocumentLayerBuilder(),
    const SuperEditorIosHandlesDocumentLayerBuilder(),
    const SuperEditorAndroidToolbarFocalPointDocumentLayerBuilder(),
    const SuperEditorAndroidHandlesDocumentLayerBuilder(),

    // Make the caret thicker, rounder, and red.
    DefaultCaretOverlayBuilder(
      caretStyle: CaretStyle(
        color: Colors.red,
        width: 4,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  ],
  // ...
);
```
