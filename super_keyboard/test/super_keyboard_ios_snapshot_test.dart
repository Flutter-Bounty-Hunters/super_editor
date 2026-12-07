import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_keyboard/super_keyboard.dart";

void main() {
  group("SuperKeyboardIOS > getKeyboardSnapshot() >", () {
    const channel = MethodChannel("super_keyboard_ios");

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      // SuperKeyboardIOS asserts that it's only created on iOS.
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    void reportSnapshot(Map<String, Object?> snapshot) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, "getKeyboardSnapshot");
        return snapshot;
      });
    }

    test("reports the active input mode and the connected physical keyboard", () async {
      reportSnapshot({
        "textInputMode": {"primaryLanguage": "en-US"},
        "coalesced": {"vendorName": "Magic Keyboard", "productCategory": "Keyboard"},
      });

      final snapshot = await SuperKeyboardIOS.instance.getKeyboardSnapshot();

      expect(
        snapshot,
        const IOSKeyboardSnapshot(
          textInputMode: IOSTextInputMode(primaryLanguage: "en-US"),
          coalesced: IOSKeyboard(vendorName: "Magic Keyboard", productCategory: "Keyboard"),
        ),
      );
    });

    test("reports values that iOS doesn't provide as null", () async {
      // The input mode has no primary language, and the keyboard has no vendor name.
      reportSnapshot({
        "textInputMode": {"primaryLanguage": null},
        "coalesced": {"vendorName": null, "productCategory": "Keyboard"},
      });

      final snapshot = await SuperKeyboardIOS.instance.getKeyboardSnapshot();

      expect(snapshot.textInputMode!.primaryLanguage, isNull);
      expect(snapshot.coalesced!.vendorName, isNull);
      expect(snapshot.coalesced!.productCategory, "Keyboard");
    });

    test("reports no input mode or physical keyboard", () async {
      // No text input has focus, and no physical keyboard is connected, or it's before iOS 14.
      reportSnapshot({
        "textInputMode": null,
        "coalesced": null,
      });

      final snapshot = await SuperKeyboardIOS.instance.getKeyboardSnapshot();

      expect(snapshot, const IOSKeyboardSnapshot(textInputMode: null, coalesced: null));
    });
  });
}
