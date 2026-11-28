package com.thesauros.thesauros

import java.util.Locale
import kotlin.math.roundToLong

data class ParsedPayment(
    val amount: Long,
    val title: String,
    val sourceName: String,
    val packageName: String,
)

sealed class ParseOutcome {
    data class Matched(val payment: ParsedPayment) : ParseOutcome()
    data class Ignored(val reason: String) : ParseOutcome()
}

/**
 * 100% offline parser for Indonesian banking & e-wallet payment notifications.
 * Uses word-boundary keywords, strips non-transaction amounts (saldo/admin/cashback/diskon),
 * supports `rb`/`jt` shorthand, filters internal bank->e-wallet top-ups, and masks account numbers.
 */
object PaymentNotifParser {
    private val bankPackages = setOf(
        "com.bca",
        "com.bca.mybca.omni.android",
        "com.bca.blu",
        "id.bmri.livin",
        "id.co.bri.brimo",
        "src.com.bni",
        "id.co.bni.wondr",
        "id.co.bankbkemobile.digitalbank",
        "com.jago.digitalBanking",
        "com.btpn.dc",
        "id.co.cimbniaga.mobile.android",
        "com.bnc.finance",
        "id.co.bankbsi.superapp",
        "com.permata.mobile",
    )

    private val supportedApps = mapOf(
        "com.bca" to "BCA mobile",
        "com.bca.mybca.omni.android" to "myBCA",
        "com.bca.blu" to "blu",
        "id.bmri.livin" to "Livin' Mandiri",
        "id.co.bri.brimo" to "BRImo",
        "src.com.bni" to "BNI Mobile",
        "id.co.bni.wondr" to "wondr BNI",
        "id.co.bankbkemobile.digitalbank" to "SeaBank",
        "com.jago.digitalBanking" to "Bank Jago",
        "com.btpn.dc" to "Jenius",
        "id.co.cimbniaga.mobile.android" to "OCTO Mobile",
        "com.bnc.finance" to "neobank",
        "id.co.bankbsi.superapp" to "BSI",
        "com.permata.mobile" to "PermataME",
        "com.gojek.app" to "GoPay",
        "com.gojek.gopay" to "GoPay",
        "id.dana" to "DANA",
        "ovo.id" to "OVO",
        "com.shopee.id" to "ShopeePay",
        "com.shopeepay.id" to "ShopeePay",
        "com.telkom.mwallet" to "LinkAja",
        "com.tokopedia.tkpd" to "Tokopedia",
    )

    // Always rejected (strict word boundaries so "paid" never matches "unpaid", etc.)
    private val hardRejectRegex = Regex(
        """\b(?:otp|kode\s+verifikasi|kode\s+rahasia|jangan\s+berikan|gagal|dibatalkan|batal|kadaluarsa|kedaluwarsa|menunggu\s+pembayaran|segera\s+bayar|segera\s+lunasi|jatuh\s+tempo|unpaid|prepaid|dana\s+masuk|uang\s+masuk|saldo\s+masuk|kamu\s+menerima|anda\s+menerima|terima\s+transfer|received|credited)\b""",
        RegexOption.IGNORE_CASE,
    )

    // Rejected ONLY when there is no strong payment-success indicator
    private val softRejectRegex = Regex(
        """\b(?:promo|diskon|cashback|voucher|kupon|hadiah|poin)\b""",
        RegexOption.IGNORE_CASE,
    )

    private val strongExpenseRegex = Regex(
        """\b(?:berhasil\s+membayar|pembayaran\s+berhasil|bayar\s+berhasil|berhasil\s+bayar|transaksi\s+berhasil|pembayaran\s+qris|qris\s+berhasil|pembelian\s+berhasil|transfer\s+berhasil|berhasil\s+dikirim|pembayaran\s+sebesar|kamu\s+membayar|anda\s+membayar|transaksi\s+debit|payment\s+successful|paid|berhasil\s+dibayar)\b""",
        RegexOption.IGNORE_CASE,
    )

    private val topUpRegex = Regex(
        """\b(?:top\s*-?\s*up|isi\s+saldo)\b""",
        RegexOption.IGNORE_CASE,
    )

    private val bankToEwalletRegex = Regex(
        """\b(?:transfer|kirim|ke)\b.{0,40}\b(?:gopay|ovo|dana|shopeepay|linkaja)\b""",
        RegexOption.IGNORE_CASE,
    )

