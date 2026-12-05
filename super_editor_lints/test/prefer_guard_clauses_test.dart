// test_reflective_loader runs methods whose names start with "test_".
// ignore_for_file: non_constant_identifier_names

import "package:analyzer_testing/analysis_rule/analysis_rule.dart";
import "package:super_editor_lints/src/rules/prefer_guard_clauses.dart";
import "package:test_reflective_loader/test_reflective_loader.dart";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferGuardClausesTest);
  });
}

/// A statement that forks execution into alternatives, for `if` bodies that
/// should be reported. Uses a `bool z` in scope.
const _fork = """
if (z) {
      print(1);
    } else {
      print(2);
    }""";

/// Minimal stand-ins for the Flutter types that `didUpdateWidget` tests use.
const _flutter = """
abstract class Listenable {
  void addListener(void Function() listener);
  void removeListener(void Function() listener);
}

abstract class Widget {}

abstract class State<T extends Widget> {
  T get widget => throw "stub";
  bool get mounted => true;
  void didUpdateWidget(T oldWidget) {}
  void setState(void Function() fn) {}
}

class MyWidget extends Widget {
  MyWidget(this.controller, this.focusNode, this.handlers, this.enabled, this.text);

  final Listenable controller;
  final Listenable? focusNode;
  final List<Listenable>? handlers;
  final bool enabled;
  final String text;
}
""";

