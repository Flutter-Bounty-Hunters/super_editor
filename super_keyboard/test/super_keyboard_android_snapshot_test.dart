import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_keyboard/super_keyboard.dart";

void main() {
  group("SuperKeyboardAndroid > getKeyboardSnapshot() >", () {
    const channel = MethodChannel("super_keyboard_android");

    setUp(TestWidgetsFlutterBinding.ensureInitialized);

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    void reportSnapshot(Map<String, Object?> snapshot) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, "getKeyboardSnapshot");
        return snapshot;
      });
    }

    test("reports the current input method, its package, and input devices", () async {
      reportSnapshot({
        "currentInputMethodInfo": _gboardInputMethodInfo,
        "currentInputMethodSubtype": _englishSubtype,
        "defaultInputMethod": _gboardId,
        "packageInfo": _gboardPackageInfo,
        "inputDevices": [_externalKeyboard],
      });

      final snapshot = await SuperKeyboardAndroid.instance.getKeyboardSnapshot();

      final ime = snapshot.currentInputMethodInfo!;
      expect(ime.id, _gboardId);
      expect(ime.packageName, "com.google.android.inputmethod.latin");
      expect(ime.loadLabel(), "Gboard");
      expect(ime.supportsStylusHandwriting, isTrue);
      expect(ime.component.flattenToString(), _gboardId);
      expect(ime.component.flattenToShortString(), "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME");
      expect(ime.getSubtypeCount(), 1);
      expect(ime.getSubtypeAt(0).languageTag, "en-US");

      expect(snapshot.currentInputMethodSubtype!.mode, "keyboard");
      expect(snapshot.defaultInputMethod, _gboardId);
      expect(snapshot.packageInfo!.versionName, "14.2.05.646105420");
      expect(snapshot.packageInfo!.longVersionCode, 140205);

      final keyboard = snapshot.inputDevices.single;
      expect(keyboard.name, "Logitech K380");
      expect(keyboard.vendorId, 1133);
      expect(keyboard.productId, 45890);
      expect(keyboard.keyboardType, AndroidInputDevice.keyboardTypeAlphabetic);
      expect(keyboard.isExternal, isTrue);
      expect(keyboard.supportsSource(AndroidInputDevice.sourceKeyboard), isTrue);
      expect(keyboard.supportsSource(AndroidInputDevice.sourceMouse), isFalse);
      expect(keyboard.motionRanges.single.max, 1.0);
    });

    test("reports values that older API levels don't have as null", () async {
      // Android 8, which has no getCurrentInputMethodInfo(), language tags, getLongVersionCode(),
      // isEnabled(), or isExternal().
      reportSnapshot({
        "currentInputMethodInfo": null,
        "currentInputMethodSubtype": {
          ..._englishSubtype,
          "languageTag": null,
          "nameOverride": null,
          "physicalKeyboardHintLanguageTag": null,
          "physicalKeyboardHintLayoutType": null,
        },
        "defaultInputMethod": _gboardId,
        "packageInfo": {..._gboardPackageInfo, "longVersionCode": null},
        "inputDevices": [
          {..._externalKeyboard, "isExternal": null},
        ],
      });

      final snapshot = await SuperKeyboardAndroid.instance.getKeyboardSnapshot();

      expect(snapshot.currentInputMethodInfo, isNull);
      expect(snapshot.defaultInputMethod, _gboardId);
      expect(snapshot.currentInputMethodSubtype!.languageTag, isNull);
      expect(snapshot.currentInputMethodSubtype!.locale, "en_US");
      expect(snapshot.packageInfo!.longVersionCode, isNull);
      expect(snapshot.packageInfo!.versionCode, 140205);
      expect(snapshot.inputDevices.single.isExternal, isNull);
    });

    test("reports no active keyboard or input devices", () async {
      reportSnapshot({
        "currentInputMethodInfo": null,
        "currentInputMethodSubtype": null,
        "defaultInputMethod": null,
        "packageInfo": null,
        "inputDevices": <Object?>[],
      });

      final snapshot = await SuperKeyboardAndroid.instance.getKeyboardSnapshot();

      expect(
        snapshot,
        const AndroidKeyboardSnapshot(
          currentInputMethodInfo: null,
          currentInputMethodSubtype: null,
          defaultInputMethod: null,
          packageInfo: null,
          inputDevices: [],
        ),
      );
    });

    test("throws when asked whether a device supports a source that wasn't recorded", () async {
      reportSnapshot({
        "currentInputMethodInfo": null,
        "currentInputMethodSubtype": null,
        "defaultInputMethod": null,
        "packageInfo": null,
        "inputDevices": [_externalKeyboard],
      });

      final snapshot = await SuperKeyboardAndroid.instance.getKeyboardSnapshot();

      // A combination of sources isn't one of the InputDevice.SOURCE_* constants.
      expect(
        () => snapshot.inputDevices.single.supportsSource(
          AndroidInputDevice.sourceKeyboard | AndroidInputDevice.sourceMouse,
        ),
        throwsArgumentError,
      );
    });
  });
}

