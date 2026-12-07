import "package:flutter_test/flutter_test.dart";
import "package:super_text_layout/src/infrastructure/blink_controller.dart";

void main() {
  group("BlinkController", () {
    testWidgets("notifies listeners when it stops blinking", (tester) async {
      var hasNotifiedItsListener = false;

      (BlinkController(tickerProvider: tester)
        ..addListener(() {
          hasNotifiedItsListener = true;
        })).stopBlinking();

      // Ensure that the callback was called
      expect(hasNotifiedItsListener, true);
    });

    testWidgets("notifies listeners when it starts blinking", (tester) async {
      // Configure BlinkController to animate, otherwise it won't blink
      BlinkController.indeterminateAnimationsEnabled = true;

      var hasNotifiedItsListeners = false;

      final blinkController = BlinkController(tickerProvider: tester)
        ..stopBlinking()
        ..addListener(() {
          hasNotifiedItsListeners = true;
        })
        ..startBlinking();

      // Ensure that the callback was called
      expect(hasNotifiedItsListeners, true);

      // Release the ticker
      blinkController.stopBlinking();
      BlinkController.indeterminateAnimationsEnabled = false;
    });

    testWidgets("notifies listeners every time it blinks", (tester) async {
      // Configure BlinkController to animate, otherwise it won't blink
      BlinkController.indeterminateAnimationsEnabled = true;
      // duration to switch between visible and invisible
      const flashPeriod = Duration(milliseconds: 500);

      var notificationCount = 0;

      final blinkController = BlinkController(tickerProvider: tester, flashPeriod: flashPeriod)
        ..addListener(() {
          notificationCount++;
        })
        ..startBlinking();

      // Ensure that the callback was called before the first blink
      expect(notificationCount, 1);

      // Trigger the first frame, otherwise we get a zero elapsedTime in the _onTick method
      await tester.pump();
      // Trigger a frame with an ellapsed time greater than the flashPeriod,
      // so the controller should change its visible state and notify its listeners
      await tester.pump(flashPeriod + const Duration(milliseconds: 1));

      // Ensure that the callback was called a second time
      expect(notificationCount, 2);

      // Release the ticker
      blinkController.stopBlinking();
      BlinkController.indeterminateAnimationsEnabled = false;
    });

    testWidgets("can stop and then restart ticker", (tester) async {
      // Configure BlinkController to animate, otherwise it won't blink
      BlinkController.indeterminateAnimationsEnabled = true;

      var notificationCount = 0;

      final blinkController = BlinkController(tickerProvider: tester)
        ..addListener(() {
          notificationCount += 1;
        })
        ..startBlinking();
      expect(notificationCount, 1);

      // Ensure the ticker is ticking.
      expect(blinkController.isTicking, isTrue);

      // Stop the blinking, which should stop the ticker, but should retain the ticker.
      blinkController.stopBlinking();
      expect(notificationCount, 2);

      // Ensure that the ticker is no longer ticking.
      expect(blinkController.isTicking, isFalse);
      expect(blinkController.isTimerRunning, isFalse);

      blinkController.startBlinking();
      expect(notificationCount, 3);

      // Ensure that the ticker is running again, and that we're not using a timer.
      expect(blinkController.isTicking, isTrue);
      expect(blinkController.isTimerRunning, isFalse);

      // Dispose the controller so that we don't leak the ticker and cause a test error.
      blinkController.dispose();
    });

    group("with animate enabled", () {
      testWidgets("fades opacity smoothly in ticker mode", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        const flashPeriod = Duration(milliseconds: 500);
        const fadeDuration = Duration(milliseconds: 200);

        final blinkController = BlinkController(
          tickerProvider: tester,
          flashPeriod: flashPeriod,
          fadeDuration: fadeDuration,
          animate: true,
        )..startBlinking();

        expect(blinkController.isVisible, isTrue);
        expect(blinkController.opacity, 1.0);

        // Initial frame starts the ticker at elapsed == Duration.zero.
        await tester.pump();
        expect(blinkController.opacity, 1.0);

        // Hold for the flashPeriod; fade-out begins at flashPeriod.
        await tester.pump(flashPeriod);
        expect(blinkController.isVisible, isFalse);
        expect(blinkController.opacity, 1.0);

        // Halfway through fade-out.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, closeTo(0.5, 0.01));

        // End of fade-out.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, 0.0);

        // Remains invisible during the off hold period.
        await tester.pump(flashPeriod ~/ 2);
        expect(blinkController.opacity, 0.0);

        // Hold finishes; fade-in begins.
        await tester.pump(flashPeriod ~/ 2);
        expect(blinkController.isVisible, isTrue);
        expect(blinkController.opacity, 0.0);

        // Halfway through fade-in.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, closeTo(0.5, 0.01));

        // End of fade-in.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, 1.0);

        blinkController.dispose();
      });

      testWidgets("fades opacity smoothly in hybrid timer mode without continuous ticking", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        const flashPeriod = Duration(milliseconds: 500);
        const fadeDuration = Duration(milliseconds: 200);

        final blinkController = BlinkController.withTimer(
          tickerProvider: tester,
          flashPeriod: flashPeriod,
          fadeDuration: fadeDuration,
          animate: true,
        )..startBlinking();

        // During the hold period, only the Timer runs (no Ticker frame pumping).
        expect(blinkController.isBlinking, isTrue);
        expect(blinkController.isTimerRunning, isTrue);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.opacity, 1.0);

        await tester.pump(flashPeriod ~/ 2);
        expect(blinkController.isTimerRunning, isTrue);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.opacity, 1.0);

        // Hold period finishes: Timer stops and fade Ticker starts.
        await tester.pump(flashPeriod ~/ 2);
        expect(blinkController.isBlinking, isTrue);
        expect(blinkController.isTimerRunning, isFalse);
        expect(blinkController.isTicking, isTrue);
        expect(blinkController.isVisible, isFalse);
        expect(blinkController.opacity, 1.0);

        // Mid-fade.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.isTicking, isTrue);
        expect(blinkController.isTimerRunning, isFalse);
        expect(blinkController.opacity, closeTo(0.5, 0.01));

        // Fade-out finishes: Ticker stops and off-hold Timer starts.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, 0.0);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.isTimerRunning, isTrue);
        expect(blinkController.isBlinking, isTrue);

        // Off-hold finishes: fade-in Ticker starts.
        await tester.pump(flashPeriod);
        expect(blinkController.isVisible, isTrue);
        expect(blinkController.isTicking, isTrue);
        expect(blinkController.isTimerRunning, isFalse);
        expect(blinkController.opacity, 0.0);

        // Mid fade-in.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, closeTo(0.5, 0.01));

        // Fade-in finishes: back to opaque hold with Timer.
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, 1.0);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.isTimerRunning, isTrue);

        blinkController.dispose();
      });

      testWidgets("jumpToOpaque interrupts fade and restarts hold in hybrid timer mode", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        const flashPeriod = Duration(milliseconds: 500);
        const fadeDuration = Duration(milliseconds: 200);

        final blinkController = BlinkController.withTimer(
          tickerProvider: tester,
          flashPeriod: flashPeriod,
          fadeDuration: fadeDuration,
          animate: true,
        )..startBlinking();

        // Advance to mid fade-out.
        await tester.pump(flashPeriod);
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, closeTo(0.5, 0.01));
        expect(blinkController.isTicking, isTrue);

        // Jumping to opaque stops the fade ticker and restarts the hold timer.
        blinkController.jumpToOpaque();
        expect(blinkController.opacity, 1.0);
        expect(blinkController.isVisible, isTrue);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.isTimerRunning, isTrue);
        expect(blinkController.isBlinking, isTrue);

        // Advancing by fadeDuration should remain fully opaque since the hold restarted.
        await tester.pump(fadeDuration);
        expect(blinkController.opacity, 1.0);
        expect(blinkController.isTicking, isFalse);

        blinkController.dispose();
      });

      testWidgets("disabling animate mid-fade snaps opacity and stops fade ticker", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        const flashPeriod = Duration(milliseconds: 500);
        const fadeDuration = Duration(milliseconds: 200);

        final blinkController = BlinkController.withTimer(
          tickerProvider: tester,
          flashPeriod: flashPeriod,
          fadeDuration: fadeDuration,
          animate: true,
        )..startBlinking();

        // Advance to mid fade-out (target visibility is false).
        await tester.pump(flashPeriod);
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, closeTo(0.5, 0.01));
        expect(blinkController.isTicking, isTrue);

        // Disabling animation snaps opacity to the target (0.0) and resumes timer-only blinking.
        blinkController.animate = false;
        expect(blinkController.opacity, 0.0);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.isTimerRunning, isTrue);

        // Next blink snaps directly back to 1.0 without starting the ticker.
        await tester.pump(flashPeriod);
        expect(blinkController.opacity, 1.0);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.isTimerRunning, isTrue);

        blinkController.dispose();
      });

      testWidgets("settles under pumpAndSettle in hybrid timer mode", (tester) async {
        BlinkController.indeterminateAnimationsEnabled = true;
        addTearDown(() => BlinkController.indeterminateAnimationsEnabled = false);

        const flashPeriod = Duration(milliseconds: 500);
        const fadeDuration = Duration(milliseconds: 200);

        final blinkController = BlinkController.withTimer(
          tickerProvider: tester,
          flashPeriod: flashPeriod,
          fadeDuration: fadeDuration,
          animate: true,
        )..startBlinking();

        // Settles immediately during a hold period.
        await tester.pumpAndSettle();
        expect(blinkController.opacity, 1.0);

        // Advance to mid fade-out, then ensure pumpAndSettle finishes the fade and settles.
        await tester.pump(flashPeriod);
        await tester.pump(fadeDuration ~/ 2);
        expect(blinkController.opacity, closeTo(0.5, 0.01));
        expect(blinkController.isTicking, isTrue);

        await tester.pumpAndSettle();
        expect(blinkController.opacity, 0.0);
        expect(blinkController.isTicking, isFalse);
        expect(blinkController.isTimerRunning, isTrue);

        blinkController.dispose();
      });
    });
  });
}
