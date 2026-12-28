import "package:attributed_text/attributed_text.dart";
import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/presentation/component_styler.dart";
import "package:super_editor/src/presentation/invalidation.dart";
import "package:super_editor/src/presentation/node_component_builder.dart";

/// Incrementally produces [SingleColumnLayoutViewModel]s for a
/// [SingleColumnDocumentLayout] by caching each pipeline stage per node ID and
/// recomputing only dirty nodes on document, style, or selection changes.
///
/// Compared to [SingleColumnLayoutPresenter]:
/// - Stage 0 ([componentBuilders]) rebuilds base view models only for nodes
///   directly changed in a [DocumentChangeLog] plus any nodes reported by
///   [NodeComponentBuilder.computeInvalidation].
/// - Each [ComponentStyler] in [stylers] styles only dirty nodes from earlier
///   stages plus its own [ComponentStyler.computeInvalidation] and external
///   [ComponentStyler.markNodesDirty] / [ComponentStyler.markAllDirty] calls.
/// - Equal stage outputs stop propagating downstream (early cutoff).
/// - In-place edits update the layout view model and notify matching per-node
///   widget listeners in O(dirty) without scanning untouched nodes.
class DocumentPresenter implements DocumentLayoutPresenter {
  DocumentPresenter({
    required this._document,
    required this._componentBuilders,
    required List<ComponentStyler> stylers,
  })  : _stylers = stylers,
        _stylerCaches = List.generate(
          stylers.length,
          (_) => <String, SingleColumnLayoutComponentViewModel?>{},
        ),
        _pendingDirtyNodesByStyler = List.generate(
          stylers.length,
          (_) => <String>{},
        ),
        _pendingAllDirtyByStyler = List.filled(stylers.length, false) {
    _attachStylers();
    _buildInitialViewModel();
    _document.addListener(_onDocumentChange);
  }

  final Document _document;
  final List<ComponentBuilder> _componentBuilders;
  final List<ComponentStyler> _stylers;

  // Per-stage caches indexed by nodeId.
  final Map<String, SingleColumnLayoutComponentViewModel> _baseCache = {};
  final List<Map<String, SingleColumnLayoutComponentViewModel?>> _stylerCaches;

  // Topology snapshot as of the last completed presentation pass.
  List<String> _orderedNodeIds = [];
  Map<String, int> _nodeIndexById = {};
  Map<String, String?> _blockTypeByNodeId = {};

  // Live storage backing `_viewModel`.
  List<SingleColumnLayoutComponentViewModel> _visibleViewModels = [];
  Map<String, SingleColumnLayoutComponentViewModel> _visibleViewModelsByNodeId = {};
  Map<String, int> _visibleIndexByNodeId = {};
  EdgeInsetsGeometry _documentPadding = EdgeInsets.zero;

  late SingleColumnLayoutViewModel _viewModel;

  // Pending invalidations accumulated since the last `updateViewModel()`.
  final List<DocumentChange> _pendingDocumentChanges = [];
  final List<Set<String>> _pendingDirtyNodesByStyler;
  final List<bool> _pendingAllDirtyByStyler;
  var _isDirty = false;

  final _listeners = <SingleColumnLayoutPresenterChangeListener>{};
  final _nodeListeners = <String, Set<VoidCallback>>{};

  @override
  bool get isDirty => _isDirty;

  @override
  SingleColumnLayoutViewModel get viewModel => _viewModel;

  @override
  void dispose() {
    _listeners.clear();
    _nodeListeners.clear();
    _document.removeListener(_onDocumentChange);
    for (final styler in _stylers) {
      styler.dispose();
    }
  }

  @override
  void addChangeListener(SingleColumnLayoutPresenterChangeListener listener) {
    _listeners.add(listener);
  }

  @override
  void removeChangeListener(SingleColumnLayoutPresenterChangeListener listener) {
    _listeners.remove(listener);
  }

  @override
  void addNodeChangeListener(String nodeId, VoidCallback listener) {
    _nodeListeners.putIfAbsent(nodeId, () => <VoidCallback>{}).add(listener);
  }

