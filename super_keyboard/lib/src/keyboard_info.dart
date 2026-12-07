import "dart:convert";

import "package:super_keyboard/src/super_keyboard_android_snapshot.dart";
import "package:super_keyboard/src/super_keyboard_ios_snapshot.dart";

/// Summarizes an Android keyboard [snapshot] as a single line of `key=value` pairs,
/// for logs and error reports.
///
/// The active software keyboard is `currentInputMethodInfo` on Android 14+, and the
/// default input method on earlier versions, which don't report the current one.
///
/// Physical keyboards are the input devices that aren't virtual, support
/// `InputDevice.SOURCE_KEYBOARD`, and have an alphabetic keyboard type.
///
/// This isn't exported from `package:super_keyboard`.
String androidKeyboardInfo(AndroidKeyboardSnapshot snapshot) {
  final ime = snapshot.currentInputMethodInfo;
  final imeId = ime?.id ?? snapshot.defaultInputMethod;

  final physicalKeyboards = snapshot.inputDevices.where(
    (device) =>
        !device.isVirtual &&
        device.supportsSource(AndroidInputDevice.sourceKeyboard) &&
        device.keyboardType == AndroidInputDevice.keyboardTypeAlphabetic,
  );

  return [
    "platform=android",
    if (ime != null) "ime=${_quote(ime.loadLabel())}",
    "ime_id=${imeId ?? "none"}",
    if (snapshot.packageInfo?.versionName != null) "ime_version=${snapshot.packageInfo!.versionName}",
    "language=${snapshot.currentInputMethodSubtype?.languageTag ?? "unknown"}",
    "physical_keyboards=[${physicalKeyboards.map(_describeAndroidKeyboard).join(", ")}]",
  ].join(" ");
}

String _describeAndroidKeyboard(AndroidInputDevice keyboard) {
  final connection = switch (keyboard.isExternal) {
    true => "external",
    false => "built-in",
    null => "unknown connection",
  };
  return "${_quote(keyboard.name)} (${_hex(keyboard.vendorId)}:${_hex(keyboard.productId)}, $connection)";
}

/// Summarizes an iOS keyboard [snapshot] as a single line of `key=value` pairs,
/// for logs and error reports.
///
/// This isn't exported from `package:super_keyboard`.
String iosKeyboardInfo(IOSKeyboardSnapshot snapshot) {
  final textInputMode = snapshot.textInputMode;
  final language = textInputMode == null
      ? "unknown(no focused text input)"
      : textInputMode.primaryLanguage ?? "unknown";

  final keyboard = snapshot.coalesced;
  final physicalKeyboard = keyboard == null
      ? "none"
      : keyboard.vendorName == null
          ? "connected(no vendor name)"
          : _quote(keyboard.vendorName!);

  return "platform=ios language=$language physical_keyboard=$physicalKeyboard";
}

/// Quotes [value], escaping any quotes within it, so that a value with spaces stays
/// a single value in a `key=value` line.
String _quote(String value) => jsonEncode(value);

String _hex(int value) => value.toRadixString(16).padLeft(4, "0");
