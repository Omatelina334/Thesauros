package com.thesauros.thesauros

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteDatabase
import android.graphics.BitmapFactory
import android.os.Build
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.roundToLong

data class PeriodRecapSummary(
    val periodKey: String,
    val periodLabel: String,
    val income: Long,
    val expense: Long,
    val effectiveCapital: Long,
    val savedAmount: Long,
    val usedManualCapital: Boolean,
    val txCount: Int,
    val topBucketName: String?,
)

object MonthlyRecapScheduler {
    const val ACTION_MONTHLY_RECAP = "com.thesauros.thesauros.ACTION_MONTHLY_RECAP"
    const val EXTRA_OPEN_PERIOD_KEY = "extra_open_period_key"
    private const val CHANNEL_ID = "thesauros_monthly_recap"
    private const val RECAP_ALARM_REQUEST_CODE = 7001
    private const val RECAP_NOTIF_ID = 7002

    val ioExecutor = Executors.newSingleThreadExecutor()

    private val shortMonthsId = arrayOf(
        "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
        "Jul", "Agu", "Sep", "Okt", "Nov", "Des",
    )

    private val shortMonthsEn = arrayOf(
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    )

    private val fullMonthsId = arrayOf(
        "Januari", "Februari", "Maret", "April", "Mei", "Juni",
        "Juli", "Agustus", "September", "Oktober", "November", "Desember",
    )

    private val fullMonthsEn = arrayOf(
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December",
    )