  @override
  void removeNodeChangeListener(String nodeId, VoidCallback listener) {
    final listenersForNode = _nodeListeners[nodeId];
    if (listenersForNode == null) {
      return;
    }

    listenersForNode.remove(listener);
    if (listenersForNode.isEmpty) {
      _nodeListeners.remove(nodeId);
    }
  }

  void _attachStylers() {
    for (var i = 0; i < _stylers.length; i += 1) {
      final stylerIndex = i;
      _stylers[i].attachInvalidationCallbacks(
        onNodesDirty: (nodeIds) {
          _pendingDirtyNodesByStyler[stylerIndex].addAll(nodeIds);
          _markPresenterDirty();
        },
        onAllDirty: () {
          _pendingAllDirtyByStyler[stylerIndex] = true;
          _markPresenterDirty();
        },
      );
    }
  }

  void _onDocumentChange(DocumentChangeLog changeLog) {
    editorLayoutLog.info("The document changed (${changeLog.changes.length} events). Marking DocumentPresenter dirty.");
    _pendingDocumentChanges.addAll(changeLog.changes);
    _markPresenterDirty();
  }

  void _markPresenterDirty() {
    if (_isDirty) {
      return;
    }

    _isDirty = true;
    for (final listener in _listeners.toList()) {
      listener.onPresenterMarkedDirty();
    }
  }

  void _buildInitialViewModel() {
    _refreshTopologySnapshot();

    // Stage 0: build base view models for all initial nodes.
    for (final node in _document) {
      _baseCache[node.id] = _buildBaseViewModel(node);
    }

    // Stages 1..K: style all initial nodes through each ComponentStyler.
    EdgeInsetsGeometry padding = EdgeInsets.zero;
    for (var i = 0; i < _stylers.length; i += 1) {
      final styler = _stylers[i];
      padding = styler.resolveDocumentPadding(_document, padding);
      styler.onBeforeStylePass(_document);

      final inputCache = i == 0 ? _baseCache : _stylerCaches[i - 1];
      final outputCache = _stylerCaches[i];
      for (final node in _document) {
        final inputViewModel = inputCache[node.id];
        outputCache[node.id] = inputViewModel == null ? null : styler.styleComponent(_document, node, inputViewModel);
      }

      styler.onAfterStylePass(_document);
    }

    _documentPadding = padding;
    _rebuildVisibleViewModels();
  }

