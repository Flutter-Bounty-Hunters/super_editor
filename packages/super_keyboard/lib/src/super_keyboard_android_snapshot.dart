import "package:flutter/foundation.dart";

/// Keyboard-related state that Android reported at a single moment, through
/// `InputMethodManager`, `InputManager`, `Settings.Secure`, and `PackageManager`.
///
/// Each property is the result of the Android call that's named in its
/// documentation. Values that Android doesn't report on the device's API level
/// are `null`.
///
/// Obtain a snapshot with `SuperKeyboardAndroid.instance.getKeyboardSnapshot()`.
@immutable
class AndroidKeyboardSnapshot {
  const AndroidKeyboardSnapshot({
    required this.currentInputMethodInfo,
    required this.currentInputMethodSubtype,
    required this.defaultInputMethod,
    required this.packageInfo,
    required this.inputDevices,
  });

  /// `InputMethodManager.getCurrentInputMethodInfo()`.
  ///
  /// `null` before Android 14 (API 34), which doesn't have this method.
  final AndroidInputMethodInfo? currentInputMethodInfo;

  /// `InputMethodManager.getCurrentInputMethodSubtype()`.
  final AndroidInputMethodSubtype? currentInputMethodSubtype;

  /// `Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)`,
  /// e.g., "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME".
  final String? defaultInputMethod;

  /// `PackageManager.getPackageInfo(packageName, 0)` for the package of the active
  /// software keyboard.
  ///
  /// The active software keyboard is [currentInputMethodInfo] on Android 14+, and
  /// [defaultInputMethod] on earlier versions. For [defaultInputMethod], the package
  /// name comes from `ComponentName.unflattenFromString(defaultInputMethod).getPackageName()`.
  ///
  /// `null` when there's no active software keyboard, or when Android throws
  /// `NameNotFoundException`, e.g., because the keyboard was uninstalled.
  final AndroidPackageInfo? packageInfo;

  /// `InputManager.getInputDevice(id)` for each ID from `InputManager.getInputDeviceIds()`.
  final List<AndroidInputDevice> inputDevices;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidKeyboardSnapshot &&
          runtimeType == other.runtimeType &&
          currentInputMethodInfo == other.currentInputMethodInfo &&
          currentInputMethodSubtype == other.currentInputMethodSubtype &&
          defaultInputMethod == other.defaultInputMethod &&
          packageInfo == other.packageInfo &&
          listEquals(inputDevices, other.inputDevices);

  @override
  int get hashCode => Object.hash(
        currentInputMethodInfo,
        currentInputMethodSubtype,
        defaultInputMethod,
        packageInfo,
        Object.hashAll(inputDevices),
      );

  @override
  String toString() => "[AndroidKeyboardSnapshot] - currentInputMethodInfo: $currentInputMethodInfo, "
      "currentInputMethodSubtype: $currentInputMethodSubtype, defaultInputMethod: $defaultInputMethod, "
      "packageInfo: $packageInfo, inputDevices: $inputDevices";
}

/// Mirrors Android's `android.view.inputmethod.InputMethodInfo`.
@immutable
class AndroidInputMethodInfo {
  const AndroidInputMethodInfo({
    required this.id,
    required this.packageName,
    required this.serviceName,
    required this.component,
    required this.settingsActivity,
    required this.isDefaultResourceId,
    required this.suppressesSpellChecker,
    required this.configChanges,
    required this.shouldShowInInputMethodPicker,
    required this.supportsStylusHandwriting,
    required String label,
    required List<AndroidInputMethodSubtype> subtypes,
  })  : _label = label,
        _subtypes = subtypes;

  /// `getId()`, e.g., "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME".
  final String id;

  /// `getPackageName()`, e.g., "com.google.android.inputmethod.latin".
  final String packageName;

  /// `getServiceName()`, e.g., "com.android.inputmethod.latin.LatinIME".
  final String serviceName;

  /// `getComponent()`.
  final AndroidComponentName component;

  /// `getSettingsActivity()`.
  final String? settingsActivity;

  /// `getIsDefaultResourceId()`.
  final int isDefaultResourceId;

  /// `suppressesSpellChecker()`. `null` before Android 12 (API 31).
  final bool? suppressesSpellChecker;

