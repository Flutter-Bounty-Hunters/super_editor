package com.flutterbountyhunters.superkeyboard.super_keyboard

import android.content.ComponentName
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.hardware.input.InputManager
import android.os.Build
import android.view.InputDevice
import android.view.inputmethod.InputMethodInfo
import android.view.inputmethod.InputMethodManager
import android.view.inputmethod.InputMethodSubtype
import org.mockito.ArgumentMatchers.anyInt
import org.mockito.ArgumentMatchers.anyString
import org.mockito.Mockito.mock
import org.mockito.Mockito.never
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class KeyboardSnapshotCollectorTest {
  private val gboardId = "com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME"
  private val gboardPackage = "com.google.android.inputmethod.latin"

  private val inputMethodManager = mock(InputMethodManager::class.java)
  private val inputManager = mock(InputManager::class.java)
  private val packageManager = mock(PackageManager::class.java)

  init {
    `when`(inputManager.inputDeviceIds).thenReturn(IntArray(0))
  }

  @Test
  fun onAndroid14ReportsTheCurrentInputMethodAndItsPackage() {
    val gboard = fakeInputMethodInfo()
    `when`(inputMethodManager.currentInputMethodInfo).thenReturn(gboard)
    val gboardPackageInfo = fakePackageInfo()
    `when`(packageManager.getPackageInfo(gboardPackage, 0)).thenReturn(gboardPackageInfo)

    val snapshot = collect(sdkInt = Build.VERSION_CODES.UPSIDE_DOWN_CAKE, defaultInputMethod = "other.ime/.Service")

    val currentInputMethodInfo = snapshot["currentInputMethodInfo"] as Map<*, *>
    assertEquals(gboardId, currentInputMethodInfo["id"])
    assertEquals(gboardPackage, currentInputMethodInfo["packageName"])
    assertEquals("Gboard", currentInputMethodInfo["loadLabel"])
    assertEquals(true, currentInputMethodInfo["supportsStylusHandwriting"])
    val component = currentInputMethodInfo["component"] as Map<*, *>
    assertEquals(gboardId, component["flattenToString"])
    val subtypes = currentInputMethodInfo["subtypes"] as List<*>
    assertEquals(listOf("en-US"), subtypes.map { (it as Map<*, *>)["languageTag"] })

    // The current input method takes priority over the default input method.
    assertEquals("other.ime/.Service", snapshot["defaultInputMethod"])
    val packageInfo = snapshot["packageInfo"] as Map<*, *>
    assertEquals(gboardPackage, packageInfo["packageName"])
    assertEquals("14.2.05", packageInfo["versionName"])
    assertEquals(140205L, packageInfo["longVersionCode"])
  }

  @Test
  fun beforeAndroid14ReportsTheDefaultInputMethodAndItsPackage() {
    val gboardPackageInfo = fakePackageInfo()
    `when`(packageManager.getPackageInfo(gboardPackage, 0)).thenReturn(gboardPackageInfo)

    val snapshot = collect(sdkInt = Build.VERSION_CODES.TIRAMISU, defaultInputMethod = gboardId)

    // getCurrentInputMethodInfo() doesn't exist before Android 14.
    assertNull(snapshot["currentInputMethodInfo"])
    verify(inputMethodManager, never()).currentInputMethodInfo
    assertEquals(gboardId, snapshot["defaultInputMethod"])
    assertEquals(gboardPackage, (snapshot["packageInfo"] as Map<*, *>)["packageName"])
  }

  @Test
  fun reportsNoPackageInfoWhenThereIsNoActiveInputMethod() {
    val snapshot = collect(sdkInt = Build.VERSION_CODES.TIRAMISU, defaultInputMethod = null)

    assertNull(snapshot["defaultInputMethod"])
    assertNull(snapshot["packageInfo"])
    verify(packageManager, never()).getPackageInfo(anyString(), anyInt())
  }

  @Test
  fun reportsNoPackageInfoWhenTheActivePackageIsNotFound() {
    `when`(packageManager.getPackageInfo(gboardPackage, 0))
      .thenThrow(mock(PackageManager.NameNotFoundException::class.java))

    val snapshot = collect(sdkInt = Build.VERSION_CODES.TIRAMISU, defaultInputMethod = gboardId)

    assertEquals(gboardId, snapshot["defaultInputMethod"])
    assertNull(snapshot["packageInfo"])
  }

  @Test
  fun reportsNullForValuesThatTheApiLevelDoesNotHave() {
    val gboardSubtype = fakeInputMethodInfo().getSubtypeAt(0)
    `when`(inputMethodManager.currentInputMethodSubtype).thenReturn(gboardSubtype)
    val gboardPackageInfo = fakePackageInfo()
    `when`(packageManager.getPackageInfo(gboardPackage, 0)).thenReturn(gboardPackageInfo)
    val keyboard = fakeInputDevice(id = 7, name = "Logitech K380")
    `when`(inputManager.inputDeviceIds).thenReturn(intArrayOf(7))
    `when`(inputManager.getInputDevice(7)).thenReturn(keyboard)

    val snapshot = collect(sdkInt = Build.VERSION_CODES.M, defaultInputMethod = gboardId)

    val subtype = snapshot["currentInputMethodSubtype"] as Map<*, *>
    assertNull(subtype["languageTag"]) // API 24
    assertEquals("keyboard", subtype["mode"])
    val packageInfo = snapshot["packageInfo"] as Map<*, *>
    assertNull(packageInfo["longVersionCode"]) // API 28
    val device = (snapshot["inputDevices"] as List<*>).single() as Map<*, *>
    assertNull(device["isEnabled"]) // API 27
    assertNull(device["isExternal"]) // API 29
    assertEquals(true, device["hasMicrophone"]) // API 23
  }

  @Test
  fun reportsEveryConnectedInputDeviceAndWhichSourcesItSupports() {
    val keyboard = fakeInputDevice(id = 7, name = "Logitech K380")
    `when`(keyboard.supportsSource(InputDevice.SOURCE_KEYBOARD)).thenReturn(true)
    `when`(inputManager.inputDeviceIds).thenReturn(intArrayOf(7, 8))
    `when`(inputManager.getInputDevice(7)).thenReturn(keyboard)
    // Device 8 disconnected between getInputDeviceIds() and getInputDevice().
    `when`(inputManager.getInputDevice(8)).thenReturn(null)

    val snapshot = collect(sdkInt = Build.VERSION_CODES.UPSIDE_DOWN_CAKE, defaultInputMethod = null)

    val devices = snapshot["inputDevices"] as List<*>
    assertEquals(1, devices.size)
    val device = devices.single() as Map<*, *>
    assertEquals(7, device["id"])
    assertEquals("Logitech K380", device["name"])
    assertEquals(1133, device["vendorId"])
    assertEquals(45890, device["productId"])
    assertEquals(InputDevice.KEYBOARD_TYPE_ALPHABETIC, device["keyboardType"])
    assertEquals(true, device["isExternal"])
    val supportsSource = device["supportsSource"] as Map<*, *>
    assertEquals(true, supportsSource[InputDevice.SOURCE_KEYBOARD])
    assertEquals(false, supportsSource[InputDevice.SOURCE_MOUSE])
  }

  private fun collect(sdkInt: Int, defaultInputMethod: String?): Map<String, Any?> {
    return KeyboardSnapshotCollector(
      inputMethodManager = inputMethodManager,
      inputManager = inputManager,
      packageManager = packageManager,
      getDefaultInputMethod = { defaultInputMethod },
      unflattenComponentName = { fakeComponentName(packageName = it.substringBefore("/"), flattened = it) },
      sdkInt = sdkInt,
    ).collect()
  }

  private fun fakeInputMethodInfo(): InputMethodInfo {
    val subtype = mock(InputMethodSubtype::class.java)
    `when`(subtype.languageTag).thenReturn("en-US")
    `when`(subtype.mode).thenReturn("keyboard")

    val componentName = fakeComponentName(gboardPackage, gboardId)
    val info = mock(InputMethodInfo::class.java)
    `when`(info.id).thenReturn(gboardId)
    `when`(info.packageName).thenReturn(gboardPackage)
    `when`(info.serviceName).thenReturn("com.android.inputmethod.latin.LatinIME")
    `when`(info.component).thenReturn(componentName)
    `when`(info.loadLabel(packageManager)).thenReturn("Gboard")
    `when`(info.supportsStylusHandwriting()).thenReturn(true)
    `when`(info.subtypeCount).thenReturn(1)
    `when`(info.getSubtypeAt(0)).thenReturn(subtype)
    return info
  }

  private fun fakeComponentName(packageName: String, flattened: String): ComponentName {
    val componentName = mock(ComponentName::class.java)
    `when`(componentName.packageName).thenReturn(packageName)
    `when`(componentName.flattenToString()).thenReturn(flattened)
    return componentName
  }

  private fun fakePackageInfo(): PackageInfo {
    val info = mock(PackageInfo::class.java)
    info.packageName = gboardPackage
    info.versionName = "14.2.05"
    `when`(info.longVersionCode).thenReturn(140205L)
    return info
  }

  private fun fakeInputDevice(id: Int, name: String): InputDevice {
    val device = mock(InputDevice::class.java)
    `when`(device.id).thenReturn(id)
    `when`(device.name).thenReturn(name)
    `when`(device.vendorId).thenReturn(1133)
    `when`(device.productId).thenReturn(45890)
    `when`(device.keyboardType).thenReturn(InputDevice.KEYBOARD_TYPE_ALPHABETIC)
    `when`(device.isExternal).thenReturn(true)
    `when`(device.hasMicrophone()).thenReturn(true)
    return device
  }
}
