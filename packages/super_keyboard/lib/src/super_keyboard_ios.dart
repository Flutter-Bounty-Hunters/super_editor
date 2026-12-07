import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter/widgets.dart";
import "package:super_keyboard/src/keyboard.dart";
import "package:super_keyboard/src/logging.dart";
import "package:super_keyboard/src/super_keyboard_ios_snapshot.dart";

class SuperKeyboardIOSBuilder extends StatefulWidget {
  const SuperKeyboardIOSBuilder({
    super.key,
    required this.builder,
  });

  final Widget Function(BuildContext, MobileWindowGeometry) builder;

  @override
  State<SuperKeyboardIOSBuilder> createState() => _SuperKeyboardIOSBuilderState();
}

class _SuperKeyboardIOSBuilderState extends State<SuperKeyboardIOSBuilder> implements SuperKeyboardIOSListener {
  @override
  void initState() {
    super.initState();
    SuperKeyboardIOS.instance.addListener(this);
  }

  @override
  void dispose() {
    SuperKeyboardIOS.instance.removeListener(this);
    super.dispose();
  }

  @override
  void onKeyboardWillShow() {
    setState(() {});
  }

  @override
  void onKeyboardDidShow() {
    setState(() {});
  }

  @override
  void onKeyboardWillHide() {
    setState(() {});
  }

  @override
  void onKeyboardDidHide() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(
      context,
      SuperKeyboardIOS.instance.geometry.value,
    );
  }
}

class SuperKeyboardIOS {
  // Static fields are initialized lazily, on first access.
  static final instance = SuperKeyboardIOS._();

  SuperKeyboardIOS._() {
    SKLog.ios.info("Initializing iOS plugin for super_keyboard");
    assert(
      defaultTargetPlatform == TargetPlatform.iOS,
      "You shouldn't initialize SuperKeyboardIOS when not on an iOS platform. Current: $defaultTargetPlatform",
    );
    _methodChannel.setMethodCallHandler(_onPlatformMessage);
  }

  final _methodChannel = const MethodChannel("super_keyboard_ios");

  /// Enable platform-side logging, e.g., iOS logs.
  ///
  /// Optionally, log messages on the platform side can be forwarded to Dart
  /// so that they can be printed by the current [SKLog]. To do this, pass
  /// `true` for [sendPlatformLogsToDart]. When `false`, platform logs are
  /// printed on the platform side using whatever the standard logger is, e.g.,
  /// `Log` on Android and `print` on iOS. Defaults to `false`.
  Future<void> enablePlatformLogging({bool sendPlatformLogsToDart = false}) async {
    await _methodChannel.invokeMethod("startLogging", {"sendPlatformLogsToDart": sendPlatformLogsToDart});
  }

  /// Disable platform-side logging, e.g., iOS logs.
  Future<void> disablePlatformLogging() async {
    await _methodChannel.invokeMethod("stopLogging");
  }

  /// Collects keyboard-related state that iOS reports through UIKit and the
  /// GameController framework, all at the same moment.
  ///
  /// See [IOSKeyboardSnapshot] for the iOS call that produces each value.
  Future<IOSKeyboardSnapshot> getKeyboardSnapshot() async {
    final message = await _methodChannel.invokeMapMethod<Object?, Object?>("getKeyboardSnapshot");
    return iosKeyboardSnapshotFromPlatform(message!);
  }

  ValueListenable<MobileWindowGeometry> get geometry => _geometry;
  final _geometry = ValueNotifier<MobileWindowGeometry>(const MobileWindowGeometry());

  final _listeners = <SuperKeyboardIOSListener>{};
  void addListener(SuperKeyboardIOSListener listener) => _listeners.add(listener);
  void removeListener(SuperKeyboardIOSListener listener) => _listeners.remove(listener);

  Future<void> _onPlatformMessage(MethodCall message) async {
    // assert(() {
    //   SKLog.ios.fine("iOS platform message: '${message.method}', args: ${message.arguments}");
    //   return true;
    // }());

    switch (message.method) {
      case "keyboardWillShow":
        _geometry.value = _geometry.value.updateWith(
          MobileWindowGeometry(
            keyboardState: KeyboardState.opening,
            keyboardHeight: _doubleArgument(message, "keyboardHeight"),
            bottomPadding: _doubleArgument(message, "bottomPadding"),
          ),
        );

        for (final listener in _listeners) {
          listener.onKeyboardWillShow();
        }
      case "keyboardDidShow":
        _geometry.value = _geometry.value.updateWith(
          MobileWindowGeometry(
            keyboardState: KeyboardState.open,
            keyboardHeight: _doubleArgument(message, "keyboardHeight"),
            bottomPadding: _doubleArgument(message, "bottomPadding"),
          ),
        );

        for (final listener in _listeners) {
          listener.onKeyboardDidShow();
        }
      case "keyboardWillChangeFrame":
        break;
      case "keyboardWillHide":
        _geometry.value = _geometry.value.updateWith(
          MobileWindowGeometry(
            keyboardState: KeyboardState.closing,
            keyboardHeight: _doubleArgument(message, "keyboardHeight"),
            bottomPadding: _doubleArgument(message, "bottomPadding"),
          ),
        );

        for (final listener in _listeners) {
          listener.onKeyboardWillHide();
        }
      case "keyboardDidHide":
        _geometry.value = _geometry.value.updateWith(
          MobileWindowGeometry(
            keyboardState: KeyboardState.closed,
            keyboardHeight: _doubleArgument(message, "keyboardHeight"),
            bottomPadding: _doubleArgument(message, "bottomPadding"),
          ),
        );

        for (final listener in _listeners) {
          listener.onKeyboardDidHide();
        }
      case "log":
        _printIOSLog(message);
    }
  }

  void _printIOSLog(MethodCall channelMessage) {
    final arguments = channelMessage.arguments as Map<Object?, Object?>;
    final logMessage = "SK iOS: ${arguments["message"] ?? "EMPTY MESSAGE"}";
    SKLog.ios.info(logMessage);
  }
}

abstract interface class SuperKeyboardIOSListener {
  void onKeyboardWillShow();
  void onKeyboardDidShow();
  void onKeyboardWillHide();
  void onKeyboardDidHide();
}

/// Returns the [key] argument of the platform [message] as a `double`, or `null` if
/// the argument, or all arguments, are missing.
double? _doubleArgument(MethodCall message, String key) =>
    ((message.arguments as Map<Object?, Object?>?)?[key] as num?)?.toDouble();
