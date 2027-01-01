import "package:analyzer/analysis_rule/analysis_rule.dart";
import "package:analyzer/analysis_rule/rule_context.dart";
import "package:analyzer/analysis_rule/rule_visitor_registry.dart";
import "package:analyzer/dart/ast/ast.dart";
import "package:analyzer/dart/ast/visitor.dart";
import "package:analyzer/dart/element/element.dart";
import "package:analyzer/error/error.dart";

/// Disallows private `static` methods that are only used in instance contexts
/// of their enclosing declaration and don't depend on mutable static state.
///
/// A private `static` method is reported when every reference to it across the
/// library is from an instance context of the same class, mixin, enum,
/// extension, or extension type (including transitively through other private
/// `static` methods that also don't require `static`), and its body does not
/// reference non-`const` static fields or setters of the enclosing declaration.
///
/// Private `static` methods that are referenced from constructor initializer
/// lists, `factory` constructors, default parameter values, non-`late` or
/// `static` field initializers, `const` expressions, annotations, public
/// `static` members, or outside the enclosing declaration are not reported.
class AvoidUnnecessaryStaticMethods extends AnalysisRule {
  static const code = LintCode(
    "avoid_unnecessary_static_methods",
    "This private static method can be an instance method.",
    correctionMessage: "Try removing the 'static' modifier.",
  );

  AvoidUnnecessaryStaticMethods()
      : super(
          name: "avoid_unnecessary_static_methods",
          description: "Avoid making private methods static when they are only used in instance contexts.",
        );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _UnitVisitor(this, context);
    registry.addCompilationUnit(this, visitor);
  }
}

class _CandidateMethod {
  _CandidateMethod({
    required this.declaration,
    required this.element,
    required this.enclosingNode,
    required this.enclosingElement,
  });

  final MethodDeclaration declaration;
  final MethodElement element;
  final AstNode enclosingNode;
  final Element enclosingElement;

  final Set<_CandidateMethod> callees = {};
  var reachableFromInstance = false;
  var requiresStatic = false;
}

class _UnitVisitor extends SimpleAstVisitor<void> {
  _UnitVisitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final candidates = <MethodElement, _CandidateMethod>{};
    node.accept(_CandidateCollector(candidates));
    if (candidates.isEmpty) {
      return;
    }

    // Inspect each candidate's body for accesses to non-const static state
    // belonging to its enclosing declaration.
    for (final candidate in candidates.values) {
      final bodyVisitor = _StaticStateAccessVisitor(candidate);
      candidate.declaration.body.accept(bodyVisitor);
      if (bodyVisitor.accessesNonConstStaticState) {
        candidate.requiresStatic = true;
      }
    }

    // Inspect every unit in the library (including part files) for references
    // to any candidate method.
    final referenceVisitor = _ReferenceAnalyzer(candidates);
    for (final unit in context.allUnits) {
      unit.unit.accept(referenceVisitor);
    }

    // Propagate `requiresStatic` and `reachableFromInstance` along call edges
    // between candidate methods in the same enclosing declaration.
    var changed = true;
    while (changed) {
      changed = false;
      for (final caller in candidates.values) {
        for (final callee in caller.callees) {
          if (caller.requiresStatic && !callee.requiresStatic) {
            callee.requiresStatic = true;
            changed = true;
          }
          if (caller.reachableFromInstance && !callee.reachableFromInstance) {
            callee.reachableFromInstance = true;
            changed = true;
          }
        }
      }
    }

    for (final candidate in candidates.values) {
      if (candidate.reachableFromInstance && !candidate.requiresStatic) {
        rule.reportAtToken(candidate.declaration.name);
      }
    }
  }
}

class _CandidateCollector extends RecursiveAstVisitor<void> {
  _CandidateCollector(this.candidates);

  final Map<MethodElement, _CandidateMethod> candidates;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    _collectFromBody(node, node.declaredFragment?.element, node.body);
    super.visitClassDeclaration(node);
  }

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    _collectFromBody(node, node.declaredFragment?.element, node.body);
    super.visitEnumDeclaration(node);
  }

  @override
  void visitMixinDeclaration(MixinDeclaration node) {
    _collectFromBody(node, node.declaredFragment?.element, node.body);
    super.visitMixinDeclaration(node);
  }

  @override
  void visitExtensionDeclaration(ExtensionDeclaration node) {
    _collectFromBody(node, node.declaredFragment?.element, node.body);
    super.visitExtensionDeclaration(node);
  }

  @override
  void visitExtensionTypeDeclaration(ExtensionTypeDeclaration node) {
    _collectFromBody(node, node.declaredFragment?.element, node.body);
    super.visitExtensionTypeDeclaration(node);
  }

  void _collectFromBody(AstNode enclosingNode, Element? enclosingElement, AstNode body) {
    if (enclosingElement == null) {
      return;
    }

    final members = switch (body) {
      ClassBody(:final members) => members,
      EnumBody(:final members) => members,
      _ => const <ClassMember>[],
    };

    for (final member in members) {
      if (member is! MethodDeclaration) {
        continue;
      }
      if (!member.isStatic || member.isGetter || member.isSetter || member.isOperator) {
        continue;
      }
      if (!Identifier.isPrivateName(member.name.lexeme)) {
        continue;
      }

      final element = member.declaredFragment?.element;
      if (element is! MethodElement) {
        continue;
      }

      candidates[element] = _CandidateMethod(
        declaration: member,
        element: element,
        enclosingNode: enclosingNode,
        enclosingElement: enclosingElement,
      );
    }
  }
}

