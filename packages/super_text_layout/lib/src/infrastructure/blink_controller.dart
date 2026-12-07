import "dart:async";

import "package:flutter/foundation.dart";
import "package:flutter/scheduler.dart";

/// Controls the visibility of something that blinks.
///
/// A [BlinkController] maintains a timer that alters [opacity] based
/// on a [flashPeriod]. The blinking can be enabled or disabled, and
/// the opacity can be immediately reset to opaque with [jumpToOpaque()].
class BlinkController with ChangeNotifier {
  // Controls whether or not all BlinkControllers animate. This is intended
  // to be used by tests to disable animations so that pumpAndSettle() doesn't
  // time out.
  @visibleForTesting
  static var indeterminateAnimationsEnabled = true;

  /// Creates a [BlinkController] that uses a [Ticker] to switch between visible
  /// and invisible.
  ///
  /// If [animate] is `true`, the [opacity] smoothly fades over [fadeDuration]
  /// when switching between visible and invisible. If [animate] is `false`, the
  /// [opacity] snaps between `1.0` and `0.0`.
  BlinkController({
    required TickerProvider tickerProvider,
    Duration flashPeriod = const Duration(milliseconds: 500),
    bool animate = false,
    Duration fadeDuration = const Duration(milliseconds: 200),
  })  : _flashPeriod = flashPeriod,
        _fadeDuration = fadeDuration,
        _animate = animate,
        _useTimer = false {
    _ticker = tickerProvider.createTicker(_onTick);
  }

  /// Creates a [BlinkController] that uses a [Timer] to wait during each
  /// opaque/transparent hold period.
  ///
  /// If [animate] is `true`, [tickerProvider] must be provided. In that mode,
  /// a [Timer] waits out each [flashPeriod] hold (avoiding continuous frame
  /// pumping) and a [Ticker] runs only during each [fadeDuration] transition.
  BlinkController.withTimer({
    Duration flashPeriod = const Duration(milliseconds: 500),
    TickerProvider? tickerProvider,
    bool animate = false,
    Duration fadeDuration = const Duration(milliseconds: 200),
  })  : assert(!animate || tickerProvider != null, "A TickerProvider must be provided when animate is true."),
        _flashPeriod = flashPeriod,
        _fadeDuration = fadeDuration,
        _animate = animate,
        _useTimer = true {
    _ticker = tickerProvider?.createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _timer?.cancel();

    super.dispose();
  }

  final bool _useTimer;

  Ticker? _ticker;
  Duration _lastBlinkTime = Duration.zero;

  @visibleForTesting
  bool get isTicking => _ticker?.isTicking ?? false;

  Timer? _timer;

  @visibleForTesting
  bool get isTimerRunning => _timer?.isActive ?? false;

  final Duration _flashPeriod;

  /// Duration to hold the fully visible or fully invisible state before the next blink.
  Duration get flashPeriod => _flashPeriod;

  final Duration _fadeDuration;

  /// Duration of the fade-in or fade-out transition when [animate] is `true`.
  Duration get fadeDuration => _fadeDuration;

  /// Whether or not the caret should animate its [opacity] when blinking.
  ///
  /// If `true`, the caret fades in and out over [fadeDuration]. If `false`,
  /// the caret snaps between `1.0` and `0.0`.
  bool get animate => _animate;
  bool _animate;
  set animate(bool newValue) {
    assert(!newValue || _ticker != null, "A TickerProvider must be provided to enable blink animation.");
    if (newValue == _animate) {
      return;
    }

    _animate = newValue;
    if (!_animate) {
      _opacity = _isVisible ? 1.0 : 0.0;
      _isHolding = true;

      if (_useTimer && (_ticker?.isTicking ?? false)) {
        _ticker!.stop();
        if (_isBlinkingEnabled) {
          _timer = Timer(_flashPeriod, _blink);
        }
      }
      notifyListeners();
    }
  }

  /// Returns `true` if this controller is currently animating a blinking
  /// signal, or `false` if it's not.
  bool get isBlinking => (_ticker?.isTicking ?? false) || (_timer?.isActive ?? false);

  var _isBlinkingEnabled = true;
  set isBlinkingEnabled(bool newValue) {
    if (newValue == _isBlinkingEnabled) {
      return;
    }

    _isBlinkingEnabled = newValue;
    if (!_isBlinkingEnabled) {
      stopBlinking();
    }
    notifyListeners();
  }

  /// Whether the target visibility state is currently visible.
  ///
  /// When [animate] is `true`, [isVisible] flips at the start of each fade
  /// transition, while [opacity] smoothly interpolates toward `1.0` or `0.0`.
  bool get isVisible => _isVisible;
  var _isVisible = true;

