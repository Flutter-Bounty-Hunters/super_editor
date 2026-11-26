import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:super_text_layout/experimental_flow.dart';
import 'widgets.dart';
import '../../src/pretext/fixtures.dart';

/// A measured source infobox shared by the document's real paragraph blocks.
class FloatingSourceDocument extends MultiChildRenderObjectWidget {
  FloatingSourceDocument(
      {super.key,
      required String infobox,
      required List<SourceBlock> blocks,
      ComparisonEngine engine = ComparisonEngine.flow})
      : _blocks = blocks,
        super(children: [
          SourceInfobox(markup: infobox, engine: engine),
          for (final block in blocks)
            LayoutBuilder(builder: (context, constraints) {
              final position = constraints as _BlockConstraints;
              return SourceBlockView(
                  block: block,
                  engine: engine,
                  regions: RectangularFlowRegions(obstacles: [
                    if (position.obstacle != null)
                      position.obstacle!
                          .shift(Offset(-block.indent, -position.top))
                  ]));
            }),
        ]);
  final List<SourceBlock> _blocks;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _FloatingDocument(_blocks);
  @override
  void updateRenderObject(
      BuildContext context, covariant RenderBox renderObject) {
    (renderObject as _FloatingDocument).blocks = _blocks;
  }
}

/// LayoutBuilder rebuilds a block when its document position changes, even
/// when its available width stays the same. Descendants update through the
/// normal widget layout callback, without mutating them from parent layout.
class _BlockConstraints extends BoxConstraints {
  const _BlockConstraints(double width, this.top, this.obstacle)
      : super(minWidth: width, maxWidth: width);
  final double top;
  final Rect? obstacle;
  @override
  bool operator ==(Object other) =>
      other is _BlockConstraints &&
      super == other &&
      top == other.top &&
      obstacle == other.obstacle;
  @override
  int get hashCode => Object.hash(super.hashCode, top, obstacle);
}

class _DocumentParentData extends ContainerBoxParentData<RenderBox> {}

class _FloatingDocument extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _DocumentParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _DocumentParentData> {
  _FloatingDocument(this._blocks);
  List<SourceBlock> _blocks;
  set blocks(List<SourceBlock> value) {
    _blocks = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DocumentParentData) {
      child.parentData = _DocumentParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final sidebar = firstChild!;
    // Wikipedia infobox width: 22em at 88% of the article's 16px font.
    final sidebarWidth = math.min(width, 22 * .88 * 16);
    sidebar.layout(BoxConstraints.tightFor(width: sidebarWidth),
        parentUsesSize: true);
    final floating = width >= 640;
    (sidebar.parentData! as _DocumentParentData).offset =
        Offset(floating ? width - sidebarWidth : (width - sidebarWidth) / 2, 0);
    final obstacle = floating
        ? Rect.fromLTWH(width - sidebarWidth - 16, 0, sidebarWidth + 16,
            sidebar.size.height + 16)
        : null;
    var y = floating ? 0.0 : sidebar.size.height + 20;
    var child = childAfter(sidebar);
    for (var i = 0; child != null; i++) {
      child.layout(_BlockConstraints(width, y, obstacle), parentUsesSize: true);
      (child.parentData! as _DocumentParentData).offset = Offset(0, y);
      y += child.size.height + _blocks[i].bottomGap;
      child = childAfter(child);
    }
    size = constraints.constrain(Size(width, math.max(y, sidebar.size.height)));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
