import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Builds all Medium text-based document components (`ParagraphNode`):
/// - Positional `Kicker` / `Title` / `Subtitle` with `#E6E6E6` left-gutter hairline & muted labels (`S02`, `C01`)
/// - Body `Header` (`32px`) and `Subheader` (`24px`)
/// - Editorial body paragraphs with optional **Drop Cap** (`S05`, `C03`), amber `TK` left-gutter badge (`S07`),
///   and Private Note right-gutter indicator
/// - **Blockquote** (`3px` solid dark left bar hanging into left gutter) and **Pull Quote** (`30px` large italic, no bar)
/// - **Syntax-Highlighted Code Block** (`S09`, `C02`) with `#F9F9F9` surface, `#939393` focus border,
///   `Auto (<Lang>) ⌄` scrollable language picker, and `#5AA45A` green caret
class MediumParagraphComponentBuilder implements ComponentBuilder {
  const MediumParagraphComponentBuilder({
    required this.theme,
    required this.document,
    required this.composer,
    required this.onChangeCodeLanguage,
    required this.onOpenPrivateNote,
  });

  final MediumThemeData theme;
  final Document document;
  final DocumentComposer composer;
  final void Function(String nodeId, String language) onChangeCodeLanguage;
  final void Function(String nodeId) onOpenPrivateNote;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }

    final role = MediumDocumentSemantics.resolveRole(document, node);
    final isDropCap = role == MediumPositionalRole.paragraph && node.getMetadataValue(MediumMetadataKeys.dropCap) == true;
    final codeLanguage = (node.getMetadataValue(MediumMetadataKeys.codeLanguage) as String?) ?? MediumCodeLanguages.autoValue;
    final privateNote = (node.getMetadataValue(MediumMetadataKeys.privateNote) as String?) ?? "";

    return _MediumParagraphViewModel(
      nodeId: node.id,
      text: node.text,
      role: role,
      isDropCap: isDropCap,
      codeLanguage: codeLanguage,
      privateNote: privateNote,
      textStyleBuilder: noStyleBuilder,
      selectionColor: theme.selectionFill,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _MediumParagraphViewModel) {
      return null;
    }

    if (componentViewModel.role == MediumPositionalRole.codeBlock) {
      return _MediumCodeBlockComponent(
        key: componentContext.componentKey,
        viewModel: componentViewModel,
        theme: theme,
        composer: composer,
        onChangeLanguage: (lang) => onChangeCodeLanguage(componentViewModel.nodeId, lang),
      );
    }

    return _MediumEditorialTextComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      theme: theme,
      document: document,
      composer: composer,
      onOpenPrivateNote: () => onOpenPrivateNote(componentViewModel.nodeId),
    );
  }
}

class _MediumParagraphViewModel extends ParagraphComponentViewModel {
  _MediumParagraphViewModel({
    required super.nodeId,
    required super.text,
    required this.role,
    required this.isDropCap,
    required this.codeLanguage,
    required this.privateNote,
    required super.textStyleBuilder,
    required super.selectionColor,
  });

  final MediumPositionalRole role;
  final bool isDropCap;
  final String codeLanguage;
  final String privateNote;

  @override
  _MediumParagraphViewModel copy() {
    final copy = _MediumParagraphViewModel(
      nodeId: nodeId,
      text: text.copy(),
      role: role,
      isDropCap: isDropCap,
      codeLanguage: codeLanguage,
      privateNote: privateNote,
      textStyleBuilder: textStyleBuilder,
      selectionColor: selectionColor,
    )
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity
      ..textDirection = textDirection
      ..textAlignment = textAlignment
      ..selection = selection
      ..highlightWhenEmpty = highlightWhenEmpty
      ..composingRegion = composingRegion
      ..showComposingRegionUnderline = showComposingRegionUnderline
      ..inlineWidgetBuilders = inlineWidgetBuilders
      ..spellingErrorUnderlineStyle = spellingErrorUnderlineStyle
      ..spellingErrors = spellingErrors
      ..grammarErrorUnderlineStyle = grammarErrorUnderlineStyle
      ..grammarErrors = grammarErrors;
    return copy;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _MediumParagraphViewModel &&
          role == other.role &&
          isDropCap == other.isDropCap &&
          codeLanguage == other.codeLanguage &&
          privateNote == other.privateNote;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, role, isDropCap, codeLanguage, privateNote);
}