const _gboardId = "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME";

const _englishSubtype = <String, Object?>{
  "languageTag": "en-US",
  "locale": "en_US",
  "nameOverride": null,
  "mode": "keyboard",
  "extraValue": "AsciiCapable,EmojiCapable",
  "isAuxiliary": false,
  "isAsciiCapable": true,
  "overridesImplicitlyEnabledSubtype": false,
  "nameResId": 0,
  "iconResId": 0,
  "physicalKeyboardHintLanguageTag": null,
  "physicalKeyboardHintLayoutType": null,
};

const _gboardInputMethodInfo = <String, Object?>{
  "id": _gboardId,
  "packageName": "com.google.android.inputmethod.latin",
  "serviceName": "com.android.inputmethod.latin.LatinIME",
  "component": {
    "packageName": "com.google.android.inputmethod.latin",
    "className": "com.android.inputmethod.latin.LatinIME",
    "shortClassName": "com.android.inputmethod.latin.LatinIME",
    "flattenToString": _gboardId,
    "flattenToShortString": "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME",
    "toShortString": "{com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME}",
  },
  "settingsActivity": "com.google.android.apps.inputmethod.latin.preference.SettingsActivity",
  "isDefaultResourceId": 0,
  "suppressesSpellChecker": false,
  "configChanges": 0,
  "shouldShowInInputMethodPicker": true,
  "supportsStylusHandwriting": true,
  "loadLabel": "Gboard",
  "subtypes": [_englishSubtype],
};

const _gboardPackageInfo = <String, Object?>{
  "packageName": "com.google.android.inputmethod.latin",
  "versionName": "14.2.05.646105420",
  "versionCode": 140205,
  "longVersionCode": 140205,
  "firstInstallTime": 1700000000000,
  "lastUpdateTime": 1760000000000,
};

const _externalKeyboard = <String, Object?>{
  "id": 7,
  "name": "Logitech K380",
  "descriptor": "a1b2c3",
  "vendorId": 1133,
  "productId": 45890,
  "controllerNumber": 0,
  "sources": AndroidInputDevice.sourceKeyboard,
  "keyboardType": AndroidInputDevice.keyboardTypeAlphabetic,
  "isVirtual": false,
  "isExternal": true,
  "isEnabled": true,
  "hasMicrophone": false,
  "motionRanges": [
    {
      "axis": 0,
      "source": AndroidInputDevice.sourceKeyboard,
      "min": 0.0,
      "max": 1.0,
      "flat": 0.0,
      "fuzz": 0.0,
      "range": 1.0,
      "resolution": 0.0,
    },
  ],
  "supportsSource": {
    AndroidInputDevice.sourceKeyboard: true,
    AndroidInputDevice.sourceMouse: false,
  },
};