  @override
  void updateViewModel() {
    if (!_isDirty) {
      editorLayoutLog.fine("DocumentPresenter is already up to date.");
      return;
    }

    // Snapshot and clear pending invalidations before running stylers or
    // notifying listeners so any re-entrant changes schedule another pass.
    final pendingChanges = List<DocumentChange>.of(_pendingDocumentChanges);
    _pendingDocumentChanges.clear();

    final pendingStylerNodes = <Set<String>>[
      for (final set in _pendingDirtyNodesByStyler) Set<String>.of(set),
    ];
    for (final set in _pendingDirtyNodesByStyler) {
      set.clear();
    }

    final pendingStylerAll = List<bool>.of(_pendingAllDirtyByStyler);
    _pendingAllDirtyByStyler.fillRange(0, _pendingAllDirtyByStyler.length, false);

    _isDirty = false;

    DocumentChangeContext? changeContext;
    var hasStructuralDocumentChange = false;
    var rebuildAllBase = false;
    final directDirtyBase = <String>{};
    final removedIds = <String>{};

    if (pendingChanges.isNotEmpty) {
      changeContext = DocumentChangeContext(
        changeLog: DocumentChangeLog(pendingChanges),
        previousNodeOrder: _orderedNodeIds,
        previousNodeIndexById: _nodeIndexById,
        previousBlockTypeByNodeId: _blockTypeByNodeId,
      );

      for (final change in pendingChanges) {
        if (change is NodeInsertedEvent) {
          hasStructuralDocumentChange = true;
          directDirtyBase.add(change.nodeId);
        } else if (change is NodeRemovedEvent) {
          hasStructuralDocumentChange = true;
          removedIds.add(change.nodeId);
        } else if (change is NodeMovedEvent) {
          hasStructuralDocumentChange = true;
        } else if (change is NodeChangeEvent) {
          directDirtyBase.add(change.nodeId);
        } else {
          // Unknown document-wide change event: conservatively rebuild all.
          hasStructuralDocumentChange = true;
          rebuildAllBase = true;
        }
      }

      // Evict removed nodes that no longer exist in the document from all caches.
      for (final removedId in removedIds) {
        if (_document.getNodeById(removedId) != null) {
          continue;
        }
        _baseCache.remove(removedId);
        for (final cache in _stylerCaches) {
          cache.remove(removedId);
        }
      }

      // Collect cross-node base invalidations from NodeComponentBuilders.
      if (!rebuildAllBase) {
        for (final builder in _componentBuilders) {
          if (builder is! NodeComponentBuilder) {
            continue;
          }
          final scope = builder.computeInvalidation(_document, changeContext);
          if (scope.invalidateAll) {
            rebuildAllBase = true;
            break;
          }
          directDirtyBase.addAll(scope.nodeIds);
        }
      }
    }

    // Stage 0: rebuild only dirty base view models.
    final stage0ChangedIds = <String>{};
    if (rebuildAllBase || directDirtyBase.isNotEmpty) {
      final baseTargets = rebuildAllBase ? _document.map((node) => node.id) : directDirtyBase;
      for (final nodeId in baseTargets) {
        final node = _document.getNodeById(nodeId);
        if (node == null) {
          continue;
        }

        final previousBase = _baseCache[nodeId];
        final newBase = _buildBaseViewModel(node);
        _baseCache[nodeId] = newBase;

        final previousBlockType = _blockTypeByNodeId[nodeId];
        final currentBlockType = _blockTypeOf(node);

        if (previousBase == null ||
            previousBase.runtimeType != newBase.runtimeType ||
            previousBase != newBase ||
            previousBlockType != currentBlockType) {
          stage0ChangedIds.add(nodeId);
        }
      }
    }

    // Stages 1..K: run each ComponentStyler only on dirty nodes.
    var flowingDirtyIds = stage0ChangedIds;
    EdgeInsetsGeometry newPadding = EdgeInsets.zero;

    for (var i = 0; i < _stylers.length; i += 1) {
      final styler = _stylers[i];
      newPadding = styler.resolveDocumentPadding(_document, newPadding);

      var stylerAllDirty = pendingStylerAll[i];
      final stylerDirtyIds = pendingStylerNodes[i];

      if (changeContext != null && !stylerAllDirty) {
        final scope = styler.computeInvalidation(_document, changeContext);
        if (scope.invalidateAll) {
          stylerAllDirty = true;
        } else if (scope.nodeIds.isNotEmpty) {
          stylerDirtyIds.addAll(scope.nodeIds);
        }
      }

      final Iterable<String> dirtyForThisStyler;
      if (stylerAllDirty) {
        dirtyForThisStyler = _document.map((node) => node.id);
      } else if (flowingDirtyIds.isEmpty) {
        dirtyForThisStyler = stylerDirtyIds;
      } else if (stylerDirtyIds.isEmpty) {
        dirtyForThisStyler = flowingDirtyIds;
      } else {
        dirtyForThisStyler = <String>{...flowingDirtyIds, ...stylerDirtyIds};
      }

      if (dirtyForThisStyler.isEmpty) {
        flowingDirtyIds = const {};
        continue;
      }

      styler.onBeforeStylePass(_document);

      final nextFlowingDirty = <String>{};
      final inputCache = i == 0 ? _baseCache : _stylerCaches[i - 1];
      final outputCache = _stylerCaches[i];

      for (final nodeId in dirtyForThisStyler) {
        final node = _document.getNodeById(nodeId);
        if (node == null) {
          continue;
        }

        final hadPrevious = outputCache.containsKey(nodeId);
        final previousOutput = outputCache[nodeId];
        final inputViewModel = inputCache[nodeId];
        final newOutput = inputViewModel == null ? null : styler.styleComponent(_document, node, inputViewModel);
        outputCache[nodeId] = newOutput;

        if (!hadPrevious || previousOutput.runtimeType != newOutput.runtimeType || previousOutput != newOutput) {
          nextFlowingDirty.add(nodeId);
        }
      }

      styler.onAfterStylePass(_document);
      flowingDirtyIds = nextFlowingDirty;
    }

    final finalCache = _stylers.isEmpty ? _baseCache : _stylerCaches.last;
    final paddingChanged = _documentPadding != newPadding;
    _documentPadding = newPadding;

    // Check whether any touched node hid, unhid, or changed component type.
    final needsStructuralUpdate =
        hasStructuralDocumentChange || _hasVisibilityOrTypeChange(flowingDirtyIds, finalCache);

    if (!needsStructuralUpdate) {
      // Fast O(dirty) path: update only changed blockTypes and visible entries in place.
      if (rebuildAllBase) {
        for (final node in _document) {
          _blockTypeByNodeId[node.id] = _blockTypeOf(node);
        }
      } else {
        for (final nodeId in directDirtyBase) {
          final node = _document.getNodeById(nodeId);
          if (node == null) {
            continue;
          }
          _blockTypeByNodeId[nodeId] = _blockTypeOf(node);
        }
      }

      final changedComponents = <String>[];
      for (final nodeId in flowingDirtyIds) {
        final newFinal = finalCache[nodeId];
        if (newFinal == null) {
          continue;
        }
        final oldVisible = _visibleViewModelsByNodeId[nodeId];
        if (oldVisible == newFinal) {
          continue;
        }

        final visibleIndex = _visibleIndexByNodeId[nodeId]!;
        _visibleViewModels[visibleIndex] = newFinal;
        _visibleViewModelsByNodeId[nodeId] = newFinal;
        changedComponents.add(nodeId);
      }

      if (paddingChanged) {
        _viewModel = SingleColumnLayoutViewModel.indexed(
          padding: _documentPadding,
          componentViewModels: _visibleViewModels,
          viewModelsByNodeId: _visibleViewModelsByNodeId,
        );
      }

      _notifyListeners(
        paddingChanged: paddingChanged,
        addedComponents: const [],
        movedComponents: const [],
        changedComponents: changedComponents,
        removedComponents: const [],
      );
      return;
    }

    // Structural update path: refresh topology and diff old vs new visible list.
    final oldVisibleById = _visibleViewModelsByNodeId;
    final oldVisibleIndexById = _visibleIndexByNodeId;

    _refreshTopologySnapshot();
    _rebuildVisibleViewModels();

    final addedComponents = <String>[];
    final movedComponents = <String>[];
    final changedComponents = <String>[];
    final removedComponents = <String>[];

    final changeMap = <String, int>{
      for (final nodeId in oldVisibleById.keys) nodeId: -1,
    };

    for (var i = 0; i < _visibleViewModels.length; i += 1) {
      final newComponent = _visibleViewModels[i];
      final nodeId = newComponent.nodeId;
      final oldComponent = oldVisibleById[nodeId];

      if (oldComponent == null) {
        changeMap[nodeId] = 3;
        continue;
      }

      if (oldVisibleIndexById[nodeId] != i) {
        changeMap[nodeId] = 2;
        continue;
      }

      if (oldComponent == newComponent) {
        changeMap[nodeId] = 0;
        continue;
      }

      if (oldComponent.runtimeType == newComponent.runtimeType) {
        changeMap[nodeId] = 1;
        continue;
      }

      // Component changed type under the same node ID; treat as removal so
      // the layout re-flows the component subtree.
      changeMap[nodeId] = -1;
    }

    for (final entry in changeMap.entries) {
      switch (entry.value) {
        case -1:
          removedComponents.add(entry.key);
        case 0:
          break;
        case 1:
          changedComponents.add(entry.key);
        case 2:
          movedComponents.add(entry.key);
        case 3:
          addedComponents.add(entry.key);
      }
    }

    _notifyListeners(
      paddingChanged: paddingChanged,
      addedComponents: addedComponents,
      movedComponents: movedComponents,
      changedComponents: changedComponents,
      removedComponents: removedComponents,
    );
  }

