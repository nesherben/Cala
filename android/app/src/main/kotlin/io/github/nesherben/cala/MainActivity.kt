package io.github.nesherben.cala

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cala/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "timezone" -> result.success(TimeZone.getDefault().id)
                    "updateWidget" -> {
                        val main = Handler(Looper.getMainLooper())
                        CalaWidget.updateAll(applicationContext) {
                            main.post { result.success(null) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
