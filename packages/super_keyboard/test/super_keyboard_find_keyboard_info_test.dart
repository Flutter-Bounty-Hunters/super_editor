import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_keyboard/super_keyboard.dart";
import "package:super_keyboard/super_keyboard_test.dart";

void main() {
  group("SuperKeyboard > findKeyboardInfo() >", () {
    const androidChannel = MethodChannel("super_keyboard_android");
    const iosChannel = MethodChannel("super_keyboard_ios");

    setUp(TestWidgetsFlutterBinding.ensureInitialized);

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      SuperKeyboard.testInstance = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(androidChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(iosChannel, null);
    });

    void reportSnapshot(MethodChannel channel, Map<String, Object?> snapshot) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, "getKeyboardSnapshot");
        return snapshot;
      });
    }

    group("on Android >", () {
      setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

      test("reports the current keyboard, its version and language, and physical keyboards", () async {
        reportSnapshot(androidChannel, {
          "currentInputMethodInfo": _gboardInputMethodInfo,
          "currentInputMethodSubtype": _subtype(languageTag: "en-US"),
          "defaultInputMethod": _gboardId,
          "packageInfo": _gboardPackageInfo,
          "inputDevices": [
            _inputDevice(name: "Logitech K380", vendorId: 0x046d, productId: 0xb33a, isExternal: true),
          ],
        });

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          'platform=android ime="Gboard" ime_id=$_gboardId ime_version=14.2.05.646105420 language=en-US '
          'physical_keyboards=["Logitech K380" (046d:b33a, external)]',
        );
      });

      test("reports the default keyboard before Android 14, and only alphabetic, non-virtual keyboards", () async {
        reportSnapshot(androidChannel, {
          "currentInputMethodInfo": null,
          "currentInputMethodSubtype": _subtype(languageTag: "ko-KR"),
          "defaultInputMethod": _gboardId,
          "packageInfo": _gboardPackageInfo,
          "inputDevices": [
            _inputDevice(name: "Built-in Keyboard", vendorId: 0x18d1, productId: 0x0001, isExternal: false),
            // Excluded: Android's virtual keyboard for injected key events.
            _inputDevice(name: "Virtual", vendorId: 0, productId: 0, isExternal: false, isVirtual: true),
            // Excluded: a device that reports key events, but isn't a typing keyboard.
            _inputDevice(
              name: "gpio-keys",
              vendorId: 0,
              productId: 0,
              isExternal: false,
              keyboardType: AndroidInputDevice.keyboardTypeNonAlphabetic,
            ),
            // Excluded: a device that isn't a keyboard.
            _inputDevice(name: "Touchscreen", vendorId: 0, productId: 0, isExternal: false, isKeyboardSource: false),
            // Before Android 10, which doesn't report isExternal().
            _inputDevice(name: "Old Keyboard", vendorId: 0x1234, productId: 0x5678, isExternal: null),
          ],
        });

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          "platform=android ime_id=$_gboardId ime_version=14.2.05.646105420 language=ko-KR "
          'physical_keyboards=["Built-in Keyboard" (18d1:0001, built-in), "Old Keyboard" (1234:5678, unknown connection)]',
        );
      });

      test("reports when there's no active keyboard, language, or physical keyboard", () async {
        reportSnapshot(androidChannel, {
          "currentInputMethodInfo": null,
          "currentInputMethodSubtype": null,
          "defaultInputMethod": null,
          "packageInfo": null,
          "inputDevices": <Object?>[],
        });

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          "platform=android ime_id=none language=unknown physical_keyboards=[]",
        );
      });

      test("reports an error instead of throwing", () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          androidChannel,
          (call) async => throw PlatformException(code: "detached", message: "Not attached"),
        );

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          'platform=android error="PlatformException(detached, Not attached, null, null)"',
        );
      });
    });

    group("on iOS >", () {
      setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);

      test("reports the keyboard language and the physical keyboard", () async {
        reportSnapshot(iosChannel, {
          "textInputMode": {"primaryLanguage": "en-US"},
          "coalesced": {"vendorName": "Magic Keyboard", "productCategory": "Keyboard"},
        });

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          'platform=ios language=en-US physical_keyboard="Magic Keyboard"',
        );
      });

      test("reports when no text input has focus, and no physical keyboard is connected", () async {
        reportSnapshot(iosChannel, {
          "textInputMode": null,
          "coalesced": null,
        });

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          "platform=ios language=unknown(no focused text input) physical_keyboard=none",
        );
      });

      test("reports a connected physical keyboard without a vendor name", () async {
        reportSnapshot(iosChannel, {
          "textInputMode": {"primaryLanguage": null},
          "coalesced": {"vendorName": null, "productCategory": "Keyboard"},
        });

        expect(
          await SuperKeyboard.instance.findKeyboardInfo(),
          "platform=ios language=unknown physical_keyboard=connected(no vendor name)",
        );
      });
    });

    test("reports that other platforms are unsupported", () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

      expect(await SuperKeyboard.instance.findKeyboardInfo(), "platform=macos unsupported");
    });

    testWidgets("returns the fake keyboard info of a test keyboard", (tester) async {
      TestSuperKeyboard.install(id: "test", vsync: tester, fakeKeyboardInfo: "platform=fake");
      addTearDown(() => TestSuperKeyboard.uninstall("test"));

      expect(await SuperKeyboard.instance.findKeyboardInfo(), "platform=fake");
    });
  });
}

