import "dart:async";

import "package:flutter/foundation.dart";
import "package:material_ui/material_ui.dart";
import "package:super_keyboard/super_keyboard.dart";

void main() {
  runApp(const SuperKeyboardDemoApp());
}

class SuperKeyboardDemoApp extends StatefulWidget {
  const SuperKeyboardDemoApp({super.key});

  @override
  State<SuperKeyboardDemoApp> createState() => _SuperKeyboardDemoAppState();
}

class _SuperKeyboardDemoAppState extends State<SuperKeyboardDemoApp> {
  final _textFieldFocusNode = FocusNode(debugLabel: "demo-textfield");

  var _closeOnOutsideTap = true;
  var _isFlutterLoggingEnabled = false;
  var _isPlatformLoggingEnabled = false;

  AndroidKeyboardSnapshot? _androidKeyboardSnapshot;
  IOSKeyboardSnapshot? _iosKeyboardSnapshot;
  String? _keyboardInfo;

  @override
  void initState() {
    super.initState();

    unawaited(initSuperKeyboard());
  }

  Future<void> initSuperKeyboard() async {
    if (_isFlutterLoggingEnabled) {
      SKLog.startLogging();
    }
  }

  @override
  void dispose() {
    _textFieldFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        resizeToAvoidBottomInset: defaultTargetPlatform != TargetPlatform.android,
        body: Stack(
          children: [
            // Placeholder "X" behind content to show what we think is above the keyboard.
            SuperKeyboardBuilder(builder: (context, keyboardState) {
              final keyboardHeight = keyboardState.keyboardHeight ?? 0;

              return Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: keyboardHeight > 0 ? keyboardHeight - MediaQuery.paddingOf(context).bottom : 0,
                child: const Opacity(
                  opacity: 0.1,
                  child: Placeholder(),
                ),
              );
            }),
            Positioned.fill(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildKeyboardStateIcon(),
                      const SizedBox(height: 12),
                      SuperKeyboardBuilder(
                        builder: (context, keyboardState) {
                          return Text("Keyboard state: $_keyboardState");
                        },
                      ),
                      const SizedBox(height: 12),
                      ValueListenableBuilder(
                        valueListenable: SuperKeyboard.instance.mobileGeometry,
                        builder: (context, value, child) {
                          return Text(
                              "Keyboard height: ${value.keyboardHeight != null ? "${value.keyboardHeight!.toInt()}" : "???"}");
                        },
                      ),
                      const SizedBox(height: 48),
                      TextField(
                        focusNode: _textFieldFocusNode,
                        decoration: const InputDecoration(
                          hintText: "Type some text",
                        ),
                        onTapOutside: (_) {
                          if (_closeOnOutsideTap) {
                            FocusManager.instance.primaryFocus?.unfocus();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          // ignore: avoid_print
                          print("Requesting text field focus");
                          _textFieldFocusNode.requestFocus();

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            // ignore: avoid_print
                            print("Unfocusing text field");
                            _textFieldFocusNode.unfocus();
                          });
                        },
                        child: const Text("Open/Close Rapidly"),
                      ),
                      _buildCloseOnFocusOption(),
                      _buildFlutterLoggingOption(),
                      _buildPlatformLoggingOption(),
                      _buildKeyboardInfo(),
                      if (defaultTargetPlatform == TargetPlatform.android) //
                        _buildAndroidKeyboardSnapshot(),
                      if (defaultTargetPlatform == TargetPlatform.iOS) //
                        _buildIOSKeyboardSnapshot(),
                      ValueListenableBuilder(
                        valueListenable: SuperKeyboard.instance.mobileGeometry,
                        builder: (context, value, child) {
                          if (value.keyboardHeight == null) {
                            return const SizedBox();
                          }

                          return SizedBox(height: value.keyboardHeight! / MediaQuery.devicePixelRatioOf(context));
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyboardInfo() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          ElevatedButton(
            onPressed: () async {
              final keyboardInfo = await SuperKeyboard.instance.findKeyboardInfo();
              if (!mounted) {
                return;
              }
              setState(() {
                _keyboardInfo = keyboardInfo;
              });
            },
            child: const Text("Find Keyboard Info"),
          ),
          if (_keyboardInfo != null) //
            Text(_keyboardInfo!),
        ],
      ),
    );
  }

