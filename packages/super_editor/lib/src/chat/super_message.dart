import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/src/chat/super_message_android_overlays.dart";
import "package:super_editor/src/chat/super_message_android_touch_interactor.dart";
import "package:super_editor/src/chat/super_message_ios_overlays.dart";
import "package:super_editor/src/chat/super_message_ios_touch_interactor.dart";
import "package:super_editor/src/chat/super_message_keyboard_interactor.dart";
import "package:super_editor/src/chat/super_message_mouse_interactor.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/document_debug_paint.dart";
import "package:super_editor/src/core/document_interaction.dart";
import "package:super_editor/src/core/document_layout.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/core/styles.dart";
import "package:super_editor/src/default_editor/default_document_editor.dart";
import "package:super_editor/src/default_editor/layout_single_column/_layout.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/default_editor/layout_single_column/_styler_per_component.dart";
import "package:super_editor/src/default_editor/layout_single_column/_styler_shylesheet.dart";
import "package:super_editor/src/default_editor/layout_single_column/_styler_user_selection.dart";
import "package:super_editor/src/default_editor/multi_node_editing.dart";
import "package:super_editor/src/default_editor/super_editor.dart"
    show SuperEditor, SuperEditorPlugin, defaultComponentBuilders, defaultInlineTextStyler;
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/default_editor/text/custom_underlines.dart";
import "package:super_editor/src/infrastructure/content_layers.dart";
import "package:super_editor/src/infrastructure/content_layers_for_boxes.dart";
import "package:super_editor/src/infrastructure/document_context.dart";
import "package:super_editor/src/infrastructure/document_gestures_interaction_overrides.dart";
import "package:super_editor/src/infrastructure/documents/selection_leader_document_layer.dart";
import "package:super_editor/src/infrastructure/flutter/empty_box.dart";
import "package:super_editor/src/infrastructure/keyboard.dart";
import "package:super_editor/src/infrastructure/platforms/ios/ios_document_controls.dart";
import "package:super_editor/src/infrastructure/platforms/mobile_documents.dart";
import "package:super_editor/src/presentation/presentation.dart";
import "package:super_editor/src/super_reader/read_only_document_keyboard_interactor.dart";
import "package:super_editor/src/super_reader/super_reader.dart";

/// A chat message widget.
///
/// This widget displays an entire rich-text document, laid out as a column.
/// This widget can be used to display simple, short, plain-text chat messages,
/// as well as multi-paragraph, rich-text messages with interspersed images,
/// list items, etc.
///
/// This message pulls its content from the given [editor]'s [Document]. An
/// [editor] is required whether this widget is used to display a read-only messages,
/// or an editable message. This is because, especially in the case of AI, a
/// message that is read-only for the user may be editable by some other actor.
class SuperMessage extends StatefulWidget {
  SuperMessage({
    super.key,
    this.focusNode,
    this.tapRegionGroupId,
    required this.editor,
    SuperMessageStyles? styles,
    this.customStylePhases = const [],
    this.componentStylers = const [],
    this.useIncrementalPresenter = false,
    this.documentUnderlayBuilders = const [],
    this.documentOverlayBuilders = defaultSuperMessageDocumentOverlayBuilders,
    this.selectionLayerLinks,
    this.contentTapDelegateFactories = const [superMessageLaunchLinkTapHandlerFactory],
    this.gestureMode,
    this.overlayController,
    List<DocumentKeyboardAction>? keyboardActions,
    this.createOverlayControlsClipper,
    List<ComponentBuilder> componentBuilders = defaultComponentBuilders,
    List<NodeComponentBuilder>? nodeComponentBuilders,
    this.plugins = const {},
    this.debugPaint = const DebugPaintConfig(),
  })  : assert(
          componentStylers.isEmpty || customStylePhases.isEmpty,
          "Provide either componentStylers (incremental presenter) or customStylePhases (legacy presenter), not both.",
        ),
        styles = styles ?? SuperMessageStyles.lightAndDark(),
        keyboardActions = keyboardActions ?? superMessageDefaultKeyboardActions,
        _explicitIncrementalOptIn =
            useIncrementalPresenter || componentStylers.isNotEmpty || nodeComponentBuilders != null,
        componentBuilders = [
          for (final plugin in plugins) ...plugin.componentBuilders,
          if (nodeComponentBuilders != null) ...nodeComponentBuilders else ...componentBuilders,
        ];