const _gboardId = "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME";

const _gboardInputMethodInfo = <String, Object?>{
  "id": _gboardId,
  "packageName": "com.google.android.inputmethod.latin",
  "serviceName": "com.android.inputmethod.latin.LatinIME",
  "component": {
    "packageName": "com.google.android.inputmethod.latin",
    "className": "com.android.inputmethod.latin.LatinIME",
    "shortClassName": "com.android.inputmethod.latin.LatinIME",
    "flattenToString": _gboardId,
    "flattenToShortString": _gboardId,
    "toShortString": "{$_gboardId}",
  },
  "settingsActivity": null,
  "isDefaultResourceId": 0,
  "suppressesSpellChecker": false,
  "configChanges": 0,
  "shouldShowInInputMethodPicker": true,
  "supportsStylusHandwriting": false,
  "loadLabel": "Gboard",
  "subtypes": <Object?>[],
};

const _gboardPackageInfo = <String, Object?>{
  "packageName": "com.google.android.inputmethod.latin",
  "versionName": "14.2.05.646105420",
  "versionCode": 140205,
  "longVersionCode": 140205,
  "firstInstallTime": 0,
  "lastUpdateTime": 0,
};

Map<String, Object?> _subtype({required String? languageTag}) => {
      "languageTag": languageTag,
      "locale": null,
      "nameOverride": null,
      "mode": "keyboard",
      "extraValue": "",
      "isAuxiliary": false,
      "isAsciiCapable": true,
      "overridesImplicitlyEnabledSubtype": false,
      "nameResId": 0,
      "iconResId": 0,
      "physicalKeyboardHintLanguageTag": null,
      "physicalKeyboardHintLayoutType": null,
    };

Map<String, Object?> _inputDevice({
  required String name,
  required int vendorId,
  required int productId,
  required bool? isExternal,
  bool isVirtual = false,
  bool isKeyboardSource = true,
  int keyboardType = AndroidInputDevice.keyboardTypeAlphabetic,
}) =>
    {
      "id": name.hashCode,
      "name": name,
      "descriptor": name,
      "vendorId": vendorId,
      "productId": productId,
      "controllerNumber": 0,
      "sources": isKeyboardSource ? AndroidInputDevice.sourceKeyboard : AndroidInputDevice.sourceTouchscreen,
      "keyboardType": keyboardType,
      "isVirtual": isVirtual,
      "isExternal": isExternal,
      "isEnabled": true,
      "hasMicrophone": false,
      "motionRanges": <Object?>[],
      "supportsSource": {
        AndroidInputDevice.sourceKeyboard: isKeyboardSource,
        AndroidInputDevice.sourceTouchscreen: !isKeyboardSource,
      },
    };
