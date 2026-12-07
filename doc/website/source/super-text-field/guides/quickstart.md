---
title: Super Text Field Quickstart
contentRenderers: ["jinja", "markdown"]
---
Few steps are required to start using `SuperTextField`.

## Add `super_editor` to your project
To use `SuperTextField`, add a dependency in your `pubspec.yaml`.

```yaml
dependencies:
  super_editor: {{ package.dev_version }}
```

## Display a text field

To display a `SuperTextField` without any decoration, simply return a `SuperTextField` from your build method.

```dart
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return const SuperTextField();
  }
}
```

`SuperTextField` doesn't impose any decoration. An easy way to provide the text field's decoration is to wrap it with a `DecoratedBox`.

```dart
class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Colors.grey.shade300,
          width: 1,
        ),
      ),
      child: const SuperTextField(),
    );
  }
}
```

Any widget can be used as the text field's hint. Provide a `hintBuilder` to construct the hint and a `hintBehavior` to configure when the hint should be displayed.

```dart
class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // ...
      child: SuperTextField(
        // ...
        hintBuilder: (context) => const Text(
          'enter some text',
          style: TextStyle(
            color: Colors.grey,
          ),
        ),
        hintBehavior: HintBehavior.displayHintUntilTextEntered,
        // ...
      ),
    );
  }
}
```

## Manage the text field's text

To inspect or modify the text field's text, create an `AttributedTextEditingController` and pass it to `SuperTextField`.

```dart
class _MyAppState extends State<MyApp> {
  // ...
  final _controller = AttributedTextEditingController(
    text: AttributedText('My Text'),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // ...
      child: SuperTextField(
        // ...
        textController: _controller,
        // ...
      ),
    );
  }
}
```

Changing the text in the `AttributedTextEditingController` causes the text field to rebuild itself.

## Style the text
`SuperTextField` allows full control over how the text is styled. To customize the style, create a method to resolve the `TextStyle` for a span of text and pass it to `SuperTextField`.

```dart
TextStyle myStyleBuilder(Set<Attribution> attributions) {
  TextStyle textStyle = const TextStyle(
    color: Colors.black,
    fontSize: 14,
  );

  if (attributions.contains(myCustomAttribution)) {
    textStyle = textStyle.copyWith(
      color: Colors.red,
      fontWeight: FontWeight.bold,
    );
  }

  // Inspect other attributions.

  return textStyle;
}

/// An attribution that can be applied to portions of the text.
const myCustomAttribution = NamedAttribution('brand');

class _MyAppState extends State<MyApp> {
  // ...

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // ...
      child: SuperTextField(
        // ...
        textStyleBuilder: myStyleBuilder,
        // ...
      ),
    );
  }
}
```

## Unfocusing the field when tapping outside

Provide a `FocusNode` to `SuperTextField`.

```dart
class _MyAppState extends State<MyApp> {
  // ...
  final FocusNode _focusNode = FocusNode();
  // ...

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // ...
      child: SuperTextField(
        // ...
        focusNode: _focusNode,
        // ...
      ),
    );
  }
}
```

Wrap `SuperTextField` with a `TapRegion` and provide the same group id to both of them.

```dart
class _MyAppState extends State<MyApp> {
  // ...
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // ...
      child: TapRegion(
        groupId: 'my-group',
        child: SuperTextField(
          // ...
          tapRegionGroupId: 'my-group',
          // ...
        ),
      ),
    );
  }
}
```

Unfocus the text field in the `onTapOutside` callback.

```dart
class _MyAppState extends State<MyApp> {
  // ...
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // ...
      child: TapRegion(
        onTapOutside: (_) {
          // Remove focus from text field when the user
          // taps anywhere else.
          _focusNode.unfocus();
        },
        // ...
      ),
    );
  }
}
```