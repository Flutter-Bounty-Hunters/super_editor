// test_reflective_loader runs methods whose names start with "test_".
// ignore_for_file: non_constant_identifier_names

import "package:analyzer_testing/analysis_rule/analysis_rule.dart";
import "package:super_editor_lints/src/rules/avoid_local_functions.dart";
import "package:test_reflective_loader/test_reflective_loader.dart";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidLocalFunctionsTest);
  });
}

@reflectiveTest
class AvoidLocalFunctionsTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidLocalFunctions();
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

  Future<void> test_topLevelFunctionAndClassMethodsAllowed() async {
    await assertNoDiagnostics("""
void topLevel() {}

final topLevelClosure = () {};

class A {
  final fieldClosure = () {};

  void method() {
    _helper();
  }

  void _helper() {}
}
""");
  }

  Future<void> test_inlineCallbacksAllowed() async {
    await assertNoDiagnostics("""
void accept(void Function() cb) {}

void caller() {
  accept(() {});
  [1, 2, 3].map((x) => x * 2);
}
""");
  }

  Future<void> test_assigningClosureToFieldAllowed() async {
    await assertNoDiagnostics("""
class A {
  void Function()? onTap;

  void setup() {
    onTap = () {};
  }
}
""");
  }

  Future<void> test_localFunctionDeclaration() async {
    const code = """
void outer() {
  void inner() {}
  inner();
}
""";
    await _assertLintOn(code, "inner");
  }

  Future<void> test_localFunctionInMethod() async {
    const code = """
class A {
  void outer() {
    int compute(int x) => x + 1;
    compute(1);
  }
}
""";
    await _assertLintOn(code, "compute");
  }

  Future<void> test_localVariableFunctionExpression() async {
    const code = """
void outer() {
  final helper = () {};
  helper();
}
""";
    await _assertLintOn(code, "helper");
  }

  Future<void> test_localVariableTypedFunctionExpression() async {
    const code = """
void outer() {
  int Function(int) doubleIt = (int x) => x * 2;
  doubleIt(2);
}
""";
    await _assertLintOn(code, "doubleIt");
  }

  Future<void> test_localVariableAssignedFunctionExpression() async {
    const code = """
void outer() {
  void Function() callback;
  callback = () {};
  callback();
}
""";
    await assertDiagnostics(code, [
      lint(code.indexOf("callback ="), "callback".length),
    ]);
  }

  Future<void> test_localVariableConditionalFunctionExpression() async {
    const code = """
void outer(bool flag) {
  final callback = flag ? () => 1 : () => 2;
  callback();
}
""";
    await _assertLintOn(code, "callback");
  }
}
