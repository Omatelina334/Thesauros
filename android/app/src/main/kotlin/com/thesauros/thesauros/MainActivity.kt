package com.thesauros.thesauros

import android.Manifest
import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference

class MainActivity : FlutterActivity() {
    companion object {
        private const val WIDGET_CHANNEL = "com.thesauros.thesauros/widget"
        private const val NOTIF_PERMISSION_REQ = 7101
        private const val CREATE_CSV_REQ = 7102

        @Volatile
        private var activeRef: WeakReference<MainActivity>? = null

        /**
         * Signals the live Flutter UI immediately when a notification or widget
         * writes a transaction while Thesauros is already visible on screen.
         */
        fun notifyForegroundAutoCapture() {
            val activity = activeRef?.get() ?: return
            if (activity.isFinishing || activity.isDestroyed) return
            activity.runOnUiThread {
                activity.widgetChannel?.invokeMethod("autoCaptureUpdated", null)
            }
        }
    }

    private var widgetChannel: MethodChannel? = null
    private var pendingOpenPeriodKey: String? = null
    private var pendingPreviewAfterGrant = false
    private var pendingCsvContent: String? = null
    private var pendingCsvResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        activeRef = WeakReference(this)
        extractOpenPeriodKey(intent)
        val appContext = applicationContext
        MonthlyRecapScheduler.ioExecutor.execute {
            MonthlyRecapScheduler.scheduleNext(appContext)
        }
    }

    override fun onResume() {
        super.onResume()
        activeRef = WeakReference(this)
    }

    override fun onDestroy() {
        if (activeRef?.get() === this) {
            activeRef = null
        }
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val periodKey = extractOpenPeriodKey(intent)
        if (periodKey != null) {
            widgetChannel?.invokeMethod("openPeriod", periodKey)
            pendingOpenPeriodKey = null
        }
    }

    private fun extractOpenPeriodKey(intent: Intent?): String? {
        val key = intent?.getStringExtra(MonthlyRecapScheduler.EXTRA_OPEN_PERIOD_KEY)
        if (!key.isNullOrBlank()) {
            pendingOpenPeriodKey = key
            return key
        }
        return null
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun isNotificationAccessGranted(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        val listenerComponent = ComponentName(packageName, "$packageName.ThesaurosNotificationListener")
        val expected = listenerComponent.flattenToString()
        val expectedShort = listenerComponent.flattenToShortString()
        return enabled.contains(expected) || enabled.contains(expectedShort)
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !hasNotificationPermission()) {
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                NOTIF_PERMISSION_REQ,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIF_PERMISSION_REQ) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val appContext = applicationContext
            if (granted) {
                val shouldPreview = pendingPreviewAfterGrant
                pendingPreviewAfterGrant = false
                MonthlyRecapScheduler.ioExecutor.execute {
                    MonthlyRecapScheduler.scheduleNext(appContext)
                    if (shouldPreview) {
                        MonthlyRecapScheduler.sendPreviewNotification(appContext)
                    }
                }
            } else {
                pendingPreviewAfterGrant = false
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WIDGET_CHANNEL,
        )
        widgetChannel = channel

        channel.setMethodCallHandler { call, result ->
            val appContext = applicationContext
            when (call.method) {
                "refreshWidget" -> {
                    MonthlyRecapScheduler.ioExecutor.execute {
                        ThesaurosWidgetStore.updateAllWidgets(appContext)
                    }
                    result.success(true)
                }
                "syncRecapSchedule" -> {
                    val askPermission = call.argument<Boolean>("requestPermission") ?: false
                    if (askPermission) {
                        requestNotificationPermissionIfNeeded()
                    }
                    MonthlyRecapScheduler.ioExecutor.execute {
                        MonthlyRecapScheduler.scheduleNext(appContext)
                    }
                    result.success(hasNotificationPermission())
                }
                "sendTestRecapNotification" -> {
                    if (!hasNotificationPermission()) {
                        pendingPreviewAfterGrant = true
                        requestNotificationPermissionIfNeeded()
                        result.success(false)
                    } else {
                        MonthlyRecapScheduler.ioExecutor.execute {
                            val sent = MonthlyRecapScheduler.sendPreviewNotification(appContext)
                            runOnUiThread { result.success(sent) }
                        }
                    }
                }
                "isNotificationAccessGranted" -> {
                    result.success(isNotificationAccessGranted())
                }
                "openNotificationAccessSettings" -> {
                    try {
                        val settingsIntent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(settingsIntent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "openAppDetailsSettings" -> {
                    try {
                        val detailsIntent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName"),
                        ).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(detailsIntent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "testParseNotification" -> {
                    val pkg = call.argument<String>("packageName") ?: "com.gojek.gopay"
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    when (val outcome = PaymentNotifParser.parseDetailed(pkg, title, body)) {
                        is ParseOutcome.Matched -> result.success(
                            mapOf(
                                "matched" to true,
                                "amount" to outcome.payment.amount,
                                "title" to outcome.payment.title,
                                "sourceName" to outcome.payment.sourceName,
                                "reason" to "Terdeteksi sebagai pengeluaran",
                            ),
                        )
                        is ParseOutcome.Ignored -> result.success(
                            mapOf(
                                "matched" to false,
                                "amount" to 0L,
                                "title" to "",
                                "sourceName" to PaymentNotifParser.friendlySourceName(pkg),
                                "reason" to outcome.reason,
                            ),
                        )
                    }
                }
                "consumeInitialOpenPeriod" -> {
                    val key = pendingOpenPeriodKey
                    pendingOpenPeriodKey = null
                    result.success(key)
                }
                "exportCsvFile" -> {
                    val fileName = call.argument<String>("fileName") ?: "thesauros-export.csv"
                    val content = call.argument<String>("content") ?: ""
                    try {
                        pendingCsvResult?.success(false)
                        pendingCsvContent = content
                        pendingCsvResult = result
                        val createIntent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "text/csv"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(createIntent, CREATE_CSV_REQ)
                    } catch (_: Exception) {
                        pendingCsvContent = null
                        pendingCsvResult = null
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == CREATE_CSV_REQ) {
            val callback = pendingCsvResult
            val content = pendingCsvContent
            pendingCsvResult = null
            pendingCsvContent = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null || content == null) {
                callback?.success(false)
                return
            }
            val resolver = contentResolver
            MonthlyRecapScheduler.ioExecutor.execute {
                val ok = try {
                    resolver.openOutputStream(uri)?.use { stream ->
                        stream.write(content.toByteArray(Charsets.UTF_8))
                        stream.flush()
                    }
                    true
                } catch (_: Exception) {
                    false
                }
                runOnUiThread { callback?.success(ok) }
            }
        }
    }
}
