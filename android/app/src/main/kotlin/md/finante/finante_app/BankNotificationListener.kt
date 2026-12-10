package md.finante.finante_app

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Primește notificările sistemului și le păstrează pe cele de la aplicațiile
 * urmărite (Google Wallet, maib, ...) într-o coadă pe disc. Android pornește
 * acest serviciu independent de aplicație, deci plățile sunt capturate și
 * când aplicația e închisă. Partea Flutter golește coada (drainPending).
 */
class BankNotificationListener : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) = capture(sbn)

    /**
     * Imediat după ce utilizatorul dă „Acces la notificări” (sau după
     * repornirea telefonului) preluăm și notificările deja afișate, ca plățile
     * din bara de notificări să nu se piardă. Dublurile le filtrează Dart
     * (aceeași aplicație + oră + text).
     */
    override fun onListenerConnected() {
        try {
            activeNotifications?.forEach(::capture)
        } catch (_: Throwable) {
        }
    }

    private fun capture(sbn: StatusBarNotification) {
        try {
            val ctx = applicationContext
            val pkg = sbn.packageName ?: return
            if (pkg == ctx.packageName) return
            if (!isTracked(ctx, pkg)) return

            val n = sbn.notification ?: return
            // Ignoră rezumatele de grup (duplică notificările individuale).
            if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return

            val extras = n.extras
            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
                ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: ""
            if (title.isBlank() && text.isBlank()) return
            // Coduri de unică folosință (OTP, 3-D Secure, autentificare) nu se
            // salvează niciodată, nici măcar în coadă.
            if (isSecretCode("$title\n$text")) return

            val item = JSONObject()
                .put("package", pkg)
                .put("title", title)
                .put("text", text)
                .put("postedAt", sbn.postTime)
            append(ctx, item)
        } catch (_: Throwable) {
            // Nu lăsăm serviciul să cadă din cauza unei notificări ciudate.
        }
    }

    companion object {
        private const val PREFS = "finante_notifications"
        private const val QUEUE = "pending_notifications.jsonl"
        private val lock = Any()

        val defaultPackages = listOf(
            "com.google.android.apps.walletnfcrel",
            "md.maib",
        )

        // Același filtru ca `isSecretCode` din notification_parser.dart.
        private val codeWords = Regex(
            "(?<![\\p{L}])(cod(ul)?|code|otp|parol[aă]|password|pin|3-?d ?secure|код|кода|пароль)(?![\\p{L}])",
            RegexOption.IGNORE_CASE,
        )
        // 4–8 cifre care nu sunt sumă („145 MDL”), nici capăt de card („***1234”).
        private val codeNumber = Regex(
            "(?<![\\d.,*•])\\d{4,8}(?!\\d|[.,]\\d)(?!\\s*(mdl|lei|l\\b|usd|eur|ron|rub|uah|\\$|€))",
            RegexOption.IGNORE_CASE,
        )

        /** Notificare cu un cod de unică folosință (cuvânt-cheie + 4–8 cifre). */
        fun isSecretCode(s: String): Boolean = codeWords.containsMatchIn(s) && codeNumber.containsMatchIn(s)

        /**
         * [captureAllUntil]: diagnostic mode (notifications from every app) stays
         * on only until this moment (epoch ms); 0 = off. The deadline is checked
         * here, in the service, so the mode ends on time even if the app is
         * never opened again.
         */
        fun configure(ctx: Context, packages: List<String>, captureAllUntil: Long) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("packages", JSONArray(packages).toString())
                .remove("captureAll") // old boolean flag, had no time limit
                .putLong("captureAllUntil", captureAllUntil)
                .apply()
        }

        private fun isTracked(ctx: Context, pkg: String): Boolean {
            val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (System.currentTimeMillis() < prefs.getLong("captureAllUntil", 0L)) return true
            val raw = prefs.getString("packages", null)
            val list = if (raw == null) defaultPackages else {
                val arr = JSONArray(raw)
                (0 until arr.length()).map { arr.getString(it) }
            }
            return list.any { pkg.startsWith(it) }
        }

        private fun append(ctx: Context, item: JSONObject) {
            synchronized(lock) {
                File(ctx.filesDir, QUEUE).appendText(item.toString() + "\n")
            }
        }

        /** Întoarce și șterge notificările din coadă. */
        fun drain(ctx: Context): List<Map<String, Any>> {
            synchronized(lock) {
                val f = File(ctx.filesDir, QUEUE)
                if (!f.exists()) return emptyList()
                val out = f.readLines().filter { it.isNotBlank() }.mapNotNull { line ->
                    try {
                        val o = JSONObject(line)
                        mapOf(
                            "package" to o.optString("package"),
                            "title" to o.optString("title"),
                            "text" to o.optString("text"),
                            "postedAt" to o.optLong("postedAt"),
                        )
                    } catch (_: Throwable) {
                        null
                    }
                }
                f.delete()
                return out
            }
        }
    }
}