  void _notifyListeners({
    required bool paddingChanged,
    required List<String> addedComponents,
    required List<String> movedComponents,
    required List<String> changedComponents,
    required List<String> removedComponents,
  }) {
    if (!paddingChanged &&
        addedComponents.isEmpty &&
        movedComponents.isEmpty &&
        changedComponents.isEmpty &&
        removedComponents.isEmpty) {
      editorLayoutLog.fine("Nothing changed in DocumentPresenter view model. Skipping notifications.");
      return;
    }

    for (final listener in _listeners.toList()) {
      listener.onViewModelChange(
        addedComponents: addedComponents,
        movedComponents: movedComponents,
        changedComponents: changedComponents,
        removedComponents: removedComponents,
      );
    }

    for (final nodeId in changedComponents) {
      final listenersForNode = _nodeListeners[nodeId];
      if (listenersForNode == null) {
        continue;
      }
      for (final listener in listenersForNode.toList()) {
        listener();
      }
    }
  }

  SingleColumnLayoutComponentViewModel _buildBaseViewModel(DocumentNode node) {
    for (final builder in _componentBuilders) {
      final viewModel = builder.createViewModel(_document, node);
      if (viewModel != null) {
        return viewModel;
      }
    }
    throw Exception("Couldn't find ComponentBuilder to create view model for document node: ${node.runtimeType}");
  }