  final FocusNode? focusNode;

  /// {@template super_message_tap_region_group_id}
  /// A group ID for a tap region that surrounds the message and also surrounds any
  /// related widgets, such as drag handles and a toolbar.
  ///
  /// When the message is inside a [TapRegion], tapping at a drag handle causes
  /// [TapRegion.onTapOutside] to be called. To prevent that, provide a
  /// [tapRegionGroupId] with the same value as the ancestor [TapRegion] groupId.
  /// {@endtemplate}
  final String? tapRegionGroupId;

  final Editor editor;

  final SuperMessageStyles styles;

  /// Custom style phases that are added to the standard style phases.
  ///
  /// Documents are styled in a series of phases. A number of such
  /// phases are applied, automatically, e.g., text styles, per-component
  /// styles, and content selection styles.
  ///
  /// [customStylePhases] are added after the standard style phases. You can
  /// use custom style phases to apply styles that aren't supported with
  /// [stylesheet]s.
  ///
  /// You can also use them to apply styles to your custom [DocumentNode]
  /// types that aren't supported by [SuperMessage]. For example, [SuperMessage]
  /// doesn't include support for tables within documents, but you could
  /// implement a `TableNode` for that purpose. You may then want to make your
  /// table styleable. To accomplish this, you add a custom style phase that
  /// knows how to interpret and apply table styles for your visual table component.
  final List<SingleColumnLayoutStylePhase> customStylePhases;

  /// Incremental per-node [ComponentStyler]s applied after the standard stylers
  /// when using [DocumentPresenter].
  final List<ComponentStyler> componentStylers;

  /// Whether to use the incremental [DocumentPresenter] instead of the legacy
  /// [SingleColumnLayoutPresenter].
  final bool useIncrementalPresenter;

  final bool _explicitIncrementalOptIn;

  /// Layers that are displayed beneath the document layout, aligned
  /// with the location and size of the document layout.
  final List<SuperMessageDocumentLayerBuilder> documentUnderlayBuilders;

  /// Layers that are displayed on top of the document layout, aligned
  /// with the location and size of the document layout.
  final List<SuperMessageDocumentLayerBuilder> documentOverlayBuilders;

  /// Leader links that connect leader widgets near the user's selection
  /// to carets, handles, and other things that want to follow the selection.
  ///
  /// These links are always created and used within [SuperEditor]. By providing
  /// an explicit [selectionLayerLinks], external widgets can also follow the
  /// user's selection.
  final SelectionLayerLinks? selectionLayerLinks;

  /// List of factories that create a [ContentTapDelegate], which is given an
  /// opportunity to respond to taps on content before the editor, itself.
  ///
  /// A [ContentTapDelegate] might be used, for example, to launch a URL
  /// when a user taps on a link.
  ///
  /// If a handler returns [TapHandlingInstruction.halt], no subsequent handlers
  /// nor the default tap behavior will be executed.
  final List<SuperMessageContentTapDelegateFactory> contentTapDelegateFactories;

  /// The gesture mode, e.g., mouse or touch.
  final DocumentGestureMode? gestureMode;

  /// Shows, hides, and positions a floating toolbar and magnifier.
  final MagnifierAndToolbarController? overlayController;

  /// All actions that this editor takes in response to key
  /// events, e.g., text entry, newlines, character deletion,
  /// copy, paste, etc.
  ///
  /// These actions are only used when in [TextInputSource.keyboard]
  /// mode.
  final List<DocumentKeyboardAction> keyboardActions;

  /// Creates a clipper that applies to overlay controls, like drag
  /// handles, magnifiers, and popover toolbars, preventing the overlay
  /// controls from appearing outside the given clipping region.
  ///
  /// If no clipper factory method is provided, then the overlay controls
  /// will be allowed to appear anywhere in the overlay in which they sit
  /// (probably the entire screen).
  final CustomClipper<Rect> Function(BuildContext overlayContext)? createOverlayControlsClipper;

  /// Component builders for the message's nodes, preceded by those of every
  /// plugin in [plugins].
  final List<ComponentBuilder> componentBuilders;

  /// Plugins that add behaviors to this message and its [editor].
  ///
  /// Each plugin is attached to [editor] while this message shows it, and its
  /// UI extensions, such as keyboard actions, component builders, and document
  /// layers, are added to this message.
  final Set<SuperMessagePlugin> plugins;

