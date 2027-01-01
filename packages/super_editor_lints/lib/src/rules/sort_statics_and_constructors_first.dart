import "package:analyzer/analysis_rule/analysis_rule.dart";
import "package:analyzer/analysis_rule/rule_context.dart";
import "package:analyzer/analysis_rule/rule_visitor_registry.dart";
import "package:analyzer/dart/ast/ast.dart";
import "package:analyzer/dart/ast/visitor.dart";
import "package:analyzer/error/error.dart";

/// Requires members to be declared in this order:
///
///  1. Static fields, getters, and setters.
///  2. Static methods.
///  3. Factory constructors.
///  4. Non-private named constructors.
///  5. Default (unnamed) constructor.
///  6. Private named constructors.
///  7. Everything else.
///
/// This replaces the standard `sort_constructors_first` and
/// `sort_unnamed_constructors_first` rules.
class SortStaticsAndConstructorsFirst extends AnalysisRule {
  static const code = LintCode(
    "sort_statics_and_constructors_first",
    "{0} should be declared before {1}.",
    correctionMessage: "Try moving this declaration above the {1}.",
  );

  SortStaticsAndConstructorsFirst()
      : super(
          name: "sort_statics_and_constructors_first",
          description: "Declare static properties first, then static methods, then factory constructors, "
              "then named constructors, then the unnamed constructor, then private constructors, "
              "then all other members.",
        );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addClassDeclaration(this, visitor)
      ..addEnumDeclaration(this, visitor)
      ..addMixinDeclaration(this, visitor)
      ..addExtensionDeclaration(this, visitor)
      ..addExtensionTypeDeclaration(this, visitor);
  }
}

/// The groups that members must be declared in, from first to last.
enum _MemberGroup {
  staticProperty("static properties"),
  staticMethod("static methods"),
  factoryConstructor("factory constructors"),
  namedConstructor("named constructors"),
  constructor("constructors"),
  privateConstructor("private constructors"),
  instanceMember("instance members");

  static _MemberGroup of(ClassMember member) {
    switch (member) {
      case FieldDeclaration(isStatic: true):
        return staticProperty;
      case MethodDeclaration(isStatic: true, isGetter: true):
      case MethodDeclaration(isStatic: true, isSetter: true):
        return staticProperty;
      case MethodDeclaration(isStatic: true):
        return staticMethod;
      case ConstructorDeclaration(factoryKeyword: != null):
        return factoryConstructor;
      case ConstructorDeclaration(:final name?):
        return Identifier.isPrivateName(name.lexeme) ? privateConstructor : namedConstructor;
      case ConstructorDeclaration():
        return constructor;
      default:
        return instanceMember;
    }
  }

  const _MemberGroup(this.displayName);

  /// The name of this group in diagnostic messages, e.g., "static methods".
  final String displayName;

  /// [displayName], capitalized to start a sentence.
  String get capitalizedDisplayName => "${displayName[0].toUpperCase()}${displayName.substring(1)}";
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) => _checkOrder(node.body);

  @override
  void visitEnumDeclaration(EnumDeclaration node) => _checkOrder(node.body);

  @override
  void visitMixinDeclaration(MixinDeclaration node) => _checkOrder(node.body);

  @override
  void visitExtensionDeclaration(ExtensionDeclaration node) => _checkOrder(node.body);

  @override
  void visitExtensionTypeDeclaration(ExtensionTypeDeclaration node) => _checkOrder(node.body);

  void _checkOrder(AstNode body) {
    final members = switch (body) {
      ClassBody(:final members) => members,
      EnumBody(:final members) => members,
      _ => const <ClassMember>[],
    };

    // The latest group seen so far. Any member in an earlier group is out of order.
    _MemberGroup? latestGroup;
    for (final member in members) {
      final group = _MemberGroup.of(member);
      if (latestGroup == null || group.index >= latestGroup.index) {
        latestGroup = group;
        continue;
      }

      _report(member, group, latestGroup);
    }
  }

  void _report(ClassMember member, _MemberGroup group, _MemberGroup latestGroup) {
    final arguments = [group.capitalizedDisplayName, latestGroup.displayName];
    switch (member) {
      case ConstructorDeclaration():
        rule.reportAtSourceRange(member.errorRange, arguments: arguments);
      case FieldDeclaration():
        rule.reportAtToken(member.fields.variables.first.name, arguments: arguments);
      case MethodDeclaration():
        rule.reportAtToken(member.name, arguments: arguments);
      default:
        rule.reportAtNode(member, arguments: arguments);
    }
  }
}
