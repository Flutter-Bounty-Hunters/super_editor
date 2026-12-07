package com.flutterbountyhunters.superkeyboard.super_keyboard

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.hardware.input.InputManager
import android.os.Build
import android.provider.Settings
import android.view.InputDevice
import android.view.inputmethod.InputMethodInfo
import android.view.inputmethod.InputMethodManager
import android.view.inputmethod.InputMethodSubtype
import androidx.annotation.ChecksSdkIntAtLeast

/**
 * Collects keyboard-related state that Android reports through [InputMethodManager],
 * [InputManager], [Settings.Secure], and [PackageManager], and converts it into
 * values that can be sent to Dart over a method channel.
 *
 * Each key in the returned maps is named after the Android getter, or method, that
 * produced its value, so that the Dart side can mirror Android's API.
 *
 * Android methods that aren't available on the device's API level are reported
 * as `null`.
 */
internal class KeyboardSnapshotCollector(
  private val inputMethodManager: InputMethodManager,
  private val inputManager: InputManager,
  private val packageManager: PackageManager,
  /** Returns `Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)`. */
  private val getDefaultInputMethod: () -> String?,
  /** Returns `ComponentName.unflattenFromString(componentName)`. */
  private val unflattenComponentName: (String) -> ComponentName?,
  private val sdkInt: Int,
) {
  companion object {
    fun fromContext(context: Context): KeyboardSnapshotCollector {
      return KeyboardSnapshotCollector(
        inputMethodManager = context.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager,
        inputManager = context.getSystemService(Context.INPUT_SERVICE) as InputManager,
        packageManager = context.packageManager,
        getDefaultInputMethod = {
          Settings.Secure.getString(context.contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
        },
        unflattenComponentName = { ComponentName.unflattenFromString(it) },
        sdkInt = Build.VERSION.SDK_INT,
      )
    }

    /**
     * Every `InputDevice.SOURCE_*` constant, for which [InputDevice.supportsSource]
     * is recorded, so that Dart can report Android's answers without asking again.
     */
    // Some of these constants were added after this plugin's minSdk, e.g., SOURCE_SENSOR
    // in API 31. They're compiled into this code as plain numbers, so they work on every
    // API level. On API levels that predate a source, no device can report that source,
    // so supportsSource() correctly returns `false` for it.
    @SuppressLint("InlinedApi")
    val inputDeviceSources = listOf(
      InputDevice.SOURCE_CLASS_NONE,
      InputDevice.SOURCE_CLASS_BUTTON,
      InputDevice.SOURCE_CLASS_POINTER,
      InputDevice.SOURCE_CLASS_TRACKBALL,
      InputDevice.SOURCE_CLASS_POSITION,
      InputDevice.SOURCE_CLASS_JOYSTICK,
      InputDevice.SOURCE_UNKNOWN,
      InputDevice.SOURCE_KEYBOARD,
      InputDevice.SOURCE_DPAD,
      InputDevice.SOURCE_GAMEPAD,
      InputDevice.SOURCE_TOUCHSCREEN,
      InputDevice.SOURCE_MOUSE,
      InputDevice.SOURCE_STYLUS,
      InputDevice.SOURCE_BLUETOOTH_STYLUS,
      InputDevice.SOURCE_TRACKBALL,
      InputDevice.SOURCE_MOUSE_RELATIVE,
      InputDevice.SOURCE_TOUCHPAD,
      InputDevice.SOURCE_TOUCH_NAVIGATION,
      InputDevice.SOURCE_ROTARY_ENCODER,
      InputDevice.SOURCE_JOYSTICK,
      InputDevice.SOURCE_HDMI,
      InputDevice.SOURCE_SENSOR,
      InputDevice.SOURCE_ANY,
    )
  }

  /**
   * Returns `true` if the device's API level is at least [apiLevel].
   *
   * Lint recognizes this as an API level check, because [sdkInt] is passed in, for
   * testing, rather than read from `Build.VERSION.SDK_INT`.
   */
  @ChecksSdkIntAtLeast(parameter = 0)
  private fun isAtLeast(apiLevel: Int): Boolean = sdkInt >= apiLevel

  fun collect(): Map<String, Any?> {
    val currentInputMethodInfo = if (isAtLeast(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)) {
      inputMethodManager.currentInputMethodInfo
    } else {
      null
    }
    val defaultInputMethod = getDefaultInputMethod()

    // The active software keyboard is the current input method on Android 14+, and
    // the user's default input method on earlier versions.
    val activePackageName = currentInputMethodInfo?.packageName
      ?: defaultInputMethod?.let { unflattenComponentName(it)?.packageName }

    return mapOf(
      "currentInputMethodInfo" to currentInputMethodInfo?.let { serializeInputMethodInfo(it) },
      "currentInputMethodSubtype" to inputMethodManager.currentInputMethodSubtype?.let { serializeInputMethodSubtype(it) },
      "defaultInputMethod" to defaultInputMethod,
      "packageInfo" to activePackageName?.let { getPackageInfo(it) }?.let { serializePackageInfo(it) },
      "inputDevices" to inputManager.inputDeviceIds
        .toList()
        .mapNotNull { inputManager.getInputDevice(it) }
        .map { serializeInputDevice(it) },
    )
  }

  private fun getPackageInfo(packageName: String): PackageInfo? {
    return try {
      packageManager.getPackageInfo(packageName, 0)
    } catch (e: PackageManager.NameNotFoundException) {
      SuperKeyboardLog.w("super_keyboard", "Couldn't find package info for the active keyboard: $packageName")
      null
    }
  }

  private fun serializeInputMethodInfo(info: InputMethodInfo): Map<String, Any?> {
    return mapOf(
      "id" to info.id,
      "packageName" to info.packageName,
      "serviceName" to info.serviceName,
      "component" to serializeComponentName(info.component),
      "settingsActivity" to info.settingsActivity,
      "isDefaultResourceId" to info.isDefaultResourceId,
      "suppressesSpellChecker" to if (isAtLeast(Build.VERSION_CODES.S)) info.suppressesSpellChecker() else null,
      "configChanges" to if (isAtLeast(Build.VERSION_CODES.S)) info.configChanges else null,
      "shouldShowInInputMethodPicker" to if (isAtLeast(Build.VERSION_CODES.S)) info.shouldShowInInputMethodPicker() else null,
      "supportsStylusHandwriting" to if (isAtLeast(Build.VERSION_CODES.TIRAMISU)) info.supportsStylusHandwriting() else null,
      "loadLabel" to info.loadLabel(packageManager).toString(),
      "subtypes" to (0 until info.subtypeCount).map { serializeInputMethodSubtype(info.getSubtypeAt(it)) },
    )
  }

  private fun serializeComponentName(componentName: ComponentName): Map<String, Any?> {
    return mapOf(
      "packageName" to componentName.packageName,
      "className" to componentName.className,
      "shortClassName" to componentName.shortClassName,
      "toShortString" to componentName.toShortString(),
      "flattenToString" to componentName.flattenToString(),
      "flattenToShortString" to componentName.flattenToShortString(),
    )
  }

  private fun serializeInputMethodSubtype(subtype: InputMethodSubtype): Map<String, Any?> {
    return mapOf(
      "languageTag" to if (isAtLeast(Build.VERSION_CODES.N)) subtype.languageTag else null,
      "locale" to @Suppress("DEPRECATION") subtype.locale,
      "nameOverride" to if (isAtLeast(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)) subtype.nameOverride?.toString() else null,
      "mode" to subtype.mode,
      "extraValue" to subtype.extraValue,
      "isAuxiliary" to subtype.isAuxiliary,
      "isAsciiCapable" to subtype.isAsciiCapable,
      "overridesImplicitlyEnabledSubtype" to subtype.overridesImplicitlyEnabledSubtype(),
      "nameResId" to subtype.nameResId,
      "iconResId" to subtype.iconResId,
      "physicalKeyboardHintLanguageTag" to
        if (isAtLeast(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)) subtype.physicalKeyboardHintLanguageTag?.toLanguageTag() else null,
      "physicalKeyboardHintLayoutType" to
        if (isAtLeast(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)) subtype.physicalKeyboardHintLayoutType else null,
    )
  }

  private fun serializeInputDevice(device: InputDevice): Map<String, Any?> {
    return mapOf(
      "id" to device.id,
      "name" to device.name,
      "descriptor" to device.descriptor,
      "vendorId" to device.vendorId,
      "productId" to device.productId,
      "controllerNumber" to device.controllerNumber,
      "sources" to device.sources,
      "keyboardType" to device.keyboardType,
      "isVirtual" to device.isVirtual,
      "isExternal" to if (isAtLeast(Build.VERSION_CODES.Q)) device.isExternal else null,
      "isEnabled" to if (isAtLeast(Build.VERSION_CODES.O_MR1)) device.isEnabled else null,
      "hasMicrophone" to if (isAtLeast(Build.VERSION_CODES.M)) device.hasMicrophone() else null,
      "motionRanges" to device.motionRanges.map { serializeMotionRange(it) },
      "supportsSource" to inputDeviceSources.associateWith { device.supportsSource(it) },
    )
  }

  private fun serializeMotionRange(range: InputDevice.MotionRange): Map<String, Any?> {
    return mapOf(
      "axis" to range.axis,
      "source" to range.source,
      "min" to range.min.toDouble(),
      "max" to range.max.toDouble(),
      "flat" to range.flat.toDouble(),
      "fuzz" to range.fuzz.toDouble(),
      "range" to range.range.toDouble(),
      "resolution" to range.resolution.toDouble(),
    )
  }

  private fun serializePackageInfo(info: PackageInfo): Map<String, Any?> {
    @Suppress("DEPRECATION")
    val versionCode = info.versionCode
    return mapOf(
      "packageName" to info.packageName,
      "versionName" to info.versionName,
      "versionCode" to versionCode,
      "longVersionCode" to if (isAtLeast(Build.VERSION_CODES.P)) info.longVersionCode else null,
      "firstInstallTime" to info.firstInstallTime,
      "lastUpdateTime" to info.lastUpdateTime,
    )
  }
}