    private fun readSetting(db: SQLiteDatabase, key: String): String? {
        return try {
            db.rawQuery("SELECT value FROM app_settings WHERE key = ? LIMIT 1", arrayOf(key)).use { c ->
                if (c.moveToFirst()) c.getString(0) else null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun writeSetting(db: SQLiteDatabase, key: String, value: String) {
        try {
            val cv = ContentValues().apply {
                put("key", key)
                put("value", value)
            }
            db.insertWithOnConflict("app_settings", null, cv, SQLiteDatabase.CONFLICT_REPLACE)
        } catch (_: Exception) {
        }
    }

    private fun openDb(context: Context, readWrite: Boolean): SQLiteDatabase? {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists()) return null
        return try {
            val mode = if (readWrite) SQLiteDatabase.OPEN_READWRITE else SQLiteDatabase.OPEN_READONLY
            SQLiteDatabase.openDatabase(dbFile.path, null, mode).also {
                it.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            }
        } catch (_: Exception) {
            null
        }
    }

    fun scheduleNext(context: Context, existingDb: SQLiteDatabase? = null) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, MonthlyRecapReceiver::class.java).apply {
            action = ACTION_MONTHLY_RECAP
        }
        val pi = PendingIntent.getBroadcast(
            context,
            RECAP_ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        var ownedDb: SQLiteDatabase? = null
        val db = existingDb ?: openDb(context, readWrite = false).also { ownedDb = it }
        val enabled: Boolean
        val startDay: Int
        try {
            enabled = if (db != null) readSetting(db, "recap_notif_enabled") != "0" else true
            startDay = if (db != null) {
                (readSetting(db, "period_start_day")?.toIntOrNull() ?: 1).coerceIn(1, 28)
            } else {
                1
            }
        } finally {
            ownedDb?.close()
        }

        if (!enabled) {
            alarmManager.cancel(pi)
            return
        }

        val now = Calendar.getInstance()
        val nextTrigger = Calendar.getInstance().apply {
            timeInMillis = now.timeInMillis
            set(Calendar.DAY_OF_MONTH, startDay)
            set(Calendar.HOUR_OF_DAY, 9)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (!after(now)) {
                add(Calendar.MONTH, 1)
                set(Calendar.DAY_OF_MONTH, startDay)
            }
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    nextTrigger.timeInMillis,
                    pi,
                )
            } else {
                alarmManager.set(
                    AlarmManager.RTC_WAKEUP,
                    nextTrigger.timeInMillis,
                    pi,
                )
            }
        } catch (_: Exception) {
        }
    }

    /**
     * Opens the DB ONCE on a background thread, computes previous period's recap,
     * posts the notification if not yet notified, and arms next month's alarm.
     */
    fun handleScheduledRecap(context: Context) {
        val db = openDb(context, readWrite = true)
        if (db == null) {
            scheduleNext(context)
            return
        }

        try {
            if (readSetting(db, "recap_notif_enabled") == "0") {
                scheduleNext(context, db)
                return
            }

            val startDay = (readSetting(db, "period_start_day")?.toIntOrNull() ?: 1).coerceIn(1, 28)
            val isEn = ThesaurosWidgetStore.resolveIsEnglish(readSetting(db, "language_mode"))
            val now = Calendar.getInstance()
            val prevAnchor = currentPeriodAnchor(now, startDay).apply {
                add(Calendar.MONTH, -1)
            }
            val recap = computeRecapForAnchor(db, prevAnchor, startDay, isEn)

            if (recap != null && (recap.txCount > 0 || recap.effectiveCapital > 0L)) {
                val lastNotified = readSetting(db, "last_recap_notified_period")
                if (lastNotified != recap.periodKey) {
                    val posted = postNotification(context, recap, isPreview = false, isEn = isEn)
                    if (posted) {
                        writeSetting(db, "last_recap_notified_period", recap.periodKey)
                    }
                }
            }

            scheduleNext(context, db)
        } finally {
            db.close()
        }
    }

    fun sendPreviewNotification(context: Context): Boolean {
        val db = openDb(context, readWrite = false)
        return try {
            val startDay = if (db != null) {
                (readSetting(db, "period_start_day")?.toIntOrNull() ?: 1).coerceIn(1, 28)
            } else {
                1
            }
            val isEn = ThesaurosWidgetStore.resolveIsEnglish(
                if (db != null) readSetting(db, "language_mode") else null,
            )
            val now = Calendar.getInstance()
            val currentAnchor = currentPeriodAnchor(now, startDay)
            val prevAnchor = (currentAnchor.clone() as Calendar).apply {
                add(Calendar.MONTH, -1)
            }

            val prevRecap = if (db != null) computeRecapForAnchor(db, prevAnchor, startDay, isEn) else null
            val target = if (prevRecap != null && (prevRecap.txCount > 0 || prevRecap.effectiveCapital > 0L)) {
                prevRecap
            } else {
                (if (db != null) computeRecapForAnchor(db, currentAnchor, startDay, isEn) else null)
                    ?: PeriodRecapSummary(
                        periodKey = SimpleDateFormat("yyyy-MM", Locale.US).format(currentAnchor.time),
                        periodLabel = formatPeriodLabel(currentAnchor, startDay, isEn),
                        income = 0L,
                        expense = 0L,
                        effectiveCapital = 0L,
                        savedAmount = 0L,
                        usedManualCapital = false,
                        txCount = 0,
                        topBucketName = null,
                    )
            }

            postNotification(context, target, isPreview = true, isEn = isEn)
        } finally {
            db?.close()
        }
    }

    private fun currentPeriodAnchor(now: Calendar, startDay: Int): Calendar {
        return Calendar.getInstance().apply {
            timeInMillis = now.timeInMillis
            if (startDay > 1 && get(Calendar.DAY_OF_MONTH) < startDay) {
                add(Calendar.MONTH, -1)
            }
            set(Calendar.DAY_OF_MONTH, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
    }

    private fun formatPeriodLabel(anchor: Calendar, startDay: Int, isEn: Boolean): String {
        val monthIdx = anchor.get(Calendar.MONTH)
        val year = anchor.get(Calendar.YEAR)
        val full = if (isEn) fullMonthsEn else fullMonthsId
        val short = if (isEn) shortMonthsEn else shortMonthsId
        if (startDay <= 1) {
            return "${full[monthIdx]} $year"
        }
        val endCal = (anchor.clone() as Calendar).apply {
            add(Calendar.MONTH, 1)
            set(Calendar.DAY_OF_MONTH, startDay - 1)
        }
        return "$startDay ${short[monthIdx]} – ${endCal.get(Calendar.DAY_OF_MONTH)} ${short[endCal.get(Calendar.MONTH)]}"
    }

    private fun computeRecapForAnchor(
        db: SQLiteDatabase,
        anchor: Calendar,
        startDay: Int,
        isEn: Boolean,
    ): PeriodRecapSummary? {
        val startCal = (anchor.clone() as Calendar).apply {
            set(Calendar.DAY_OF_MONTH, startDay)
        }
        val endCal = (anchor.clone() as Calendar).apply {
            if (startDay <= 1) {
                add(Calendar.MONTH, 1)
                add(Calendar.DAY_OF_MONTH, -1)
            } else {
                add(Calendar.MONTH, 1)
                set(Calendar.DAY_OF_MONTH, startDay - 1)
            }
        }

        val keyFmt = SimpleDateFormat("yyyy-MM", Locale.US)
        val dayFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val periodKey = keyFmt.format(anchor.time)
        val startIso = dayFmt.format(startCal.time)
        val endIso = dayFmt.format(endCal.time)
        val periodLabel = formatPeriodLabel(anchor, startDay, isEn)

        return try {
            var income = 0L
            var opening = 0L
            var expense = 0L
            var txCount = 0
            val txCursor = try {
                db.rawQuery(
                    "SELECT type, amount, is_opening FROM transactions WHERE substr(date, 1, 10) >= ? AND substr(date, 1, 10) <= ? AND source <> 'adjustment' AND type <> 'transfer'",
                    arrayOf(startIso, endIso),
                )
            } catch (_: Exception) {
                db.rawQuery(
                    "SELECT type, amount, 0 AS is_opening FROM transactions WHERE substr(date, 1, 10) >= ? AND substr(date, 1, 10) <= ? AND type <> 'transfer'",
                    arrayOf(startIso, endIso),
                )
            }
            txCursor.use { c ->
                while (c.moveToNext()) {
                    val type = c.getString(0)
                    val amt = c.getDouble(1).roundToLong()
                    val isOpening = c.getInt(2) == 1
                    txCount++
                    when (type) {
                        "income" -> if (isOpening) opening += amt else income += amt
                        "expense" -> expense += amt
                    }
                }
            }

            var useActualIncome = true
            var manualCapital = 0L
            db.rawQuery(
                "SELECT manual_capital, use_actual_income FROM capital_configs WHERE month_key <= ? ORDER BY month_key DESC LIMIT 1",
                arrayOf(periodKey),
            ).use { c ->
                if (c.moveToFirst()) {
                    manualCapital = c.getDouble(0).roundToLong()
                    useActualIncome = c.getInt(1) == 1
                }
            }

            val fallbackNoBucket = if (isEn) "No Bucket" else "Tanpa Pos"
            var topBucketName: String? = null
            val topBucketCursor = try {
                db.rawQuery(
                    """
                    SELECT COALESCE(b.name, ?) AS bname, SUM(t.amount) AS total
                    FROM transactions t
                    LEFT JOIN allocation_buckets b ON t.bucket_id = b.id
                    WHERE t.type = 'expense'
                      AND t.source <> 'adjustment'
                      AND substr(t.date, 1, 10) >= ?
                      AND substr(t.date, 1, 10) <= ?
                    GROUP BY t.bucket_id
                    ORDER BY total DESC
                    LIMIT 1
                    """.trimIndent(),
                    arrayOf(fallbackNoBucket, startIso, endIso),
                )
            } catch (_: Exception) {
                db.rawQuery(
                    """
                    SELECT COALESCE(b.name, ?) AS bname, SUM(t.amount) AS total
                    FROM transactions t
                    LEFT JOIN allocation_buckets b ON t.bucket_id = b.id
                    WHERE t.type = 'expense'
                      AND substr(t.date, 1, 10) >= ?
                      AND substr(t.date, 1, 10) <= ?
                    GROUP BY t.bucket_id
                    ORDER BY total DESC
                    LIMIT 1
                    """.trimIndent(),
                    arrayOf(fallbackNoBucket, startIso, endIso),
                )
            }
            topBucketCursor.use { c ->
                if (c.moveToFirst()) {
                    topBucketName = c.getString(0)
                }
            }

            val effectiveCapital = if (useActualIncome) {
                if (income > 0L) income else opening
            } else {
                manualCapital
            }
            val baseForSavings = if (income > 0L) income else effectiveCapital
            val savedAmount = baseForSavings - expense

            PeriodRecapSummary(
                periodKey = periodKey,
                periodLabel = periodLabel,
                income = income,
                expense = expense,
                effectiveCapital = effectiveCapital,
                savedAmount = savedAmount,
                usedManualCapital = !useActualIncome && income == 0L,
                txCount = txCount,
                topBucketName = topBucketName,
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun postNotification(
        context: Context,
        recap: PeriodRecapSummary,
        isPreview: Boolean,
        isEn: Boolean,
    ): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
            if (!granted) return false
        }

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return false

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                if (isEn) "Thesauros Monthly Recap" else "Rekap Bulanan Thesauros",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = if (isEn) {
                    "Summary of how much you saved from the previous period."
                } else {
                    "Ringkasan berapa yang berhasil disimpan dari periode sebelumnya."
                }
            }
            nm.createNotificationChannel(channel)
        }

        val prefix = if (isPreview) (if (isEn) "[Preview] " else "[Pratinjau] ") else ""
        val base = if (recap.income > 0L) recap.income else recap.effectiveCapital
        val title: String
        val body: String

        if (recap.txCount == 0 && base <= 0L) {
            title = if (isEn) "${prefix}Recap ${recap.periodLabel}" else "${prefix}Rekap ${recap.periodLabel}"
            body = if (isEn) {
                "No transactions logged this period yet. Log income and expenses so next month's recap stays accurate!"
            } else {
                "Belum ada transaksi tercatat di periode ini. Catat pemasukan & pengeluaranmu supaya rekap awal bulan depan makin akurat!"
            }
        } else if (recap.savedAmount > 0L) {
            val pct = if (base > 0L) ((recap.savedAmount * 100.0) / base).roundToLong() else 0L
            val pctText = if (pct > 0L) " ($pct%)" else ""
            if (isEn) {
                val baseLabel = if (recap.usedManualCapital) "budget" else "income"
                val topHint = if (recap.topBucketName != null) " Top bucket: ${recap.topBucketName}." else ""
                title = "${prefix}Recap ${recap.periodLabel} · Saved ${ThesaurosWidgetStore.formatRupiah(recap.savedAmount)}"
                body = "Nice! You saved ${ThesaurosWidgetStore.formatRupiah(recap.savedAmount)}$pctText from $baseLabel ${ThesaurosWidgetStore.formatRupiah(base)}. Spent: ${ThesaurosWidgetStore.formatRupiah(recap.expense)}.$topHint"
            } else {
                val baseLabel = if (recap.usedManualCapital) "modal" else "pemasukan"
                val topHint = if (recap.topBucketName != null) " Pos terbesar: ${recap.topBucketName}." else ""
                title = "${prefix}Rekap ${recap.periodLabel} · Hemat ${ThesaurosWidgetStore.formatRupiah(recap.savedAmount)}"
                body = "Mantap! Kamu berhasil simpan ${ThesaurosWidgetStore.formatRupiah(recap.savedAmount)}$pctText dari $baseLabel ${ThesaurosWidgetStore.formatRupiah(base)}. Pengeluaran: ${ThesaurosWidgetStore.formatRupiah(recap.expense)}.$topHint"
            }
        } else if (recap.savedAmount == 0L) {
            title = if (isEn) "${prefix}Recap ${recap.periodLabel} · On Budget" else "${prefix}Rekap ${recap.periodLabel} · Pas Modal"
            body = if (isEn) {
                "Total spending ${ThesaurosWidgetStore.formatRupiah(recap.expense)} matched your period budget. Let's save more next period!"
            } else {
                "Total pengeluaranmu ${ThesaurosWidgetStore.formatRupiah(recap.expense)}, pas dengan pemasukan/modal periode ini. Yuk coba sisihkan lebih banyak di periode baru!"
            }
        } else {
            val deficit = abs(recap.savedAmount)
            if (isEn) {
                val topHint = if (recap.topBucketName != null) " Top bucket: ${recap.topBucketName}." else ""
                title = "${prefix}Recap ${recap.periodLabel} · Over by ${ThesaurosWidgetStore.formatRupiah(deficit)}"
                body = "Your spending ${ThesaurosWidgetStore.formatRupiah(recap.expense)} exceeded budget ${ThesaurosWidgetStore.formatRupiah(base)}.$topHint Tap to review."
            } else {
                val topHint = if (recap.topBucketName != null) " Pos terbesar: ${recap.topBucketName}." else ""
                title = "${prefix}Rekap ${recap.periodLabel} · Defisit ${ThesaurosWidgetStore.formatRupiah(deficit)}"
                body = "Pengeluaranmu ${ThesaurosWidgetStore.formatRupiah(recap.expense)} melebihi modal ${ThesaurosWidgetStore.formatRupiah(base)}.$topHint Tap untuk cek rinciannya."
            }
        }

        val tapIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_OPEN_PERIOD_KEY, recap.periodKey)
        }
        val tapPi = PendingIntent.getActivity(
            context,
            RECAP_NOTIF_ID,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val largeIcon = BitmapFactory.decodeResource(context.resources, R.drawable.ic_thesauros_logo)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_notif_thesauros)
            .setLargeIcon(largeIcon)
            .setColor(0xFF8FA85E.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(tapPi)
            .build()

        nm.notify(RECAP_NOTIF_ID, notification)
        return true
    }
}
