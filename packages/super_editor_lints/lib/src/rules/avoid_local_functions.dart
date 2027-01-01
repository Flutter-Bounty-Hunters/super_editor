import "package:analyzer/analysis_rule/analysis_rule.dart";
import "package:analyzer/analysis_rule/rule_context.dart";
import "package:analyzer/analysis_rule/rule_visitor_registry.dart";
import "package:analyzer/dart/ast/ast.dart";
import "package:analyzer/dart/ast/visitor.dart";
import "package:analyzer/dart/element/element.dart";
import "package:analyzer/error/error.dart";

/// Disallows declaring functions inside other functions or methods.
///
/// Reports both local function declarations (`void helper() {}`) and local
/// variables bound to function literals (`final helper = () {};` or assigning
/// a function literal to a local variable).
class AvoidLocalFunctions extends AnalysisRule {
  static const code = LintCode(
    "avoid_local_functions",
    "Avoid defining functions inside other functions or methods.",
    correctionMessage: "Try moving this function to a private method or top-level function.",
  );

  AvoidLocalFunctions()
      : super(
          name: "avoid_local_functions",
          description: "Disallow defining functions inside other functions or methods.",
        );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addFunctionDeclarationStatement(this, visitor)
      ..addVariableDeclarationStatement(this, visitor)
      ..addAssignmentExpression(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    rule.reportAtToken(node.functionDeclaration.name);
  }

  @override
  void visitVariableDeclarationStatement(VariableDeclarationStatement node) {
    for (final variable in node.variables.variables) {
      if (_isFunctionLiteral(variable.initializer)) {
        rule.reportAtToken(variable.name);
      }
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (!_isFunctionLiteral(node.rightHandSide)) {
      return;
    }

    if (node.writeElement is LocalVariableElement) {
      rule.reportAtNode(node.leftHandSide);
    }
  }

  bool _isFunctionLiteral(Expression? expression) {
    final unwrapped = expression?.unParenthesized;
    if (unwrapped is FunctionExpression) {
      return true;
    }
    if (unwrapped is ConditionalExpression) {
      return _isFunctionLiteral(unwrapped.thenExpression) || _isFunctionLiteral(unwrapped.elseExpression);
    }
    return false;
  }
}
