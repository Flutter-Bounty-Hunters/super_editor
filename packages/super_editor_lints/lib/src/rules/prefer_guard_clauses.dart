import "package:analyzer/analysis_rule/analysis_rule.dart";
import "package:analyzer/analysis_rule/rule_context.dart";
import "package:analyzer/analysis_rule/rule_visitor_registry.dart";
import "package:analyzer/dart/ast/ast.dart";
import "package:analyzer/dart/ast/visitor.dart";
import "package:analyzer/dart/element/type.dart";
import "package:analyzer/error/error.dart";

/// Prefers guard clauses over an `if` that wraps a forking rest of a body.
///
/// A guard clause only pays off when the code it would move out a level
/// already forks: somewhere inside it, execution either leaves early (a
/// `return`, a `throw` statement, or a `break` or `continue` that leaves the
/// `if`) or splits into alternatives (an `if` with an `else`, or a `switch`).
/// An `if` whose body doesn't fork only adds an optional step to a single
/// execution path, like the change checks in a `didUpdateWidget`, and is never
/// reported. Neither is a chain of nested `if`s around such a step, which is
/// one optional step behind a compound condition.
///
/// An `if` without an `else`, whose body forks, is reported in two situations.
/// Both can invert the `if` into an early exit and move its body out one level.
///
/// 1. Nothing runs after the `if`, on any path, before the function returns or
///    the loop moves on to its next iteration. The guard is `return;` or
///    `continue;`:
///
/// ```dart
/// void save() {                  void save() {
///   if (isDirty) {                 if (!isDirty) {
///     if (isNew) {                   return;
///       insert();                  }
///     } else {          ──►
///       update();                  if (isNew) {
///     }                              insert();
///     notify();                    } else {
///   }                                update();
/// }                                }
///                                  notify();
///                                }
/// ```
///
///    "Nothing runs after it" follows every execution branch: the last
///    statement of a body, a statement followed only by a bare `return;`, both
///    branches of an `if`, and the ends of `try` and `catch` blocks. It doesn't
///    pass into `finally` blocks. This only applies where a bare `return;` is
///    allowed (`void` and `Future<void>` functions, setters, constructors, and
///    generators), and in loop bodies.
///
/// 2. The `if` body ends with a `return` or `throw`, which is itself a fork,
///    and the `if` is followed only by another `return` or `throw`. That
///    trailing statement becomes the guard, in a function with any return type:
///
/// ```dart
/// bool tryMove() {               bool tryMove() {
///   if (canMove) {                 if (!canMove) {
///     move();                        return false;
///     notify();         ──►        }
///     return true;
///   }                              move();
///   return false;                  notify();
/// }                                return true;
///                                }
/// ```
///
/// Neither applies inside a `switch` case: an early exit from one case, when
/// its sibling cases don't exit, is easy to misread.
///
/// Small bodies are left alone: the `if` is only reported when its body has at
/// least [minimumStatements] statements (not counting a final `return` or
/// `throw`) or contains nested control flow. An `if` that binds variables with
/// `case`, and an `else if`, are never reported.
///
/// In a chain of nested `if`s that all fork, each one is reported. Fixing the
/// outermost one moves the next into position, so the reports clear one level
/// at a time.
class PreferGuardClauses extends AnalysisRule {
  static const code = LintCode(
    "prefer_guard_clauses",
    "Invert this 'if' into a guard clause that exits with '{0}'.",
    correctionMessage: "Try 'if (!condition) {0}', then move the body out one level.",
  );

  /// The fewest statements an `if` body needs before it's reported, not counting
  /// a final `return` or `throw`, unless it contains nested control flow.
  static const minimumStatements = 2;

  PreferGuardClauses()
      : super(
          name: "prefer_guard_clauses",
          description: "Use an early return, throw, or continue instead of an 'if' that wraps the rest of a body.",
        );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addBlockFunctionBody(this, _Visitor(this));
  }
}

/// How control leaves the body that a statement is the tail of.
enum _Exit {
  /// The statement is the tail of a function body: a guard would `return;`.
  functionReturn("return;"),

  /// The statement is the tail of a loop body: a guard would `continue;`.
  loopContinue("continue;");

  const _Exit(this.guard);

  /// The statement that a guard clause would exit with.
  final String guard;
}