  /// `getConfigChanges()`. `null` before Android 12 (API 31).
  final int? configChanges;

  /// `shouldShowInInputMethodPicker()`. `null` before Android 12 (API 31).
  final bool? shouldShowInInputMethodPicker;

  /// `supportsStylusHandwriting()`. `null` before Android 13 (API 33).
  final bool? supportsStylusHandwriting;

  /// `loadLabel(PackageManager)`, e.g., "Gboard", as returned when the snapshot was
  /// taken, using the app's `PackageManager`.
  String loadLabel() => _label;
  final String _label;

  /// `getSubtypeCount()`.
  int getSubtypeCount() => _subtypes.length;

  /// `getSubtypeAt(index)`.
  AndroidInputMethodSubtype getSubtypeAt(int index) => _subtypes[index];

  final List<AndroidInputMethodSubtype> _subtypes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidInputMethodInfo &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          packageName == other.packageName &&
          serviceName == other.serviceName &&
          component == other.component &&
          settingsActivity == other.settingsActivity &&
          isDefaultResourceId == other.isDefaultResourceId &&
          suppressesSpellChecker == other.suppressesSpellChecker &&
          configChanges == other.configChanges &&
          shouldShowInInputMethodPicker == other.shouldShowInInputMethodPicker &&
          supportsStylusHandwriting == other.supportsStylusHandwriting &&
          _label == other._label &&
          listEquals(_subtypes, other._subtypes);

  @override
  int get hashCode => Object.hash(
        id,
        packageName,
        serviceName,
        component,
        settingsActivity,
        isDefaultResourceId,
        suppressesSpellChecker,
        configChanges,
        shouldShowInInputMethodPicker,
        supportsStylusHandwriting,
        _label,
        Object.hashAll(_subtypes),
      );

  @override
  String toString() => "[AndroidInputMethodInfo] - id: $id, label: $_label";
}

/// Mirrors Android's `android.content.ComponentName`.
@immutable
class AndroidComponentName {
  const AndroidComponentName({
    required this.packageName,
    required this.className,
    required this.shortClassName,
    required String flattenToString,
    required String flattenToShortString,
    required String toShortString,
  })  : _flattenToString = flattenToString,
        _flattenToShortString = flattenToShortString,
        _toShortString = toShortString;

  /// `getPackageName()`.
  final String packageName;

  /// `getClassName()`.
  final String className;

  /// `getShortClassName()`.
  final String shortClassName;

  /// `flattenToString()`, as returned when the snapshot was taken.
  String flattenToString() => _flattenToString;
  final String _flattenToString;

  /// `flattenToShortString()`, as returned when the snapshot was taken.
  String flattenToShortString() => _flattenToShortString;
  final String _flattenToShortString;

  /// `toShortString()`, as returned when the snapshot was taken.
  String toShortString() => _toShortString;
  final String _toShortString;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidComponentName &&
          runtimeType == other.runtimeType &&
          packageName == other.packageName &&
          className == other.className &&
          shortClassName == other.shortClassName &&
          _flattenToString == other._flattenToString &&
          _flattenToShortString == other._flattenToShortString &&
          _toShortString == other._toShortString;

  @override
  int get hashCode => Object.hash(
        packageName,
        className,
        shortClassName,
        _flattenToString,
        _flattenToShortString,
        _toShortString,
      );

  @override
  String toString() => "[AndroidComponentName] - $_flattenToString";
}

/// Mirrors Android's `android.view.inputmethod.InputMethodSubtype`.
@immutable
class AndroidInputMethodSubtype {
  const AndroidInputMethodSubtype({
    required this.languageTag,
    required this.locale,
    required this.nameOverride,
    required this.mode,
    required this.extraValue,
    required this.isAuxiliary,
    required this.isAsciiCapable,
    required this.overridesImplicitlyEnabledSubtype,
    required this.nameResId,
    required this.iconResId,
    required this.physicalKeyboardHintLanguageTag,
    required this.physicalKeyboardHintLayoutType,
  });

  /// `getLanguageTag()`, e.g., "en-US". `null` before Android 7 (API 24).
  final String? languageTag;