  final DebugPaintConfig debugPaint;

  @override
  State<SuperMessage> createState() => _SuperMessageState();
}

class _SuperMessageState extends State<SuperMessage> {
  late FocusNode _focusNode;

  late DocumentContext _messageContext;

  final GlobalKey<State<StatefulWidget>> _documentLayoutKey = GlobalKey(debugLabel: "SuperMessage-DocumentLayout");

  Brightness? _mostRecentPresenterBrightness;
  DocumentLayoutPresenter? _presenter;
  final _customUnderlineStyler = CustomUnderlineStyler();

  List<ContentTapDelegate> _contentTapHandlers = [];

  // Leader links that connect leader widgets near the user's selection
  // to carets, handles, and other things that want to follow the selection.
  late SelectionLayerLinks _selectionLinks;

  final _iOSControlsController = SuperMessageIosControlsController();
  final _androidControlsController = SuperMessageAndroidControlsController();

  @override
  void initState() {
    super.initState();

    _focusNode = widget.focusNode ?? FocusNode(debugLabel: "SuperMessage");
    _focusNode.addListener(_onFocusChange);

    _selectionLinks = widget.selectionLayerLinks ?? SelectionLayerLinks();

    _attachPlugins(widget.plugins, widget.editor);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final brightness = MediaQuery.platformBrightnessOf(context);
    if (brightness != _mostRecentPresenterBrightness) {
      _mostRecentPresenterBrightness = brightness;
      _initializePresenter();
    }
  }

  @override
  void didUpdateWidget(covariant SuperMessage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.focusNode != oldWidget.focusNode) {
      _focusNode.removeListener(_onFocusChange);
      if (oldWidget.focusNode == null) {
        _focusNode.dispose();
      }

      _focusNode = widget.focusNode ?? FocusNode(debugLabel: "SuperMessage");
      _focusNode.addListener(_onFocusChange);

      // Plugins that are staying attached need to know about the new focus node.
      // Plugins that attach below are told about it when they attach.
      for (final plugin in widget.plugins.intersection(oldWidget.plugins)) {
        plugin.onFocusChange(_focusNode);
      }
    }

    if (widget.editor != oldWidget.editor) {
      _detachPlugins(oldWidget.plugins, oldWidget.editor);
      _attachPlugins(widget.plugins, widget.editor);
    } else {
      // The editor didn't change, but the plugin set may have.
      _detachPlugins(oldWidget.plugins.difference(widget.plugins), widget.editor);
      _attachPlugins(widget.plugins.difference(oldWidget.plugins), widget.editor);
    }

    if (widget.editor != oldWidget.editor ||
        widget._explicitIncrementalOptIn != oldWidget._explicitIncrementalOptIn ||
        !const SetEquality<SuperMessagePlugin>().equals(widget.plugins, oldWidget.plugins) ||
        widget.styles != oldWidget.styles ||
        !const DeepCollectionEquality().equals(widget.customStylePhases, oldWidget.customStylePhases) ||
        !const DeepCollectionEquality().equals(widget.componentStylers, oldWidget.componentStylers) ||
        !const DeepCollectionEquality().equals(widget.componentBuilders, oldWidget.componentBuilders)) {
      _initializePresenter();
    }

