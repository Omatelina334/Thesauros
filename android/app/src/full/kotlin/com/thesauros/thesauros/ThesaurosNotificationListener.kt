package com.thesauros.thesauros

import android.app.Notification
import android.content.ComponentName
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * 100% local Android NotificationListenerService that detects confirmed
 * payment notifications from supported Indonesian banks & e-wallets and
 * saves them atomically into `thesauros.db` with `bucket_id = NULL`.
 *
 * Included ONLY in the `full` product flavor (excluded from `share` APKs so
 * Google Play Protect Enhanced Fraud Protection never blocks direct APK shares).
 */
class ThesaurosNotificationListener : NotificationListenerService() {
    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        // One UI frequently disconnects listeners quietly; request OS rebind
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                requestRebind(ComponentName(this, ThesaurosNotificationListener::class.java))
            } catch (_: Exception) {
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val notif = sbn?.notification ?: return
        val pkg = sbn.packageName ?: return
        if (pkg == packageName) return
        if (!PaymentNotifParser.isSupportedPackage(pkg)) return

        if ((notif.flags and Notification.FLAG_ONGOING_EVENT) != 0) return
        if ((notif.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

        val extras = notif.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
        val body = if (!bigText.isNullOrBlank()) bigText else text

        val parsed = PaymentNotifParser.parse(pkg, title, body) ?: return
        val notifKey = "${sbn.key}|${sbn.postTime}"
        val appContext = applicationContext

        MonthlyRecapScheduler.ioExecutor.execute {
            if (!ThesaurosWidgetStore.isAutoCaptureEnabled(appContext)) return@execute
            val saved = ThesaurosWidgetStore.recordAutoCapturedExpense(
                context = appContext,
                notifKey = notifKey,
                amount = parsed.amount,
                title = parsed.title,
                sourceName = parsed.sourceName,
            )
            if (saved) {
                ThesaurosWidgetStore.updateAllWidgets(appContext)
                MainActivity.notifyForegroundAutoCapture()
            }
        }
    }
}
