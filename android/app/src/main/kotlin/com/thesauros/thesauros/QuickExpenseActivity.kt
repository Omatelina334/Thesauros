package com.thesauros.thesauros

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.util.TypedValue
import android.view.Gravity
import android.view.ViewGroup
import android.view.WindowManager
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast

class QuickExpenseActivity : Activity() {
    private var selectedBucketId: Int? = null
    private var buckets: List<WidgetBucket> = emptyList()
    private var pendingQueue: MutableList<PendingUncatExpense> = mutableListOf()
    private var isCategorizeMode = false
    private var isEn = false

    private lateinit var headerTitle: TextView
    private lateinit var amountInput: EditText
    private lateinit var titleInput: EditText
    private lateinit var bucketsLabel: TextView
    private lateinit var chipsContainer: LinearLayout
    private lateinit var subtitleText: TextView
    private lateinit var saveBtn: TextView
    private lateinit var openAppBtn: TextView
    private var isFormatting = false
    private var isBusy = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val state = ThesaurosWidgetStore.readState(this)
        if (!state.dbExists) {
            val openApp = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            startActivity(openApp)
            finish()
            return
        }

        setContentView(R.layout.activity_quick_expense)
        setFinishOnTouchOutside(true)
        window.setLayout(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
        )
        window.setGravity(Gravity.CENTER)

        isEn = state.isEnglish
        buckets = state.buckets
        pendingQueue = state.uncategorizedExpenses.toMutableList()
        isCategorizeMode = intent.getBooleanExtra(ThesaurosWidgetStore.EXTRA_CATEGORIZE_MODE, false) &&
            pendingQueue.isNotEmpty()

        amountInput = findViewById(R.id.quick_amount_input)
        titleInput = findViewById(R.id.quick_title_input)
        bucketsLabel = findViewById(R.id.quick_buckets_label)
        chipsContainer = findViewById(R.id.quick_bucket_chips)
        subtitleText = findViewById(R.id.quick_subtitle)
        saveBtn = findViewById(R.id.quick_save_btn)
        openAppBtn = findViewById(R.id.quick_open_app_btn)
        headerTitle = findViewById(R.id.quick_header_title)

        titleInput.hint = if (isEn) {
            "Note (optional, e.g. Coffee & Lunch)"
        } else {
            "Keterangan (opsional, mis. Kopi & Makan)"
        }
        bucketsLabel.text = if (isEn) "Budget Bucket" else "Pos Alokasi"

        setupAmountFormatter()
        findViewById<TextView>(R.id.quick_close_btn).setOnClickListener { finish() }