    // Strip non-transaction amounts before selecting the real payment amount
    private val noiseAmountRegex = Regex(
        """\b(?:sisa\s+saldo|saldo|biaya\s+admin|admin|cashback|diskon|hemat|potongan|poin)\s*:?\s*(?:rp\.?|idr)?\s*[0-9][0-9.,]*(?:\s*(?:rb|ribu|jt|juta|k)\b)?""",
        RegexOption.IGNORE_CASE,
    )

    private val totalAmountRegex = Regex(
        """\btotal\D{0,16}?(?:rp\.?|idr)\s*([0-9][0-9.,]*)\s*(rb|ribu|jt|juta|k)?\b""",
        RegexOption.IGNORE_CASE,
    )

    private val contextAmountRegex = Regex(
        """\b(?:sebesar|senilai|nominal|membayar|pembayaran|bayar|transfer|debit|paid)\D{0,24}?(?:rp\.?|idr)\s*([0-9][0-9.,]*)\s*(rb|ribu|jt|juta|k)?\b""",
        RegexOption.IGNORE_CASE,
    )

    private val currencyAmountRegex = Regex(
        """(?:rp\.?|idr)\s*([0-9][0-9.,]*)\s*(rb|ribu|jt|juta|k)?\b""",
        RegexOption.IGNORE_CASE,
    )

    private val fallbackAmountRegex = Regex(
        """\b(?:sebesar|senilai|nominal)\s+([0-9][0-9.,]*)\s*(rb|ribu|jt|juta|k)?\b""",
        RegexOption.IGNORE_CASE,
    )

    private val merchantRegex = Regex(
        """(?:\bdi\b|\bke\b|\bat\b|\bto\b|\bmerchant\b)\s+([A-Za-z0-9][A-Za-z0-9 &'./_-]{1,36})""",
        RegexOption.IGNORE_CASE,
    )

    private val longDigitsRegex = Regex("""\d{6,}""")

    fun isSupportedPackage(packageName: String): Boolean =
        supportedApps.containsKey(packageName)

    fun friendlySourceName(packageName: String): String =
        supportedApps[packageName] ?: "Bank/E-Wallet"

    fun parse(packageName: String, title: String?, body: String?): ParsedPayment? {
        return when (val outcome = parseDetailed(packageName, title, body)) {
            is ParseOutcome.Matched -> outcome.payment
            is ParseOutcome.Ignored -> null
        }
    }

    fun parseDetailed(packageName: String, title: String?, body: String?): ParseOutcome {
        if (!isSupportedPackage(packageName)) {
            return ParseOutcome.Ignored("Aplikasi tidak termasuk daftar bank/e-wallet")
        }

        val combined = listOfNotNull(title?.trim(), body?.trim())
            .filter { it.isNotEmpty() }
            .joinToString(" ")
        if (combined.length < 8) {
            return ParseOutcome.Ignored("Teks notifikasi terlalu pendek")
        }

        val lower = combined.lowercase(Locale.ROOT)
        if (hardRejectRegex.containsMatchIn(lower)) {
            return ParseOutcome.Ignored("Diabaikan (OTP / gagal / belum dibayar / dana masuk)")
        }

        val hasStrongExpense = strongExpenseRegex.containsMatchIn(lower)
        if (!hasStrongExpense) {
            return if (softRejectRegex.containsMatchIn(lower)) {
                ParseOutcome.Ignored("Diabaikan (promo / cashback / voucher)")
            } else {
                ParseOutcome.Ignored("Bukan notifikasi pembayaran berhasil")
            }
        }

        if (topUpRegex.containsMatchIn(lower) ||
            (bankPackages.contains(packageName) && bankToEwalletRegex.containsMatchIn(lower))
        ) {
            return ParseOutcome.Ignored("Transfer internal / top-up e-wallet (bukan pengeluaran)")
        }

        val amount = extractAmount(combined)
            ?: return ParseOutcome.Ignored("Nominal pembayaran tidak ditemukan")
        if (amount < 500L || amount > 500_000_000L) {
            return ParseOutcome.Ignored("Nominal di luar rentang wajar (Rp 500 – Rp 500 jt)")
        }

        val source = friendlySourceName(packageName)
        val merchant = extractMerchant(combined)
        val rawTitle = if (!merchant.isNullOrBlank()) merchant else "Bayar via $source"
        val maskedTitle = maskSensitiveDigits(rawTitle)

        return ParseOutcome.Matched(
            ParsedPayment(
                amount = amount,
                title = maskedTitle,
                sourceName = source,
                packageName = packageName,
            ),
        )
    }

