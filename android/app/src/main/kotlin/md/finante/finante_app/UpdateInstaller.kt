package md.finante.finante_app

import android.app.Activity
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import java.io.File
import java.security.MessageDigest

/**
 * Installs an update APK downloaded by the app (GitHub release) through the
 * system PackageInstaller. Before that it checks that the APK is this app and
 * is signed with the same key as the installed version; Android refuses an
 * update with another key anyway, this check only gives a clear error.
 */
object UpdateInstaller {
    const val ACTION_STATUS = "md.finante.UPDATE_STATUS"

    fun install(activity: Activity, apk: File) {
        val pm = activity.packageManager
        checkSameSigner(pm, activity.packageName, apk)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !pm.canRequestPackageInstalls()) {
            // "Install unknown apps" for Finanțe: the user allows it once.
            activity.startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}"))
            )
            throw IllegalStateException("allow-install")
        }
        val installer = pm.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(activity.packageName)
        val id = installer.createSession(params)
        installer.openSession(id).use { session ->
            apk.inputStream().use { input ->
                session.openWrite("update.apk", 0, apk.length()).use { out ->
                    input.copyTo(out)
                    session.fsync(out)
                }
            }
            val intent = Intent(activity, MainActivity::class.java).setAction(ACTION_STATUS)
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
            val pending = PendingIntent.getActivity(activity, id, intent, flags)
            session.commit(pending.intentSender)
        }
    }

    /** Installer callback (MainActivity.onNewIntent): show the system confirmation. */
    fun onStatus(activity: Activity, intent: Intent): Boolean {
        if (intent.action != ACTION_STATUS) return false
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            val confirm: Intent? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_INTENT)
            }
            confirm?.let { activity.startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
        }
        return true
    }

    private fun checkSameSigner(pm: PackageManager, packageName: String, apk: File) {
        @Suppress("DEPRECATION")
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
            PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val archive = pm.getPackageArchiveInfo(apk.path, flags)
            ?: throw IllegalStateException("bad-apk")
        if (archive.packageName != packageName) throw IllegalStateException("wrong-package")
        val incoming = signers(archive)
        val installed = signers(pm.getPackageInfo(packageName, flags))
        // If a platform version can't read the archive's signers, the system
        // installer still refuses an APK signed with another key.
        if (incoming.isNotEmpty() && installed.isNotEmpty() && incoming != installed) {
            throw SecurityException("signature")
        }
    }

    private fun signers(info: PackageInfo): Set<String> {
        val sigs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            @Suppress("DEPRECATION")
            info.signatures
        } ?: return emptySet()
        val sha = MessageDigest.getInstance("SHA-256")
        return sigs.map { s -> sha.digest(s.toByteArray()).joinToString("") { "%02x".format(it) } }.toSet()
    }
}
