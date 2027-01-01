// test_reflective_loader runs methods whose names start with "test_".
// ignore_for_file: non_constant_identifier_names

import "package:analyzer_testing/analysis_rule/analysis_rule.dart";
import "package:super_editor_lints/src/rules/avoid_unnecessary_static_methods.dart";
import "package:test_reflective_loader/test_reflective_loader.dart";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidUnnecessaryStaticMethodsTest);
  });
}

@reflectiveTest
class AvoidUnnecessaryStaticMethodsTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidUnnecessaryStaticMethods();
    super.setUp();
  }

  Future<void> _assertLintOn(String code, String marker) => assertDiagnostics(code, [
        lint(_offsetOf(code, marker), marker.length),
      ]);

  int _offsetOf(String code, String marker) {
    final offset = code.indexOf(marker);
    assert(offset >= 0, "Marker '$marker' isn't in the code");
    return offset;
  }

  Future<void> test_privateStaticMethodCalledOnlyFromInstanceMethodIsReported() async {
    const code = """
class A {
  static int _double(int x) => x * 2;

  int compute(int x) => _double(x);
}
""";
    await _assertLintOn(code, "_double");
  }

  Future<void> test_privateStaticMethodChainCalledFromInstanceMethodReportsAll() async {
    const code = """
class A {
  static int _stepOne(int x) => _stepTwo(x);

  static int _stepTwo(int x) => x + 1;

  int compute(int x) => _stepOne(x);
}
""";
    await assertDiagnostics(code, [
      lint(code.indexOf("_stepOne"), "_stepOne".length),
      lint(code.lastIndexOf("_stepTwo"), "_stepTwo".length),
    ]);
  }

  Future<void> test_privateStaticMethodReadingStaticConstIsStillReported() async {
    const code = """
class A {
  static const _factor = 2;

  static int _scale(int x) => x * _factor;

  int compute(int x) => _scale(x);
}
""";
    await _assertLintOn(code, "_scale");
  }

  Future<void> test_privateStaticMethodCalledFromConstructorBodyIsReported() async {
    const code = """
class A {
  static void _log(String msg) {}

  A() {
    _log("created");
  }
}
""";
    await _assertLintOn(code, "_log");
  }

  Future<void> test_privateStaticMethodCalledFromLateInstanceFieldIsReported() async {
    const code = """
class A {
  static int _compute() => 42;

  late final value = _compute();
}
""";
    await _assertLintOn(code, "_compute");
  }

  Future<void> test_privateStaticMethodUsedInConstructorInitializerListAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int _compute(int x) => x + 1;

  A(int x) : value = _compute(x);

  final int value;
}
""");
  }

  Future<void> test_privateStaticMethodUsedAsDefaultParameterAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int _defaultTransform(int x) => x;

  A([this.transform = _defaultTransform]);

  final int Function(int) transform;
}
""");
  }

  Future<void> test_privateStaticMethodUsedInFactoryConstructorAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int _parse(String s) => s.length;

  factory A.fromString(String s) => A(_parse(s));

  A(this.value);

  final int value;
}
""");
  }

  Future<void> test_privateStaticMethodUsedInNonLateFieldInitializerAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int _initial() => 0;

  final value = _initial();
}
""");
  }

  Future<void> test_privateStaticMethodUsedInStaticFieldInitializerAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int _initial() => 0;

  static final value = _initial();
}
""");
  }

  Future<void> test_privateStaticMethodUsedInConstantExpressionAllowed() async {
    await assertNoDiagnostics("""
class Holder {
  const Holder(this.fn);

  final void Function() fn;
}

class A {
  static void _onTap() {}

  Holder build() => const Holder(_onTap);
}
""");
  }

  Future<void> test_privateStaticMethodCalledFromPublicStaticMethodAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int compute(int x) => _helper(x);

  static int _helper(int x) => x + 1;

  int instanceCompute(int x) => _helper(x);
}
""");
  }

  Future<void> test_privateStaticMethodCalledFromOutsideClassAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int _helper(int x) => x + 1;

  int compute(int x) => _helper(x);
}

int externalCaller() => A._helper(1);
""");
  }

  Future<void> test_privateStaticMethodAccessingNonConstStaticFieldAllowed() async {
    await assertNoDiagnostics("""
class A {
  static var _count = 0;

  static void _increment() {
    _count += 1;
    _notify();
  }

  static void _notify() {}

  void run() {
    _increment();
  }
}
""");
  }

  Future<void> test_publicStaticMethodAllowed() async {
    await assertNoDiagnostics("""
class A {
  static int helper(int x) => x + 1;

  int compute(int x) => helper(x);
}
""");
  }

  Future<void> test_unusedPrivateStaticMethodNotReported() async {
    await assertNoDiagnostics("""
class A {
  static int _unused(int x) => _unused(x);
}
""");
  }

  Future<void> test_mixinPrivateStaticMethodCalledFromInstanceMethodReported() async {
    const code = """
mixin M {
  static int _helper(int x) => x + 1;

  int run(int x) => _helper(x);
}
""";
    await _assertLintOn(code, "_helper");
  }

  Future<void> test_enumPrivateStaticMethodCalledFromInstanceMethodReported() async {
    const code = """
enum E {
  a;

  static int _helper(int x) => x + 1;

  int run(int x) => _helper(x);
}
""";
    await _assertLintOn(code, "_helper");
  }
}