  /// `getLocale()`, which Android deprecated in Android 7 (API 24), in favor of [languageTag].
  final String? locale;

  /// `getNameOverride()`. `null` before Android 14 (API 34).
  final String? nameOverride;

  /// `getMode()`, e.g., "keyboard" or "voice".
  final String? mode;

  /// `getExtraValue()`.
  final String? extraValue;

  /// `isAuxiliary()`.
  final bool isAuxiliary;

  /// `isAsciiCapable()`.
  final bool isAsciiCapable;

  /// `overridesImplicitlyEnabledSubtype()`.
  final bool overridesImplicitlyEnabledSubtype;

  /// `getNameResId()`.
  final int nameResId;

  /// `getIconResId()`.
  final int iconResId;

  /// `getPhysicalKeyboardHintLanguageTag().toLanguageTag()`. `null` before Android 14 (API 34).
  final String? physicalKeyboardHintLanguageTag;

  /// `getPhysicalKeyboardHintLayoutType()`. `null` before Android 14 (API 34).
  final String? physicalKeyboardHintLayoutType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidInputMethodSubtype &&
          runtimeType == other.runtimeType &&
          languageTag == other.languageTag &&
          locale == other.locale &&
          nameOverride == other.nameOverride &&
          mode == other.mode &&
          extraValue == other.extraValue &&
          isAuxiliary == other.isAuxiliary &&
          isAsciiCapable == other.isAsciiCapable &&
          overridesImplicitlyEnabledSubtype == other.overridesImplicitlyEnabledSubtype &&
          nameResId == other.nameResId &&
          iconResId == other.iconResId &&
          physicalKeyboardHintLanguageTag == other.physicalKeyboardHintLanguageTag &&
          physicalKeyboardHintLayoutType == other.physicalKeyboardHintLayoutType;

  @override
  int get hashCode => Object.hash(
        languageTag,
        locale,
        nameOverride,
        mode,
        extraValue,
        isAuxiliary,
        isAsciiCapable,
        overridesImplicitlyEnabledSubtype,
        nameResId,
        iconResId,
        physicalKeyboardHintLanguageTag,
        physicalKeyboardHintLayoutType,
      );

  @override
  String toString() => "[AndroidInputMethodSubtype] - languageTag: $languageTag, mode: $mode";
}

/// Mirrors Android's `android.view.InputDevice`.
@immutable
class AndroidInputDevice {
  /// `InputDevice.SOURCE_CLASS_NONE`.
  static const sourceClassNone = 0;

  /// `InputDevice.SOURCE_CLASS_BUTTON`.
  static const sourceClassButton = 1;

  /// `InputDevice.SOURCE_CLASS_POINTER`.
  static const sourceClassPointer = 2;

  /// `InputDevice.SOURCE_CLASS_TRACKBALL`.
  static const sourceClassTrackball = 4;

  /// `InputDevice.SOURCE_CLASS_POSITION`.
  static const sourceClassPosition = 8;

  /// `InputDevice.SOURCE_CLASS_JOYSTICK`.
  static const sourceClassJoystick = 16;

  /// `InputDevice.SOURCE_UNKNOWN`.
  static const sourceUnknown = 0;

  /// `InputDevice.SOURCE_KEYBOARD`.
  static const sourceKeyboard = 257;

  /// `InputDevice.SOURCE_DPAD`.
  static const sourceDpad = 513;

  /// `InputDevice.SOURCE_GAMEPAD`.
  static const sourceGamepad = 1025;

  /// `InputDevice.SOURCE_TOUCHSCREEN`.
  static const sourceTouchscreen = 4098;

  /// `InputDevice.SOURCE_MOUSE`.
  static const sourceMouse = 8194;

  /// `InputDevice.SOURCE_STYLUS`.
  static const sourceStylus = 16386;

  /// `InputDevice.SOURCE_BLUETOOTH_STYLUS`.
  static const sourceBluetoothStylus = 49154;

  /// `InputDevice.SOURCE_TRACKBALL`.
  static const sourceTrackball = 65540;

  /// `InputDevice.SOURCE_MOUSE_RELATIVE`.
  static const sourceMouseRelative = 131076;

