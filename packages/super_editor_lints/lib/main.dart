import "package:analysis_server_plugin/plugin.dart";
import "package:analysis_server_plugin/registry.dart";
import "package:super_editor_lints/src/rules/avoid_local_functions.dart";
import "package:super_editor_lints/src/rules/avoid_unnecessary_static_methods.dart";
import "package:super_editor_lints/src/rules/prefer_guard_clauses.dart";
import "package:super_editor_lints/src/rules/sort_statics_and_constructors_first.dart";

/// The plugin instance that the Dart analysis server loads.
final plugin = SuperEditorLintsPlugin();

/// Analyzer plugin with custom lint rules for the super_editor repo.
class SuperEditorLintsPlugin extends Plugin {
  @override
  String get name => "super_editor_lints";

  @override
  void register(PluginRegistry registry) {
    registry
      ..registerLintRule(AvoidLocalFunctions())
      ..registerLintRule(AvoidUnnecessaryStaticMethods())
      ..registerLintRule(PreferGuardClauses())
      ..registerLintRule(SortStaticsAndConstructorsFirst());
  }
}
