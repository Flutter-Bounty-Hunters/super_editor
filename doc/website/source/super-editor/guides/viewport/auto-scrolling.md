---
title: Auto-Scrolling
---
By default, when the user's caret approaches or moves past the top or bottom of the viewport—or
when dragging a selection toward the edge of the viewport—`SuperEditor` automatically scrolls
to keep the caret and selection visible.

## Controlling Scroll Position

When `SuperEditor` is not embedded inside an ancestor `Scrollable`, it creates and manages its
own scrollable viewport. You can pass your own `ScrollController` to observe or programmatically
adjust the scroll offset:

```dart
class _MyAppState extends State<MyApp> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SuperEditor(
      editor: _editor,
      scrollController: _scrollController,
    );
  }
}
```

When `SuperEditor` is placed inside an ancestor `Scrollable` (such as a `CustomScrollView`),
`scrollController` is ignored and `SuperEditor` auto-scrolls the ancestor scrollable instead.
See [Embed in a Scrollview](/super-editor/guides/viewport/embed-in-a-scrollview) for details.
