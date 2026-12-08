## Unreleased

* Add Swift Package Manager support while retaining CocoaPods support.
* Require Flutter 3.41 and Dart 3.11 or later.

## [0.4.3]
### Dec 7, 2026
* FEATURE: Add `SuperKeyboard.findKeyboardInfo()`, which returns a one-line summary of the device's software and physical keyboards for logs and error reports.
* FEATURE: Android - Add `SuperKeyboardAndroid.instance.getKeyboardSnapshot()` (`AndroidKeyboardSnapshot`) to report the active software keyboard (IME, version, language) and connected input devices.
* FEATURE: iOS - Add `SuperKeyboardIOS.instance.getKeyboardSnapshot()` (`IOSKeyboardSnapshot`) to report the active keyboard's language and connected physical keyboard.
* FIX: Android - Don't crash when reattaching to an `Activity` after a configuration change.

## [0.4.2]
### Oct 28, 2026
* FIX: iOS - Don't react to other apps' keyboard geometry changes.

## [0.4.1]
### Sept 26, 2026
* FIX: Android - When keyboard is open, and it changes height, such as adding a suggestion bar, 
  report the new height to the Flutter side

## [0.4.0]
### March 27, 2026
* BREAKING: Remove `WidgetTester` parameter from keyboard simulator API so that it can
  be used in a wider variety of testing use-cases.

## [0.3.1]
### Jan 5, 2026
 * FIX: Wait one extra frame to report keyboard open state, to deal with Samsung
   Galaxy S24 (and maybe other) devices.

## [0.3.0]
### Nov 4, 2025
 * BREAKING: Moved logging to a class called `SKLog`, made log printer configurable by client apps.
 * BREAKING: Adjusted platform logging so that platform logs can (optionally) be forwarded to the Flutter-side logger.

## [0.2.2]
### July 6, 2025
 * FEATURE: `KeyboardHeightSimulator` can now render a widget version of a software keyboard in golden tests.
 * ADJUSTMENT: Added an option for `KeyboardPanelScaffold` to bypass Flutter's `MediaQuery`.

## [0.2.1]
### May 26, 2025
 * FIX: Fix keyboard test simulator - we accidentally hard coded the keyboard height in a few places, now it respects
   the desired keyboard height.

## [0.2.0]
### May 26, 2025
 * BREAKING: Keyboard state and height are now reported together as a "geometry" data structure.
 * ADJUSTMENT: Android - Bottom padding is now reported along with keyboard height and state.

## [0.1.1]
### Mar 27, 2025
 * FIX: Android - Only listen for keyboard changes between `onResume` and `onPause`.
 * FIX: Android - Report closed keyboard upon `onResume` in case it closed after switching the app.
 * ADJUSTMENT: Flutter + Platforms - Make logging controllable.

## [0.1.0]
### Dec 22, 2024
Initial release:
 * iOS: Reports keyboard closed, opening, open, and closing. No keyboard height.
 * Android: Reports keyboard closed, opening, open, and closing, as well as keyboard height.
