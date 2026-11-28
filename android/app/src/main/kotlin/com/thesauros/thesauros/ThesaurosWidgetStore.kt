package com.thesauros.thesauros

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToLong

data class WidgetBucket(
    val id: Int,
    val name: String,
    val percentage: Double,
    val isSaving: Boolean = false,
)

data class PendingUncatExpense(
    val id: Int,
    val title: String,
    val amount: Long,
    val source: String,
)

data class WidgetState(
    val dbExists: Boolean,
    val totalBalance: Long,
    val effectiveCapital: Long,
    val periodExpense: Long,
    val safeDailySpend: Long,
    val remainingDays: Int,
    val buckets: List<WidgetBucket>,
    val lastBucketId: Int?,
    val uncategorizedExpenses: List<PendingUncatExpense> = emptyList(),
    val isEnglish: Boolean = false,
)

/**
 * Single Kotlin data gateway for `thesauros.db` (Widget + Quick Overlay + Auto-Capture).
 * Checks `PRAGMA user_version >= EXPECTED_DB_VERSION` and `maintenance_lock` before any write
 * so Kotlin never mutates an unmigrated or mid-backup database.
 */
object ThesaurosWidgetStore {
    const val EXTRA_BUCKET_ID = "extra_bucket_id"
    const val EXTRA_CATEGORIZE_MODE = "extra_categorize_mode"
    private const val EXPECTED_DB_VERSION = 6

    fun formatDigits(digits: String): String {
        if (digits.isEmpty()) return ""
        val sb = StringBuilder()
        val len = digits.length
        for (i in 0 until len) {
            if (i > 0 && (len - i) % 3 == 0) {
                sb.append('.')
            }
            sb.append(digits[i])
        }
        return sb.toString()
    }

    fun formatRupiah(amount: Long): String {
        val absVal = if (amount < 0) -amount else amount
        val formatted = formatDigits(absVal.toString())
        return if (amount < 0) "-Rp $formatted" else "Rp $formatted"
    }

    private fun readUserVersion(db: SQLiteDatabase): Int {
        return try {
            db.rawQuery("PRAGMA user_version", null).use { c ->
                if (c.moveToFirst()) c.getInt(0) else 0
            }
        } catch (_: Exception) {
            0
        }
    }

    private fun isMaintenanceLocked(db: SQLiteDatabase): Boolean {
        return try {
            db.rawQuery(
                "SELECT value FROM app_settings WHERE key = 'maintenance_lock' LIMIT 1",
                null,
            ).use { c ->
                c.moveToFirst() && c.getString(0) == "1"
            }
        } catch (_: Exception) {
            false
        }
    }

    fun resolveIsEnglish(languageMode: String?): Boolean {
        return when (languageMode?.lowercase(Locale.US)) {
            "en" -> true
            "id" -> false
            else -> {
                val sysLang = Locale.getDefault().language.lowercase(Locale.US)
                sysLang != "id" && sysLang != "in"
            }
        }
    }

