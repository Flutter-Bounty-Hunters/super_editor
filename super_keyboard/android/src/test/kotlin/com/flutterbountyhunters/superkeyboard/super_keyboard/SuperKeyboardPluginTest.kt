package com.flutterbountyhunters.superkeyboard.super_keyboard

import android.app.Activity
import android.content.res.Resources
import android.util.DisplayMetrics
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleObserver
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.embedding.engine.plugins.lifecycle.HiddenLifecycleReference
import io.flutter.plugin.common.BinaryMessenger
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class SuperKeyboardPluginTest {
  // Flutter calls this sequence when the Activity is recreated for a configuration
  // change while the FlutterEngine survives, e.g., a cached engine returned from
  // provideFlutterEngine(), and a change not listed in the manifest's configChanges.
  @Test
  fun reattachingAfterConfigChangeObservesTheNewActivityLifecycle() {
    val plugin = SuperKeyboardPlugin()
    plugin.onAttachedToEngine(fakeEngineBinding())

    val firstLifecycle = RecordingLifecycle()
    plugin.onAttachedToActivity(fakeActivityBinding(firstLifecycle))
    assertEquals(listOf<LifecycleObserver>(plugin), firstLifecycle.observers)

    plugin.onDetachedFromActivityForConfigChanges()
    assertTrue(firstLifecycle.observers.isEmpty())

    val secondLifecycle = RecordingLifecycle()
    plugin.onReattachedToActivityForConfigChanges(fakeActivityBinding(secondLifecycle))
    assertEquals(listOf<LifecycleObserver>(plugin), secondLifecycle.observers)

    plugin.onDetachedFromActivity()
    assertTrue(secondLifecycle.observers.isEmpty())
  }

  @Test
  fun detachingWithoutAnAttachedActivityDoesNotThrow() {
    val plugin = SuperKeyboardPlugin()
    plugin.onAttachedToEngine(fakeEngineBinding())

    plugin.onDetachedFromActivity()
    plugin.onDetachedFromActivityForConfigChanges()
  }

  private fun fakeEngineBinding(): FlutterPlugin.FlutterPluginBinding {
    val binding = mock(FlutterPlugin.FlutterPluginBinding::class.java)
    `when`(binding.binaryMessenger).thenReturn(mock(BinaryMessenger::class.java))
    return binding
  }

  private fun fakeActivityBinding(lifecycle: Lifecycle): ActivityPluginBinding {
    val resources = mock(Resources::class.java)
    `when`(resources.displayMetrics).thenReturn(mock(DisplayMetrics::class.java))
    val activity = mock(Activity::class.java)
    `when`(activity.resources).thenReturn(resources)

    val binding = mock(ActivityPluginBinding::class.java)
    `when`(binding.activity).thenReturn(activity)
    // FlutterLifecycleAdapter.getActivityLifecycle() unwraps this reference.
    `when`(binding.lifecycle).thenReturn(HiddenLifecycleReference(lifecycle))
    return binding
  }

  private class RecordingLifecycle : Lifecycle() {
    val observers = mutableListOf<LifecycleObserver>()

    override val currentState: State
      get() = State.CREATED

    override fun addObserver(observer: LifecycleObserver) {
      observers += observer
    }

    override fun removeObserver(observer: LifecycleObserver) {
      observers -= observer
    }
  }
}