  /// `InputDevice.SOURCE_TOUCHPAD`.
  static const sourceTouchpad = 1048584;

  /// `InputDevice.SOURCE_TOUCH_NAVIGATION`.
  static const sourceTouchNavigation = 2097152;

  /// `InputDevice.SOURCE_ROTARY_ENCODER`.
  static const sourceRotaryEncoder = 4194304;

  /// `InputDevice.SOURCE_JOYSTICK`.
  static const sourceJoystick = 16777232;

  /// `InputDevice.SOURCE_HDMI`.
  static const sourceHdmi = 33554433;

  /// `InputDevice.SOURCE_SENSOR`.
  static const sourceSensor = 67108864;

  /// `InputDevice.SOURCE_ANY`.
  static const sourceAny = -256;

  /// `InputDevice.KEYBOARD_TYPE_NONE`.
  static const keyboardTypeNone = 0;

  /// `InputDevice.KEYBOARD_TYPE_NON_ALPHABETIC`.
  static const keyboardTypeNonAlphabetic = 1;

  /// `InputDevice.KEYBOARD_TYPE_ALPHABETIC`.
  static const keyboardTypeAlphabetic = 2;

  const AndroidInputDevice({
    required this.id,
    required this.name,
    required this.descriptor,
    required this.vendorId,
    required this.productId,
    required this.controllerNumber,
    required this.sources,
    required this.keyboardType,
    required this.isVirtual,
    required this.isExternal,
    required this.isEnabled,
    required this.hasMicrophone,
    required this.motionRanges,
    required Map<int, bool> supportsSource,
  }) : _supportsSource = supportsSource;

  /// `getId()`.
  final int id;

  /// `getName()`, e.g., "Logitech K380".
  final String name;

  /// `getDescriptor()`, which identifies this device across reconnects and reboots.
  final String descriptor;

  /// `getVendorId()`.
  final int vendorId;

  /// `getProductId()`.
  final int productId;

  /// `getControllerNumber()`.
  final int controllerNumber;

  /// `getSources()`.
  final int sources;

  /// `getKeyboardType()`, e.g., [keyboardTypeAlphabetic].
  final int keyboardType;

  /// `isVirtual()`.
  final bool isVirtual;

  /// `isExternal()`. `null` before Android 10 (API 29).
  final bool? isExternal;

  /// `isEnabled()`. `null` before Android 8.1 (API 27).
  final bool? isEnabled;

  /// `hasMicrophone()`. `null` before Android 6 (API 23).
  final bool? hasMicrophone;

  /// `getMotionRanges()`.
  final List<AndroidMotionRange> motionRanges;

  /// `supportsSource(source)`, as returned when the snapshot was taken.
  ///
  /// Android's answer is recorded for each of the `source*` constants in this class,
  /// e.g., [sourceKeyboard]. Throws an [ArgumentError] for any other [source].
  bool supportsSource(int source) {
    final supports = _supportsSource[source];
    if (supports == null) {
      throw ArgumentError.value(
        source,
        "source",
        "Not one of the InputDevice.SOURCE_* constants, for which supportsSource() is recorded",
      );
    }
    return supports;
  }

  final Map<int, bool> _supportsSource;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidInputDevice &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          descriptor == other.descriptor &&
          vendorId == other.vendorId &&
          productId == other.productId &&
          controllerNumber == other.controllerNumber &&
          sources == other.sources &&
          keyboardType == other.keyboardType &&
          isVirtual == other.isVirtual &&
          isExternal == other.isExternal &&
          isEnabled == other.isEnabled &&
          hasMicrophone == other.hasMicrophone &&
          listEquals(motionRanges, other.motionRanges) &&
          mapEquals(_supportsSource, other._supportsSource);

  @override
  int get hashCode => Object.hash(
        id,
        name,
        descriptor,
        vendorId,
        productId,
        controllerNumber,
        sources,
        keyboardType,
        isVirtual,
        isExternal,
        isEnabled,
        hasMicrophone,
        Object.hashAll(motionRanges),
        Object.hashAllUnordered(_supportsSource.entries.map((entry) => Object.hash(entry.key, entry.value))),
      );