class _StaticStateAccessVisitor extends RecursiveAstVisitor<void> {
  _StaticStateAccessVisitor(this.candidate);

  final _CandidateMethod candidate;
  var accessesNonConstStaticState = false;

  @override
  void visitComment(Comment node) {
    // Ignore doc-comment references.
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    _checkElement(node.element);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _checkElement(node.readElement);
    _checkElement(node.writeElement);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    _checkElement(node.readElement);
    _checkElement(node.writeElement);
    super.visitPrefixExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _checkElement(node.readElement);
    _checkElement(node.writeElement);
    super.visitPostfixExpression(node);
  }

  void _checkElement(Element? element) {
    if (accessesNonConstStaticState || element == null) {
      return;
    }

    if (element.enclosingElement != candidate.enclosingElement) {
      return;
    }

    if (element is SetterElement && element.isStatic) {
      accessesNonConstStaticState = true;
      return;
    }

    if (element is GetterElement && element.isStatic) {
      final variable = element.variable;
      if (!variable.isConst) {
        accessesNonConstStaticState = true;
      }
      return;
    }

    if (element is FieldElement && element.isStatic && !element.isConst) {
      accessesNonConstStaticState = true;
    }
  }
}

class _ReferenceAnalyzer extends RecursiveAstVisitor<void> {
  _ReferenceAnalyzer(this.candidates);

  final Map<MethodElement, _CandidateMethod> candidates;

  @override
  void visitComment(Comment node) {
    // Ignore doc-comment references.
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is! MethodElement) {
      return;
    }

    final candidate = candidates[element];
    if (candidate == null) {
      return;
    }

    // Ignore references inside constant contexts (e.g., const widget tear-offs
    // or annotations) by marking static as required.
    if (node.inConstantContext || _isInsideAnnotation(node)) {
      candidate.requiresStatic = true;
      return;
    }

    // Walk up the AST to classify the calling context relative to the
    // candidate's enclosing declaration.
    AstNode? current = node;
    while (current != null) {
      if (current == candidate.declaration) {
        // Recursive self-reference inside the candidate's own body does not
        // establish an external instance or static caller.
        return;
      }

      if (current == candidate.enclosingNode) {
        // Reached the enclosing declaration without passing through an
        // instance member (e.g., class metadata or type clause).
        candidate.requiresStatic = true;
        return;
      }

      if (current is FormalParameterDefaultClause || current is ConstructorInitializer) {
        candidate.requiresStatic = true;
        return;
      }

      if (current is ConstructorDeclaration) {
        if (_isDirectlyEnclosedIn(current, candidate.enclosingNode)) {
          if (current.factoryKeyword != null) {
            candidate.requiresStatic = true;
          } else {
            candidate.reachableFromInstance = true;
          }
          return;
        }
      }

      if (current is FieldDeclaration) {
        if (_isDirectlyEnclosedIn(current, candidate.enclosingNode)) {
          if (current.isStatic || !current.fields.isLate) {
            candidate.requiresStatic = true;
          } else {
            candidate.reachableFromInstance = true;
          }
          return;
        }
      }

      if (current is MethodDeclaration) {
        if (_isDirectlyEnclosedIn(current, candidate.enclosingNode)) {
          if (!current.isStatic) {
            candidate.reachableFromInstance = true;
            return;
          }

          final callerElement = current.declaredFragment?.element;
          final callerCandidate = callerElement is MethodElement ? candidates[callerElement] : null;
          if (callerCandidate != null) {
            callerCandidate.callees.add(candidate);
          } else {
            candidate.requiresStatic = true;
          }
          return;
        }
      }

      current = current.parent;
    }

    // Reference is outside the candidate's enclosing declaration.
    candidate.requiresStatic = true;
  }

  bool _isInsideAnnotation(AstNode node) {
    AstNode? current = node.parent;
    while (current != null) {
      if (current is Annotation) {
        return true;
      }
      current = current.parent;
    }
    return false;
  }

  bool _isDirectlyEnclosedIn(ClassMember member, AstNode enclosingNode) {
    final parent = member.parent;
    if (parent == null) {
      return false;
    }
    return parent.parent == enclosingNode;
  }
}
