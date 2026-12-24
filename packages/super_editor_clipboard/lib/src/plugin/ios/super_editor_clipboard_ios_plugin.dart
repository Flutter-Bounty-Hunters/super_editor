import "dart:async";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";

class SuperEditorClipboardIosPlugin {
  @visibleForTesting
  static const methodChannel = MethodChannel("super_editor_clipboard.ios");

  @visibleForTesting
  static const messageToPlatformEnableCustomPaste = "enableCustomPaste";
  @visibleForTesting
  static const messageToPlatformDisableCustomPaste = "disableCustomPaste";

  @visibleForTesting
  static const messageToPlatformEnableCustomCopy = "enableCustomCopy";
  @visibleForTesting
  static const messageToPlatformDisableCustomCopy = "disableCustomCopy";

  @visibleForTesting
  static const messageFromPlatformPaste = "paste";
  @visibleForTesting
  static const messageFromPlatformCopy = "copy";
  @visibleForTesting
  static const messageFromPlatformCut = "cut";

  /// Returns `true` if paste functionality currently has an owner, or `false` if nothing
  /// currently owns the native paste functionality.
  static bool get isPasteOwned => _pasteOwner != null;

  /// The object that owns control over this plugin.
  ///
  /// Only the owner can enable or disable this plugin. The concept of an owner exists to help
  /// multiple text fields and editors co-exist, without interfering with each other's claim over
  /// pasting behavior.
  ///
  /// A text field or editor should only make itself the owner when it believes that it has
  /// focus. Following this policy should minimize the possibility that paste happens in one field
  /// but ends up being handled by another.
  static Object? _pasteOwner;

  static CustomPasteDelegate? _customPasteDelegate;

  static CustomCopyDelegate? _customCopyDelegate;

  /// Returns `true` if the given [owner] is currently the owner of the native paste functionality,
  /// or `false` if it's not.
  static bool isPasteOwner(Object owner) => _pasteOwner == owner;

  /// Makes the [newOwner] the owner of native paste functionality, which can then
  /// call [enableCustomPaste], [disableCustomPaste], [enableCustomCopy] and
  /// [disableCustomCopy].
  static void takePasteOwnership(Object newOwner) {
    _pasteOwner = newOwner;
  }

  /// Releases ownership of native paste, if [owner] is currently the native paste owner.
  static void releasePasteOwnership(Object owner) {
    if (owner != _pasteOwner) {
      return;
    }

    // Paste ownership was released, so there's currently no paste owner.
    // Therefore, disable custom native paste, copy and cut.
    disableCustomPaste(_pasteOwner!);
    disableCustomCopy(_pasteOwner!);

    _pasteOwner = null;
  }

  /// Overrides Flutter's built-in iOS paste behavior by instead calling a method
  /// on the [delegate] when the user presses "paste".
  ///
  /// Does nothing if the given [pasteOwner] is currently the owner of this plugin.
  static void enableCustomPaste(Object pasteOwner, CustomPasteDelegate delegate) {
    if (pasteOwner != _pasteOwner) {
      return;
    }

    if (_customPasteDelegate != null) {
      // Custom paste is already enabled. Just replace the existing delegate
      // with the new one.
      _customPasteDelegate = delegate;
      return;
    }

    _customPasteDelegate = delegate;

    unawaited(methodChannel.invokeMethod(messageToPlatformEnableCustomPaste));
    methodChannel.setMethodCallHandler(_onMessageFromPlatform);
  }

  static Future<void> _onMessageFromPlatform(MethodCall call) async {
    switch (call.method) {
      case messageFromPlatformPaste:
        // TODO: Log a warning if we're missing a delegate
        _customPasteDelegate?.onUserRequestedPaste();
      case messageFromPlatformCopy:
        _customCopyDelegate?.onUserRequestedCopy();
      case messageFromPlatformCut:
        _customCopyDelegate?.onUserRequestedCut();
    }
  }

  /// Disables our override of Flutter's iOS paste behavior, returning to Flutter's original
  /// paste behavior.
  static void disableCustomPaste(Object owner) {
    if (owner != _pasteOwner) {
      return;
    }

    _customPasteDelegate = null;
    unawaited(methodChannel.invokeMethod(messageToPlatformDisableCustomPaste));
  }

  /// Overrides Flutter's built-in iOS copy and cut behavior by instead calling a
  /// method on the [delegate] when the user presses "copy" or "cut".
  ///
  /// Flutter's own copy and cut put the plain text of the IME on the clipboard,
  /// which loses everything that the IME's text can't represent, such as styles,
  /// links and non-text content.
  ///
  /// Does nothing unless the given [owner] is currently the owner of this plugin.
  static void enableCustomCopy(Object owner, CustomCopyDelegate delegate) {
    if (owner != _pasteOwner) {
      return;
    }

    if (_customCopyDelegate != null) {
      // Custom copy is already enabled. Just replace the existing delegate
      // with the new one.
      _customCopyDelegate = delegate;
      return;
    }

    _customCopyDelegate = delegate;

    unawaited(methodChannel.invokeMethod(messageToPlatformEnableCustomCopy));
    methodChannel.setMethodCallHandler(_onMessageFromPlatform);
  }

  /// Disables our override of Flutter's iOS copy and cut behavior, returning to
  /// Flutter's original copy and cut behavior.
  static void disableCustomCopy(Object owner) {
    if (owner != _pasteOwner) {
      return;
    }

    if (_customCopyDelegate == null) {
      return;
    }

    _customCopyDelegate = null;
    unawaited(methodChannel.invokeMethod(messageToPlatformDisableCustomCopy));
  }
}

/// Delegate that implements the iOS paste behavior when the user taps on "paste"
/// on the native iOS popover toolbar.
///
/// It's the delegate's responsibility to query the clipboard and decide what to do
/// with the content.
abstract class CustomPasteDelegate {
  void onUserRequestedPaste();
}

/// Delegate that implements the iOS copy and cut behavior when the user taps on
/// "copy" or "cut" on the native iOS popover toolbar.
///
/// It's the delegate's responsibility to write the selected content to the
/// clipboard and, for cut, to delete it.
abstract class CustomCopyDelegate {
  void onUserRequestedCopy();

  void onUserRequestedCut();
}