  @override
  String toString() => "[AndroidInputDevice] - id: $id, name: $name, keyboardType: $keyboardType, isExternal: $isExternal";
}

/// Mirrors Android's `android.view.InputDevice.MotionRange`.
@immutable
class AndroidMotionRange {
  const AndroidMotionRange({
    required this.axis,
    required this.source,
    required this.min,
    required this.max,
    required this.flat,
    required this.fuzz,
    required this.range,
    required this.resolution,
  });

  /// `getAxis()`.
  final int axis;

  /// `getSource()`.
  final int source;

  /// `getMin()`.
  final double min;

  /// `getMax()`.
  final double max;

  /// `getFlat()`.
  final double flat;

  /// `getFuzz()`.
  final double fuzz;

  /// `getRange()`.
  final double range;

  /// `getResolution()`.
  final double resolution;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidMotionRange &&
          runtimeType == other.runtimeType &&
          axis == other.axis &&
          source == other.source &&
          min == other.min &&
          max == other.max &&
          flat == other.flat &&
          fuzz == other.fuzz &&
          range == other.range &&
          resolution == other.resolution;

  @override
  int get hashCode => Object.hash(axis, source, min, max, flat, fuzz, range, resolution);

  @override
  String toString() => "[AndroidMotionRange] - axis: $axis, source: $source";
}

/// Mirrors Android's `android.content.pm.PackageInfo`.
@immutable
class AndroidPackageInfo {
  const AndroidPackageInfo({
    required this.packageName,
    required this.versionName,
    required this.versionCode,
    required this.longVersionCode,
    required this.firstInstallTime,
    required this.lastUpdateTime,
  });

  /// `packageName`, e.g., "com.google.android.inputmethod.latin".
  final String packageName;

  /// `versionName`, e.g., "14.2.05.646105420".
  final String? versionName;

  /// `versionCode`, which Android deprecated in Android 9 (API 28), in favor of [longVersionCode].
  final int versionCode;

  /// `getLongVersionCode()`. `null` before Android 9 (API 28).
  final int? longVersionCode;

  /// `firstInstallTime`, in milliseconds since the epoch.
  final int firstInstallTime;

  /// `lastUpdateTime`, in milliseconds since the epoch.
  final int lastUpdateTime;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AndroidPackageInfo &&
          runtimeType == other.runtimeType &&
          packageName == other.packageName &&
          versionName == other.versionName &&
          versionCode == other.versionCode &&
          longVersionCode == other.longVersionCode &&
          firstInstallTime == other.firstInstallTime &&
          lastUpdateTime == other.lastUpdateTime;

  @override
  int get hashCode => Object.hash(
        packageName,
        versionName,
        versionCode,
        longVersionCode,
        firstInstallTime,
        lastUpdateTime,
      );

  @override
  String toString() => "[AndroidPackageInfo] - $packageName, versionName: $versionName";
}

/// Creates an [AndroidKeyboardSnapshot] from the message that the Android side of
/// this plugin sends over its method channel.
///
/// This isn't exported from `package:super_keyboard`.
AndroidKeyboardSnapshot androidKeyboardSnapshotFromPlatform(Map<Object?, Object?> message) {
  return AndroidKeyboardSnapshot(
    currentInputMethodInfo: _mapOrNull(message["currentInputMethodInfo"], _inputMethodInfoFromPlatform),
    currentInputMethodSubtype: _mapOrNull(message["currentInputMethodSubtype"], _inputMethodSubtypeFromPlatform),
    defaultInputMethod: message["defaultInputMethod"] as String?,
    packageInfo: _mapOrNull(message["packageInfo"], _packageInfoFromPlatform),
    inputDevices: _listOfMaps(message["inputDevices"], _inputDeviceFromPlatform),
  );
}

