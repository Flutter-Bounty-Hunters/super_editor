# super_editor_lints

Custom lint rules for the super_editor repo, delivered as an
[analyzer plugin](https://github.com/dart-lang/sdk/blob/main/pkg/analysis_server_plugin/doc/using_plugins.md).

The plugin is enabled for every project from the repo's root
`analysis_options.yaml`, so these rules are reported by `dart analyze`,
`flutter analyze`, and IDEs alongside the standard lints.

## Rules

### `avoid_local_functions`

Disallows declaring functions inside other functions or methods, whether as a
local function declaration (`void helper() {}`) or by binding a function literal
to a local variable (`final helper = () {};`). Inline callbacks passed directly
to other functions (e.g., `list.map((e) => ...)` or `onPressed: () {}`) are
unaffected.

```dart
// Reported.
void outer() {
  void helper() {}
  final other = () {};
  helper();
  other();
}

// Preferred: extract to a private method or top-level function.
void outer() {
  _helper();
}

void _helper() {}
```

To suppress the rule for a declaration:

```dart
// ignore: super_editor_lints/avoid_local_functions
```

### `avoid_unnecessary_static_methods`

Disallows making private methods `static` when they are only used in instance
contexts of their enclosing declaration and don't depend on non-`const` static
state.

Private `static` methods that are required to be `static` — such as methods
referenced from constructor initializer lists, `factory` constructors, default
parameter values, non-`late` or `static` field initializers, `const`
expressions, annotations, public `static` members, outside their enclosing
declaration, or methods accessing non-`const` static state — are unaffected.

```dart
// Reported.
class A {
  static int _double(int x) => x * 2;

  int compute(int x) => _double(x);
}

// Preferred: make it an instance method.
class A {
  int compute(int x) => _double(x);

  int _double(int x) => x * 2;
}
```

To suppress the rule for a declaration:

```dart
// ignore: super_editor_lints/avoid_unnecessary_static_methods
```

### `sort_statics_and_constructors_first`

Orders the members of classes, enums, mixins, extensions, and extension types:

1. Static fields, getters, and setters
2. Static methods
3. Factory constructors
4. Non-private named constructors
5. Default (unnamed) constructor
6. Private named constructors
7. Everything else (instance fields, getters, setters, and methods)

This replaces the standard `sort_constructors_first` and
`sort_unnamed_constructors_first` rules.

```dart
class Good {
  static const defaultSize = 10;

  static Good fromJson(Map<String, Object?> json) => Good(json["size"] as int);

  factory Good.zero() => Good(0);

  Good.small() : this(1);

  Good(this.size);

  Good._internal(this.size);

  final int size;
}
```

To suppress the rule for a declaration:

```dart
// ignore: super_editor_lints/sort_statics_and_constructors_first
```

### `prefer_guard_clauses`

Reports an `if` without an `else` that wraps the rest of a body, when that body
forks, and inverting the `if` into an early exit would move it out one level.

A body forks when, somewhere inside it, execution leaves early (a `return`, a
`throw` statement, or a `break` or `continue` that leaves the `if`) or splits
into alternatives (an `if` with an `else`, or a `switch`). An `if` whose body
doesn't fork only adds an optional step to a single execution path, so it's
never reported. That covers the change checks in a typical `didUpdateWidget`,
and chains of nested `if`s around a single step:

```dart
// Not reported: optional steps in one execution path.
@override
void didUpdateWidget(MyWidget oldWidget) {
  super.didUpdateWidget(oldWidget);

  if (widget.controller != oldWidget.controller) {
    oldWidget.controller.removeListener(_onChange);
    widget.controller.addListener(_onChange);
  }
}
```

The rule covers two situations.

When nothing runs after the `if`, on any execution path, before the function
returns or the loop starts its next iteration, the guard is `return;` or
`continue;`. This only applies where a bare `return;` is allowed (`void` and
`Future<void>` functions, setters, constructors, and generators), and in loop
bodies:

```dart
// Reported.
void save() {
  if (isDirty) {
    if (isNew) {
      insert();
    } else {
      update();
    }
    notify();
  }
}

// Preferred.
void save() {
  if (!isDirty) {
    return;
  }

  if (isNew) {
    insert();
  } else {
    update();
  }
  notify();
}
```

When the `if` body ends with a `return` or `throw`, and the `if` is followed
only by another `return` or `throw`, that trailing statement is the guard. This
applies to functions with any return type:

```dart
// Reported.
bool tryMove() {
  if (canMove) {
    move();
    notify();
    return true;
  }
  return false;
}

// Preferred.
bool tryMove() {
  if (!canMove) {
    return false;
  }

  move();
  notify();
  return true;
}
```

It isn't reported:

- when the body doesn't fork
- inside a `switch` case, where an early exit from one case is easy to miss
  when its sibling cases don't exit (a `continue;` guard in a loop inside a
  case is still reported)
- in a `finally` block
- when the `if` has an `else`, is an `else if`, or binds variables with `case`
- when the body has fewer than 2 statements (not counting a final `return` or
  `throw`) and no nested control flow

In a chain of nested `if`s that all fork, each one is reported. Fixing the
outermost one moves the next into position.

To suppress the rule for an `if`:

```dart
// ignore: super_editor_lints/prefer_guard_clauses
```

## Testing

```bash
dart test
```

After changing a rule, restart the Dart analysis server (or your IDE) to load
the new version.