const _dropCapHiddenCharAttribution = NamedAttribution("medium_dropcap_hidden_char");

/// Editorial paragraph / heading / quote component with Medium's left-margin indicators
/// (`Kicker`/`Title`/`Subtitle` guides, `TK` amber warning, Drop Cap float, Blockquote bar).
class _MediumEditorialTextComponent extends StatefulWidget {
  const _MediumEditorialTextComponent({
    super.key,
    required this.viewModel,
    required this.theme,
    required this.document,
    required this.composer,
    required this.onOpenPrivateNote,
  });

  final _MediumParagraphViewModel viewModel;
  final MediumThemeData theme;
  final Document document;
  final DocumentComposer composer;
  final VoidCallback onOpenPrivateNote;

  @override
  State<_MediumEditorialTextComponent> createState() => _MediumEditorialTextComponentState();
}

class _MediumEditorialTextComponentState extends State<_MediumEditorialTextComponent>
    with ProxyDocumentComponent<_MediumEditorialTextComponent>, ProxyTextComposable {
  final GlobalKey _textKey = GlobalKey();
  var _dropCapSelected = false;

  @override
  GlobalKey get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => _textKey.currentState! as TextComposable;

  bool get _isFocusedNode {
    final sel = widget.composer.selection;
    return sel != null && sel.extent.nodeId == widget.viewModel.nodeId;
  }

  String? get _gutterRoleLabel {
    return switch (widget.viewModel.role) {
      MediumPositionalRole.kicker => "Kicker",
      MediumPositionalRole.title => "Title",
      MediumPositionalRole.subtitle => "Subtitle",
      _ => null,
    };
  }

  String? get _emptyPlaceholder {
    if (widget.viewModel.text.isNotEmpty) {
      return null;
    }
    if (widget.viewModel.role == MediumPositionalRole.title) {
      return "Title";
    }
    if (widget.viewModel.role == MediumPositionalRole.subtitle) {
      return "Subtitle";
    }
    if (widget.viewModel.role == MediumPositionalRole.kicker) {
      return "Kicker";
    }
    // Show "Tell your story..." only on the first empty body paragraph when no body prose exists yet.
    if (widget.viewModel.role == MediumPositionalRole.paragraph) {
      String? firstBodyId;
      for (var i = 0; i < widget.document.nodeCount; i++) {
        final n = widget.document.getNodeAt(i);
        if (n is ParagraphNode) {
          final role = MediumDocumentSemantics.resolveRole(widget.document, n);
          if (role == MediumPositionalRole.kicker ||
              role == MediumPositionalRole.title ||
              role == MediumPositionalRole.subtitle) {
            continue;
          }
          if (n.text.isNotEmpty) {
            return null;
          }
          firstBodyId ??= n.id;
        } else {
          return null;
        }
      }
      if (firstBodyId == widget.viewModel.nodeId) {
        return "Tell your story...";
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = widget.theme;
    final plain = vm.text.toPlainText();
    final hasTk = MediumDocumentSemantics.containsTkPlaceholder(plain);
    final roleLabel = _gutterRoleLabel;
    final showRoleGuide = roleLabel != null && (_isFocusedNode || vm.text.isEmpty || _isAnyTopMetaFocused());
    final isDropCap = vm.isDropCap && plain.isNotEmpty;
    final placeholder = _emptyPlaceholder;

    // When Drop Cap is enabled, visually hide offset 0 inside TextComponent (keeping exact 1:1 offsets!)
    // and paint the authentic 2-line tall initial letter cleanly beside the paragraph (`C03`).
    AttributedText displayText = vm.text;
    TextStyle Function(Set<Attribution>) styleBuilder = vm.textStyleBuilder;
    if (isDropCap) {
      displayText = vm.text.copy()..addAttribution(_dropCapHiddenCharAttribution, const SpanRange(0, 0));
      styleBuilder = (attributions) {
        final base = vm.textStyleBuilder(attributions);
        if (attributions.contains(_dropCapHiddenCharAttribution)) {
          return base.copyWith(color: const Color(0x00000000), fontSize: 0.1, letterSpacing: 0);
        }
        return base;
      };
    }

    Widget textWidget = TextComponent(
      key: _textKey,
      text: displayText,
      textDirection: vm.textDirection,
      textAlign: vm.textAlignment,
      textStyleBuilder: styleBuilder,
      metadata: {
        NodeMetadata.blockType: _blockTypeForRole(vm.role),
      },
      textSelection: vm.selection,
      selectionColor: vm.selectionColor,
      highlightWhenEmpty: vm.highlightWhenEmpty,
    );

    if (placeholder != null) {
      final placeholderStyle = vm.textStyleBuilder({}).copyWith(color: theme.placeholderInk);
      textWidget = Stack(
        alignment: Alignment.centerLeft,
        children: [
          IgnorePointer(
            child: Text(placeholder, style: placeholderStyle),
          ),
          textWidget,
        ],
      );
    }

    // Wrap Drop Cap beside the text (`S05`, `C03`)
    if (isDropCap) {
      final firstChar = plain.substring(0, 1);
      textWidget = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            key: Key("medium_dropcap_${vm.nodeId}"),
            onTap: () => setState(() => _dropCapSelected = !_dropCapSelected),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: _dropCapSelected ? Border.all(color: theme.featuredImageGreen, width: 2) : null,
                borderRadius: BorderRadius.circular(2),
              ),
              child: Padding(
                padding: const EdgeInsets.only(right: 10, top: 2),
                child: Text(
                  firstChar,
                  style: TextStyle(
                    fontFamily: MediumThemeData.sansFontFamily,
                    fontFamilyFallback: MediumThemeData.sansFontFallback,
                    fontSize: MediumThemeData.dropCapFontSize,
                    fontWeight: FontWeight.w600,
                    height: 0.88,
                    color: theme.primaryInk,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: textWidget),
        ],
      );
    }

    // Wrap Blockquote (3px left bar) or Pull Quote (40px indent, no bar).
    // Keep decorative chrome in IgnorePointer so SuperEditor's DocumentMouseInteractor
    // receives clicks and drags across blockquote text.
    if (vm.role == MediumPositionalRole.blockquote) {
      textWidget = Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: IgnorePointer(
              child: ColoredBox(color: theme.blockquoteBar),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 23),
            child: textWidget,
          ),
        ],
      );
    } else if (vm.role == MediumPositionalRole.pullQuote) {
      textWidget = Padding(
        padding: const EdgeInsets.only(left: 40, right: 20),
        child: textWidget,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        textWidget,
        // Left-gutter Title / Subtitle / Kicker guide + continuous vertical hairline (`S02`, `C01`)
        if (showRoleGuide)
          Positioned(
            left: -134,
            top: -8,
            bottom: -8,
            width: 120,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      top: switch (vm.role) {
                        MediumPositionalRole.title => 24.0,
                        MediumPositionalRole.subtitle => 15.0,
                        _ => 11.0,
                      },
                    ),
                    child: Text(
                      roleLabel,
                      key: Key("medium_gutter_label_${roleLabel.toLowerCase()}"),
                      style: TextStyle(
                        fontFamily: MediumThemeData.sansFontFamily,
                        fontFamilyFallback: MediumThemeData.sansFontFallback,
                        fontSize: 12,
                        color: theme.secondaryInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 1,
                    height: double.infinity,
                    child: ColoredBox(color: theme.gutterHairline),
                  ),
                ],
              ),
            ),
          ),
        // Left-gutter amber TK editorial placeholder badge (`S07`)
        if (hasTk)
          Positioned(
            left: -52,
            top: 6,
            child: IgnorePointer(
              child: Text(
                "TK",
                key: Key("medium_tk_badge_${vm.nodeId}"),
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: theme.tkAmber,
                ),
              ),
            ),
          ),
      ],
    );
  }

  bool _isAnyTopMetaFocused() {
    final sel = widget.composer.selection;
    if (sel == null) {
      return false;
    }
    final activeNode = widget.document.getNodeById(sel.extent.nodeId);
    if (activeNode is! ParagraphNode) {
      return false;
    }
    final activeRole = MediumDocumentSemantics.resolveRole(widget.document, activeNode);
    return activeRole == MediumPositionalRole.kicker ||
        activeRole == MediumPositionalRole.title ||
        activeRole == MediumPositionalRole.subtitle;
  }

  Attribution _blockTypeForRole(MediumPositionalRole role) {
    return switch (role) {
      MediumPositionalRole.title || MediumPositionalRole.header => header1Attribution,
      MediumPositionalRole.kicker || MediumPositionalRole.subtitle || MediumPositionalRole.subheader => header2Attribution,
      MediumPositionalRole.blockquote => blockquoteAttribution,
      MediumPositionalRole.pullQuote => mediumPullQuoteAttribution,
      MediumPositionalRole.codeBlock => mediumCodeBlockAttribution,
      MediumPositionalRole.paragraph => paragraphAttribution,
    };
  }
}