    if (widget.selectionLayerLinks != oldWidget.selectionLayerLinks) {
      _selectionLinks = widget.selectionLayerLinks ?? SelectionLayerLinks();
    }
  }

  @override
  void dispose() {
    _presenter?.dispose();

    _focusNode.removeListener(_onFocusChange);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }

    for (final handler in _contentTapHandlers) {
      handler.dispose();
    }

    _detachPlugins(widget.plugins, widget.editor);

    _iOSControlsController.dispose();

    super.dispose();
  }

  void _attachPlugins(Iterable<SuperMessagePlugin> plugins, Editor editor) {
    for (final plugin in plugins) {
      plugin
        .._attachToSuperMessage(editor)
        // Tell the plugin the focus state at the time it attaches.
        ..onFocusChange(_focusNode);
    }
  }

  void _detachPlugins(Iterable<SuperMessagePlugin> plugins, Editor editor) {
    for (final plugin in plugins) {
      plugin._detachFromSuperMessage(editor);
    }
  }

  void _initializePresenter() {
    if (_presenter != null) {
      _presenter!.dispose();
    }

    final isDark = _mostRecentPresenterBrightness == Brightness.dark;
    final stylesheet = isDark ? widget.styles.darkStylesheet : widget.styles.lightStylesheet;
    final selectionStyles = isDark ? widget.styles.darkSelectionStyles : widget.styles.lightSelectionStyles;

    if (widget._explicitIncrementalOptIn) {
      _presenter = DocumentPresenter(
        document: widget.editor.document,
        componentBuilders: widget.componentBuilders,
        stylers: [
          StylesheetComponentStyler(stylesheet: stylesheet),
          CustomComponentStylesStyler(),
          CustomUnderlineComponentStyler(),
          ...widget.componentStylers,
          SelectionComponentStyler(
            document: widget.editor.document,
            selection: widget.editor.composer.selectionNotifier,
            selectionStyles: selectionStyles,
            selectedTextColorStrategy: stylesheet.selectedTextColorStrategy,
          ),
          for (final plugin in widget.plugins) //
            ...plugin.appendedComponentStylers,
        ],
      );
    } else {
      _presenter = SingleColumnLayoutPresenter(
        document: widget.editor.document,
        componentBuilders: widget.componentBuilders,
        pipeline: [
          SingleColumnStylesheetStyler(stylesheet: stylesheet),
          SingleColumnLayoutCustomComponentStyler(),
          _customUnderlineStyler,
          ...widget.customStylePhases,
          // Selection changes are very volatile. Put that phase last, just
          // before the phases plugins want at the end, to minimize view model
          // recalculations.
          SingleColumnLayoutSelectionStyler(
            document: widget.editor.document,
            selection: widget.editor.composer.selectionNotifier,
            selectionStyles: selectionStyles,
            selectedTextColorStrategy: stylesheet.selectedTextColorStrategy,
          ),
          for (final plugin in widget.plugins) //
            ...plugin.appendedStylePhases,
        ],
      );
    }

    _messageContext = DocumentContext(
      editor: widget.editor,
      getDocumentLayout: () => _documentLayoutKey.currentState! as DocumentLayout,
    );

    // Dispose previous tap handlers and create new handlers for our new context.
    for (final handler in _contentTapHandlers) {
      handler.dispose();
    }

    _contentTapHandlers = widget.contentTapDelegateFactories.map((factory) => factory.call(_messageContext)).toList();
  }

  void _onFocusChange() {
    for (final plugin in widget.plugins) {
      plugin.onFocusChange(_focusNode);
    }

    if (!_focusNode.hasFocus && widget.editor.composer.selection != null) {
      // This message doesn't have focus. Clear the selection.
      widget.editor.execute([
        const ClearSelectionRequest(),
      ]);
    }
  }

  /// The tap handlers this message created, followed by those its plugins own.
  List<ContentTapDelegate> get _allContentTapHandlers => [
        ..._contentTapHandlers,
        for (final plugin in widget.plugins) //
          ...plugin.contentTapHandlers,
      ];

  DocumentGestureMode get _gestureMode {
    if (widget.gestureMode != null) {
      return widget.gestureMode!;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return DocumentGestureMode.android;
      case TargetPlatform.iOS:
        return DocumentGestureMode.iOS;
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return DocumentGestureMode.mouse;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SuperMessageKeyboardInteractor(
      // Note: This widget adds a `Focus` widget, internally.
      focusNode: _focusNode,
      messageContext: _messageContext,
      keyboardActions: [
        for (final plugin in widget.plugins) //
          ...plugin.keyboardActions,
        ...widget.keyboardActions,
      ],
      child: Builder(builder: (context) {
        return _buildGestureInteractor(
          context,
          child: IntrinsicWidth(
            child: BoxContentLayers(
              content: (onBuildScheduled) => SingleColumnDocumentLayout(
                key: _documentLayoutKey,
                presenter: _presenter!,
                componentBuilders: widget.componentBuilders,
                onBuildScheduled: onBuildScheduled,
                wrapWithSliverAdapter: false,
                showDebugPaint: widget.debugPaint.layout,
              ),
              underlays: [
                // Add all underlays from plugins.
                for (final plugin in widget.plugins) //
                  for (final underlayBuilder in plugin.documentUnderlayBuilders) //
                    (context) => underlayBuilder.build(context, _messageContext),
                // Add any underlays that were provided by the client.
                for (final underlayBuilder in widget.documentUnderlayBuilders) //
                  (context) => underlayBuilder.build(context, _messageContext),
              ],
              overlays: [
                // Layer that positions and sizes leader widgets at the bounds
                // of the users selection so that carets, handles, toolbars, and
                // other things can follow the selection.
                (context) => _SelectionLeadersDocumentLayerBuilder(
                      links: _selectionLinks,
                    ).build(context, _messageContext),
                // Add all overlays from plugins.
                for (final plugin in widget.plugins) //
                  for (final overlayBuilder in plugin.documentOverlayBuilders) //
                    (context) => overlayBuilder.build(context, _messageContext),
                // Add any overlays that were provided by the client.
                for (final overlayBuilder in widget.documentOverlayBuilders) //
                  (context) => overlayBuilder.build(context, _messageContext),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildGestureInteractor(BuildContext context, {required Widget child}) {
    switch (_gestureMode) {
      case DocumentGestureMode.mouse:
        return SuperMessageMouseInteractor(
          focusNode: _focusNode,
          messageContext: _messageContext,
          contentTapHandlers: _allContentTapHandlers,
          showDebugPaint: widget.debugPaint.gestures,
          child: child,
        );
      case DocumentGestureMode.android:
        return SuperMessageAndroidControlsScope(
          controller: _androidControlsController,
          child: Builder(
            // ^ Builder to provide widgets below with access to controller.
            builder: (context) {
              return SuperMessageAndroidTouchInteractor(
                focusNode: _focusNode,
                editor: widget.editor,
                getDocumentLayout: () => _messageContext.documentLayout,
                contentTapHandlers: _allContentTapHandlers,
                showDebugPaint: widget.debugPaint.gestures,
                child: SuperMessageAndroidControlsOverlayManager(
                  editor: widget.editor,
                  getDocumentLayout: () => _messageContext.documentLayout,
                  defaultToolbarBuilder: (overlayContext, mobileToolbarKey, focalPoint) =>
                      DefaultAndroidSuperMessageToolbar(
                    floatingToolbarKey: mobileToolbarKey,
                    editor: widget.editor,
                    messageControlsController: SuperMessageAndroidControlsScope.rootOf(context),
                    focalPoint: focalPoint,
                  ),
                  child: child,
                ),
              );
            },
          ),
        );
      case DocumentGestureMode.iOS:
        return SuperMessageIosControlsScope(
          controller: _iOSControlsController,
          child: Builder(
              // ^ Builder to provide widgets below with access to controller.
              builder: (context) {
            return SuperMessageIosTouchInteractor(
              focusNode: _focusNode,
              messageContext: _messageContext,
              documentKey: _documentLayoutKey,
              getDocumentLayout: () => _messageContext.documentLayout,
              contentTapHandlers: _allContentTapHandlers,
              showDebugPaint: widget.debugPaint.gestures,
              child: SuperMessageIosToolbarOverlayManager(
                tapRegionGroupId: widget.tapRegionGroupId,
                defaultToolbarBuilder: (overlayContext, mobileToolbarKey, focalPoint) => DefaultIOSSuperMessageToolbar(
                  floatingToolbarKey: mobileToolbarKey,
                  editor: widget.editor,
                  messageControlsController: SuperMessageIosControlsScope.rootOf(context),
                  focalPoint: focalPoint,
                ),
                child: SuperMessageIosMagnifierOverlayManager(
                  child: child,
                ),
              ),
            );
          }),
        );
    }
  }
}

/// A [SuperMessage] plugin.
///
/// A [SuperMessagePlugin] is the [SuperMessage] counterpart of a
/// [SuperEditorPlugin]. It combines two kinds of extensions:
///
///  * Extensions to an [Editor], which are applied in [attach] and removed in
///    [detach]. An [Editor] is a logical pipeline with no user interface, and
///    it's mutable, so a plugin alters it directly.
///  * Extensions to the [SuperMessage] widget, such as [keyboardActions],
///    [componentBuilders], and document layers. A widget is immutable, so
///    [SuperMessage] queries these from the plugin on every build.
abstract class SuperMessagePlugin {
  SuperMessagePlugin();

  /// The number of [SuperMessage]s that currently host this plugin, for each
  /// [Editor].
  ///
  /// When a [SuperMessage] subtree is replaced by a new one, the new message
  /// attaches before the old one detaches. Counting hosts keeps that detach
  /// from undoing the attachment that just happened.
  final _attachCount = <Editor, int>{};

  void _attachToSuperMessage(Editor editor) {
    final count = _attachCount[editor] ?? 0;
    if (count == 0) {
      attach(editor);
    }
    _attachCount[editor] = count + 1;
  }

  void _detachFromSuperMessage(Editor editor) {
    final count = _attachCount[editor]! - 1;
    if (count == 0) {
      _attachCount.remove(editor);
      detach(editor);
    } else {
      _attachCount[editor] = count;
    }
  }

  /// Adds desired behaviors to the given [editor].
  void attach(Editor editor) {}

  /// Removes behaviors from the given [editor], which were added in [attach].
  void detach(Editor editor) {}

  /// Hook, which is invoked when the attached [SuperMessage] gains or loses
  /// focus.
  ///
  /// This hook might be called at times when no change in focus actually took
  /// place. It's the job of implementers to handle repeat invocations without
  /// focus changes.
  void onFocusChange(FocusNode messageFocusNode) {}

  /// Additional [DocumentKeyboardAction]s, which run before the message's own
  /// keyboard actions.
  List<DocumentKeyboardAction> get keyboardActions => const [];

  /// Additional [ComponentBuilder]s, which take priority over the message's
  /// own component builders.
  List<ComponentBuilder> get componentBuilders => const [];

  /// Additional document underlays, which are placed beneath the message's own
  /// underlays.
  List<SuperMessageDocumentLayerBuilder> get documentUnderlayBuilders => const [];

  /// Additional document overlays, which are placed beneath the message's own
  /// overlays.
  List<SuperMessageDocumentLayerBuilder> get documentOverlayBuilders => const [];

  /// Optional handlers that respond to taps on content, e.g., opening a link
  /// when the user taps on text with a link attribution.
  ///
  /// These handlers run after the message's own tap handlers. If a handler
  /// returns [TapHandlingInstruction.halt], no subsequent handlers nor the
  /// default tap behavior will be executed.
  List<ContentTapDelegate> get contentTapHandlers => const [];

  /// Custom style phases that are added to the very end of the message's
  /// style phases.
  List<SingleColumnLayoutStylePhase> get appendedStylePhases => const [];

  /// Custom incremental [ComponentStyler]s added to the end of the message's
  /// [DocumentPresenter] pipeline when incremental presentation is enabled.
  List<ComponentStyler> get appendedComponentStylers => const [];
}

/// Creates an [Editor], which is nominally configured for a typical AI message,
/// such as a message generated by ChatGPT or Gemini.
///
/// This [Editor] still supports document editing, despite being intended for
/// read-only AI messages. This is because AI might generate message bit-by-bit,
/// and AI might also want to change previous messages. Therefore, document
/// editing must still be supported.
Editor createDefaultAiMessageEditor({
  MutableDocument? document,
  MutableDocumentComposer? composer,
}) {
  return Editor(
    editables: {
      Editor.documentKey: document ?? MutableDocument.empty(),
      Editor.composerKey: composer ?? MutableDocumentComposer(),
    },
    requestHandlers: [
      (editor, request) => request is ReplaceDocumentRequest ? ReplaceDocumentCommand(request.nodes) : null,
      ...defaultRequestHandlers,
    ],
    reactionPipeline: List.from(defaultEditorReactions),
    isHistoryEnabled: false,
  );
}

final defaultLightChatStylesheet = Stylesheet(
  rules: [
    StyleRule(
      BlockSelector.all,
      (doc, docNode) {
        return {
          Styles.padding: const CascadingPadding.symmetric(horizontal: 12),
          Styles.textStyle: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            height: 1.1,
          ),
        };
      },
    ),
    StyleRule(
      const BlockSelector("header1"),
      (doc, docNode) {
        return {
          Styles.textStyle: const TextStyle(
            color: Color(0xFF333333),
            fontSize: 38,
            fontWeight: FontWeight.bold,
          ),
        };
      },
    ),
    StyleRule(
      const BlockSelector("header2"),
      (doc, docNode) {
        return {
          Styles.textStyle: const TextStyle(
            color: Color(0xFF333333),
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        };
      },
    ),
    StyleRule(
      const BlockSelector("header3"),
      (doc, docNode) {
        return {
          Styles.textStyle: const TextStyle(
            color: Color(0xFF333333),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        };
      },
    ),
    StyleRule(
      const BlockSelector("paragraph"),
      (doc, docNode) {
        return {
          Styles.padding: const CascadingPadding.only(top: 6, bottom: 6),
        };
      },
    ),
    StyleRule(
      const BlockSelector("blockquote"),
      (doc, docNode) {
        return {
          Styles.textStyle: const TextStyle(
            color: Colors.grey,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        };
      },
    ),
  ],
  inlineTextStyler: defaultInlineTextStyler,
  inlineWidgetBuilders: defaultInlineWidgetBuilderChain,
);

const defaultLightChatSelectionStyles = SelectionStyles(
  selectionColor: Color(0xFFACCEF7),
);

final Stylesheet defaultDarkChatStylesheet = defaultLightChatStylesheet.copyWith(
  addRulesAfter: [
    StyleRule(
      BlockSelector.all,
      (doc, docNode) {
        return {
          Styles.textStyle: const TextStyle(
            color: Colors.white,
          ),
        };
      },
    ),
    StyleRule(
      const BlockSelector("blockquote"),
      (doc, docNode) {
        return {
          Styles.textStyle: const TextStyle(
            color: Colors.grey,
          ),
        };
      },
    ),
  ],
  inlineTextStyler: defaultInlineTextStyler,
  inlineWidgetBuilders: defaultInlineWidgetBuilderChain,
);

const defaultDarkChatSelectionStyles = SelectionStyles(
  selectionColor: Color(0xFFACCEF7),
);

/// Default list of document overlays that are displayed on top of the document
/// layout in a [SuperMessage].
const defaultSuperMessageDocumentOverlayBuilders = <SuperMessageDocumentLayerBuilder>[
  // Adds a Leader around the document selection at a focal point for the iOS floating toolbar.
  SuperMessageIosToolbarFocalPointDocumentLayerBuilder(),
  // Displays drag handles, specifically for iOS.
  SuperMessageIosHandlesDocumentLayerBuilder(),

  // Adds a Leader around the document selection at a focal point for the Android floating toolbar.
  SuperMessageAndroidToolbarFocalPointDocumentLayerBuilder(),
  // Displays drag handles, specifically for Android.
  SuperMessageAndroidHandlesDocumentLayerBuilder(),
];

/// Styles that apply to a given [SuperMessage], including a document stylesheet,
/// and selection styles, for both light and dark modes.
@immutable
class SuperMessageStyles {
  const SuperMessageStyles({
    required Stylesheet stylesheet,
    required SelectionStyles selectionStyles,
  })  : lightStylesheet = stylesheet,
        lightSelectionStyles = selectionStyles,
        darkStylesheet = stylesheet,
        darkSelectionStyles = selectionStyles;

  SuperMessageStyles.lightAndDark({
    Stylesheet? lightStylesheet,
    SelectionStyles? lightSelectionStyles,
    Stylesheet? darkStylesheet,
    SelectionStyles? darkSelectionStyles,
  })  : lightStylesheet = lightStylesheet ?? defaultLightChatStylesheet,
        lightSelectionStyles = lightSelectionStyles ?? defaultLightChatSelectionStyles,
        darkStylesheet = darkStylesheet ?? defaultDarkChatStylesheet,
        darkSelectionStyles = darkSelectionStyles ?? defaultDarkChatSelectionStyles;

  final Stylesheet lightStylesheet;
  final SelectionStyles lightSelectionStyles;

  final Stylesheet darkStylesheet;
  final SelectionStyles darkSelectionStyles;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SuperMessageStyles &&
          runtimeType == other.runtimeType &&
          lightStylesheet == other.lightStylesheet &&
          lightSelectionStyles == other.lightSelectionStyles &&
          darkStylesheet == other.darkStylesheet &&
          darkSelectionStyles == other.darkSelectionStyles;

  @override
  int get hashCode =>
      lightStylesheet.hashCode ^ lightSelectionStyles.hashCode ^ darkStylesheet.hashCode ^ darkSelectionStyles.hashCode;
}

/// A [SuperMessageDocumentLayerBuilder] that builds a [SelectionLeadersDocumentLayer], which positions
/// leader widgets at the base and extent of the user's selection, so that other widgets
/// can position themselves relative to the user's selection.
class _SelectionLeadersDocumentLayerBuilder implements SuperMessageDocumentLayerBuilder {
  const _SelectionLeadersDocumentLayerBuilder({
    required this.links,
    // ignore: unused_element_parameter
    this.showDebugLeaderBounds = false,
  });

  /// Collections of [LayerLink]s, which are given to leader widgets that are
  /// positioned at the selection bounds, and around the full selection.
  final SelectionLayerLinks links;

  /// Whether to paint colorful bounds around the leader widgets, for debugging purposes.
  final bool showDebugLeaderBounds;

  @override
  ContentLayerWidget build(BuildContext context, DocumentContext messageContext) {
    return SelectionLeadersDocumentLayer(
      document: messageContext.editor.document,
      selection: messageContext.editor.composer.selectionNotifier,
      links: links,
      showDebugLeaderBounds: showDebugLeaderBounds,
    );
  }
}

/// Builds widgets that are displayed at the same position and size as
/// the document layout within a [SuperMessage].
abstract class SuperMessageDocumentLayerBuilder {
  ContentLayerWidget build(BuildContext context, DocumentContext messageContext);
}

/// A [SuperMessageDocumentLayerBuilder] that builds a [IosToolbarFocalPointDocumentLayer], which
/// positions a `Leader` widget around the document selection, as a focal point for an
/// iOS floating toolbar.
class SuperMessageIosToolbarFocalPointDocumentLayerBuilder implements SuperMessageDocumentLayerBuilder {
  const SuperMessageIosToolbarFocalPointDocumentLayerBuilder({
    this.showDebugLeaderBounds = false,
  });

  /// Whether to paint colorful bounds around the leader widget.
  final bool showDebugLeaderBounds;

  @override
  ContentLayerWidget build(BuildContext context, DocumentContext messageContext) {
    if (defaultTargetPlatform != TargetPlatform.iOS || SuperMessageIosControlsScope.maybeNearestOf(context) == null) {
      // There's no controls scope. This probably means SuperEditor is configured with
      // a non-iOS gesture mode. Build nothing.
      return const ContentLayerProxyWidget(child: EmptyBox());
    }

    return IosToolbarFocalPointDocumentLayer(
      document: messageContext.editor.document,
      selection: messageContext.editor.composer.selectionNotifier,
      toolbarFocalPointLink: SuperMessageIosControlsScope.rootOf(context).toolbarFocalPoint,
      showDebugLeaderBounds: showDebugLeaderBounds,
    );
  }
}

typedef SuperMessageContentTapDelegateFactory = ContentTapDelegate Function(DocumentContext messageContext);

ContentTapDelegate superMessageLaunchLinkTapHandlerFactory(DocumentContext messageContext) =>
    SuperReaderLaunchLinkTapHandler(messageContext.document);

/// Keyboard actions for the standard [SuperReader].
final superMessageDefaultKeyboardActions = <DocumentKeyboardAction>[
  removeCollapsedSelectionWhenShiftIsReleased,
  expandSelectionWithLeftArrow,
  expandSelectionWithRightArrow,
  expandSelectionWithUpArrow,
  expandSelectionWithDownArrow,
  expandSelectionToLineStartWithHomeOnWindowsAndLinux,
  expandSelectionToLineEndWithEndOnWindowsAndLinux,
  expandSelectionToLineStartWithCtrlAOnWindowsAndLinux,
  expandSelectionToLineEndWithCtrlEOnWindowsAndLinux,
  selectAllWhenCmdAIsPressedOnMac,
  selectAllWhenCtlAIsPressedOnWindowsAndLinux,
  copyWhenCmdCIsPressedOnMac,
  copyWhenCtlCIsPressedOnWindowsAndLinux,
];

/// Executes this action, if the action wants to run, and returns
/// a desired [ExecutionInstruction] to either continue or halt
/// execution of actions.
///
/// It is possible that an action makes changes and then returns
/// [ExecutionInstruction.continueExecution] to continue execution.
///
/// It is possible that an action does nothing and then returns
/// [ExecutionInstruction.haltExecution] to prevent further execution.
typedef SuperMessageKeyboardAction = ExecutionInstruction Function({
  required DocumentContext documentContext,
  required KeyEvent keyEvent,
});
