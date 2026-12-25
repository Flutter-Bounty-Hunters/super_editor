import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_text_layout/super_text_layout.dart";

/// Embedded Flutter demo for [SuperTextField] on the homepage toolbox section.
class SuperTextFieldDemoApp extends StatelessWidget {
  const SuperTextFieldDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: "Aeonik"),
      home: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
          ),
          child: SuperTextField(
            textStyleBuilder: _textfieldStyleBuilder,
            hintBuilder: (context) {
              return Text(
                "start typing here...",
                style: _textfieldStyleBuilder({}).copyWith(
                  color: Colors.grey,
                ),
              );
            },
            hintBehavior: HintBehavior.displayHintUntilTextEntered,
          ),
        ),
      ),
    );
  }
}

/// Embedded Flutter demo for [SuperTextWithSelection] on the homepage toolbox section.
class SelectableTextDemoApp extends StatelessWidget {
  const SelectableTextDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: "Aeonik"),
      home: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
          ),
          child: SuperTextWithSelection.single(
            richText: const TextSpan(
              text: "This text is selectable. The caret and selection rendering is custom.",
              style: TextStyle(
                color: Colors.black,
                fontSize: 16,
              ),
            ),
            userSelection: const UserSelection(
              selection: TextSelection(
                baseOffset: 13,
                extentOffset: 23,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Embedded Flutter interactive demo for [AttributedText] on the homepage toolbox section.
class AttributedTextDemoApp extends StatelessWidget {
  const AttributedTextDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: "Aeonik"),
      home: const Material(
        color: Color(0xFF003F51),
        child: _AttributedTextDemo(),
      ),
    );
  }
}

TextStyle _textfieldStyleBuilder(Set<Attribution> attributions) {
  return const TextStyle(
    color: Colors.black,
    fontSize: 14,
  );
}

class _AttributedTextDemo extends StatefulWidget {
  const _AttributedTextDemo();

  @override
  State<_AttributedTextDemo> createState() => _AttributedTextDemoState();
}

class _AttributedTextDemoState extends State<_AttributedTextDemo> {
  final List<SpanRange> _boldRanges = [];
  final List<SpanRange> _italicsRanges = [];
  final List<SpanRange> _strikethroughRanges = [];

  late String _plainText;
  late InlineSpan _richText;

  @override
  void initState() {
    super.initState();
    _computeStyledText();
  }

  void _computeStyledText() {
    var text = AttributedText(
      "This is some text styled with AttributedText",
    );

    for (final range in _boldRanges) {
      text = text.addAttribution(boldAttribution, range);
    }
    for (final range in _italicsRanges) {
      text = text.addAttribution(italicsAttribution, range);
    }
    for (final range in _strikethroughRanges) {
      text = text.addAttribution(strikethroughAttribution, range);
    }

    setState(() {
      _richText = text.computeInlineSpan(context, (Set<Attribution> attributions) {
        var newStyle = const TextStyle(
          color: Colors.white,
          fontSize: 30,
        );
        for (final attribution in attributions) {
          if (attribution == boldAttribution) {
            newStyle = newStyle.copyWith(
              fontWeight: FontWeight.bold,
            );
          } else if (attribution == italicsAttribution) {
            newStyle = newStyle.copyWith(
              fontStyle: FontStyle.italic,
            );
          } else if (attribution == strikethroughAttribution) {
            newStyle = newStyle.copyWith(
              decoration: TextDecoration.lineThrough,
            );
          }
        }
        return newStyle;
      }, const []);
      _plainText = _richText.toPlainText();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRowTitle("Bold"),
        _buildCellSelector(_boldRanges),
        _buildRowTitle("Italics"),
        _buildCellSelector(_italicsRanges),
        _buildRowTitle("Strikethrough"),
        _buildCellSelector(_strikethroughRanges),
        _buildRowTitle("Attributed Text"),
        SuperTextWithSelection.single(
          key: GlobalKey(),
          richText: _richText,
        ),
      ],
    );
  }

  Widget _buildRowTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.tealAccent,
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _buildCellSelector(List<SpanRange> rangesToUpdate) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / _plainText.length;

        return _TextRangeSelector(
          cellCount: _plainText.length,
          cellWidth: cellWidth,
          cellHeight: 20,
          onRangesChange: (newRanges) {
            rangesToUpdate
              ..clear()
              ..addAll(newRanges);
            _computeStyledText();
          },
        );
      },
    );
  }
}

class _TextRangeSelector extends StatefulWidget {
  const _TextRangeSelector({
    required this.cellCount,
    this.cellWidth = 10,
    this.cellHeight = 10,
    this.onRangesChange,
  });

  final int cellCount;
  final double cellWidth;
  final double cellHeight;
  final void Function(List<SpanRange>)? onRangesChange;

  @override
  State<_TextRangeSelector> createState() => _TextRangeSelectorState();
}

class _TextRangeSelectorState extends State<_TextRangeSelector> {
  late List<bool> _selectedCells;
  String? _selectionMode;

  @override
  void initState() {
    super.initState();
    _selectedCells = List.filled(widget.cellCount, false);
  }

  bool _isSelected(int index) {
    return _selectedCells[index];
  }

  void _onTapUp(TapUpDetails details) {
    final selectedCellIndex = _getCellIndexFromLocalOffset(details.localPosition);
    setState(() {
      _selectedCells[selectedCellIndex] = !_selectedCells[selectedCellIndex];
      _reportSelectedRanges();
    });
  }

  void _onPanStart(DragStartDetails details) {
    final selectedCellIndex = _getCellIndexFromLocalOffset(details.localPosition);
    _selectionMode = _selectedCells[selectedCellIndex] ? "deselect" : "select";
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final selectedCellIndex = _getCellIndexFromLocalOffset(details.localPosition);
    setState(() {
      _selectedCells[selectedCellIndex] = _selectionMode == "select";
      _reportSelectedRanges();
    });
  }

  int _getCellIndexFromLocalOffset(Offset localOffset) {
    return (localOffset.dx / widget.cellWidth).floor().clamp(0.0, widget.cellCount - 1).toInt();
  }

  void _reportSelectedRanges() {
    if (widget.onRangesChange == null) {
      return;
    }

    final ranges = <SpanRange>[];
    var rangeStart = -1;
    for (var i = 0; i < _selectedCells.length; ++i) {
      if (_selectedCells[i]) {
        if (rangeStart < 0) {
          rangeStart = i;
        }
      } else if (rangeStart >= 0) {
        ranges.add(SpanRange(rangeStart, i - 1));
        rangeStart = -1;
      }
    }
    if (rangeStart >= 0) {
      ranges.add(SpanRange(rangeStart, widget.cellCount - 1));
    }

    widget.onRangesChange?.call(ranges);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: _onTapUp,
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          widget.cellCount,
          (index) => Container(
            width: widget.cellWidth,
            height: widget.cellHeight,
            decoration: BoxDecoration(
              border: Border.all(color: _isSelected(index) ? Colors.tealAccent : Colors.grey),
              color: _isSelected(index) ? Colors.tealAccent.withValues(alpha: 0.7) : Colors.grey.withValues(alpha: 0.7),
            ),
          ),
        ),
      ),
    );
  }
}