class _Visitor extends SimpleAstVisitor<void> {
  /// The longest trailing statement that's quoted in full in a diagnostic.
  static const _maxQuotedLength = 40;

  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {
    final exit = _allowsBareReturn(node) ? _Exit.functionReturn : null;
    _scan(node.block, tail: exit, inSwitchCase: false);
  }

  /// Whether a bare `return;` is allowed in [body], given its function's
  /// declared return type.
  bool _allowsBareReturn(BlockFunctionBody body) {
    if (body.isGenerator) {
      return true;
    }

    final DartType? returnType;
    switch (body.parent) {
      case ConstructorDeclaration():
        return true;
      case MethodDeclaration(isSetter: true):
        return true;
      case MethodDeclaration(:final declaredFragment):
        returnType = declaredFragment?.element.returnType;
      case FunctionExpression(:final staticType):
        returnType = staticType is FunctionType ? staticType.returnType : null;
      default:
        return false;
    }

    if (returnType is VoidType) {
      return true;
    }
    if (!body.isAsynchronous || returnType is! InterfaceType) {
      return false;
    }
    return (returnType.isDartAsyncFuture || returnType.isDartAsyncFutureOr) &&
        returnType.typeArguments.single is VoidType;
  }

  /// Checks [statement], and every statement nested inside it, for an `if`
  /// that could become a guard clause.
  ///
  /// [tail] is how control leaves the enclosing body when [statement] is in
  /// tail position, or `null` when something else can run after [statement].
  ///
  /// [inSwitchCase] is whether [statement] is inside a `switch` case, where no
  /// guard clause that exits the function is suggested.
  void _scan(Statement statement, {required _Exit? tail, required bool inSwitchCase}) {
    switch (statement) {
      case Block(:final statements):
        for (var i = 0; i < statements.length; i += 1) {
          final child = statements[i];
          final childTail = tail != null && _isFollowedOnlyByExit(statements, i, tail) ? tail : null;
          if (child is IfStatement && childTail == null && !inSwitchCase && i == statements.length - 2) {
            _checkTrailingExit(child, statements.last);
          }
          _scan(child, tail: childTail, inSwitchCase: inSwitchCase);
        }
      case IfStatement():
        if (tail != null && _isGuardCandidate(statement, requireExitingBody: false)) {
          _report(statement, tail.guard);
        }
        _scan(statement.thenStatement, tail: tail, inSwitchCase: inSwitchCase);
        final elseStatement = statement.elseStatement;
        if (elseStatement != null) {
          // An `else if` without an `else` would need its guard clause inside
          // the outer `else`, which isn't an improvement.
          _scan(elseStatement, tail: elseStatement is IfStatement ? null : tail, inSwitchCase: inSwitchCase);
        }
      case TryStatement():
        _scan(statement.body, tail: tail, inSwitchCase: inSwitchCase);
        for (final catchClause in statement.catchClauses) {
          _scan(catchClause.body, tail: tail, inSwitchCase: inSwitchCase);
        }
        final finallyBlock = statement.finallyBlock;
        if (finallyBlock != null) {
          _scan(finallyBlock, tail: null, inSwitchCase: inSwitchCase);
        }
      case ForStatement(:final body):
      case WhileStatement(:final body):
      case DoStatement(:final body):
        // A `continue;` guard is fine in a loop inside a switch case, because
        // it doesn't leave the case. A trailing `return` or `throw` still does.
        _scan(body, tail: _Exit.loopContinue, inSwitchCase: inSwitchCase);
      case SwitchStatement(:final members):
        for (final member in members) {
          for (final caseStatement in member.statements) {
            _scan(caseStatement, tail: null, inSwitchCase: true);
          }
        }
      case LabeledStatement(statement: final labeled):
        _scan(labeled, tail: null, inSwitchCase: inSwitchCase);
      default:
        // No nested statements, other than in nested functions, which are
        // checked on their own.
        break;
    }
  }

  /// Reports [node] if its body ends with a `return` or `throw`, and it's
  /// followed only by [next], another `return` or `throw`.
  void _checkTrailingExit(IfStatement node, Statement next) {
    if (!_isReturnOrThrow(next) || !_isGuardCandidate(node, requireExitingBody: true)) {
      return;
    }

    final source = next.toSource();
    _report(node, source.length <= _maxQuotedLength ? source : "${source.substring(0, _maxQuotedLength)}…");
  }

  void _report(IfStatement node, String guard) {
    rule.reportAtOffset(
      node.ifKeyword.offset,
      node.rightParenthesis.end - node.ifKeyword.offset,
      arguments: [guard],
    );
  }

