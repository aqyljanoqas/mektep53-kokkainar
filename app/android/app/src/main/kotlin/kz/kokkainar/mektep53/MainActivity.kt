package kz.kokkainar.mektep53

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kz.kokkainar.mektep53/widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        LessonWidget.save(this, call.argument<String>("json") ?: "")
                        LessonWidget.refreshAll(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