  Widget _buildAndroidKeyboardSnapshot() {
    final snapshot = _androidKeyboardSnapshot;

    // The active software keyboard is the current input method on Android 14+, and the
    // default input method on earlier versions.
    final ime = snapshot?.currentInputMethodInfo;
    final physicalKeyboards = snapshot?.inputDevices.where(
          (device) =>
              !device.isVirtual &&
              device.supportsSource(AndroidInputDevice.sourceKeyboard) &&
              device.keyboardType == AndroidInputDevice.keyboardTypeAlphabetic,
        ) ??
        const <AndroidInputDevice>[];

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          ElevatedButton(
            onPressed: () async {
              final snapshot = await SuperKeyboardAndroid.instance.getKeyboardSnapshot();
              if (!mounted) {
                return;
              }
              setState(() {
                _androidKeyboardSnapshot = snapshot;
              });
            },
            child: const Text("Get Keyboard Snapshot"),
          ),
          if (snapshot != null) ...[
            Text("Keyboard: ${ime?.loadLabel() ?? "???"} (${ime?.id ?? snapshot.defaultInputMethod ?? "???"})"),
            Text("Version: ${snapshot.packageInfo?.versionName ?? "???"}"),
            Text("Language: ${snapshot.currentInputMethodSubtype?.languageTag ?? "???"}"),
            Text("Physical keyboards: ${physicalKeyboards.map((keyboard) => keyboard.name).join(", ")}"),
          ],
        ],
      ),
    );
  }

  Widget _buildIOSKeyboardSnapshot() {
    final snapshot = _iosKeyboardSnapshot;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          ElevatedButton(
            onPressed: () async {
              final snapshot = await SuperKeyboardIOS.instance.getKeyboardSnapshot();
              if (!mounted) {
                return;
              }
              setState(() {
                _iosKeyboardSnapshot = snapshot;
              });
            },
            child: const Text("Get Keyboard Snapshot"),
          ),
          if (snapshot != null) ...[
            Text("Keyboard language: ${snapshot.textInputMode?.primaryLanguage ?? "???"}"),
            Text(
              "Physical keyboard: ${snapshot.coalesced == null ? "None" : snapshot.coalesced!.vendorName ?? "Unknown vendor"}",
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeyboardStateIcon() {
    return ValueListenableBuilder(
      valueListenable: SuperKeyboard.instance.mobileGeometry,
      builder: (context, value, child) {
        final icon = switch (value.keyboardState) {
          KeyboardState.closed => Icons.border_bottom,
          KeyboardState.opening => Icons.upload_sharp,
          KeyboardState.open => Icons.border_top,
          KeyboardState.closing => Icons.download_sharp,
          null => Icons.question_mark,
        };

        return Icon(
          icon,
          size: 24,
        );
      },
    );
  }

  String? get _keyboardState {
    return switch (SuperKeyboard.instance.mobileGeometry.value.keyboardState) {
      KeyboardState.closed => "Closed",
      KeyboardState.opening => "Opening",
      KeyboardState.open => "Open",
      KeyboardState.closing => "Closing",
      _ => null,
    };
  }

  Widget _buildCloseOnFocusOption() {
    return Row(
      spacing: 8,
      children: [
        const Expanded(
          child: Text("Close keyboard on outside tap"),
        ),
        Switch(
          value: _closeOnOutsideTap,
          onChanged: (newValue) {
            setState(() {
              _closeOnOutsideTap = newValue;
            });
          },
        ),
      ],
    );
  }

  Widget _buildFlutterLoggingOption() {
    return Row(
      spacing: 8,
      children: [
        const Expanded(
          child: Text("Enable flutter logs"),
        ),
        Switch(
          value: _isFlutterLoggingEnabled,
          onChanged: (newValue) {
            setState(() {
              _isFlutterLoggingEnabled = newValue;

              if (_isFlutterLoggingEnabled) {
                SKLog.startLogging();
              } else {
                SKLog.stopLogging();
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildPlatformLoggingOption() {
    return Row(
      spacing: 8,
      children: [
        const Expanded(
          child: Text("Enable platform logs"),
        ),
        Switch(
          value: _isPlatformLoggingEnabled,
          onChanged: (newValue) {
            setState(() {
              _isPlatformLoggingEnabled = newValue;
              unawaited(SuperKeyboard.instance.enablePlatformLogging(_isPlatformLoggingEnabled));
            });
          },
        ),
      ],
    );
  }
}