  /// Whether `statements[index]` is the last statement, or is followed only by
  /// a bare [exit] statement.
  bool _isFollowedOnlyByExit(List<Statement> statements, int index, _Exit exit) {
    final last = statements.length - 1;
    if (index == last) {
      return true;
    }
    if (index != last - 1) {
      return false;
    }

    final next = statements[last];
    return switch (exit) {
      _Exit.functionReturn => next is ReturnStatement && next.expression == null,
      _Exit.loopContinue => next is ContinueStatement && next.label == null,
    };
  }

  /// Whether [node] has the shape of an `if` that should become a guard
  /// clause, given that its position allows one.
  ///
  /// When [requireExitingBody] is true, the body must end with a `return` or
  /// `throw`.
  bool _isGuardCandidate(IfStatement node, {required bool requireExitingBody}) {
    if (node.elseStatement != null) {
      return false;
    }
    if (node.caseClause != null) {
      // `if (x case final y?)` binds variables for its body, so it can't simply
      // be inverted.
      return false;
    }
    final parent = node.parent;
    if (parent is IfStatement && parent.elseStatement == node) {
      // An `else if`.
      return false;
    }

    final body = node.thenStatement;
    var statements = body is Block ? body.statements : [body];
    final endsWithExit = statements.isNotEmpty && _isReturnOrThrow(statements.last);
    if (requireExitingBody && !endsWithExit) {
      return false;
    }
    if (endsWithExit) {
      statements = statements.sublist(0, statements.length - 1);
    }
    if (!_Fork.isIn(body)) {
      // Without a fork, the `if` only adds an optional step to a single
      // execution path, and a guard clause would hide that.
      return false;
    }
    return statements.length >= PreferGuardClauses.minimumStatements || statements.any(_isControlFlow);
  }

  bool _isReturnOrThrow(Statement statement) =>
      statement is ReturnStatement || (statement is ExpressionStatement && statement.expression is ThrowExpression);

  bool _isControlFlow(Statement statement) => switch (statement) {
        Block() ||
        IfStatement() ||
        ForStatement() ||
        WhileStatement() ||
        DoStatement() ||
        SwitchStatement() ||
        TryStatement() =>
          true,
        _ => false,
      };
}

/// Finds a fork in execution paths within a statement: somewhere that control
/// either leaves the statement early, or splits into alternatives.
///
/// Forks are a `return`, a `throw` statement, a `break` or `continue` that
/// leaves the statement, an `if` with an `else`, and a `switch`. Nested
/// functions aren't searched.
class _Fork extends RecursiveAstVisitor<void> {
  /// Whether [statement] contains a fork.
  static bool isIn(Statement statement) {
    final finder = _Fork();
    statement.accept(finder);
    return finder._found;
  }

  var _found = false;

  /// How many loops, inside the searched statement, enclose the current node.
  var _loopDepth = 0;

  @override
  void visitReturnStatement(ReturnStatement node) => _found = true;

  @override
  void visitExpressionStatement(ExpressionStatement node) {
    if (node.expression is ThrowExpression) {
      _found = true;
    }
  }

  @override
  void visitBreakStatement(BreakStatement node) {
    // A `break` inside a `switch` doesn't matter: the `switch` is a fork anyway.
    if (node.label != null || _loopDepth == 0) {
      _found = true;
    }
  }

  @override
  void visitContinueStatement(ContinueStatement node) {
    if (node.label != null || _loopDepth == 0) {
      _found = true;
    }
  }

  @override
  void visitIfStatement(IfStatement node) {
    if (node.elseStatement != null) {
      _found = true;
      return;
    }
    super.visitIfStatement(node);
  }

  @override
  void visitSwitchStatement(SwitchStatement node) => _found = true;

  @override
  void visitForStatement(ForStatement node) => _inLoop(() => super.visitForStatement(node));

  @override
  void visitWhileStatement(WhileStatement node) => _inLoop(() => super.visitWhileStatement(node));

  @override
  void visitDoStatement(DoStatement node) => _inLoop(() => super.visitDoStatement(node));

  @override
  void visitFunctionExpression(FunctionExpression node) {
    // A nested function's exits don't fork this one.
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    // A nested function's exits don't fork this one.
  }

  void _inLoop(void Function() visit) {
    _loopDepth += 1;
    visit();
    _loopDepth -= 1;
  }
}