  void _refreshTopologySnapshot() {
    final newOrder = <String>[];
    final newIndices = <String, int>{};
    final newBlockTypes = <String, String?>{};

    var index = 0;
    for (final node in _document) {
      newOrder.add(node.id);
      newIndices[node.id] = index;
      newBlockTypes[node.id] = _blockTypeOf(node);
      index += 1;
    }

    _orderedNodeIds = newOrder;
    _nodeIndexById = newIndices;
    _blockTypeByNodeId = newBlockTypes;
  }

  void _rebuildVisibleViewModels() {
    final finalCache = _stylers.isEmpty ? _baseCache : _stylerCaches.last;
    final visible = <SingleColumnLayoutComponentViewModel>[];
    final visibleById = <String, SingleColumnLayoutComponentViewModel>{};
    final visibleIndexById = <String, int>{};

    for (final nodeId in _orderedNodeIds) {
      final viewModel = finalCache[nodeId];
      if (viewModel == null) {
        continue;
      }
      visibleIndexById[nodeId] = visible.length;
      visible.add(viewModel);
      visibleById[nodeId] = viewModel;
    }

    _visibleViewModels = visible;
    _visibleViewModelsByNodeId = visibleById;
    _visibleIndexByNodeId = visibleIndexById;
    _viewModel = SingleColumnLayoutViewModel.indexed(
      padding: _documentPadding,
      componentViewModels: _visibleViewModels,
      viewModelsByNodeId: _visibleViewModelsByNodeId,
    );
  }

  bool _hasVisibilityOrTypeChange(
    Set<String> dirtyNodeIds,
    Map<String, SingleColumnLayoutComponentViewModel?> finalCache,
  ) {
    for (final nodeId in dirtyNodeIds) {
      final oldVisible = _visibleViewModelsByNodeId[nodeId];
      final newFinal = finalCache[nodeId];
      if ((oldVisible == null) != (newFinal == null)) {
        return true;
      }
      if (oldVisible != null && newFinal != null && oldVisible.runtimeType != newFinal.runtimeType) {
        return true;
      }
    }
    return false;
  }

  String? _blockTypeOf(DocumentNode node) {
    return (node.getMetadataValue(NodeMetadata.blockType) as NamedAttribution?)?.name;
  }
}
