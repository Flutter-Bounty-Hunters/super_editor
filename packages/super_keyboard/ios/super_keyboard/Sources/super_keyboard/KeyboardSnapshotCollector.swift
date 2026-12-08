import GameController
import UIKit

/// Collects keyboard-related state that iOS reports through UIKit and the GameController
/// framework, and converts it into values that can be sent to Dart over a method channel.
///
/// Each key in the returned dictionaries is named after the iOS property that produced
/// its value, so that the Dart side can mirror iOS's API.
///
/// Values that iOS doesn't report, e.g., because they require a newer version of iOS,
/// are reported as `NSNull`.
enum KeyboardSnapshotCollector {
  static func collect() -> [String: Any] {
    return [
      "textInputMode": serializeTextInputMode(UIResponder.superKeyboardCurrentFirstResponder()?.textInputMode),
      "coalesced": serializeCoalescedKeyboard(),
    ]
  }

  /// Starts GameController's discovery of physical keyboards, which begins the first
  /// time the app accesses `GCKeyboard.coalesced`.
  static func startDiscoveringPhysicalKeyboards() {
    if #available(iOS 14.0, *) {
      _ = GCKeyboard.coalesced
    }
  }

  private static func serializeTextInputMode(_ textInputMode: UITextInputMode?) -> Any {
    guard let textInputMode = textInputMode else {
      return NSNull()
    }

    return [
      "primaryLanguage": textInputMode.primaryLanguage ?? NSNull(),
    ] as [String: Any]
  }

  private static func serializeCoalescedKeyboard() -> Any {
    guard #available(iOS 14.0, *), let keyboard = GCKeyboard.coalesced else {
      return NSNull()
    }

    return [
      "vendorName": keyboard.vendorName ?? NSNull(),
      "productCategory": keyboard.productCategory,
    ] as [String: Any]
  }
}

extension UIResponder {
  private static weak var superKeyboardFoundFirstResponder: UIResponder?

  /// Returns the current first responder, e.g., Flutter's text input view while a
  /// text field has focus, or `nil` if there's no first responder.
  ///
  /// UIKit has no API that returns the first responder. Instead, this sends an action
  /// with a `nil` target, which UIKit delivers to the first responder.
  static func superKeyboardCurrentFirstResponder() -> UIResponder? {
    superKeyboardFoundFirstResponder = nil
    UIApplication.shared.sendAction(
      #selector(superKeyboardRecordFirstResponder(_:)),
      to: nil,
      from: nil,
      for: nil
    )
    return superKeyboardFoundFirstResponder
  }

  @objc private func superKeyboardRecordFirstResponder(_ sender: Any?) {
    UIResponder.superKeyboardFoundFirstResponder = self
  }
}