  double get opacity => _opacity;
  var _opacity = 1.0;

  // In pure-ticker mode with animation enabled, tracks whether we are currently
  // holding steady for [_flashPeriod] (`true`) or fading over [_fadeDuration] (`false`).
  var _isHolding = true;

  void startBlinking() {
    if (!indeterminateAnimationsEnabled) {
      // Never animate a blink when the app/test wants to avoid
      // indeterminate animations.
      return;
    }

    _isHolding = true;
    _lastBlinkTime = Duration.zero;

    if (_useTimer) {
      // We're using a Timer for the hold period. Stop any active fade ticker and restart the timer.
      _ticker?.stop();
      _timer?.cancel();
      _timer = Timer(_flashPeriod, _blink);
    } else {
      // We're using a Ticker to blink. Restart it.
      _ticker!.stop();
      unawaited(_ticker!.start());
    }

    notifyListeners();
  }

  void stopBlinking() {
    _isVisible = true; // If we're not blinking then we need to be visible
    _opacity = 1.0;
    _isHolding = true;

    _ticker?.stop();
    _timer?.cancel();
    _timer = null;

    notifyListeners();
  }

  /// Make the object completely opaque, and restart the blink timer.
  void jumpToOpaque() {
    final wasBlinking = isBlinking;
    stopBlinking();

    if (!_isBlinkingEnabled) {
      return;
    }

    if (wasBlinking) {
      startBlinking();
    }
  }

  void _onTick(Duration elapsedTime) {
    if (_useTimer) {
      // In timer mode, the ticker only runs during a fade transition.
      if (_fadeDuration <= Duration.zero) {
        _opacity = _isVisible ? 1.0 : 0.0;
        _ticker!.stop();
        if (_isBlinkingEnabled) {
          _timer = Timer(_flashPeriod, _blink);
        }
        notifyListeners();
        return;
      }

      final progress = (elapsedTime.inMicroseconds / _fadeDuration.inMicroseconds).clamp(0.0, 1.0);
      _opacity = _isVisible ? progress : 1.0 - progress;

      if (elapsedTime >= _fadeDuration) {
        _opacity = _isVisible ? 1.0 : 0.0;
        _ticker!.stop();
        if (_isBlinkingEnabled) {
          _timer = Timer(_flashPeriod, _blink);
        }
      }

      notifyListeners();
      return;
    }

    if (!_animate || _fadeDuration <= Duration.zero) {
      if (elapsedTime - _lastBlinkTime >= _flashPeriod) {
        _blink();
        _lastBlinkTime = elapsedTime;
      }
      return;
    }

    if (_isHolding) {
      if (elapsedTime - _lastBlinkTime >= _flashPeriod) {
        _isHolding = false;
        _lastBlinkTime = elapsedTime;
        _blink();
      }
    } else {
      final fadeElapsed = elapsedTime - _lastBlinkTime;
      final progress = (fadeElapsed.inMicroseconds / _fadeDuration.inMicroseconds).clamp(0.0, 1.0);
      _opacity = _isVisible ? progress : 1.0 - progress;

      if (fadeElapsed >= _fadeDuration) {
        _opacity = _isVisible ? 1.0 : 0.0;
        _isHolding = true;
        _lastBlinkTime = elapsedTime;
      }

      notifyListeners();
    }
  }

  void _blink() {
    _isVisible = !_isVisible;

    if (!_animate || _fadeDuration <= Duration.zero) {
      _opacity = _isVisible ? 1.0 : 0.0;
      notifyListeners();

      if (_useTimer) {
        _timer = _isBlinkingEnabled ? Timer(_flashPeriod, _blink) : null;
      }
      return;
    }

    if (_useTimer) {
      // Hold period finished. Start the fade transition using the ticker.
      _timer = null;
      notifyListeners();
      _ticker!.stop();
      unawaited(_ticker!.start());
    } else {
      // In pure-ticker mode, _onTick drives the fade starting from _lastBlinkTime.
      notifyListeners();
    }
  }
}

/// The way a blinking caret tracks time.
///
/// Ideally, all time in Flutter widgets is tracked by `Ticker`s because they hook into
/// Flutter's internal time reporting. This is critical for tests.
///
/// Unfortunately, at the time of this writing, running `Ticker`s forces Flutter into
/// full FPS rendering, even when nothing needs to be rebuilt or painted. For that reason,
/// [BlinkController] lets users request the use of Dart `Timer`s, which only fire
/// when needed. `Timer`s are not expected to work in widget tests.
enum BlinkTimingMode {
  ticker,
  timer,
}