    private fun extractAmount(text: String): Long? {
        val cleaned = noiseAmountRegex.replace(text, " ")

        // 1. Prefer explicit "total" amounts (if multiple, choose largest)
        val totalMatches = totalAmountRegex.findAll(cleaned)
            .mapNotNull { parseAmountParts(it.groupValues[1], it.groupValues.getOrNull(2)) }
            .toList()
        if (totalMatches.isNotEmpty()) {
            return totalMatches.maxOrNull()
        }

        // 2. Context-anchored payment amount
        val ctxMatch = contextAmountRegex.find(cleaned)
        if (ctxMatch != null) {
            val parsed = parseAmountParts(ctxMatch.groupValues[1], ctxMatch.groupValues.getOrNull(2))
            if (parsed != null) return parsed
        }

        // 3. First remaining Rp/IDR amount after noise removal
        val curMatch = currencyAmountRegex.find(cleaned)
        if (curMatch != null) {
            val parsed = parseAmountParts(curMatch.groupValues[1], curMatch.groupValues.getOrNull(2))
            if (parsed != null) return parsed
        }

        // 4. Fallback "sebesar/senilai/nominal <angka>"
        val fbMatch = fallbackAmountRegex.find(cleaned)
        if (fbMatch != null) {
            return parseAmountParts(fbMatch.groupValues[1], fbMatch.groupValues.getOrNull(2))
        }

        return null
    }

    private fun parseAmountParts(rawNumber: String, rawUnit: String?): Long? {
        val trimmed = rawNumber.trim().trimEnd('.', ',')
        if (trimmed.isEmpty()) return null
        val unit = rawUnit?.lowercase(Locale.ROOT)?.trim().orEmpty()

        // Shorthand units: "20rb", "1,5 jt", "2.5jt"
        if (unit.isNotEmpty()) {
            val mult = when (unit) {
                "rb", "ribu", "k" -> 1_000.0
                "jt", "juta" -> 1_000_000.0
                else -> 1.0
            }
            val normalizedDecimal = trimmed.replace(',', '.')
            val value = normalizedDecimal.toDoubleOrNull() ?: return null
            return (value * mult).roundToLong()
        }

        // Strip trailing 2-digit fractional cents (",00" or ".00") while keeping thousands separators
        val withoutCents = when {
            Regex("""[.,]\d{2}$""").containsMatchIn(trimmed) -> {
                val sepIdx = trimmed.length - 3
                val sepChar = trimmed[sepIdx]
                val prefix = trimmed.substring(0, sepIdx)
                // It's fractional cents if prefix has no same separator as thousands, or prefix has opposite sep, or prefix is plain digits
                val isCents = (sepChar == ',' && !prefix.contains(',')) ||
                    (sepChar == '.' && (prefix.contains(',') || !prefix.contains('.')))
                if (isCents) prefix else trimmed
            }
            else -> trimmed
        }

        val digitsOnly = withoutCents.replace(".", "").replace(",", "")
        return digitsOnly.toLongOrNull()
    }

    private fun extractMerchant(text: String): String? {
        val cleaned = noiseAmountRegex.replace(text, " ")
        val match = merchantRegex.find(cleaned) ?: return null
        var candidate = match.groupValues.getOrNull(1)?.trim() ?: return null
        val cutTokens = listOf(
            " menggunakan", " dengan", " sebesar", " senilai",
            " berhasil", " pada", " via", " rp", " idr", " kamu", " anda",
        )
        val lower = candidate.lowercase(Locale.ROOT)
        for (tok in cutTokens) {
            val idx = lower.indexOf(tok)
            if (idx > 0) {
                candidate = candidate.substring(0, idx).trim()
                break
            }
        }
        candidate = candidate.trimEnd('.', ',', '-', ':')
        return if (candidate.length >= 2) candidate else null
    }

    private fun maskSensitiveDigits(text: String): String {
        return longDigitsRegex.replace(text) { m ->
            "••••${m.value.takeLast(4)}"
        }
    }
}