@reflectiveTest
class PreferGuardClausesTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferGuardClauses();
    super.setUp();
  }

  /// Asserts that [code] produces exactly one lint per marker in [expected],
  /// in order, where each marker is the reported `if (...)` and each lint
  /// suggests the paired guard.
  Future<void> _assertLints(String code, List<(String marker, String guard)> expected) => assertDiagnostics(code, [
        for (final (marker, guard) in expected)
          lint(
            _offsetOf(code, marker),
            marker.length,
            messageContainsAll: ["exits with '$guard'"],
          ),
      ]);

  int _offsetOf(String code, String marker) {
    final offset = code.indexOf(marker);
    assert(offset >= 0, "Marker '$marker' isn't in the code");
    assert(code.indexOf(marker, offset + 1) < 0, "Marker '$marker' isn't unique");
    return offset;
  }

  // ===========================================================================
  // Reported: kinds of fork
  // ===========================================================================

  Future<void> test_ifElseInBodyForks() async {
    await _assertLints("""
void f(bool a, bool z) {
  print(0);
  if (a) {
    print(0);
    $_fork
  }
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_ifElseNestedDeepInBodyForks() async {
    await _assertLints("""
void f(bool a, bool b, bool z) {
  if (a) {
    print(0);
    if (b) {
      for (var i = 0; i < 3; i += 1) {
        $_fork
      }
    }
  }
}
""", [("if (a)", "return;"), ("if (b)", "return;")]);
  }

  Future<void> test_earlyReturnInBodyForks() async {
    await _assertLints("""
void f(bool a, bool z) {
  if (a) {
    if (z) {
      return;
    }
    print(1);
  }
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_throwStatementInBodyForks() async {
    await _assertLints("""
void f(bool a, bool z) {
  if (a) {
    if (z) {
      throw "bad";
    }
    print(1);
  }
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_switchInBodyForks() async {
    await _assertLints("""
void f(bool a, int x) {
  if (a) {
    print(0);
    switch (x) {
      case 1:
        print(1);
      default:
        print(2);
    }
  }
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_breakLeavingBodyForks() async {
    await _assertLints("""
void f(List<int> items) {
  for (final item in items) {
    if (item > 0) {
      print(item);
      if (item > 10) {
        break;
      }
      print(item);
    }
  }
}
""", [("if (item > 0)", "continue;")]);
  }

  Future<void> test_continueLeavingBodyForks() async {
    await _assertLints("""
void f(List<int> items) {
  for (final item in items) {
    if (item > 0) {
      print(item);
      if (item > 10) {
        continue;
      }
      print(item);
    }
  }
}
""", [("if (item > 0)", "continue;")]);
  }

  Future<void> test_labeledBreakOutOfNestedLoopForks() async {
    await _assertLints("""
void f(bool a, List<List<int>> rows) {
  if (a) {
    print(0);
    outer:
    for (final row in rows) {
      for (final cell in row) {
        if (cell < 0) {
          break outer;
        }
      }
    }
  }
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_singleForkingStatementCountsAsLargeBody() async {
    await _assertLints("""
void f(bool a, bool z) {
  if (a) {
    $_fork
  }
}
""", [("if (a)", "return;")]);
  }

  // ===========================================================================
  // Reported: tail positions for `return;`
  // ===========================================================================

  Future<void> test_followedByBareReturn() async {
    await _assertLints("""
void f(bool a, bool z) {
  if (a) {
    print(0);
    $_fork
  }
  return;
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_insideBothBranchesOfTailIfElse() async {
    await _assertLints("""
void f(bool a, bool b, bool c, bool z) {
  if (a) {
    if (b) {
      print(0);
      $_fork
    }
  } else {
    if (c) {
      print(0);
      $_fork
    }
  }
}
""", [("if (b)", "return;"), ("if (c)", "return;")]);
  }

  Future<void> test_endOfTryAndCatch() async {
    await _assertLints("""
void f(bool a, bool b, bool z) {
  try {
    if (a) {
      print(0);
      $_fork
    }
  } catch (e) {
    if (b) {
      print(0);
      $_fork
    }
  }
}
""", [("if (a)", "return;"), ("if (b)", "return;")]);
  }

  Future<void> test_forkingChainReportsEveryLevel() async {
    await _assertLints("""
void f(bool a, bool b, bool c, bool z) {
  if (a) {
    if (b) {
      if (c) {
        print(0);
        $_fork
      }
    }
  }
}
""", [("if (a)", "return;"), ("if (b)", "return;"), ("if (c)", "return;")]);
  }

  Future<void> test_bracelessForkingChain() async {
    await _assertLints("""
void f(bool a, bool b, bool z) {
  if (a) if (b) {
    print(0);
    $_fork
  }
}
""", [("if (a)", "return;"), ("if (b)", "return;")]);
  }

  // ===========================================================================
  // Reported: kinds of function
  // ===========================================================================

  Future<void> test_asyncFutureVoid() async {
    await _assertLints("""
Future<void> f(bool a, bool z) async {
  if (a) {
    await Future<void>.value();
    $_fork
  }
}
""", [("if (a)", "return;")]);
  }

  Future<void> test_closure() async {
    await _assertLints("""
void Function() f(bool a, bool z) => () {
      if (a) {
        print(0);
        $_fork
      }
    };
""", [("if (a)", "return;")]);
  }

  Future<void> test_setterAndConstructor() async {
    await _assertLints("""
class A {
  A(bool b, bool z) {
    if (b) {
      print(0);
      $_fork
    }
  }

  bool z = false;

  set value(bool c) {
    if (c) {
      print(0);
      $_fork
    }
  }
}
""", [("if (b)", "return;"), ("if (c)", "return;")]);
  }

  Future<void> test_generator() async {
    await _assertLints("""
Iterable<int> f(bool a, bool z) sync* {
  if (a) {
    yield 0;
    if (z) {
      yield 1;
    } else {
      yield 2;
    }
  }
}
""", [("if (a)", "return;")]);
  }

  // ===========================================================================
  // Reported: tail of loop bodies, `continue;`
  // ===========================================================================

  Future<void> test_endOfForLoopBody() async {
    await _assertLints("""
int f(List<int> items, bool z) {
  var total = 0;
  for (final item in items) {
    if (item > 0) {
      total += item;
      $_fork
    }
  }
  return total;
}
""", [("if (item > 0)", "continue;")]);
  }

  Future<void> test_endOfWhileAndDoLoopBodies() async {
    await _assertLints("""
void f(bool Function() next, bool a, bool b, bool z) {
  while (next()) {
    if (a) {
      print(0);
      $_fork
    }
  }
  do {
    if (b) {
      print(0);
      $_fork
    }
  } while (next());
}
""", [("if (a)", "continue;"), ("if (b)", "continue;")]);
  }

  Future<void> test_loopInsideSwitchCaseSuggestsContinue() async {
    await _assertLints("""
void f(int x, List<int> items, bool z) {
  switch (x) {
    case 1:
      for (final item in items) {
        if (item > 0) {
          print(item);
          $_fork
        }
      }
    default:
      print(0);
  }
}
""", [("if (item > 0)", "continue;")]);
  }

  // ===========================================================================
  // Reported: trailing `return` or `throw`
  // ===========================================================================

  Future<void> test_trailingReturnValue() async {
    await _assertLints("""
bool f(bool a) {
  if (a) {
    print(1);
    print(2);
    return true;
  }
  return false;
}
""", [("if (a)", "return false;")]);
  }

  Future<void> test_trailingThrow() async {
    await _assertLints("""
int f(bool a) {
  if (a) {
    print(1);
    print(2);
    return 1;
  }
  throw "bad";
}
""", [("if (a)", 'throw "bad";')]);
  }

  Future<void> test_bodyEndsInThrowBeforeTrailingReturn() async {
    await _assertLints("""
int f(bool a) {
  if (a) {
    print(1);
    print(2);
    throw "bad";
  }
  return 0;
}
""", [("if (a)", "return 0;")]);
  }

  Future<void> test_trailingReturnInsideNestedBlock() async {
    await _assertLints("""
int f(bool a, bool b) {
  if (a) {
    print(0);
    if (b) {
      print(1);
      print(2);
      return 1;
    }
    return 2;
  }
  return 3;
}
""", [("if (a)", "return 3;"), ("if (b)", "return 2;")]);
  }

  Future<void> test_trailingReturnInLoop() async {
    await _assertLints("""
int f(List<int> items) {
  for (final item in items) {
    print(item);
    if (item > 0) {
      print(1);
      print(2);
      return item;
    }
    return -1;
  }
  return 0;
}
""", [("if (item > 0)", "return -1;")]);
  }

  Future<void> test_longTrailingStatementIsAbbreviated() async {
    await _assertLints("""
String f(bool a) {
  if (a) {
    print(1);
    print(2);
    return "short";
  }
  return "a very long string that goes on and on and on";
}
""", [("if (a)", 'return "a very long string that goes on …')]);
  }

  // ===========================================================================
  // Reported: didUpdateWidget, when a change check really forks
  // ===========================================================================

  Future<void> test_didUpdateWidget_checkWithEarlyReturn() async {
    await _assertLints("""
$_flutter
class _MyState extends State<MyWidget> {
  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onChange);
      if (!mounted) {
        return;
      }
      widget.controller.addListener(_onChange);
    }
  }

  void _onChange() {}
}
""", [("if (widget.controller != oldWidget.controller)", "return;")]);
  }

  Future<void> test_didUpdateWidget_checkWithIfElse() async {
    // The body chooses between alternatives, so it forks, even though it's a
    // change check.
    await _assertLints("""
$_flutter
class _MyState extends State<MyWidget> {
  Listenable? _ownedFocusNode;

  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.focusNode != oldWidget.focusNode) {
      if (widget.focusNode == null) {
        _ownedFocusNode = _createFocusNode();
      } else {
        _ownedFocusNode = null;
      }
      setState(() {});
    }
  }

  Listenable _createFocusNode() => throw "stub";
}
""", [("if (widget.focusNode != oldWidget.focusNode)", "return;")]);
  }

  // ===========================================================================
  // Not reported: didUpdateWidget change checks, which don't fork
  // ===========================================================================

  Future<void> test_didUpdateWidget_singleListenerSwap() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onChange);
      widget.controller.addListener(_onChange);
    }
  }

  void _onChange() {}
}
""");
  }

  Future<void> test_didUpdateWidget_seriesOfChecks() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  String _text = "";
  bool _enabled = true;

  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) {
      _text = widget.text;
    }
    if (widget.enabled != oldWidget.enabled) {
      _enabled = widget.enabled;
    }
    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode?.removeListener(_onChange);
      widget.focusNode?.addListener(_onChange);
    }
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onChange);
      widget.controller.addListener(_onChange);
    }
  }

  void _onChange() {}
}
""");
  }

  Future<void> test_didUpdateWidget_checkWithOptionalStepsAndLoops() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.handlers != oldWidget.handlers) {
      if (oldWidget.handlers != null) {
        for (final handler in oldWidget.handlers!) {
          handler.removeListener(_onChange);
        }
      }

      if (widget.handlers != null) {
        for (final handler in widget.handlers!) {
          handler.addListener(_onChange);
        }
      }
    }
  }

  void _onChange() {}
}
""");
  }

  Future<void> test_didUpdateWidget_compoundConditionWithSetState() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  String _text = "";
  int _changeCount = 0;

  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.text != oldWidget.text || widget.enabled != oldWidget.enabled) {
      setState(() {
        _text = widget.text;
      });
      _changeCount += 1;
    }
  }
}
""");
  }

  Future<void> test_didUpdateWidget_nestedChainAroundOneStep() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  bool _hasFocus = false;

  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.enabled != oldWidget.enabled) {
      if (!widget.enabled) {
        if (_hasFocus) {
          _hasFocus = false;
          setState(() {});
        }
      }
    }
  }
}
""");
  }

  Future<void> test_didUpdateWidget_exitsOnlyInsideCallbacks() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  bool _isPending = false;

  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.text != oldWidget.text) {
      _isPending = true;
      Future<void>.microtask(() {
        if (!mounted) {
          return;
        }
        setState(() {
          _isPending = false;
        });
      });
    }
  }
}
""");
  }

  Future<void> test_didUpdateWidget_loopWithLocalExits() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.handlers != oldWidget.handlers) {
      for (final handler in widget.handlers ?? const <Listenable>[]) {
        if (identical(handler, widget.controller)) {
          continue;
        }
        if (!mounted) {
          break;
        }
        handler.addListener(_onChange);
      }
      setState(() {});
    }
  }

  void _onChange() {}
}
""");
  }

  Future<void> test_didUpdateWidget_throwOnlyInExpression() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  late Listenable _focusNode;

  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.focusNode != oldWidget.focusNode) {
      _focusNode = widget.focusNode ?? (throw "A focus node is required");
      _focusNode.addListener(_onChange);
    }
  }

  void _onChange() {}
}
""");
  }

  Future<void> test_didUpdateWidget_followedByBareReturn() async {
    await assertNoDiagnostics("""
$_flutter
class _MyState extends State<MyWidget> {
  @override
  void didUpdateWidget(MyWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onChange);
      widget.controller.addListener(_onChange);
    }
    return;
  }

  void _onChange() {}
}
""");
  }

  // ===========================================================================
  // Not reported: other bodies that don't fork
  // ===========================================================================

  Future<void> test_optionalStepsAtEndOfVoidFunction() async {
    await assertNoDiagnostics("""
void f(bool a) {
  if (a) {
    print(1);
    print(2);
    print(3);
  }
}
""");
  }

  Future<void> test_pureChainAroundOneStep() async {
    await assertNoDiagnostics("""
void f(bool a, bool b, bool c) {
  if (a) {
    if (b) {
      if (c) {
        print(1);
      }
    }
  }
}
""");
  }

  Future<void> test_optionalStepsInLoopBody() async {
    await assertNoDiagnostics("""
void f(List<int> items) {
  for (final item in items) {
    if (item > 0) {
      print(item);
      if (item > 10) {
        print(item);
      }
    }
  }
}
""");
  }

  Future<void> test_exitsLocalToNestedLoopDontFork() async {
    await assertNoDiagnostics("""
void f(bool a, List<int> items) {
  if (a) {
    for (final item in items) {
      if (item > 0) {
        continue;
      }
      if (item < -10) {
        break;
      }
      print(item);
    }
  }
}
""");
  }

  Future<void> test_exitsInNestedFunctionsDontFork() async {
    await assertNoDiagnostics("""
void f(bool a, List<int> items) {
  if (a) {
    items.forEach((item) {
      if (item > 0) {
        return;
      }
      print(item);
    });
    int g() {
      throw "bad";
    }
    print(g);
  }
}
""");
  }

  // ===========================================================================
  // Not reported: other reasons
  // ===========================================================================

  Future<void> test_alreadyAGuardClause() async {
    await assertNoDiagnostics("""
void f(bool a) {
  if (a) {
    return;
  }
}
""");
  }

  Future<void> test_valueFunctionWithoutTrailingExit() async {
    await assertNoDiagnostics("""
int f(bool a, bool z) {
  var x = 0;
  if (a) {
    x = 1;
    $_fork
  }
  return x;
}
""");
  }

  Future<void> test_bodyDoesNotExitBeforeTrailingReturn() async {
    await assertNoDiagnostics("""
int f(bool a, bool z) {
  if (a) {
    print(1);
    $_fork
  }
  return 0;
}
""");
  }

  Future<void> test_singleStatementBeforeExit() async {
    await assertNoDiagnostics("""
bool g(bool a) {
  if (a) {
    print(1);
    return true;
  }
  return false;
}
""");
  }

  Future<void> test_followedByOtherStatement() async {
    await assertNoDiagnostics("""
void f(bool a, bool z) {
  if (a) {
    print(1);
    $_fork
  }
  print(3);
}
""");
  }

  Future<void> test_hasElse() async {
    await assertNoDiagnostics("""
void f(bool a, bool z) {
  if (a) {
    print(1);
    $_fork
  } else {
    print(3);
  }
}
""");
  }

  Future<void> test_elseIf() async {
    await assertNoDiagnostics("""
void f(bool a, bool b, bool z) {
  if (a) {
    print(1);
  } else if (b) {
    print(2);
    $_fork
  }
}
""");
  }

  Future<void> test_ifCase() async {
    await assertNoDiagnostics("""
void f(Object? a, bool z) {
  if (a case final int b) {
    print(b);
    $_fork
  }
}
""");
  }

  Future<void> test_insideSwitchCase() async {
    await assertNoDiagnostics("""
void f(int x, bool a, bool z) {
  switch (x) {
    case 1:
      if (a) {
        print(1);
        $_fork
      }
    default:
      print(0);
  }
}

bool g(int x, bool a) {
  switch (x) {
    case 1:
      if (a) {
        print(1);
        print(2);
        return true;
      }
      return false;
    default:
      return false;
  }
}
""");
  }

  Future<void> test_trailingReturnInLoopInsideSwitchCase() async {
    await assertNoDiagnostics("""
int f(int x, List<int> items) {
  switch (x) {
    case 1:
      for (final item in items) {
        print(item);
        if (item > 0) {
          print(1);
          print(2);
          return item;
        }
        return -1;
      }
  }
  return 0;
}
""");
  }

  Future<void> test_finallyBlock() async {
    await assertNoDiagnostics("""
void f(bool a, bool z) {
  try {
    print(0);
  } finally {
    if (a) {
      print(1);
      $_fork
    }
  }
}
""");
  }

  Future<void> test_valueReturningFunctionTailWithoutExitingBody() async {
    await assertNoDiagnostics("""
int f(bool a, bool z) {
  if (a) {
    print(1);
    $_fork
  }
  throw "unreachable";
}
""");
  }
}
