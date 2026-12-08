import "package:flutter/foundation.dart";

/// Keyboard-related state that iOS reported at a single moment, through UIKit and
/// the GameController framework.
///
/// Each property is the result of the iOS call that's named in its documentation.
///
/// Obtain a snapshot with `SuperKeyboardIOS.instance.getKeyboardSnapshot()`.
@immutable
class IOSKeyboardSnapshot {
  const IOSKeyboardSnapshot({
    required this.textInputMode,
    required this.coalesced,
  });

  /// `UIResponder.textInputMode` of the current first responder, e.g., Flutter's
  /// text input view while a text field has focus.
  ///
  /// iOS doesn't report which keyboard app is active, e.g., Apple's keyboard vs. a
  /// third-party keyboard, only the keyboard's input mode.
  ///
  /// `null` when there's no first responder, or the first responder has no text
  /// input mode, e.g., when no text input has focus.
  final IOSTextInputMode? textInputMode;

  /// `GCKeyboard.coalesced`, which represents every connected physical keyboard as a
  /// single keyboard.
  ///
  /// `null` when no physical keyboard is connected, and before iOS 14.
  final IOSKeyboard? coalesced;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IOSKeyboardSnapshot &&
          runtimeType == other.runtimeType &&
          textInputMode == other.textInputMode &&
          coalesced == other.coalesced;

  @override
  int get hashCode => Object.hash(textInputMode, coalesced);

  @override
  String toString() => "[IOSKeyboardSnapshot] - textInputMode: $textInputMode, coalesced: $coalesced";
}

/// Mirrors UIKit's `UITextInputMode`.
@immutable
class IOSTextInputMode {
  const IOSTextInputMode({
    required this.primaryLanguage,
  });

  /// `primaryLanguage`, e.g., "en-US", "ja-JP", "emoji", or "dictation".
  final String? primaryLanguage;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IOSTextInputMode && runtimeType == other.runtimeType && primaryLanguage == other.primaryLanguage;

  @override
  int get hashCode => primaryLanguage.hashCode;

  @override
  String toString() => "[IOSTextInputMode] - primaryLanguage: $primaryLanguage";
}

/// Mirrors the GameController framework's `GCKeyboard`.
@immutable
class IOSKeyboard {
  const IOSKeyboard({
    required this.vendorName,
    required this.productCategory,
  });

  /// `vendorName`, as inherited from `GCDevice`.
  ///
  /// May be generic, because iOS combines all connected keyboards into one.
  final String? vendorName;

  /// `productCategory`, as inherited from `GCDevice`.
  final String productCategory;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IOSKeyboard &&
          runtimeType == other.runtimeType &&
          vendorName == other.vendorName &&
          productCategory == other.productCategory;

  @override
  int get hashCode => Object.hash(vendorName, productCategory);

  @override
  String toString() => "[IOSKeyboard] - vendorName: $vendorName, productCategory: $productCategory";
}

/// Creates an [IOSKeyboardSnapshot] from the message that the iOS side of this
/// plugin sends over its method channel.
///
/// This isn't exported from `package:super_keyboard`.
IOSKeyboardSnapshot iosKeyboardSnapshotFromPlatform(Map<Object?, Object?> message) {
  final textInputMode = message["textInputMode"] as Map<Object?, Object?>?;
  final coalesced = message["coalesced"] as Map<Object?, Object?>?;

  return IOSKeyboardSnapshot(
    textInputMode: textInputMode == null
        ? null
        : IOSTextInputMode(
            primaryLanguage: textInputMode["primaryLanguage"] as String?,
          ),
    coalesced: coalesced == null
        ? null
        : IOSKeyboard(
            vendorName: coalesced["vendorName"] as String?,
            productCategory: coalesced["productCategory"]! as String,
          ),
  );
}
