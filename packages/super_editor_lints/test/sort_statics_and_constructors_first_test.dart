// test_reflective_loader runs methods whose names start with "test_".
// ignore_for_file: non_constant_identifier_names

import "package:analyzer_testing/analysis_rule/analysis_rule.dart";
import "package:super_editor_lints/src/rules/sort_statics_and_constructors_first.dart";
import "package:test_reflective_loader/test_reflective_loader.dart";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(SortStaticsAndConstructorsFirstTest);
  });
}

@reflectiveTest
class SortStaticsAndConstructorsFirstTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = SortStaticsAndConstructorsFirst();
    super.setUp();
  }

  /// Asserts that [code] produces exactly the [expected] lints, in order.
  Future<void> _assertLints(String code, List<_Expected> expected) => assertDiagnostics(code, [
        for (final lintExpectation in expected)
          lint(
            _offsetOf(code, lintExpectation.marker),
            lintExpectation.length ?? lintExpectation.marker.length,
            messageContainsAll: ["${lintExpectation.group} should be declared before ${lintExpectation.before}"],
          ),
      ]);

  int _offsetOf(String code, String marker) {
    final offset = code.indexOf(marker);
    assert(offset >= 0, "Marker '$marker' isn't in the code");
    return offset;
  }

  Future<void> test_correctOrder() async {
    await assertNoDiagnostics("""
class A {
  static const defaultValue = 1;
  static final instances = <A>[];
  static int get count => instances.length;
  static set count(int value) {}

  static A create() => A();

  factory A.fromValue(int value) => A();

  A.named();
  A();
  A._internal();

  final int value = 0;
  int get doubled => value * 2;
  void doSomething() {}
}
""");
  }

  Future<void> test_namedConstructorAfterUnnamedConstructor() async {
    const code = """
class A {
  A();
  A.named();
}
""";
    await _assertLints(code, [
      const _Expected("A.named", "Named constructors", "constructors"),
    ]);
  }

  Future<void> test_unnamedConstructorAfterPrivateConstructor() async {
    const code = """
class A {
  A._internal();
  A();
}
""";
    await _assertLints(code, [
      const _Expected("A()", "Constructors", "private constructors", length: 1),
    ]);
  }

  Future<void> test_namedConstructorAfterPrivateConstructor() async {
    const code = """
class A {
  A._internal();
  A.named();
}
""";
    await _assertLints(code, [
      const _Expected("A.named", "Named constructors", "private constructors"),
    ]);
  }

  Future<void> test_factoryConstructorAfterRegularConstructor() async {
    const code = """
class A {
  A();

  factory A.fromValue(int value) => A();
}
""";
    await _assertLints(code, [
      const _Expected("A.fromValue", "Factory constructors", "constructors"),
    ]);
  }

  Future<void> test_staticMethodAfterFactoryConstructor() async {
    const code = """
class A {
  factory A.fromValue(int value) => throw "";

  static A create() => throw "";
}
""";
    await _assertLints(code, [
      const _Expected("create", "Static methods", "factory constructors"),
    ]);
  }

  Future<void> test_factoryConstructorAfterInstanceMember() async {
    const code = """
class A {
  final int value = 0;

  factory A.fromValue(int value) => throw "";
}
""";
    await _assertLints(code, [
      const _Expected("A.fromValue", "Factory constructors", "instance members"),
    ]);
  }

  Future<void> test_onlyInstanceMembers() async {
    await assertNoDiagnostics("""
class A {
  final int value = 0;
  void doSomething() {}
}
""");
  }

  Future<void> test_staticFieldAfterConstructor() async {
    const code = """
class A {
  A();

  static const defaultValue = 1;
}
""";
    await _assertLints(code, [
      const _Expected("defaultValue", "Static properties", "constructors"),
    ]);
  }

  Future<void> test_staticMethodAfterConstructor() async {
    const code = """
class A {
  A();

  static A create() => A();
}
""";
    await _assertLints(code, [
      const _Expected("create", "Static methods", "constructors"),
    ]);
  }

  Future<void> test_staticPropertyAfterStaticMethod() async {
    const code = """
class A {
  static A create() => A();

  static const defaultValue = 1;
  static int get count => 0;
}
""";
    await _assertLints(code, [
      const _Expected("defaultValue", "Static properties", "static methods"),
      const _Expected("count", "Static properties", "static methods"),
    ]);
  }

  Future<void> test_staticSetterAfterStaticMethod() async {
    const code = """
class A {
  static void reset() {}

  static set count(int value) {}
}
""";
    await _assertLints(code, [
      const _Expected("count", "Static properties", "static methods"),
    ]);
  }

  Future<void> test_constructorAfterInstanceMember() async {
    const code = """
class A {
  final int value = 0;

  A();
}
""";
    await _assertLints(code, [
      const _Expected("A()", "Constructors", "instance members", length: 1),
    ]);
  }

  Future<void> test_namedConstructorAfterInstanceMethod() async {
    const code = """
class A {
  void doSomething() {}

  A.named();
}
""";
    await _assertLints(code, [
      const _Expected("A.named", "Named constructors", "instance members"),
    ]);
  }

  Future<void> test_staticMemberAfterInstanceMember() async {
    const code = """
class A {
  void doSomething() {}

  static void helper() {}
}
""";
    await _assertLints(code, [
      const _Expected("helper", "Static methods", "instance members"),
    ]);
  }

  Future<void> test_reportsEveryOutOfOrderMember() async {
    const code = """
class A {
  final int value = 0;

  A();

  static A create() => A();

  static const defaultValue = 1;
}
""";
    await _assertLints(code, [
      const _Expected("A()", "Constructors", "instance members", length: 1),
      const _Expected("create", "Static methods", "instance members"),
      const _Expected("defaultValue", "Static properties", "instance members"),
    ]);
  }

  Future<void> test_enum() async {
    const code = """
enum E {
  one, two;

  const E();

  static E parse(String name) => E.one;
}
""";
    await _assertLints(code, [
      const _Expected("parse", "Static methods", "constructors"),
    ]);
  }

  Future<void> test_mixin() async {
    const code = """
mixin M {
  void doSomething() {}

  static const defaultValue = 1;
}
""";
    await _assertLints(code, [
      const _Expected("defaultValue", "Static properties", "instance members"),
    ]);
  }

  Future<void> test_extension() async {
    const code = """
extension on int {
  int get doubled => this * 2;

  static int parse(String text) => 0;
}
""";
    await _assertLints(code, [
      const _Expected("parse", "Static methods", "instance members"),
    ]);
  }

  Future<void> test_extensionType() async {
    const code = """
extension type Id(int value) {
  Id.zero() : this(0);

  static final none = Id(-1);
}
""";
    await _assertLints(code, [
      const _Expected("none", "Static properties", "named constructors"),
    ]);
  }
}

/// A lint that's expected on the first occurrence of [marker], whose message
/// says that [group] should be declared before [before].
class _Expected {
  const _Expected(this.marker, this.group, this.before, {this.length});

  final String marker;
  final String group;
  final String before;

  /// The number of characters the lint spans, or all of [marker] when `null`.
  ///
  /// Set this when [marker] includes extra text to make it unique.
  final int? length;
}