        if (isCategorizeMode) {
            window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_HIDDEN)
            bindCategorizeCurrentItem()
        } else {
            window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE)
            val requestedBucketId = intent.getIntExtra(ThesaurosWidgetStore.EXTRA_BUCKET_ID, -1)
            selectedBucketId = when {
                requestedBucketId > 0 && buckets.any { it.id == requestedBucketId } -> requestedBucketId
                else -> state.lastBucketId
            }
            bindCreateMode(state)
        }
    }

    private fun bindCreateMode(state: WidgetState) {
        headerTitle.text = if (isEn) "Quick Add Expense" else "Catat Pengeluaran Cepat"
        if (state.effectiveCapital > 0 && state.totalBalance > 0 && state.remainingDays > 0) {
            subtitleText.text = if (isEn) {
                "Safe today: ${ThesaurosWidgetStore.formatRupiah(state.safeDailySpend)}"
            } else {
                "Aman hari ini: ${ThesaurosWidgetStore.formatRupiah(state.safeDailySpend)}"
            }
        } else {
            subtitleText.text = if (isEn) {
                "Current balance: ${ThesaurosWidgetStore.formatRupiah(state.totalBalance)}"
            } else {
                "Saldo saat ini: ${ThesaurosWidgetStore.formatRupiah(state.totalBalance)}"
            }
        }
        amountInput.isEnabled = true
        saveBtn.text = if (isEn) "Save Expense" else "Simpan Pengeluaran"
        openAppBtn.text = if (isEn) "Open App" else "Buka App"
        openAppBtn.setTextColor(Color.parseColor("#425423"))
        openAppBtn.setOnClickListener {
            val openApp = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            startActivity(openApp)
            finish()
        }
        saveBtn.setOnClickListener { submitCreate() }
        titleInput.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_DONE) {
                submitCreate()
                true
            } else {
                false
            }
        }
        renderBucketChips(includeNoBucket = true)
        amountInput.requestFocus()
    }

    private fun bindCategorizeCurrentItem() {
        if (pendingQueue.isEmpty()) {
            val appContext = applicationContext
            MonthlyRecapScheduler.ioExecutor.execute {
                ThesaurosWidgetStore.updateAllWidgets(appContext)
            }
            finish()
            return
        }
        val current = pendingQueue.first()
        val remaining = pendingQueue.size
        headerTitle.text = if (remaining > 1) {
            if (isEn) "Assign Expense (1/$remaining)" else "Alokasikan Pengeluaran (1/$remaining)"
        } else {
            if (isEn) "Assign Expense" else "Alokasikan Pengeluaran"
        }

        val sourceLabel = if (current.source.startsWith("auto:")) {
            val src = current.source.removePrefix("auto:")
            if (isEn) "Auto from $src · Tap a bucket below" else "Auto dari $src · Tap pos di bawah"
        } else {
            if (isEn) "No bucket yet · Tap a bucket below" else "Belum punya pos · Tap pos di bawah"
        }
        subtitleText.text = sourceLabel

        amountInput.setText(ThesaurosWidgetStore.formatDigits(current.amount.toString()))
        amountInput.isEnabled = false
        titleInput.setText(current.title)

        selectedBucketId = buckets.firstOrNull()?.id
        saveBtn.text = if (isEn) "Save Bucket" else "Simpan Alokasi"
        saveBtn.setOnClickListener { submitCategorize(current) }

        openAppBtn.text = if (isEn) "Delete" else "Hapus"
        openAppBtn.setTextColor(Color.parseColor("#A84A3B"))
        openAppBtn.setOnClickListener {
            if (isBusy) return@setOnClickListener
            isBusy = true
            val appContext = applicationContext
            MonthlyRecapScheduler.ioExecutor.execute {
                val ok = ThesaurosWidgetStore.deleteExpenseById(appContext, current.id)
                if (ok) {
                    ThesaurosWidgetStore.updateAllWidgets(appContext)
                    MainActivity.notifyForegroundAutoCapture()
                }
                runOnUiThread {
                    isBusy = false
                    if (isFinishing || isDestroyed) return@runOnUiThread
                    if (ok) {
                        pendingQueue.removeAt(0)
                        Toast.makeText(
                            this,
                            if (isEn) "Transaction deleted" else "Transaksi dihapus",
                            Toast.LENGTH_SHORT,
                        ).show()
                        bindCategorizeCurrentItem()
                    }
                }
            }
        }

        renderBucketChips(includeNoBucket = false, immediateAssignTx = current)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val state = ThesaurosWidgetStore.readState(this)
        isEn = state.isEnglish
        titleInput.hint = if (isEn) {
            "Note (optional, e.g. Coffee & Lunch)"
        } else {
            "Keterangan (opsional, mis. Kopi & Makan)"
        }
        bucketsLabel.text = if (isEn) "Budget Bucket" else "Pos Alokasi"
        buckets = state.buckets
        pendingQueue = state.uncategorizedExpenses.toMutableList()
        val wantCat = intent.getBooleanExtra(ThesaurosWidgetStore.EXTRA_CATEGORIZE_MODE, false)
        if (wantCat && pendingQueue.isNotEmpty()) {
            isCategorizeMode = true
            bindCategorizeCurrentItem()
        } else {
            isCategorizeMode = false
            val requestedBucketId = intent.getIntExtra(ThesaurosWidgetStore.EXTRA_BUCKET_ID, -1)
            if (requestedBucketId > 0 && buckets.any { it.id == requestedBucketId }) {
                selectedBucketId = requestedBucketId
            }
            bindCreateMode(state)
        }
    }

    private fun setupAmountFormatter() {
        amountInput.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
            override fun afterTextChanged(s: Editable?) {
                if (isFormatting || s == null) return
                val digits = s.toString().replace(Regex("[^0-9]"), "")
                val normalized = digits.replaceFirst(Regex("^0+(?=\\d)"), "")
                val formatted = ThesaurosWidgetStore.formatDigits(normalized)
                if (formatted != s.toString()) {
                    isFormatting = true
                    s.replace(0, s.length, formatted)
                    isFormatting = false
                }
            }
        })
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()
    }

    private fun renderBucketChips(
        includeNoBucket: Boolean,
        immediateAssignTx: PendingUncatExpense? = null,
    ) {
        chipsContainer.removeAllViews()
        for (bucket in buckets) {
            chipsContainer.addView(buildChip(bucket.name, bucket.id, immediateAssignTx))
        }
        if (includeNoBucket) {
            chipsContainer.addView(buildChip(if (isEn) "No Bucket" else "Tanpa Pos", null, null))
        }
    }

    private fun buildChip(
        label: String,
        bucketId: Int?,
        immediateAssignTx: PendingUncatExpense?,
    ): TextView {
        val selected = immediateAssignTx == null && selectedBucketId == bucketId
        return TextView(this).apply {
            text = if (selected) "✓ $label" else label
            textSize = 12.5f
            setTypeface(null, if (selected || immediateAssignTx != null) Typeface.BOLD else Typeface.NORMAL)
            setTextColor(
                if (selected || immediateAssignTx != null) {
                    Color.parseColor("#1C1D1A")
                } else {
                    Color.parseColor("#56554E")
                },
            )
            setBackgroundResource(
                if (selected) R.drawable.quick_chip_active else R.drawable.quick_chip_idle,
            )
            setPadding(dp(12), dp(8), dp(12), dp(8))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                marginEnd = dp(8)
            }
            setOnClickListener {
                if (immediateAssignTx != null && bucketId != null) {
                    selectedBucketId = bucketId
                    submitCategorize(immediateAssignTx)
                } else {
                    selectedBucketId = bucketId
                    renderBucketChips(includeNoBucket = true)
                }
            }
        }
    }

    private fun submitCategorize(current: PendingUncatExpense) {
        if (isBusy) return
        val bucketId = selectedBucketId ?: return
        val bucketName = buckets.firstOrNull { it.id == bucketId }?.name ?: (if (isEn) "Bucket" else "Pos")
        val updatedTitle = titleInput.text.toString().trim().ifEmpty { current.title }

        isBusy = true
        val appContext = applicationContext
        MonthlyRecapScheduler.ioExecutor.execute {
            val ok = ThesaurosWidgetStore.assignBucketToExpense(
                context = appContext,
                txId = current.id,
                bucketId = bucketId,
                updatedTitle = updatedTitle,
            )
            if (ok) {
                ThesaurosWidgetStore.updateAllWidgets(appContext)
                MainActivity.notifyForegroundAutoCapture()
            }
            runOnUiThread {
                isBusy = false
                if (isFinishing || isDestroyed) return@runOnUiThread
                if (ok) {
                    pendingQueue.removeAt(0)
                    Toast.makeText(
                        this,
                        if (isEn) "✓ Assigned to $bucketName" else "✓ Masuk pos $bucketName",
                        Toast.LENGTH_SHORT,
                    ).show()
                    bindCategorizeCurrentItem()
                }
            }
        }
    }

    private fun submitCreate() {
        if (isBusy) return
        val raw = amountInput.text.toString().replace(Regex("[^0-9]"), "")
        val amount = raw.toLongOrNull() ?: 0L
        if (amount <= 0L) {
            amountInput.error = if (isEn) "Enter an amount above 0" else "Masukkan nominal lebih dari 0"
            amountInput.requestFocus()
            return
        }

        isBusy = true
        val bucketId = selectedBucketId
        val bucketName = buckets.firstOrNull { it.id == bucketId }?.name
        val finalTitle = titleInput.text.toString().trim().ifEmpty {
            bucketName ?: (if (isEn) "Expense" else "Pengeluaran")
        }
        val appContext = applicationContext

        MonthlyRecapScheduler.ioExecutor.execute {
            val ok = ThesaurosWidgetStore.recordQuickExpense(
                context = appContext,
                amount = amount,
                title = finalTitle,
                bucketId = bucketId,
            )
            if (ok) {
                ThesaurosWidgetStore.updateAllWidgets(appContext)
                MainActivity.notifyForegroundAutoCapture()
            }
            runOnUiThread {
                isBusy = false
                if (isFinishing || isDestroyed) return@runOnUiThread
                if (ok) {
                    Toast.makeText(
                        this,
                        "✓ $finalTitle · -${ThesaurosWidgetStore.formatRupiah(amount)}",
                        Toast.LENGTH_SHORT,
                    ).show()
                    finish()
                } else {
                    Toast.makeText(
                        this,
                        if (isEn) {
                            "Could not save. Open Thesauros once first."
                        } else {
                            "Gagal menyimpan. Coba buka aplikasi Thesauros dulu."
                        },
                        Toast.LENGTH_SHORT,
                    ).show()
                }
            }
        }
    }
}
