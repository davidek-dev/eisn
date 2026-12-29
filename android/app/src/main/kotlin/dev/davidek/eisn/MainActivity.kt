package dev.davidek.eisn

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.view.WindowManager
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: Health Connect's permission dialog needs a
// ComponentActivity (see the health package's README).
class MainActivity : FlutterFragmentActivity() {
    private var pendingNotificationResult: MethodChannel.Result? = null

    private val notificationPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            pendingNotificationResult?.success(granted)
            pendingNotificationResult = null
        }

    // Android 13 and later hide the notification of a foreground service
    // until POST_NOTIFICATIONS is granted. The run tracker asks for it so
    // the user can see that tracking is on (EIS-85).
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Keeps the screen on during a guided training (EIS-21) and shows
        // the app above the lock screen during a run.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.davidek.eisn/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "showOverLock") {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                        setShowWhenLocked(call.arguments == true)
                    }
                    result.success(null)
                    return@setMethodCallHandler
                }
                if (call.method != "keepOn") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.davidek.eisn/notifications")
            .setMethodCallHandler { call, result ->
                if (call.method != "request") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                    ContextCompat.checkSelfPermission(
                        this, Manifest.permission.POST_NOTIFICATIONS
                    ) == PackageManager.PERMISSION_GRANTED
                if (granted) {
                    result.success(true)
                } else if (pendingNotificationResult != null) {
                    result.success(false)
                } else {
                    pendingNotificationResult = result
                    notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
                }
            }
    }
}
