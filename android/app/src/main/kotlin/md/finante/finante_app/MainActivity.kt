package md.finante.finante_app

import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "md.finante/notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPermissionGranted" -> result.success(isListenerEnabled())
                    "openPermissionSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    }
                    "configure" -> {
                        val packages = call.argument<List<String>>("packages")
                            ?: BankNotificationListener.defaultPackages
                        val until = call.argument<Number>("captureAllUntil")?.toLong() ?: 0L
                        BankNotificationListener.configure(applicationContext, packages, until)
                        result.success(null)
                    }
                    "drainPending" -> result.success(BankNotificationListener.drain(applicationContext))
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "md.finante/update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installApk" -> try {
                        UpdateInstaller.install(this, File(call.argument<String>("path")!!))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestMlKitModules()
    }

    /**
     * Text recognition (receipts) and barcode scanning (QR pairing) come from
     * Google Play Services, not from the APK. Ask Play Services to download
     * them now, so they are ready the first time they are needed (the
     * manifest's DEPENDENCIES meta-data only works for Play Store installs).
     * Already installed modules make this a no-op.
     */
    private fun requestMlKitModules() {
        try {
            val text = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            val barcode = BarcodeScanning.getClient()
            val request = ModuleInstallRequest.newBuilder().addApi(text).addApi(barcode).build()
            ModuleInstall.getClient(this).installModules(request).addOnCompleteListener {
                text.close()
                barcode.close()
            }
        } catch (_: Throwable) {
            // No Play Services: the features that need the modules show an error.
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        UpdateInstaller.onStatus(this, intent)
    }

    private fun isListenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        val me = ComponentName(this, BankNotificationListener::class.java)
        return flat.split(":").any {
            ComponentName.unflattenFromString(it) == me
        }
    }
}
