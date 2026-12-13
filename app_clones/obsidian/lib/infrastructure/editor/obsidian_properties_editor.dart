import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Controller allowing [ObsidianEditorPane] (`---` on line 1, `⌘;`, slash command,
/// Command Palette, and More Options) to open an inline empty property row cleanly.
class ObsidianPropertiesEditorController {
  _ObsidianPropertiesEditorState? _state;

  void beginAddProperty() => _state?._beginAddProperty();
}

/// Collapsible structured YAML frontmatter Properties editor (`S04`, `⌘;`).
///
/// Mirrors real Obsidian 1.15.1 (`04_editor_properties_dark.jpg`):
/// - Flush-left `Properties` header (chevron reveals on hover or when collapsed)
/// - Left column: muted type icon (click to change type or remove) + property key
/// - Right column: borderless `list` chips (`Welcome ×`), purple pill `tags` (`basics ×`),
///   clickable underlined wikilinks, checkboxes, numbers, dates, and inline-editable text/chips
/// - Footer: `+ Add property` inline row (Tab from key → value, Enter commits cleanly)
class ObsidianPropertiesEditor extends StatefulWidget {
  const ObsidianPropertiesEditor({
    super.key,
    required this.note,
    required this.theme,
    required this.isReadingView,
    required this.onPropertiesChanged,
    required this.onOpenNoteByTitle,
    this.controller,
    this.isExpanded = true,
    this.initialAddingProperty = false,
    this.onToggleExpanded,
    this.onCancelAddProperty,
  });

  final ObsidianNote note;
  final ObsidianThemeData theme;
  final bool isReadingView;
  final VoidCallback onPropertiesChanged;
  final ValueChanged<String> onOpenNoteByTitle;
  final ObsidianPropertiesEditorController? controller;
  final bool isExpanded;
  final bool initialAddingProperty;
  final VoidCallback? onToggleExpanded;
  final VoidCallback? onCancelAddProperty;

  @override
  State<ObsidianPropertiesEditor> createState() => _ObsidianPropertiesEditorState();
}

class _ObsidianPropertiesEditorState extends State<ObsidianPropertiesEditor> {
  var _isHoveringHeader = false;
  int? _hoveredRowIndex;

  // Inline "+ Add property" state
  late bool _isAddingProperty = widget.initialAddingProperty;
  final _newKeyController = TextEditingController();
  final _newValueController = TextEditingController();
  final _newKeyFocus = FocusNode();
  final _newValueFocus = FocusNode();
  ObsidianPropertyType _newType = ObsidianPropertyType.text;
  var _hasManualNewType = false;

  // Inline chip-add state (clicking empty space on a tags/list row)
  int? _addingChipPropIndex;
  final _chipInputController = TextEditingController();
  final _chipInputFocus = FocusNode();

  // Inline text/number/date value editing state
  int? _editingValuePropIndex;
  final _editValueController = TextEditingController();
  final _editValueFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    if (_isAddingProperty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isAddingProperty) {
          _newKeyFocus.requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(ObsidianPropertiesEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
    if (oldWidget.note.id != widget.note.id) {
      _isAddingProperty = widget.initialAddingProperty;
      _newType = ObsidianPropertyType.text;
      _hasManualNewType = false;
      _newKeyController.clear();
      _newValueController.clear();
      _addingChipPropIndex = null;
      _editingValuePropIndex = null;
      if (_isAddingProperty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _isAddingProperty) {
            _newKeyFocus.requestFocus();
          }
        });
      }
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    _newKeyController.dispose();
    _newValueController.dispose();
    _newKeyFocus.dispose();
    _newValueFocus.dispose();
    _chipInputController.dispose();
    _chipInputFocus.dispose();
    _editValueController.dispose();
    _editValueFocus.dispose();
    super.dispose();
  }

  void _beginAddProperty() {
    _commitInlineEdits();
    setState(() {
      _isAddingProperty = true;
      _newType = ObsidianPropertyType.text;
      _hasManualNewType = false;
      _newKeyController.clear();
      _newValueController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _newKeyFocus.requestFocus();
      }
    });
  }

  void _cancelAddProperty() {
    _newKeyController.clear();
    _newValueController.clear();
    setState(() {
      _isAddingProperty = false;
      _newType = ObsidianPropertyType.text;
      _hasManualNewType = false;
    });
    widget.onCancelAddProperty?.call();
  }

  ObsidianPropertyType _inferTypeForKey(String rawKey) {
    return switch (rawKey.trim().toLowerCase()) {
      "tags" => ObsidianPropertyType.tags,
      "aliases" || "cssclasses" => ObsidianPropertyType.list,
      _ => ObsidianPropertyType.text,
    };
  }

  void _commitNewProperty() {
    final key = _newKeyController.text.trim();
    if (key.isEmpty) {
      _cancelAddProperty();
      return;
    }
    final rawVal = _newValueController.text.trim();
    final inferredType = _hasManualNewType ? _newType : _inferTypeForKey(key);
    final prop = switch (inferredType) {
      ObsidianPropertyType.list || ObsidianPropertyType.tags => ObsidianProperty(
          key: key,
          type: inferredType,
          listValues: rawVal.isEmpty
              ? const []
              : rawVal.split(",").map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
        ),
      ObsidianPropertyType.checkbox => ObsidianProperty(
          key: key,
          type: inferredType,
          boolValue: rawVal.toLowerCase() == "true" || rawVal.toLowerCase() == "yes",
        ),
      _ => ObsidianProperty(key: key, type: inferredType, textValue: rawVal),
    };

    widget.note.properties.add(prop);
    _newKeyController.clear();
    _newValueController.clear();
    setState(() {
      _isAddingProperty = false;
      _newType = ObsidianPropertyType.text;
      _hasManualNewType = false;
    });
    widget.onPropertiesChanged();
  }

  void _beginAddChip(int propIndex) {
    if (widget.isReadingView) {
      return;
    }
    _commitInlineEdits();
    setState(() {
      _addingChipPropIndex = propIndex;
      _chipInputController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _chipInputFocus.requestFocus();
      }
    });
  }

  void _commitAddChip(int propIndex) {
    final val = _chipInputController.text.trim();
    _chipInputController.clear();
    if (val.isNotEmpty && propIndex >= 0 && propIndex < widget.note.properties.length) {
      final prop = widget.note.properties[propIndex];
      if (!prop.listValues.contains(val)) {
        widget.note.properties[propIndex] = prop.copyWith(
          listValues: [...prop.listValues, val],
        );
        widget.onPropertiesChanged();
      }
    }
    setState(() => _addingChipPropIndex = null);
  }

  void _beginEditValue(int propIndex) {
    if (widget.isReadingView) {
      return;
    }
    _commitInlineEdits();
    final prop = widget.note.properties[propIndex];
    setState(() {
      _editingValuePropIndex = propIndex;
      _editValueController.text = prop.textValue;
      _editValueController.selection = TextSelection.collapsed(offset: prop.textValue.length);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _editValueFocus.requestFocus();
      }
    });
  }

  void _commitEditValue(int propIndex) {
    if (propIndex >= 0 && propIndex < widget.note.properties.length) {
      final prop = widget.note.properties[propIndex];
      final nextVal = _editValueController.text.trim();
      if (nextVal != prop.textValue) {
        widget.note.properties[propIndex] = prop.copyWith(textValue: nextVal);
        widget.onPropertiesChanged();
      }
    }
    setState(() => _editingValuePropIndex = null);
  }

  void _commitInlineEdits() {
    if (_addingChipPropIndex != null) {
      _commitAddChip(_addingChipPropIndex!);
    }
    if (_editingValuePropIndex != null) {
      _commitEditValue(_editingValuePropIndex!);
    }
  }

  void _removeChip(int propIndex, String chipValue) {
    final prop = widget.note.properties[propIndex];
    widget.note.properties[propIndex] = prop.copyWith(
      listValues: [
        for (final v in prop.listValues)
          if (v != chipValue) v,
      ],
    );
    widget.onPropertiesChanged();
  }

  void _toggleCheckbox(int propIndex) {
    final prop = widget.note.properties[propIndex];
    widget.note.properties[propIndex] = prop.copyWith(boolValue: !prop.boolValue);
    widget.onPropertiesChanged();
  }

  void _deleteProperty(int propIndex) {
    widget.note.properties.removeAt(propIndex);
    widget.onPropertiesChanged();
  }

  void _changePropertyType(int propIndex, ObsidianPropertyType nextType) {
    final prop = widget.note.properties[propIndex];
    var nextProp = prop.copyWith(type: nextType);
    if ((nextType == ObsidianPropertyType.list || nextType == ObsidianPropertyType.tags) &&
        prop.listValues.isEmpty &&
        prop.textValue.trim().isNotEmpty) {
      nextProp = nextProp.copyWith(
        listValues: prop.textValue.split(",").map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      );
    } else if (nextType == ObsidianPropertyType.checkbox && prop.textValue.isNotEmpty) {
      final lower = prop.textValue.trim().toLowerCase();
      nextProp = nextProp.copyWith(boolValue: lower == "true" || lower == "yes" || lower == "1");
    }
    widget.note.properties[propIndex] = nextProp;
    widget.onPropertiesChanged();
  }

  IconData _iconForType(ObsidianPropertyType type) {
    return switch (type) {
      ObsidianPropertyType.text => Icons.subject_rounded,
      ObsidianPropertyType.list => Icons.format_list_bulleted_rounded,
      ObsidianPropertyType.tags => Icons.local_offer_outlined,
      ObsidianPropertyType.number => Icons.tag_rounded,
      ObsidianPropertyType.checkbox => Icons.check_box_outlined,
      ObsidianPropertyType.date => Icons.calendar_today_outlined,
      ObsidianPropertyType.dateTime => Icons.schedule_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final props = widget.note.properties;
    if (props.isEmpty && !_isAddingProperty && widget.isReadingView) {
      return const SizedBox.shrink();
    }

    final showHeaderChevron = !widget.isExpanded || _isHoveringHeader;

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _isHoveringHeader = true),
            onExit: (_) => setState(() => _isHoveringHeader = false),
            child: GestureDetector(
              key: const Key("obsidian_properties_toggle"),
              behavior: HitTestBehavior.opaque,
              onTap: widget.onToggleExpanded,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    if (showHeaderChevron)
                      Positioned(
                        left: -18,
                        child: Icon(
                          widget.isExpanded ? Icons.keyboard_arrow_down_rounded : Icons.chevron_right_rounded,
                          size: 16,
                          color: theme.faintText,
                        ),
                      ),
                    Text(
                      "Properties",
                      style: TextStyle(
                        fontFamily: ObsidianThemeData.bodyFontFamily,
                        fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.headingInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.isExpanded) ...[
            const SizedBox(height: 6),
            for (var i = 0; i < props.length; i++) _buildPropertyRow(i, props[i]),
            if (_isAddingProperty && !widget.isReadingView) _buildAddPropertyRow(),
            if (!widget.isReadingView && !_isAddingProperty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: const Key("obsidian_add_property_button"),
                    behavior: HitTestBehavior.opaque,
                    onTap: _beginAddProperty,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 15, color: theme.mutedText),
                          const SizedBox(width: 8),
                          Text(
                            "Add property",
                            style: TextStyle(
                              fontFamily: ObsidianThemeData.bodyFontFamily,
                              fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                              fontSize: 13.5,
                              color: theme.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildPropertyRow(int index, ObsidianProperty prop) {
    final theme = widget.theme;
    final isHovered = _hoveredRowIndex == index;
    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredRowIndex = index),
      onExit: (_) {
        if (_hoveredRowIndex == index) {
          setState(() => _hoveredRowIndex = null);
        }
      },
      child: DecoratedBox(
        key: Key("obsidian_prop_row_${prop.key}"),
        decoration: BoxDecoration(
          color: isHovered ? theme.sidebarHoverPill.withValues(alpha: 0.45) : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.5, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 140,
                child: Row(
                  children: [
                    PopupMenuButton<Object>(
                      key: Key("obsidian_prop_type_${prop.key}"),
                      tooltip: "Property type: ${prop.type.label}",
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      color: theme.contextMenuSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: theme.divider),
                      ),
                      onSelected: (value) {
                        if (value is ObsidianPropertyType) {
                          _changePropertyType(index, value);
                        } else if (value == "_remove") {
                          _deleteProperty(index);
                        }
                      },
                      itemBuilder: (context) => [
                        for (final type in ObsidianPropertyType.values)
                          PopupMenuItem<Object>(
                            key: Key("obsidian_prop_type_opt_${type.name}"),
                            value: type,
                            height: 28,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _iconForType(type),
                                  size: 14,
                                  color: type == prop.type ? theme.accent : theme.mutedText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  type.label,
                                  style: TextStyle(
                                    fontFamily: ObsidianThemeData.bodyFontFamily,
                                    fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                                    fontSize: 13,
                                    color: type == prop.type ? theme.accent : theme.bodyInk,
                                    fontWeight: type == prop.type ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (!widget.isReadingView) ...[
                          const PopupMenuDivider(height: 8),
                          PopupMenuItem<Object>(
                            key: Key("obsidian_delete_prop_${prop.key}"),
                            value: "_remove",
                            height: 28,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 14,
                                  color: theme.isDark ? const Color(0xFFFB464C) : const Color(0xFFE93147),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "Remove",
                                  style: TextStyle(
                                    fontFamily: ObsidianThemeData.bodyFontFamily,
                                    fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                                    fontSize: 13,
                                    color: theme.isDark ? const Color(0xFFFB464C) : const Color(0xFFE93147),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                      child: Icon(_iconForType(prop.type), size: 15, color: theme.mutedText),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        prop.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ObsidianThemeData.bodyFontFamily,
                          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                          fontSize: 13.5,
                          color: theme.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _buildPropertyValue(index, prop)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPropertyValue(int index, ObsidianProperty prop) {
    final theme = widget.theme;

    if (prop.type == ObsidianPropertyType.checkbox) {
      return Align(
        alignment: Alignment.centerLeft,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            key: Key("obsidian_prop_checkbox_${prop.key}"),
            onTap: () => _toggleCheckbox(index),
            child: SizedBox(
              width: 16,
              height: 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: prop.boolValue ? theme.accentCheckboxFill : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: prop.boolValue ? theme.accentCheckboxFill : theme.checkboxBorder,
                    width: 1.25,
                  ),
                ),
                child: prop.boolValue ? const Icon(Icons.check_rounded, size: 12, color: Colors.white) : null,
              ),
            ),
          ),
        ),
      );
    }

    if (prop.type == ObsidianPropertyType.tags || prop.type == ObsidianPropertyType.list) {
      final isTag = prop.type == ObsidianPropertyType.tags;
      final isAddingChipHere = _addingChipPropIndex == index && !widget.isReadingView;
      return GestureDetector(
        key: Key("obsidian_prop_chips_area_${prop.key}"),
        behavior: HitTestBehavior.translucent,
        onTap: () => _beginAddChip(index),
        child: Wrap(
          spacing: isTag ? 6 : 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final item in prop.listValues)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: isTag ? theme.tagPillPropertiesBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(isTag ? 999 : 4),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: isTag ? 9 : 0, vertical: isTag ? 2 : 1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item,
                        style: TextStyle(
                          fontFamily: ObsidianThemeData.bodyFontFamily,
                          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                          fontSize: 13.5,
                          color: isTag ? theme.tagPillText : theme.bodyInk,
                          fontWeight: isTag ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                      if (!widget.isReadingView) ...[
                        const SizedBox(width: 4),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            key: Key("obsidian_prop_chip_remove_${prop.key}_$item"),
                            onTap: () => _removeChip(index, item),
                            child: Icon(
                              Icons.close_rounded,
                              size: 12,
                              color: isTag ? theme.tagPillText.withValues(alpha: 0.7) : theme.faintText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (isAddingChipHere)
              SizedBox(
                width: 112,
                child: TextField(
                  key: Key("obsidian_prop_chip_input_${prop.key}"),
                  controller: _chipInputController,
                  focusNode: _chipInputFocus,
                  cursorColor: theme.accent,
                  style: TextStyle(
                    fontFamily: ObsidianThemeData.bodyFontFamily,
                    fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                    fontSize: 13.5,
                    color: isTag ? theme.tagPillText : theme.bodyInk,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 2),
                    hintText: isTag ? "Add tag..." : "Add item...",
                    hintStyle: TextStyle(fontSize: 13, color: theme.faintText),
                  ),
                  onSubmitted: (_) => _commitAddChip(index),
                  onTapOutside: (_) => _commitAddChip(index),
                ),
              ),
          ],
        ),
      );
    }

    // Inline editing mode for text / number / date values
    if (_editingValuePropIndex == index && !widget.isReadingView) {
      return TextField(
        key: Key("obsidian_prop_value_input_${prop.key}"),
        controller: _editValueController,
        focusNode: _editValueFocus,
        cursorColor: theme.accent,
        style: TextStyle(
          fontFamily: ObsidianThemeData.bodyFontFamily,
          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
          fontSize: 13.5,
          color: theme.bodyInk,
        ),
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onSubmitted: (_) => _commitEditValue(index),
        onTapOutside: (_) => _commitEditValue(index),
      );
    }

    // Wikilink value (`[[No prior experience]]`) rendered as clickable purple link (`S04`).
    final wikiMatch = RegExp(r"^\[\[([^\]|]+)(?:\|([^\]]+))?\]\]$").firstMatch(prop.textValue.trim());
    if (wikiMatch != null) {
      final target = wikiMatch.group(1)!.trim();
      final label = wikiMatch.group(2)?.trim() ?? target;
      return Align(
        alignment: Alignment.centerLeft,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            key: Key("obsidian_prop_wikilink_${prop.key}"),
            onTap: () => widget.onOpenNoteByTitle(target),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: ObsidianThemeData.bodyFontFamily,
                fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                fontSize: 13.5,
                color: theme.internalLink,
                decoration: TextDecoration.underline,
                decorationColor: theme.internalLink.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
      );
    }

    if (prop.type == ObsidianPropertyType.date || prop.type == ObsidianPropertyType.dateTime) {
      return GestureDetector(
        key: Key("obsidian_prop_value_${prop.key}"),
        behavior: HitTestBehavior.opaque,
        onTap: () => _beginEditValue(index),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_outlined, size: 13, color: theme.mutedText),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                prop.textValue.isEmpty ? "Empty" : prop.textValue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: ObsidianThemeData.bodyFontFamily,
                  fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                  fontSize: 13.5,
                  color: prop.textValue.isEmpty ? theme.faintText : theme.bodyInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      key: Key("obsidian_prop_value_${prop.key}"),
      behavior: HitTestBehavior.opaque,
      onTap: () => _beginEditValue(index),
      child: Text(
        prop.textValue.isEmpty ? "Empty" : prop.textValue,
        style: TextStyle(
          fontFamily: ObsidianThemeData.bodyFontFamily,
          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
          fontSize: 13.5,
          color: prop.textValue.isEmpty ? theme.faintText : theme.bodyInk,
        ),
      ),
    );
  }

  Widget _buildAddPropertyRow() {
    final theme = widget.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.sidebarHoverPill.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.5, horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 140,
              child: Row(
                children: [
                  PopupMenuButton<ObsidianPropertyType>(
                    key: const Key("obsidian_new_prop_type_button"),
                    tooltip: "Property type: ${_newType.label}",
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    color: theme.contextMenuSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: theme.divider),
                    ),
                    onSelected: (type) => setState(() {
                      _newType = type;
                      _hasManualNewType = true;
                    }),
                    itemBuilder: (context) => [
                      for (final type in ObsidianPropertyType.values)
                        PopupMenuItem<ObsidianPropertyType>(
                          key: Key("obsidian_new_prop_type_opt_${type.name}"),
                          value: type,
                          height: 28,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_iconForType(type), size: 14, color: theme.mutedText),
                              const SizedBox(width: 8),
                              Text(
                                type.label,
                                style: TextStyle(
                                  fontFamily: ObsidianThemeData.bodyFontFamily,
                                  fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                                  fontSize: 13,
                                  color: theme.bodyInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    child: Icon(_iconForType(_newType), size: 15, color: theme.mutedText),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Focus(
                      onKeyEvent: (_, event) {
                        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.tab) {
                          _newValueFocus.requestFocus();
                          return KeyEventResult.handled;
                        }
                        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                          _cancelAddProperty();
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: TextField(
                        key: const Key("obsidian_new_prop_key_input"),
                        controller: _newKeyController,
                        focusNode: _newKeyFocus,
                        cursorColor: theme.accent,
                        style: TextStyle(
                          fontFamily: ObsidianThemeData.bodyFontFamily,
                          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                          fontSize: 13.5,
                          color: theme.bodyInk,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          hintText: "Property name",
                          hintStyle: TextStyle(fontSize: 13.5, color: theme.faintText),
                        ),
                        onChanged: (value) {
                          if (_hasManualNewType) {
                            return;
                          }
                          final inferred = _inferTypeForKey(value);
                          if (inferred != _newType) {
                            setState(() => _newType = inferred);
                          }
                        },
                        onSubmitted: (_) {
                          if (_newValueController.text.trim().isEmpty) {
                            _newValueFocus.requestFocus();
                          } else {
                            _commitNewProperty();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Focus(
                onKeyEvent: (_, event) {
                  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                    _cancelAddProperty();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: TextField(
                  key: const Key("obsidian_new_prop_value_input"),
                  controller: _newValueController,
                  focusNode: _newValueFocus,
                  cursorColor: theme.accent,
                  style: TextStyle(
                    fontFamily: ObsidianThemeData.bodyFontFamily,
                    fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                    fontSize: 13.5,
                    color: theme.bodyInk,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: "Empty",
                    hintStyle: TextStyle(fontSize: 13.5, color: theme.faintText),
                  ),
                  onSubmitted: (_) => _commitNewProperty(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