const _syntaxKeywordAttr = NamedAttribution("medium_syntax_keyword");
const _syntaxNumberAttr = NamedAttribution("medium_syntax_number");
const _syntaxBuiltinAttr = NamedAttribution("medium_syntax_builtin");
const _syntaxCommentAttr = NamedAttribution("medium_syntax_comment");
const _syntaxStringAttr = NamedAttribution("medium_syntax_string");

/// Syntax-highlighted Medium Code Block (`S09`, `C02`):
/// - `#F9F9F9` surface (`4px` radius), `1px` `#939393` focus border / `#E6E6E6` unfocused border
/// - Top-left `Auto (<DetectedLang>) ⌄` clickable dropdown opening white scrollable language popover
/// - Live `highlight.js`-style light/dark syntax coloring directly inside SuperEditor's [TextComponent]
class _MediumCodeBlockComponent extends StatefulWidget {
  const _MediumCodeBlockComponent({
    super.key,
    required this.viewModel,
    required this.theme,
    required this.composer,
    required this.onChangeLanguage,
  });

  final _MediumParagraphViewModel viewModel;
  final MediumThemeData theme;
  final DocumentComposer composer;
  final ValueChanged<String> onChangeLanguage;

  @override
  State<_MediumCodeBlockComponent> createState() => _MediumCodeBlockComponentState();
}

