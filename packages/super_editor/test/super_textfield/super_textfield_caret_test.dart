import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_robots/flutter_test_robots.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_text_field_test.dart";

void main() {
  group("SuperTextField caret", () {
    // Duration to switch between visible and invisible
    const flashPeriod = Duration(milliseconds: 500);

    testWidgetsOnDesktop("blinks at rest", (tester) async {
      // Configure BlinkController to animate, otherwise it won't blink
      BlinkController.indeterminateAnimationsEnabled = true;
      addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            textStyleBuilder: (_) => const TextStyle(fontSize: 16),
          ),
        ),
      );

      // Press tab to focus SuperTextField
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      // Ensure caret is visible at start
      expect(_isCaretVisible(tester), true);

      // Trigger a frame with an ellapsed time equal to the flashPeriod,
      // so the caret should change from visible to invisible
      await tester.pump(flashPeriod);

      // Ensure caret is invisible after the flash period
      expect(_isCaretVisible(tester), false);

      // Trigger another frame to make caret visible again
      await tester.pump(flashPeriod);

      // Ensure caret is visible
      expect(_isCaretVisible(tester), true);
    });

    testWidgetsOnDesktop("does NOT blink while typing", (tester) async {
      // Configure BlinkController to animate, otherwise it won't blink
      BlinkController.indeterminateAnimationsEnabled = true;
      addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

      // Interval between each key is pressed.
      final typingInterval = flashPeriod ~/ 2;

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            textStyleBuilder: (_) => const TextStyle(fontSize: 16),
          ),
        ),
      );

      // Press tab to focus SuperTextField
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      // Type after half of the flash period
      await tester.pump(typingInterval);
      await tester.typeKeyboardText("a");
      // Ensure that typing keeps caret visible
      expect(_isCaretVisible(tester), true);

      // Type after half of the flash period
      await tester.pump(typingInterval);
      await tester.typeKeyboardText("b");
      // Ensure that typing keeps caret visible
      expect(_isCaretVisible(tester), true);

      // Type after half of the flash period
      await tester.pump(typingInterval);
      await tester.typeKeyboardText("c");
      // Ensure that typing keeps caret visible
      expect(_isCaretVisible(tester), true);

      // Type after half of the flash period
      await tester.pump(typingInterval);
      await tester.typeKeyboardText("d");
      // Ensure that typing keeps caret visible
      expect(_isCaretVisible(tester), true);
    });

    testWidgetsOnAllPlatforms("is NOT displayed without a text selection", (tester) async {
      await tester.pumpWidget(
        _buildScaffold(
          child: const SuperTextField(),
        ),
      );
      await tester.pump();

      expect(_isCaretPresent(tester), isFalse);
    });

    testWidgetsOnAllPlatforms("is displayed with focus and a collapsed text selection", (tester) async {
      final controller = AttributedTextEditingController(
        selection: const TextSelection.collapsed(offset: 0),
      );

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            focusNode: FocusNode()..requestFocus(),
            textController: controller,
          ),
        ),
      );
      await tester.pump();

      expect(_isCaretPresent(tester), isTrue);
    });

    testWidgetsOnMobile("is NOT displayed with focus and an expanded text selection", (tester) async {
      final controller = AttributedTextEditingController(
        text: AttributedText("Hello, world!"),
        selection: const TextSelection(baseOffset: 0, extentOffset: 5),
      );

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            focusNode: FocusNode()..requestFocus(),
            textController: controller,
          ),
        ),
      );
      await tester.pump();

      expect(_isCaretPresent(tester), isFalse);
    });

    testWidgetsOnAllPlatforms("uses the given caretStyle", (tester) async {
      final controller = AttributedTextEditingController(
        selection: const TextSelection.collapsed(offset: 0),
      );

      const caretStyle = CaretStyle(
        color: Colors.red,
        width: 5,
        borderRadius: BorderRadius.all(Radius.circular(2.0)),
      );

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            focusNode: FocusNode()..requestFocus(),
            textController: controller,
            caretStyle: caretStyle,
          ),
        ),
      );
      await tester.pump();

      final caret = tester.widget<TextLayoutCaret>(find.byType(TextLayoutCaret));

      expect(caret.style.color, caretStyle.color);
      expect(caret.style.width, caretStyle.width);
      expect(caret.style.borderRadius, caretStyle.borderRadius);
    });

    testWidgetsOnMobile("does not blink while dragging the caret", (tester) async {
      addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

      final controller = AttributedTextEditingController(
        text: AttributedText(
          "SuperTextField with a content that spans multiple lines of text to test scrolling with  a scrollbar.",
        ),
      );

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            textController: controller,
          ),
        ),
      );

      await tester.placeCaretInSuperTextField(0);

      // Configure BlinkController to animate, otherwise it won't blink.
      BlinkController.indeterminateAnimationsEnabled = true;

      // Drag caret by a small distance so that we trigger a user drag event.
      // This drag event is continued down below so that we can check for caret blinking
      // during a user drag.
      final TestGesture gesture = await tester.dragCaretByDistanceInSuperTextField(const Offset(100, 100));
      addTearDown(gesture.removePointer);

      // Check for the caret visibility across 3-4 frames and ensure it doesn't blink.
      // Test in half-flash period intervals as we don't know how much time has passed and
      // we might get unlucky and check the visibility when the caret is momentarily
      // invisible.

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);
    });

    testWidgetsOnMobile("does not blink while dragging expanded handles", (tester) async {
      addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

      final controller = AttributedTextEditingController(
        text: AttributedText(
          "SuperTextField with a content that spans multiple lines of text to test scrolling with  a scrollbar.",
        ),
      );

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            textController: controller,
          ),
        ),
      );

      await tester.doubleTapAtSuperTextField(0);

      // Configure BlinkController to animate, otherwise it won't blink.
      BlinkController.indeterminateAnimationsEnabled = true;

      // Drag the upstream selection handle by a small distance so that we trigger a
      // user drag event. This drag event is continued down below so that we can check
      // for caret blinking during a user drag.
      final TestGesture upstreamHandleGesture =
          await tester.dragUpstreamMobileHandleByDistanceInSuperTextField(const Offset(100, 100));
      addTearDown(upstreamHandleGesture.removePointer);

      // Check for the caret visibility across 3-4 frames and ensure it doesn't blink.
      // Test in half-flash period intervals as we don't know how much time has passed and
      // we might get unlucky and check the visibility when the caret is momentarily
      // invisible.

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      // End the current drag gesture before we start the downstream handle drag.
      // We don't want multiple gesture pointers active at the same time.
      await upstreamHandleGesture.up();
      await tester.pump();

      // Drag the downstream selection handle by a small distance so that we trigger a
      // user drag event. This drag event is continued down below so that we can check
      // for caret blinking during a user drag.
      final TestGesture downstreamHandleGesture =
          await tester.dragDownstreamMobileHandleByDistanceInSuperTextField(const Offset(100, 100));
      addTearDown(downstreamHandleGesture.removePointer);

      // Check for the caret visibility across 3-4 frames and ensure it doesn't blink.
      // Test in half-flash period intervals as we don't know how much time has passed and
      // we might get unlucky and check the visibility when the caret is momentarily
      // invisible.

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);
    });

    testWidgetsOnAndroid("does not blink while dragging collapsed handle", (tester) async {
      addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

      final controller = AttributedTextEditingController(
        text: AttributedText(
          "SuperTextField with a content that spans multiple lines of text to test scrolling with  a scrollbar.",
        ),
      );

      await tester.pumpWidget(
        _buildScaffold(
          child: SuperTextField(
            textController: controller,
          ),
        ),
      );

      await tester.placeCaretInSuperTextField(0);

      // Configure BlinkController to animate, otherwise it won't blink.
      BlinkController.indeterminateAnimationsEnabled = true;

      // Drag the collapsed handle by a small distance so that we trigger a
      // user drag event. This drag event is continued down below so that we
      // can check for caret blinking during a user drag.
      final TestGesture gesture =
          await tester.dragAndroidCollapsedHandleByDistanceInSuperTextField(const Offset(100, 100));
      addTearDown(gesture.removePointer);

      // Check for the caret visibility across 3-4 frames and ensure it doesn't blink.
      // Test in half-flash period intervals as we don't know how much time has passed and
      // we might get unlucky and check the visibility when the caret is momentarily
      // invisible.

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);

      await tester.pump(flashPeriod ~/ 2);

      // Ensure caret is visible.
      expect(_isCaretVisible(tester), true);
    });

    group("iOS animated caret blink", () {
      const fadeDuration = Duration(milliseconds: 200);

      testWidgetsOnIos("snaps opacity by default", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        final controller = AttributedTextEditingController(
          selection: const TextSelection.collapsed(offset: 0),
        );
        final focusNode = FocusNode()..requestFocus();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          _buildScaffold(
            child: SuperTextField(
              focusNode: focusNode,
              textController: controller,
              blinkTimingMode: BlinkTimingMode.timer,
            ),
          ),
        );
        await tester.pump();

        expect(_caretOpacity(tester), 1.0);

        await tester.pump(flashPeriod);
        expect(_caretOpacity(tester), 0.0);

        await tester.pump(flashPeriod);
        expect(_caretOpacity(tester), 1.0);
      });

      testWidgetsOnIos("fades opacity in ticker mode when animateCaretBlink is true", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        final controller = AttributedTextEditingController(
          selection: const TextSelection.collapsed(offset: 0),
        );
        final focusNode = FocusNode()..requestFocus();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          _buildScaffold(
            child: SuperTextField(
              focusNode: focusNode,
              textController: controller,
              blinkTimingMode: BlinkTimingMode.ticker,
              animateCaretBlink: true,
            ),
          ),
        );
        await tester.pump();

        expect(_caretOpacity(tester), 1.0);

        // Hold for flashPeriod; fade-out begins.
        await tester.pump(flashPeriod);
        expect(_caretOpacity(tester), 1.0);

        // Halfway through fade-out.
        await tester.pump(fadeDuration ~/ 2);
        expect(_caretOpacity(tester), closeTo(0.5, 0.01));

        // End of fade-out.
        await tester.pump(fadeDuration ~/ 2);
        expect(_caretOpacity(tester), 0.0);

        // Off-hold finishes; fade-in begins.
        await tester.pump(flashPeriod);
        expect(_caretOpacity(tester), 0.0);

        // Halfway through fade-in.
        await tester.pump(fadeDuration ~/ 2);
        expect(_caretOpacity(tester), closeTo(0.5, 0.01));

        // End of fade-in.
        await tester.pump(fadeDuration ~/ 2);
        expect(_caretOpacity(tester), 1.0);
      });

      testWidgetsOnIos("fades opacity in timer mode and updates dynamically when animateCaretBlink changes",
          (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        final controller = AttributedTextEditingController(
          selection: const TextSelection.collapsed(offset: 0),
        );
        final focusNode = FocusNode()..requestFocus();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          _buildAnimatedBlinkField(
            focusNode: focusNode,
            controller: controller,
            animateCaretBlink: true,
          ),
        );
        await tester.pump();

        expect(_caretOpacity(tester), 1.0);

        // Hold finishes and fade-out starts.
        await tester.pump(flashPeriod);
        expect(_caretOpacity(tester), 1.0);

        // Halfway through fade-out.
        await tester.pump(fadeDuration ~/ 2);
        expect(_caretOpacity(tester), closeTo(0.5, 0.01));

        // pumpAndSettle completes the fade-out cleanly without timing out.
        await tester.pumpAndSettle();
        expect(_caretOpacity(tester), 0.0);

        // Advance to mid fade-in, then disable animateCaretBlink mid-fade.
        await tester.pump(flashPeriod);
        await tester.pump(fadeDuration ~/ 2);
        expect(_caretOpacity(tester), closeTo(0.5, 0.01));

        await tester.pumpWidget(
          _buildAnimatedBlinkField(
            focusNode: focusNode,
            controller: controller,
            animateCaretBlink: false,
          ),
        );
        expect(_caretOpacity(tester), 1.0);

        // Next blink snaps directly to 0.0.
        await tester.pump(flashPeriod);
        expect(_caretOpacity(tester), 0.0);
      });
    });

    group("iOS caret dragging", () {
      testWidgetsOnIos("glides smoothly over characters and animates back to snapped position on release",
          (tester) async {
        final controller = AttributedTextEditingController(
          text: AttributedText("Hello world"),
        );

        await tester.pumpWidget(
          _buildScaffold(
            child: SuperTextField(
              textController: controller,
              textStyleBuilder: (_) => const TextStyle(fontSize: 20),
            ),
          ),
        );

        await tester.placeCaretInSuperTextField(0);

        final draggableCaretState = tester.state<IOSDraggableTextFieldCaretState>(
          find.byType(IOSDraggableTextFieldCaret),
        );
        final textLayout = draggableCaretState.widget.textLayout;
        final caretWidth = draggableCaretState.widget.style.width;

        final startCaretX = textLayout.getOffsetForCaret(const TextPosition(offset: 0)).dx - caretWidth / 2;
        final char3X = textLayout.getOffsetForCaret(const TextPosition(offset: 3)).dx - caretWidth / 2;
        final char4X = textLayout.getOffsetForCaret(const TextPosition(offset: 4)).dx - caretWidth / 2;

        // Target the midpoint between character 3 and character 4 (distance clearly exceeds kTouchSlop).
        final midCharX = (char3X + char4X) / 2;
        final dragDeltaX = midCharX - startCaretX;

        final textLayoutCaretState = tester.state<TextLayoutCaretState>(find.byType(TextLayoutCaret));
        final gesture = await tester.startGesture(textLayoutCaretState.globalCaretGeometry!.center);
        addTearDown(gesture.removePointer);
        await tester.pump();

        // Move in two steps so PanGestureRecognizer crosses touch slop and updates to the target offset.
        await gesture.moveBy(Offset(dragDeltaX / 2, 0));
        await tester.pump();
        await gesture.moveBy(Offset(dragDeltaX / 2, 0));
        await tester.pump();

        // Caret glides smoothly to midCharX rather than snapping to char 3 or char 4.
        expect(draggableCaretState.caretOffset!.dx, closeTo(midCharX, 0.5));
        expect(draggableCaretState.caretOffset!.dx, greaterThan(char3X + 0.5));
        expect(draggableCaretState.caretOffset!.dx, lessThan(char4X - 0.5));
        expect(draggableCaretState.isGhostCaretVisible, isFalse);

        // Release and verify smooth snap-back animation.
        final releaseCaretX = draggableCaretState.caretOffset!.dx;
        await gesture.up();
        await tester.pump();

        expect(draggableCaretState.isAnimatingCaretRelease, isTrue);

        await tester.pump(const Duration(milliseconds: 50));
        final snappedFinalX = textLayout.getOffsetForCaret(controller.selection.extent).dx - caretWidth / 2;
        final midAnimationX = draggableCaretState.caretOffset!.dx;
        expect(
          (midAnimationX - snappedFinalX).abs(),
          lessThan((releaseCaretX - snappedFinalX).abs()),
        );
        expect(midAnimationX, isNot(closeTo(snappedFinalX, 0.01)));

        await tester.pumpAndSettle();
        expect(draggableCaretState.isAnimatingCaretRelease, isFalse);
        expect(draggableCaretState.caretOffset!.dx, closeTo(snappedFinalX, 0.01));
      });

      testWidgetsOnIos("fades in a ghost caret when dragged past the end of the line and fades it out when returning",
          (tester) async {
        final controller = AttributedTextEditingController(
          text: AttributedText("Hi"),
        );

        await tester.pumpWidget(
          _buildScaffold(
            child: SuperTextField(
              textController: controller,
              textStyleBuilder: (_) => const TextStyle(fontSize: 20),
            ),
          ),
        );

        await tester.placeCaretInSuperTextField(0);

        final draggableCaretState = tester.state<IOSDraggableTextFieldCaretState>(
          find.byType(IOSDraggableTextFieldCaret),
        );
        final textLayout = draggableCaretState.widget.textLayout;
        final caretWidth = draggableCaretState.widget.style.width;

        final startCaretX = textLayout.getOffsetForCaret(const TextPosition(offset: 0)).dx - caretWidth / 2;
        final endOfLineX = textLayout.getOffsetForCaret(const TextPosition(offset: 2)).dx - caretWidth / 2;

        final textLayoutCaretState = tester.state<TextLayoutCaretState>(find.byType(TextLayoutCaret));
        final gesture = await tester.startGesture(textLayoutCaretState.globalCaretGeometry!.center);
        addTearDown(gesture.removePointer);
        await tester.pump();

        // Drag far beyond the end of "Hi" (well past the 30px threshold).
        final beyondLineDeltaX = (endOfLineX - startCaretX) + 80;
        await gesture.moveBy(Offset(beyondLineDeltaX / 2, 0));
        await tester.pump();
        await gesture.moveBy(Offset(beyondLineDeltaX / 2, 0));
        await tester.pump();

        expect(draggableCaretState.caretOffset!.dx, greaterThan(endOfLineX + 30));
        expect(draggableCaretState.isGhostCaretVisible, isTrue);
        expect(draggableCaretState.ghostCaretOffset!.dx, closeTo(endOfLineX, 0.01));

        final ghostAnimatedOpacityFinder = find.descendant(
          of: find.byType(IOSDraggableTextFieldCaret),
          matching: find.byType(AnimatedOpacity),
        );
        expect(tester.widget<AnimatedOpacity>(ghostAnimatedOpacityFinder).opacity, 1.0);

        // Drag back near the end of the line (within the 30px threshold).
        await gesture.moveBy(const Offset(-70, 0));
        await tester.pump();

        expect(draggableCaretState.isGhostCaretVisible, isFalse);
        expect(tester.widget<AnimatedOpacity>(ghostAnimatedOpacityFinder).opacity, 0.0);

        // Release and settle back to the end of the line.
        await gesture.up();
        await tester.pumpAndSettle();
        expect(draggableCaretState.caretOffset!.dx, closeTo(endOfLineX, 0.01));
      });
    });
  });
}

Widget _buildScaffold({
  required Widget child,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 300,
        child: child,
      ),
    ),
  );
}

bool _isCaretPresent(WidgetTester tester) {
  final caretMatches = find.byType(TextLayoutCaret).evaluate();
  if (caretMatches.isEmpty) {
    return false;
  }
  final caretState = (caretMatches.single as StatefulElement).state as TextLayoutCaretState;
  return caretState.isCaretPresent;
}

bool _isCaretVisible(WidgetTester tester) {
  return _caretOpacity(tester) == 1.0;
}

double _caretOpacity(WidgetTester tester) {
  final customPaint = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is CaretPainter);
  final caretPainter = tester.widget<CustomPaint>(customPaint.last).painter! as CaretPainter;
  return caretPainter.blinkController!.opacity;
}

Widget _buildAnimatedBlinkField({
  required FocusNode focusNode,
  required AttributedTextEditingController controller,
  required bool animateCaretBlink,
}) {
  return _buildScaffold(
    child: SuperTextField(
      focusNode: focusNode,
      textController: controller,
      blinkTimingMode: BlinkTimingMode.timer,
      animateCaretBlink: animateCaretBlink,
    ),
  );
}
