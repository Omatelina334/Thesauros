package com.thesauros.thesauros

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Locale

class PaymentNotifParserTest {
    @Test
    fun standardIndonesianFormats() {
        val p1 = PaymentNotifParser.parse(
            "com.gojek.gopay",
            "Pembayaran Berhasil",
            "Pembayaran berhasil Rp 20.000,00 di Kopi Kenangan",
        )
        assertNotNull(p1)
        assertEquals(20000L, p1!!.amount)
        assertEquals("Kopi Kenangan", p1.title)

        val p2 = PaymentNotifParser.parse(
            "com.bca.mybca.omni.android",
            "Payment successful",
            "Payment successful IDR 20,000.00 at KOPI KENANGAN",
        )
        assertNotNull(p2)
        assertEquals(20000L, p2!!.amount)

        val p3 = PaymentNotifParser.parse(
            "id.dana",
            "QRIS",
            "Pembayaran QRIS berhasil Rp20000 di Warung Bu Sri",
        )
        assertNotNull(p3)
        assertEquals(20000L, p3!!.amount)
        assertEquals("Warung Bu Sri", p3.title)
    }

    @Test
    fun ignoresBalanceAndAdminFeeAndPicksRealPayment() {
        val pSaldo = PaymentNotifParser.parse(
            "id.dana",
            "Transaksi",
            "Saldo Rp 1.250.000. Pembayaran berhasil Rp 20.000 di Indomaret",
        )
        assertNotNull(pSaldo)
        assertEquals(20000L, pSaldo!!.amount)
        assertEquals("Indomaret", pSaldo.title)

        val pAdmin = PaymentNotifParser.parse(
            "com.bca",
            "Transfer",
            "Transfer berhasil. Biaya admin Rp 2.500, total Rp 102.500 ke BUDI",
        )
        assertNotNull(pAdmin)
        assertEquals(102500L, pAdmin!!.amount)
        assertEquals("BUDI", pAdmin.title)
    }

    @Test
    fun allowsConfirmedPaymentMentioningCashbackOrDiscount() {
        val pCashback = PaymentNotifParser.parse(
            "com.gojek.gopay",
            "Pembayaran",
            "Pembayaran berhasil Rp 35.000 di GrabFood. Kamu dapat cashback Rp 3.500",
        )
        assertNotNull(pCashback)
        assertEquals(35000L, pCashback!!.amount)
        assertEquals("GrabFood", pCashback.title)

        val pDiskon = PaymentNotifParser.parse(
            "com.shopeepay.id",
            "ShopeePay",
            "Pembayaran berhasil! Rp 18.000 (diskon Rp 2.000) di Chatime",
        )
        assertNotNull(pDiskon)
        assertEquals(18000L, pDiskon!!.amount)
        assertEquals("Chatime", pDiskon.title)
    }

    @Test
    fun rejectsInternalTopUpsUnpaidAndPurePromos() {
        assertNull(
            PaymentNotifParser.parse(
                "com.bca.mybca.omni.android",
                "Transfer",
                "Transfer berhasil Rp 100.000 ke GOPAY 081234567890",
            ),
        )
        assertNull(
            PaymentNotifParser.parse(
                "id.bmri.livin",
                "Tagihan",
                "Tagihan unpaid Rp 150.000, segera lunasi",
            ),
        )
        assertNull(
            PaymentNotifParser.parse(
                "com.gojek.gopay",
                "Promo",
                "Cashback Rp 25.000 khusus hari ini di Kopi Kenangan!",
            ),
        )
        assertNull(
            PaymentNotifParser.parse(
                "com.bca",
                "OTP",
                "Kode verifikasi OTP 123456 jangan berikan kepada siapa pun",
            ),
        )
    }

    @Test
    fun masksLongAccountNumbersAndSupportsRbJtShorthand() {
        val pRek = PaymentNotifParser.parse(
            "id.co.bri.brimo",
            "Transfer",
            "Transfer berhasil Rp 500.000 ke rekening 1234567890",
        )
        assertNotNull(pRek)
        assertEquals(500000L, pRek!!.amount)
        assertEquals("rekening ••••7890", pRek.title)

        val pRb = PaymentNotifParser.parse(
            "com.gojek.gopay",
            "Bayar",
            "Pembayaran berhasil Rp20rb di Warteg Bahari",
        )
        assertNotNull(pRb)
        assertEquals(20000L, pRb!!.amount)

        val pJt = PaymentNotifParser.parse(
            "id.bmri.livin",
            "Bayar",
            "Pembayaran berhasil Rp 1,5 jt di Tokopedia",
        )
        assertNotNull(pJt)
        assertEquals(1500000L, pJt!!.amount)
    }

    @Test
    fun widgetLanguageModeResolvesSystemIdAndEn() {
        val prev = Locale.getDefault()
        try {
            assertTrue(ThesaurosWidgetStore.resolveIsEnglish("en"))
            assertFalse(ThesaurosWidgetStore.resolveIsEnglish("id"))

            Locale.setDefault(Locale("id", "ID"))
            assertFalse(ThesaurosWidgetStore.resolveIsEnglish("system"))
            assertFalse(ThesaurosWidgetStore.resolveIsEnglish(null))

            Locale.setDefault(Locale.US)
            assertTrue(ThesaurosWidgetStore.resolveIsEnglish("system"))
            assertTrue(ThesaurosWidgetStore.resolveIsEnglish(null))
        } finally {
            Locale.setDefault(prev)
        }
    }
}
