---
title: Add a Popover Toolbar
---
To display a Popover Toolbar, it is recommended to use an `OverlayPortal`. To do that, start by wrapping `SuperEditor` with an `OverlayPortal` and giving it a toolbar builder:

```dart
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  /// Controls the visibility of the toolbar.
  final _popoverToolbarController = OverlayPortalController();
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
    return OverlayPortal(
      controller: _popoverToolbarController,
      overlayChildBuilder: _buildPopoverToolbar,
      child: SuperEditor(
        editor: _editor,
      ),
    );
  }

  Widget _buildPopoverToolbar(BuildContext context) {
    return const SizedBox();
  }
}
```

## Showing the toolbar

Usually, a Popover Toolbar is displayed when the user selects some content. To do that, listen for selection changes to show or hide the toolbar:

```dart
class MyAppState extends State<MyApp> {
  // ...
  late final MutableDocument _document;
  late final MutableDocumentComposer _composer;
  late final Editor _editor;
  // ...

  @override
  void initState() {
    super.initState();
    _document = MutableDocument.empty();

    _composer = MutableDocumentComposer();
    _composer.selectionNotifier.addListener(_hideOrShowToolbar);

    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
    );
  }

  @override
  void dispose() {
    _composer.selectionNotifier.removeListener(_hideOrShowToolbar);
    _editor.dispose();
    _composer.dispose();
    _document.dispose();
    super.dispose();
  }

  void _hideOrShowToolbar() {
    final selection = _composer.selection;
    if (selection == null) {
      // Nothing is selected. We don't want to show a toolbar in this case.
      _popoverToolbarController.hide();
      return;
    }

    if (selection.isCollapsed) {
      // We only want to show the toolbar when a span of text
      // is selected. Therefore, we ignore collapsed selections.
      _popoverToolbarController.hide();
      return;
    }

    // We have an expanded selection. Show the toolbar.
    _popoverToolbarController.show();
  }

  // ...
}
```

## Aligning the toolbar with the content

By default, no alignment is enforced on the toolbar. To align it with the content and make it follow the content, it is recommended to use the `follow_the_leader` package (along with `overlord` for built-in popover aligners such as `CupertinoPopoverToolbarAligner`).

Start by adding `follow_the_leader` and `overlord` to your dependencies in `pubspec.yaml`:

```yaml
dependencies:
  follow_the_leader: any
  overlord: any
```

Import them in your file:

```dart
import 'package:follow_the_leader/follow_the_leader.dart';
import 'package:overlord/follow_the_leader.dart';
```

Wrap `SuperEditor` with a `KeyedSubtree` widget to delimit the viewport area and assign a `GlobalKey` to it. This is used to prevent the toolbar from going off-screen.

```dart
class MyAppState extends State<MyApp> {
  // ...
  final GlobalKey _viewportKey = GlobalKey();
  // ...

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      // ...
      child: KeyedSubtree(
        key: _viewportKey,
        child: SuperEditor(
          editor: _editor,
        ),
      ),
    );
  }
}
```

Create a `SelectionLayerLinks` instance and pass it to `SuperEditor`. This object holds the links that make it possible to follow the content.

```dart
class MyAppState extends State<MyApp> {
  // ...
  final SelectionLayerLinks _selectionLayerLinks = SelectionLayerLinks();
  // ...

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      // ...
      child: KeyedSubtree(
        // ...
        child: SuperEditor(
          editor: _editor,
          selectionLayerLinks: _selectionLayerLinks,
        ),
      ),
    );
  }
}
```

Create a `FollowerBoundary` to configure the boundary of the area where the toolbar is allowed to be.

```dart
class MyAppState extends State<MyApp> {
  // ...
  late FollowerBoundary _screenBoundary;
  // ...

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Confine the toolbar to the bounds of the widget attached
    // to the _viewportKey.
    _screenBoundary = WidgetFollowerBoundary(
      boundaryKey: _viewportKey,
    );
  }
}
```

Create a `FollowerAligner` to configure how the toolbar should be aligned with the selected content.

```dart
class MyAppState extends State<MyApp> {
  // ...
  late final FollowerAligner _toolbarAligner;
  // ...

  @override
  void initState() {
    super.initState();
    // Place the toolbar above the content by default.
    _toolbarAligner = CupertinoPopoverToolbarAligner();
  }

  // ...
}
```

Finally, wrap the toolbar with a `Follower` widget.

```dart
class MyAppState extends State<MyApp> {
  // ...
  Widget _buildPopoverToolbar(BuildContext context) {
    return Follower.withAligner(
      // Make the toolbar follow the expanded selection.
      link: _selectionLayerLinks.expandedSelectionBoundsLink,

      // Configure how the toolbar is aligned to the content.
      aligner: _toolbarAligner,

      // Configure the boundary where the toolbar is allowed
      // to be displayed.
      boundary: _screenBoundary,

      showWhenUnlinked: false,
      child: _buildToolbarContent(),
    );
  }

  Widget _buildToolbarContent() {
    return const SizedBox();
  }

  // ...
}
```

## Showing different toolbars depending on the content

To show different toolbars depending on the content, check the type of the selected node and show/hide the appropriate toolbars.

```dart
class MyAppState extends State<MyApp> {
  // ...
  void _hideOrShowToolbar() {
    // ...
    if (selection.base.nodeId != selection.extent.nodeId) {
      // Since we want to show different toolbars depending on the content,
      // we don't show the toolbar if more than one node is selected.
      _popoverToolbarController.hide();
      _imageToolbarController.hide();
      return;
    }

    // Grab the selected node to check its type.
    final selectedNode = _document.getNodeById(selection.extent.nodeId);

    if (selectedNode is ImageNode) {
      // The selected node is an image. Show the image toolbar and hide
      // the text toolbar.
      _popoverToolbarController.hide();
      _imageToolbarController.show();
      return;
    }

    // The currently selected node isn't an image. Hide the image toolbar
    // if it's visible.
    _imageToolbarController.hide();

    if (selectedNode is TextNode) {
      // The selected node is a text node, e.g., a paragraph, a list item,
      // a task, etc. Show the text toolbar.
      _popoverToolbarController.show();
      return;
    }

    // The currently selected node isn't a text node. Hide the text toolbar
    // if it's visible.
    _popoverToolbarController.hide();
  }
}
```

## Sharing the editor focus with the toolbar

In order to make it possible for the user to interact with focusable items in the toolbar, while keeping the editor focused (with non-primary focus), it is necessary to share focus between the editor and the popover toolbar.

To do that, pass a `FocusNode` to `SuperEditor`, create a `FocusNode` for the popover, and set up focus sharing by using a `SuperEditorPopover` widget.

```dart
class MyAppState extends State<MyApp> {
  // ...
  final FocusNode _editorFocusNode = FocusNode();
  final FocusNode _popoverFocusNode = FocusNode();

  @override
  void dispose() {
    _popoverFocusNode.dispose();
    _editorFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      // ...
      child: KeyedSubtree(
        // ...
        child: SuperEditor(
          editor: _editor,
          focusNode: _editorFocusNode,
          selectionLayerLinks: _selectionLayerLinks,
        ),
      ),
    );
  }

  // ...
  Widget _buildToolbarContent() {
    return SuperEditorPopover(
      popoverFocusNode: _popoverFocusNode,
      editorFocusNode: _editorFocusNode,
      // The toolbar content.
      child: const SizedBox(),
    );
  }
}
```