AndroidInputMethodInfo _inputMethodInfoFromPlatform(Map<Object?, Object?> message) {
  return AndroidInputMethodInfo(
    id: message["id"]! as String,
    packageName: message["packageName"]! as String,
    serviceName: message["serviceName"]! as String,
    component: _componentNameFromPlatform(message["component"]! as Map<Object?, Object?>),
    settingsActivity: message["settingsActivity"] as String?,
    isDefaultResourceId: message["isDefaultResourceId"]! as int,
    suppressesSpellChecker: message["suppressesSpellChecker"] as bool?,
    configChanges: message["configChanges"] as int?,
    shouldShowInInputMethodPicker: message["shouldShowInInputMethodPicker"] as bool?,
    supportsStylusHandwriting: message["supportsStylusHandwriting"] as bool?,
    label: message["loadLabel"]! as String,
    subtypes: _listOfMaps(message["subtypes"], _inputMethodSubtypeFromPlatform),
  );
}

AndroidComponentName _componentNameFromPlatform(Map<Object?, Object?> message) {
  return AndroidComponentName(
    packageName: message["packageName"]! as String,
    className: message["className"]! as String,
    shortClassName: message["shortClassName"]! as String,
    flattenToString: message["flattenToString"]! as String,
    flattenToShortString: message["flattenToShortString"]! as String,
    toShortString: message["toShortString"]! as String,
  );
}

AndroidInputMethodSubtype _inputMethodSubtypeFromPlatform(Map<Object?, Object?> message) {
  return AndroidInputMethodSubtype(
    languageTag: message["languageTag"] as String?,
    locale: message["locale"] as String?,
    nameOverride: message["nameOverride"] as String?,
    mode: message["mode"] as String?,
    extraValue: message["extraValue"] as String?,
    isAuxiliary: message["isAuxiliary"]! as bool,
    isAsciiCapable: message["isAsciiCapable"]! as bool,
    overridesImplicitlyEnabledSubtype: message["overridesImplicitlyEnabledSubtype"]! as bool,
    nameResId: message["nameResId"]! as int,
    iconResId: message["iconResId"]! as int,
    physicalKeyboardHintLanguageTag: message["physicalKeyboardHintLanguageTag"] as String?,
    physicalKeyboardHintLayoutType: message["physicalKeyboardHintLayoutType"] as String?,
  );
}

AndroidInputDevice _inputDeviceFromPlatform(Map<Object?, Object?> message) {
  return AndroidInputDevice(
    id: message["id"]! as int,
    name: message["name"]! as String,
    descriptor: message["descriptor"]! as String,
    vendorId: message["vendorId"]! as int,
    productId: message["productId"]! as int,
    controllerNumber: message["controllerNumber"]! as int,
    sources: message["sources"]! as int,
    keyboardType: message["keyboardType"]! as int,
    isVirtual: message["isVirtual"]! as bool,
    isExternal: message["isExternal"] as bool?,
    isEnabled: message["isEnabled"] as bool?,
    hasMicrophone: message["hasMicrophone"] as bool?,
    motionRanges: _listOfMaps(message["motionRanges"], _motionRangeFromPlatform),
    supportsSource: (message["supportsSource"]! as Map<Object?, Object?>).map(
      (source, supports) => MapEntry(source! as int, supports! as bool),
    ),
  );
}

AndroidMotionRange _motionRangeFromPlatform(Map<Object?, Object?> message) {
  return AndroidMotionRange(
    axis: message["axis"]! as int,
    source: message["source"]! as int,
    min: message["min"]! as double,
    max: message["max"]! as double,
    flat: message["flat"]! as double,
    fuzz: message["fuzz"]! as double,
    range: message["range"]! as double,
    resolution: message["resolution"]! as double,
  );
}

AndroidPackageInfo _packageInfoFromPlatform(Map<Object?, Object?> message) {
  return AndroidPackageInfo(
    packageName: message["packageName"]! as String,
    versionName: message["versionName"] as String?,
    versionCode: message["versionCode"]! as int,
    longVersionCode: message["longVersionCode"] as int?,
    firstInstallTime: message["firstInstallTime"]! as int,
    lastUpdateTime: message["lastUpdateTime"]! as int,
  );
}

T? _mapOrNull<T>(Object? message, T Function(Map<Object?, Object?>) fromPlatform) {
  return message == null ? null : fromPlatform(message as Map<Object?, Object?>);
}

List<T> _listOfMaps<T>(Object? message, T Function(Map<Object?, Object?>) fromPlatform) {
  return [
    for (final item in message! as List<Object?>) fromPlatform(item! as Map<Object?, Object?>),
  ];
}
