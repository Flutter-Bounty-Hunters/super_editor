# super_editor_lints

Custom lint rules for the super_editor repo, delivered as an
[analyzer plugin](https://github.com/dart-lang/sdk/blob/main/pkg/analysis_server_plugin/doc/using_plugins.md).

The plugin is enabled for every project from the repo's root
`analysis_options.yaml`, so these rules are reported by `dart analyze`,
`flutter analyze`, and IDEs alongside the standard lints.

## Rules

### `sort_statics_and_constructors_first`

Orders the members of classes, enums, mixins, extensions, and extension types:

1. Static fields, getters, and setters
2. Static methods
3. Constructors
4. Everything else (instance fields, getters, setters, and methods)

This replaces the standard `sort_constructors_first` rule, which requires
constructors to come before static members.

```dart
class Good {
  static const defaultSize = 10;

  static Good fromJson(Map<String, Object?> json) => Good(json["size"] as int);

  Good(this.size);

  final int size;
}
```

To suppress the rule for a declaration:

```dart
// ignore: super_editor_lints/sort_statics_and_constructors_first
```

## Testing

```bash
dart test
```

After changing a rule, restart the Dart analysis server (or your IDE) to load
the new version.