    fun isEnglish(context: Context): Boolean {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists()) return resolveIsEnglish("system")
        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
            db.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            db.rawQuery(
                "SELECT value FROM app_settings WHERE key = 'language_mode' LIMIT 1",
                null,
            ).use { c ->
                val raw = if (c.moveToFirst()) c.getString(0) else null
                resolveIsEnglish(raw)
            }
        } catch (_: Exception) {
            resolveIsEnglish("system")
        } finally {
            db?.close()
        }
    }

    fun isAutoCaptureEnabled(context: Context): Boolean {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists()) return false
        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
            db.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            if (isMaintenanceLocked(db)) return false
            db.rawQuery(
                "SELECT value FROM app_settings WHERE key = 'auto_capture_enabled' LIMIT 1",
                null,
            ).use { c ->
                c.moveToFirst() && c.getString(0) == "1"
            }
        } catch (_: Exception) {
            false
        } finally {
            db?.close()
        }
    }

    private fun computePeriodRange(now: Calendar, startDayRaw: Int): Triple<String, String, Triple<String, Int, String>> {
        val startDay = startDayRaw.coerceIn(1, 28)
        val anchor = Calendar.getInstance().apply {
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

        val startCal = Calendar.getInstance().apply {
            timeInMillis = anchor.timeInMillis
            set(Calendar.DAY_OF_MONTH, startDay)
        }

        val endCal = Calendar.getInstance().apply {
            timeInMillis = anchor.timeInMillis
            if (startDay <= 1) {
                add(Calendar.MONTH, 1)
                add(Calendar.DAY_OF_MONTH, -1)
            } else {
                add(Calendar.MONTH, 1)
                set(Calendar.DAY_OF_MONTH, startDay - 1)
            }
        }

        val today = Calendar.getInstance().apply {
            timeInMillis = now.timeInMillis
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        val millisPerDay = 24L * 60L * 60L * 1000L
        val remainingDays = if (today.timeInMillis > endCal.timeInMillis) {
            0
        } else if (today.timeInMillis < startCal.timeInMillis) {
            (((endCal.timeInMillis - startCal.timeInMillis) / millisPerDay) + 1).toInt()
        } else {
            (((endCal.timeInMillis - today.timeInMillis) / millisPerDay) + 1).toInt()
        }

        val keyFmt = SimpleDateFormat("yyyy-MM", Locale.US)
        val dayFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val periodKey = keyFmt.format(anchor.time)
        val startIso = dayFmt.format(startCal.time)
        val endIso = dayFmt.format(endCal.time)
        return Triple(periodKey, startIso, Triple(endIso, remainingDays, periodKey))
    }

    fun readState(context: Context): WidgetState {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists()) {
            val defaultEn = resolveIsEnglish("system")
            return WidgetState(
                dbExists = false,
                totalBalance = 0L,
                effectiveCapital = 0L,
                periodExpense = 0L,
                safeDailySpend = 0L,
                remainingDays = 1,
                buckets = if (defaultEn) {
                    listOf(
                        WidgetBucket(-1, "Food & Drinks", 30.0, false),
                        WidgetBucket(-2, "Daily Needs", 25.0, false),
                        WidgetBucket(-3, "Transport", 20.0, false),
                        WidgetBucket(-4, "Savings", 25.0, true),
                    )
                } else {
                    listOf(
                        WidgetBucket(-1, "Makan & Minum", 30.0, false),
                        WidgetBucket(-2, "Kebutuhan", 25.0, false),
                        WidgetBucket(-3, "Transportasi", 20.0, false),
                        WidgetBucket(-4, "Tabungan", 25.0, true),
                    )
                },
                lastBucketId = null,
                isEnglish = defaultEn,
            )
        }

        var db: SQLiteDatabase? = null
        try {
            db = SQLiteDatabase.openDatabase(
                dbFile.path,
                null,
                SQLiteDatabase.OPEN_READONLY,
            )
            db.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            val userVersion = readUserVersion(db)

            var totalBalance = 0L
            db.rawQuery("SELECT COALESCE(SUM(balance), 0) FROM wallets", null).use { c ->
                if (c.moveToFirst()) {
                    totalBalance = c.getDouble(0).roundToLong()
                }
            }

            var startDay = 1
            var lastBucketId: Int? = null
            var languageMode: String? = null
            if (userVersion >= 2) {
                db.rawQuery(
                    "SELECT key, value FROM app_settings WHERE key IN ('period_start_day', 'last_bucket_id', 'language_mode')",
                    null,
                ).use { c ->
                    while (c.moveToNext()) {
                        when (c.getString(0)) {
                            "period_start_day" -> startDay = c.getString(1).toIntOrNull() ?: 1
                            "last_bucket_id" -> lastBucketId = c.getString(1).toIntOrNull()
                            "language_mode" -> languageMode = c.getString(1)
                        }
                    }
                }
            }
            val isEn = resolveIsEnglish(languageMode)

            val (periodKey, startIso, rest) = computePeriodRange(Calendar.getInstance(), startDay)
            val endIso = rest.first
            val remainingDays = rest.second

            val snapshotPct = mutableMapOf<Int, Double>()
            if (userVersion >= 4) {
                var snapKey: String? = null
                db.rawQuery(
                    "SELECT MAX(period_key) FROM period_allocations WHERE period_key <= ?",
                    arrayOf(periodKey),
                ).use { c ->
                    if (c.moveToFirst() && !c.isNull(0)) {
                        snapKey = c.getString(0)
                    }
                }
                if (snapKey != null) {
                    db.rawQuery(
                        "SELECT bucket_id, percentage FROM period_allocations WHERE period_key = ?",
                        arrayOf(snapKey),
                    ).use { c ->
                        while (c.moveToNext()) {
                            snapshotPct[c.getInt(0)] = c.getDouble(1)
                        }
                    }
                }
            }

            val buckets = mutableListOf<WidgetBucket>()
            val savingBucketIds = mutableSetOf<Int>()
            val bucketSql = when {
                userVersion >= 7 ->
                    "SELECT id, name, percentage, is_saving, archived, is_system FROM allocation_buckets ORDER BY archived ASC, sort_order ASC, id ASC"
                userVersion >= 5 ->
                    "SELECT id, name, percentage, is_saving, archived, 0 FROM allocation_buckets ORDER BY archived ASC, sort_order ASC, id ASC"
                userVersion >= 4 ->
                    "SELECT id, name, percentage, 0, archived, 0 FROM allocation_buckets ORDER BY archived ASC, sort_order ASC, id ASC"
                else ->
                    "SELECT id, name, percentage, 0, 0, 0 FROM allocation_buckets ORDER BY sort_order ASC, id ASC"
            }
            db.rawQuery(bucketSql, null).use { c ->
                while (c.moveToNext()) {
                    val id = c.getInt(0)
                    val name = c.getString(1)
                    val rawPct = c.getDouble(2)
                    val isSaving = c.getInt(3) == 1
                    val archived = c.getInt(4) == 1
                    val isSystem = c.getInt(5) == 1
                    if (isSaving) savingBucketIds.add(id)
                    if (!archived && !isSystem) {
                        val effectivePct = snapshotPct[id] ?: rawPct
                        buckets.add(WidgetBucket(id, name, effectivePct, isSaving))
                    }
                }
            }

            var periodIncome = 0L
            var periodOpening = 0L
            var periodExpense = 0L
            var spendableExpense = 0L
            val uncatList = mutableListOf<PendingUncatExpense>()
            val txSql = when {
                userVersion >= 6 ->
                    "SELECT id, type, amount, bucket_id, is_opening, title, source FROM transactions WHERE substr(date, 1, 10) >= ? AND substr(date, 1, 10) <= ? AND source <> 'adjustment' AND type <> 'transfer' ORDER BY date DESC, id DESC"
                userVersion >= 5 ->
                    "SELECT id, type, amount, bucket_id, is_opening, title, note FROM transactions WHERE substr(date, 1, 10) >= ? AND substr(date, 1, 10) <= ? AND type <> 'transfer' ORDER BY date DESC, id DESC"
                else ->
                    "SELECT id, type, amount, bucket_id, 0, title, note FROM transactions WHERE substr(date, 1, 10) >= ? AND substr(date, 1, 10) <= ? AND type <> 'transfer' ORDER BY date DESC, id DESC"
            }
            db.rawQuery(txSql, arrayOf(startIso, endIso)).use { c ->
                while (c.moveToNext()) {
                    val txId = c.getInt(0)
                    val type = c.getString(1)
                    val amt = c.getDouble(2).roundToLong()
                    val bId = if (c.isNull(3)) null else c.getInt(3)
                    val isOpening = c.getInt(4) == 1
                    val txTitle = c.getString(5)
                    val txSource = c.getString(6) ?: "manual"
                    if (txSource == "adjustment" || type == "transfer") continue
                    when (type) {
                        "income" -> if (isOpening) periodOpening += amt else periodIncome += amt
                        "expense" -> {
                            periodExpense += amt
                            if (bId == null) {
                                uncatList.add(PendingUncatExpense(txId, txTitle, amt, txSource))
                                spendableExpense += amt
                            } else if (!savingBucketIds.contains(bId)) {
                                spendableExpense += amt
                            }
                        }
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

            val effectiveCapital = if (useActualIncome) {
                if (periodIncome > 0L) periodIncome else periodOpening
            } else {
                manualCapital
            }

            val savingAllocated = buckets
                .filter { it.isSaving }
                .sumOf { (effectiveCapital * (it.percentage / 100.0)).roundToLong() }
            val spendableCapital = max(0L, effectiveCapital - savingAllocated)
            val rawRemaining = max(0L, spendableCapital - spendableExpense)
            val cappedRemaining = if (totalBalance <= 0L) 0L else min(rawRemaining, totalBalance)
            val safeDailySpend = if (effectiveCapital > 0L && remainingDays > 0) {
                cappedRemaining / remainingDays
            } else {
                0L
            }

            val validLastBucket = if (lastBucketId != null && buckets.any { it.id == lastBucketId }) {
                lastBucketId
            } else {
                null
            }

            return WidgetState(
                dbExists = true,
                totalBalance = totalBalance,
                effectiveCapital = effectiveCapital,
                periodExpense = periodExpense,
                safeDailySpend = safeDailySpend,
                remainingDays = remainingDays,
                buckets = buckets,
                lastBucketId = validLastBucket,
                uncategorizedExpenses = uncatList,
                isEnglish = isEn,
            )
        } catch (_: Exception) {
            return WidgetState(
                dbExists = true,
                totalBalance = 0L,
                effectiveCapital = 0L,
                periodExpense = 0L,
                safeDailySpend = 0L,
                remainingDays = 1,
                buckets = emptyList(),
                lastBucketId = null,
                isEnglish = resolveIsEnglish("system"),
            )
        } finally {
            db?.close()
        }
    }

    private fun freezePeriodSnapshotLocked(db: SQLiteDatabase, periodKey: String) {
        var hasSnapshot = false
        db.rawQuery(
            "SELECT 1 FROM period_allocations WHERE period_key = ? LIMIT 1",
            arrayOf(periodKey),
        ).use { c ->
            hasSnapshot = c.moveToFirst()
        }
        if (!hasSnapshot) {
            db.execSQL(
                """
                INSERT OR REPLACE INTO period_allocations (period_key, bucket_id, percentage)
                SELECT ?, pa.bucket_id, pa.percentage
                FROM period_allocations pa
                JOIN allocation_buckets b ON b.id = pa.bucket_id AND b.archived = 0
                WHERE pa.period_key = (
                  SELECT MAX(period_key) FROM period_allocations WHERE period_key < ?
                )
                """.trimIndent(),
                arrayOf<Any>(periodKey, periodKey),
            )

            var copiedAny = false
            db.rawQuery(
                "SELECT 1 FROM period_allocations WHERE period_key = ? LIMIT 1",
                arrayOf(periodKey),
            ).use { c ->
                copiedAny = c.moveToFirst()
            }
            if (!copiedAny) {
                db.execSQL(
                    """
                    INSERT OR REPLACE INTO period_allocations (period_key, bucket_id, percentage)
                    SELECT ?, id, percentage
                    FROM allocation_buckets
                    WHERE archived = 0
                    """.trimIndent(),
                    arrayOf<Any>(periodKey),
                )
            }
        }
    }

    private fun insertExpenseInternal(
        context: Context,
        amount: Long,
        title: String,
        bucketId: Int?,
        source: String,
        dedupNotifKey: String? = null,
    ): Boolean {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists() || amount <= 0L) return false

        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(
                dbFile.path,
                null,
                SQLiteDatabase.OPEN_READWRITE,
            )
            db.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            db.execSQL("PRAGMA foreign_keys = ON")

            // Never write if Flutter hasn't migrated to DB v6 yet or backup/restore lock is active
            if (readUserVersion(db) < EXPECTED_DB_VERSION) return false
            if (isMaintenanceLocked(db)) return false

            db.beginTransaction()
            try {
                val isoNow = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(Date())

                // Atomic notification-key dedupe inside the exact same transaction
                if (dedupNotifKey != null) {
                    val logValues = ContentValues().apply {
                        put("notif_key", dedupNotifKey)
                        put("created_at", isoNow)
                    }
                    val inserted = db.insertWithOnConflict(
                        "auto_capture_log",
                        null,
                        logValues,
                        SQLiteDatabase.CONFLICT_IGNORE,
                    )
                    if (inserted == -1L) {
                        return false
                    }
                }

                var walletId = 1
                db.rawQuery("SELECT id FROM wallets ORDER BY id ASC LIMIT 1", null).use { c ->
                    if (c.moveToFirst()) {
                        walletId = c.getInt(0)
                    } else {
                        return false
                    }
                }

                var startDay = 1
                db.rawQuery(
                    "SELECT value FROM app_settings WHERE key = 'period_start_day' LIMIT 1",
                    null,
                ).use { c ->
                    if (c.moveToFirst()) {
                        startDay = c.getString(0).toIntOrNull() ?: 1
                    }
                }

                val (periodKey, _, _) = computePeriodRange(Calendar.getInstance(), startDay)
                freezePeriodSnapshotLocked(db, periodKey)

                val txValues = ContentValues().apply {
                    put("type", "expense")
                    put("amount", amount)
                    put("wallet_id", walletId)
                    putNull("to_wallet_id")
                    if (bucketId != null) {
                        put("bucket_id", bucketId)
                    } else {
                        putNull("bucket_id")
                    }
                    put("title", title)
                    put("note", "")
                    put("date", isoNow)
                    put("is_opening", 0)
                    put("source", source)
                }
                db.insertOrThrow("transactions", null, txValues)

                db.execSQL(
                    "UPDATE wallets SET balance = balance - ? WHERE id = ?",
                    arrayOf<Any>(amount, walletId),
                )

                if (bucketId != null) {
                    val settingValues = ContentValues().apply {
                        put("key", "last_bucket_id")
                        put("value", bucketId.toString())
                    }
                    db.insertWithOnConflict(
                        "app_settings",
                        null,
                        settingValues,
                        SQLiteDatabase.CONFLICT_REPLACE,
                    )
                }

                db.setTransactionSuccessful()
                true
            } finally {
                db.endTransaction()
            }
        } catch (_: Exception) {
            false
        } finally {
            db?.close()
        }
    }

    fun recordQuickExpense(
        context: Context,
        amount: Long,
        title: String,
        bucketId: Int?,
    ): Boolean = insertExpenseInternal(
        context = context,
        amount = amount,
        title = title,
        bucketId = bucketId,
        source = "widget",
    )

    fun recordAutoCapturedExpense(
        context: Context,
        notifKey: String,
        amount: Long,
        title: String,
        sourceName: String,
    ): Boolean = insertExpenseInternal(
        context = context,
        amount = amount,
        title = title,
        bucketId = null,
        source = "auto:$sourceName",
        dedupNotifKey = notifKey,
    )

    fun assignBucketToExpense(
        context: Context,
        txId: Int,
        bucketId: Int,
        updatedTitle: String? = null,
    ): Boolean {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists()) return false
        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READWRITE)
            db.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            db.execSQL("PRAGMA foreign_keys = ON")
            if (readUserVersion(db) < EXPECTED_DB_VERSION || isMaintenanceLocked(db)) return false

            val values = ContentValues().apply {
                put("bucket_id", bucketId)
                if (!updatedTitle.isNullOrBlank()) {
                    put("title", updatedTitle.trim())
                }
            }
            val updated = db.update("transactions", values, "id = ?", arrayOf(txId.toString()))
            if (updated > 0) {
                val settingValues = ContentValues().apply {
                    put("key", "last_bucket_id")
                    put("value", bucketId.toString())
                }
                db.insertWithOnConflict(
                    "app_settings",
                    null,
                    settingValues,
                    SQLiteDatabase.CONFLICT_REPLACE,
                )
            }
            updated > 0
        } catch (_: Exception) {
            false
        } finally {
            db?.close()
        }
    }

    fun deleteExpenseById(context: Context, txId: Int): Boolean {
        val dbFile = context.getDatabasePath("thesauros.db")
        if (!dbFile.exists()) return false
        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READWRITE)
            db.rawQuery("PRAGMA busy_timeout = 3000", null).close()
            if (readUserVersion(db) < EXPECTED_DB_VERSION || isMaintenanceLocked(db)) return false

            db.beginTransaction()
            try {
                var amt = 0L
                var walletId = 1
                var found = false
                db.rawQuery(
                    "SELECT amount, wallet_id FROM transactions WHERE id = ? AND type = 'expense' LIMIT 1",
                    arrayOf(txId.toString()),
                ).use { c ->
                    if (c.moveToFirst()) {
                        amt = c.getDouble(0).roundToLong()
                        walletId = c.getInt(1)
                        found = true
                    }
                }
                if (!found) return false
                db.execSQL(
                    "UPDATE wallets SET balance = balance + ? WHERE id = ?",
                    arrayOf<Any>(amt, walletId),
                )
                db.delete("transactions", "id = ?", arrayOf(txId.toString()))
                db.setTransactionSuccessful()
                true
            } finally {
                db.endTransaction()
            }
        } catch (_: Exception) {
            false
        } finally {
            db?.close()
        }
    }

    fun updateAllWidgets(context: Context, helloGreeting: String? = null) {
        val manager = AppWidgetManager.getInstance(context)
        val component = ComponentName(context, ThesaurosWidgetProvider::class.java)
        val widgetIds = manager.getAppWidgetIds(component)
        if (widgetIds.isEmpty()) return

        val state = readState(context)
        for (appWidgetId in widgetIds) {
            val views = buildRemoteViews(context, state, appWidgetId, helloGreeting)
            manager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun buildRemoteViews(
        context: Context,
        state: WidgetState,
        appWidgetId: Int,
        helloGreeting: String? = null,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.thesauros_widget)

        val isSayingHello = !helloGreeting.isNullOrBlank()
        views.setImageViewResource(
            R.id.widget_thesy_btn,
            if (isSayingHello) R.drawable.ic_widget_thesy_talk else R.drawable.ic_widget_thesy_open,
        )
        views.setTextViewText(
            R.id.widget_title,
            if (isSayingHello) helloGreeting else "Thesauros",
        )

        val helloIntent = Intent(context, ThesaurosWidgetProvider::class.java).apply {
            action = ThesaurosWidgetProvider.ACTION_THESY_HELLO
        }
        val helloPi = PendingIntent.getBroadcast(
            context,
            appWidgetId * 20 + 15,
            helloIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_thesy_btn, helloPi)

        val isEn = state.isEnglish
        val subtitleText = if (state.effectiveCapital > 0 && state.totalBalance > 0 && state.remainingDays > 0) {
            if (isEn) {
                "Safe today: ${formatRupiah(state.safeDailySpend)}"
            } else {
                "Aman hari ini: ${formatRupiah(state.safeDailySpend)}"
            }
        } else {
            if (isEn) {
                "Balance: ${formatRupiah(state.totalBalance)}"
            } else {
                "Saldo: ${formatRupiah(state.totalBalance)}"
            }
        }
        views.setTextViewText(R.id.widget_subtitle, subtitleText)
        views.setTextViewText(R.id.widget_quick_add_btn, if (isEn) "+ Add" else "+ Catat")

        val openAppIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openAppPi = PendingIntent.getActivity(
            context,
            appWidgetId * 20 + 1,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_header_open_app, openAppPi)

        val quickAddIntent = Intent(context, QuickExpenseActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
            putExtra(EXTRA_BUCKET_ID, -1)
            putExtra(EXTRA_CATEGORIZE_MODE, false)
        }
        val quickAddPi = PendingIntent.getActivity(
            context,
            appWidgetId * 20 + 2,
            quickAddIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_quick_add_btn, quickAddPi)

        val uncatCount = state.uncategorizedExpenses.size
        if (uncatCount > 0) {
            val first = state.uncategorizedExpenses.first()
            val label = if (uncatCount == 1) {
                "● ${first.title} ${formatRupiah(first.amount)}"
            } else if (isEn) {
                "● $uncatCount uncategorized · ${first.title}"
            } else {
                "● $uncatCount belum dialokasikan · ${first.title}"
            }
            views.setViewVisibility(R.id.widget_uncat_bar, View.VISIBLE)
            views.setTextViewText(R.id.widget_uncat_text, label)
            views.setTextViewText(R.id.widget_uncat_action, if (isEn) "Assign →" else "Atur →")

            val catIntent = Intent(context, QuickExpenseActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
                putExtra(EXTRA_CATEGORIZE_MODE, true)
            }
            val catPi = PendingIntent.getActivity(
                context,
                appWidgetId * 20 + 10,
                catIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_uncat_bar, catPi)
        } else {
            views.setViewVisibility(R.id.widget_uncat_bar, View.GONE)
        }

        val btnIds = intArrayOf(
            R.id.widget_btn_0,
            R.id.widget_btn_1,
            R.id.widget_btn_2,
            R.id.widget_btn_3,
            R.id.widget_btn_4,
            R.id.widget_btn_5,
        )
        val totalBuckets = state.buckets.size
        val hasOverflow = totalBuckets > btnIds.size
        val directCount = if (hasOverflow) btnIds.size - 1 else totalBuckets

        for (i in btnIds.indices) {
            if (i < directCount) {
                val bucket = state.buckets[i]
                views.setViewVisibility(btnIds[i], View.VISIBLE)
                views.setTextViewText(btnIds[i], bucket.name)

                val bucketIntent = Intent(context, QuickExpenseActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
                    putExtra(EXTRA_BUCKET_ID, bucket.id)
                    putExtra(EXTRA_CATEGORIZE_MODE, false)
                }
                val bucketPi = PendingIntent.getActivity(
                    context,
                    appWidgetId * 20 + 3 + i,
                    bucketIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                views.setOnClickPendingIntent(btnIds[i], bucketPi)
            } else if (hasOverflow && i == btnIds.size - 1) {
                val remaining = totalBuckets - directCount
                views.setViewVisibility(btnIds[i], View.VISIBLE)
                views.setTextViewText(
                    btnIds[i],
                    if (isEn) "+$remaining More" else "+$remaining Lainnya",
                )
                views.setOnClickPendingIntent(btnIds[i], quickAddPi)
            } else {
                views.setViewVisibility(btnIds[i], View.GONE)
            }
        }

        views.setViewVisibility(
            R.id.widget_row_1,
            if (totalBuckets > 0) View.VISIBLE else View.GONE,
        )
        views.setViewVisibility(
            R.id.widget_row_2,
            if (totalBuckets > 2) View.VISIBLE else View.GONE,
        )
        views.setViewVisibility(
            R.id.widget_row_3,
            if (totalBuckets > 4) View.VISIBLE else View.GONE,
        )

        return views
    }
}