class _MediumCodeBlockComponentState extends State<_MediumCodeBlockComponent>
    with ProxyDocumentComponent<_MediumCodeBlockComponent>, ProxyTextComposable {
  final GlobalKey _textKey = GlobalKey();
  final _dropdownLink = LayerLink();
  OverlayEntry? _popoverEntry;

  @override
  GlobalKey get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => _textKey.currentState! as TextComposable;

  @override
  void dispose() {
    _closePopover();
    super.dispose();
  }

  bool get _isFocused {
    final sel = widget.composer.selection;
    return sel != null && sel.extent.nodeId == widget.viewModel.nodeId;
  }

  void _toggleLanguagePopover() {
    if (_popoverEntry != null) {
      _closePopover();
      return;
    }
    final overlay = Overlay.of(context);
    final plain = widget.viewModel.text.toPlainText();
    final detected = MediumCodeLanguages.detectLanguage(plain);
    final selected = widget.viewModel.codeLanguage;

    _popoverEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closePopover,
            ),
          ),
          CompositedTransformFollower(
            link: _dropdownLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 24),
            child: Material(
              color: Colors.transparent,
              child: DecoratedBox(
                key: Key("medium_code_lang_popover_${widget.viewModel.nodeId}"),
                decoration: BoxDecoration(
                  color: widget.theme.popoverSurface,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: widget.theme.popoverBorder),
                  boxShadow: [
                    BoxShadow(
                      color: widget.theme.popoverShadow,
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: 186,
                  height: 236,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    children: [
                      _LanguageOptionTile(
                        label: "None",
                        isSelected: selected == MediumCodeLanguages.noneValue,
                        theme: widget.theme,
                        onTap: () {
                          _closePopover();
                          widget.onChangeLanguage(MediumCodeLanguages.noneValue);
                        },
                      ),
                      _LanguageOptionTile(
                        label: "Auto ($detected)",
                        isSelected: selected == MediumCodeLanguages.autoValue || selected.isEmpty,
                        theme: widget.theme,
                        onTap: () {
                          _closePopover();
                          widget.onChangeLanguage(MediumCodeLanguages.autoValue);
                        },
                      ),
                      for (final lang in MediumCodeLanguages.supported)
                        _LanguageOptionTile(
                          label: lang,
                          isSelected: selected == lang,
                          theme: widget.theme,
                          onTap: () {
                            _closePopover();
                            widget.onChangeLanguage(lang);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    overlay.insert(_popoverEntry!);
  }

  void _closePopover() {
    _popoverEntry?.remove();
    _popoverEntry = null;
  }

  AttributedText _buildHighlightedText(String code, String language) {
    final attributed = AttributedText(code);
    if (language == MediumCodeLanguages.noneValue || code.isEmpty) {
      return attributed;
    }

    final tokenType = List<Attribution?>.filled(code.length, null);

    void mark(RegExp regex, Attribution attr) {
      for (final m in regex.allMatches(code)) {
        for (var i = m.start; i < m.end; i++) {
          tokenType[i] = attr;
        }
      }
    }

    mark(RegExp(r"\b\d+(?:\.\d+)?\b"), _syntaxNumberAttr);
    mark(RegExp(r"(?<=\.)[A-Za-z_][A-Za-z0-9_]*"), _syntaxNumberAttr);
    mark(
      RegExp(
        r"\b(console|window|document|Math|Array|Object|String|Number|Promise|Widget|BuildContext|State|print|len|range|fmt|std|System)\b",
      ),
      _syntaxBuiltinAttr,
    );
    mark(
      RegExp(
        r"\b(const|let|var|function|return|if|else|for|while|class|import|export|from|async|await|final|void|def|fn|pub|struct|enum|match|SELECT|FROM|WHERE|package|func|type|interface|new|true|false|null|try|catch|throw)\b",
      ),
      _syntaxKeywordAttr,
    );
    mark(RegExp(r"""('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")"""), _syntaxStringAttr);
    mark(RegExp(r"(//[^\n]*|#[^\n]*)"), _syntaxCommentAttr);

    var runStart = 0;
    var current = tokenType[0];
    for (var i = 1; i <= code.length; i++) {
      final next = i < code.length ? tokenType[i] : null;
      if (i == code.length || next != current) {
        if (current != null) {
          attributed.addAttribution(current, SpanRange(runStart, i - 1));
        }
        runStart = i;
        current = next;
      }
    }
    return attributed;
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = widget.theme;
    final code = vm.text.toPlainText();
    final langLabel = MediumCodeLanguages.formatLabel(vm.codeLanguage, code);
    final highlighted = _buildHighlightedText(code, vm.codeLanguage);

    TextStyle codeStyleBuilder(Set<Attribution> attrs) {
      var style = vm.textStyleBuilder(attrs);
      if (attrs.contains(_syntaxKeywordAttr)) {
        style = style.copyWith(color: theme.syntaxKeyword);
      } else if (attrs.contains(_syntaxNumberAttr)) {
        style = style.copyWith(color: theme.syntaxNumberAndMethod);
      } else if (attrs.contains(_syntaxBuiltinAttr)) {
        style = style.copyWith(color: theme.syntaxBuiltin);
      } else if (attrs.contains(_syntaxCommentAttr)) {
        style = style.copyWith(color: theme.syntaxComment);
      } else if (attrs.contains(_syntaxStringAttr)) {
        style = style.copyWith(color: theme.syntaxString);
      }
      return style;
    }

    return Stack(
      key: Key("medium_code_block_${vm.nodeId}"),
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.codeBlockBackground,
                borderRadius: BorderRadius.circular(MediumThemeData.codeBlockRadius),
                border: Border.all(
                  color: _isFocused ? theme.codeBlockFocusBorder : theme.codeBlockUnfocusedBorder,
                  width: 1,
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 14, top: 8, right: 14, bottom: 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: CompositedTransformTarget(
                  link: _dropdownLink,
                  child: InkWell(
                    key: Key("medium_code_lang_button_${vm.nodeId}"),
                    borderRadius: BorderRadius.circular(3),
                    onTap: _toggleLanguagePopover,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            langLabel,
                            style: TextStyle(
                              fontFamily: MediumThemeData.sansFontFamily,
                              fontFamilyFallback: MediumThemeData.sansFontFallback,
                              fontSize: 12,
                              color: theme.codeLanguageLabel,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down,
                            size: 14,
                            color: theme.codeLanguageLabel,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 24, right: 20, top: 4, bottom: 20),
              child: TextComponent(
                key: _textKey,
                text: highlighted,
                textDirection: vm.textDirection,
                textAlign: vm.textAlignment,
                textStyleBuilder: codeStyleBuilder,
                metadata: const {NodeMetadata.blockType: mediumCodeBlockAttribution},
                textSelection: vm.selection,
                selectionColor: vm.selectionColor,
                highlightWhenEmpty: vm.highlightWhenEmpty,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.label,
    required this.isSelected,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final MediumThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      hoverColor: theme.popoverHoverFill,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: MediumThemeData.sansFontFamily,
                  fontFamilyFallback: MediumThemeData.sansFontFallback,
                  fontSize: 13,
                  color: isSelected ? theme.primaryInk : theme.secondaryInk,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check,
                size: 15,
                color: theme.secondaryInk,
              ),
          ],
        ),
      ),
    );
  }
}

/// Medium-styled single-level bulleted and numbered list builder.
///
/// Uses a `34 px` hanging indent for both unordered and ordered items, a crisp
/// `6 px` bullet vertically centered on the first line's x-height, and right-aligned
/// editorial numerals on the same axis.
class MediumListItemComponentBuilder implements ComponentBuilder {
  static const _delegate = ListItemComponentBuilder();

  static double _indentCalculator(TextStyle textStyle, int indent) => 34.0 * (indent + 1);

  static Widget _buildMediumBulletDot(BuildContext context, UnorderedListItemComponent component) {
    final attributions = component.text.getAllAttributionsAt(0).toSet();
    final textStyle = component.styleBuilder(attributions);
    // SuperEditor's default ListItemDotStyle uses 4x4; Medium's 21px serif body
    // uses a slightly bolder ~5.5px bullet centered on the lowercase x-height.
    const defaultSuperEditorDotSize = Size(4, 4);
    final configuredSize = component.dotStyle?.size;
    final dotSize = (configuredSize == null || configuredSize == defaultSuperEditorDotSize)
        ? const Size(5.5, 5.5)
        : configuredSize;

    return IgnorePointer(
      child: Align(
        alignment: Alignment.centerRight,
        child: Transform.translate(
          offset: const Offset(0, 4.5),
          child: Padding(
            padding: const EdgeInsets.only(right: 13),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: component.dotStyle?.shape ?? BoxShape.circle,
                color: component.dotStyle?.color ?? textStyle.color,
              ),
              child: SizedBox(width: dotSize.width, height: dotSize.height),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildMediumNumeral(BuildContext context, OrderedListItemComponent component) {
    final attributions = component.text.getAllAttributionsAt(0).toSet();
    final textStyle = component.styleBuilder(attributions).copyWith(inherit: false);

    return IgnorePointer(
      child: OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              "${component.listIndex}.",
              textAlign: TextAlign.right,
              style: textStyle,
            ),
          ),
        ),
      ),
    );
  }

  const MediumListItemComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    return _delegate.createViewModel(document, node);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is UnorderedListItemComponentViewModel) {
      return UnorderedListItemComponent(
        componentKey: componentContext.componentKey,
        text: componentViewModel.text,
        styleBuilder: componentViewModel.textStyleBuilder,
        indent: componentViewModel.indent,
        indentCalculator: _indentCalculator,
        dotStyle: componentViewModel.dotStyle,
        dotBuilder: _buildMediumBulletDot,
        textSelection: componentViewModel.selection,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        maxLines: componentViewModel.maxLines,
        overflow: componentViewModel.overflow,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
      );
    }

    if (componentViewModel is OrderedListItemComponentViewModel) {
      return OrderedListItemComponent(
        componentKey: componentContext.componentKey,
        indent: componentViewModel.indent,
        indentCalculator: _indentCalculator,
        listIndex: componentViewModel.ordinalValue!,
        text: componentViewModel.text,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        maxLines: componentViewModel.maxLines,
        overflow: componentViewModel.overflow,
        styleBuilder: componentViewModel.textStyleBuilder,
        numeralStyle: componentViewModel.numeralStyle,
        numeralBuilder: _buildMediumNumeral,
        textSelection: componentViewModel.selection,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
      );
    }

    return null;
  }
}
