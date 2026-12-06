package com.example.lestang_outils

import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/* The files the system hands over ( lot 179 ): a PDF opened from
   the box of the files or from a mail arrives as an intent of
   view, the content of the box copies into the cache ( the
   resolver hands a content uri, the organiser wants a path ),
   the channel lestang/pdf walks the path to the Dart door, the
   files that land before the engine answers wait in the list. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val pending = ArrayList<String>()
    private var sandboxChannel: MethodChannel? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, "lestang/pdf")
        channel?.setMethodCallHandler { call, result ->
            if (call.method == "ready") {
                val files = ArrayList(pending)
                pending.clear()
                result.success(files)
            } else {
                result.notImplemented()
            }
        }
        /* lot 246: the os_sandbox channel answers the battery of
           the machine on Android ( level and charging ), the Dart
           side reads them for the auto energy saver under the floor;
           the other methods stay unimplemented here ( the sandbox
           of the worker lives on the desktops ) */
        sandboxChannel = MethodChannel(
            engine.dartExecutor.binaryMessenger, "os_sandbox")
        sandboxChannel?.setMethodCallHandler { call, result ->
            if (call.method == "battery") {
                try {
                    val bm = getSystemService(BATTERY_SERVICE)
                        as BatteryManager
                    val level = bm.getIntProperty(
                        BatteryManager.BATTERY_PROPERTY_CAPACITY)
                    val sticky = registerReceiver(
                        null,
                        IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                    val status = sticky?.getIntExtra(
                        BatteryManager.EXTRA_STATUS, -1)
                    val charging = status ==
                        BatteryManager.BATTERY_STATUS_CHARGING ||
                        status == BatteryManager.BATTERY_STATUS_FULL
                    result.success(mapOf("level" to level,
                        "charging" to charging))
                } catch (e: Exception) {
                    result.success(null)
                }
            } else {
                result.notImplemented()
            }
        }
        intent?.let { take(it) }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        take(intent)
    }

    /* the copy waits its turn: a box that refuses its stream
       never opens a ghost document */
    private fun take(intent: Intent) {
        if (intent.action != Intent.ACTION_VIEW) return
        val uri = intent.data ?: return
        try {
            val dir = File(cacheDir, "handover")
            dir.mkdirs()
            val out = File(dir, "lestang-" + System.currentTimeMillis() + ".pdf")
            contentResolver.openInputStream(uri)?.use { input ->
                out.outputStream().use { input.copyTo(it) }
            } ?: return
            val path = out.absolutePath
            val live = channel
            if (live != null) live.invokeMethod("open", path) else pending.add(path)
        } catch (e: Exception) {
            /* a file the machine cannot read never breaks the app */
        }
    }
}
