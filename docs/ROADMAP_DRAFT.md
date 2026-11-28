# Thesauros — Feature Roadmap & Draft Spesifikasi

## Sudah Dirilis di v1.0 (Lean MVP)
- **Single Main Chest (1 Saldo Utama)** + alokasi modal berbasis persentase (`Standar 4 Pos`, `50/30/20`, atau Kustom).
- **Siklus Tanggal Gajian (1–28)** + pewarisan modal manual & snapshot persentase per periode.
- **Soft-Archive Pos Alokasi** sehingga riwayat transaksi lama tidak pernah kehilangan kategori.
- **Panduan Aman Dibelanjakan Hari Ini** + swipe kartu saldo untuk ganti periode + Undo hapus transaksi.
- **Android Home Screen Widget (Catat Cepat)** dengan popup overlay natif yang langsung menulis ke SQLite Thesauros tanpa membuka aplikasi penuh.
- **Notifikasi Lokal & Kartu Rekap Awal Periode** (tiap awal bulan / tanggal gajian jam 09:00) menampilkan total yang berhasil disimpan periode kemarin.
- **100% Lokal (SQLite Offline)** tanpa izin internet (`android:allowBackup="false"`).

---

## Prioritas Berikutnya — v1.1 (Keamanan Data & Retensi)
1. **Backup & Restore Lokal (`.db` / JSON) + Export CSV**
   - Karena data 100% lokal tanpa cloud, backup manual satu-tap (ekspor file database/JSON ke Google Drive / WhatsApp / penyimpanan lokal via share sheet Android + restore kembali) menjadi prioritas #1 agar data tidak hilang saat ganti HP.
   - Export ringkasan periode & daftar transaksi ke `.csv` untuk analisis spreadsheet.
2. **Pencarian & Transaksi Rutin (Quick Repeat)**
   - Cari transaksi di tab Riwayat + catat cepat untuk tagihan/pengeluaran berulang (kos, listrik, internet, cicilan).
3. **Pengingat Harian (Opsional, Lokal)**
   - Notifikasi lokal harian (tanpa internet) untuk mengingatkan catat pengeluaran sebelum tidur.

---

## Draft Fitur — v1.2+ (Ekspansi Terkurasi)

### Multi-Rule Keuangan (Budgeting Frameworks)
> Status: **Draft** (dikerjakan setelah Backup/Restore & CSV)

Selain preset v1.0 (`Standar 4 Pos` dan `50/30/20`), pengguna nantinya dapat memilih rule tambahan di tab **Alokasi**:
- **6 Jars (T. Harv Eker):** 55% Kebutuhan Pokok, 10% LTSS, 10% Kebebasan Finansial, 10% Pendidikan, 10% Hiburan, 5% Sedekah.
- **Zero-Based Budgeting:** Panduan mengalokasikan sisa hingga pas `Rp 0`.
- **Pay Yourself First:** Potongan tabungan 20–30% di awal periode.
- **The 60% Solution:** 60% Kebutuhan Tetap + 4×10% Tabungan/Investasi/Hiburan.
- **Kunci Amplop (Envelope Mode):** Peringatan tegas saat hendak mencatat pengeluaran pada pos yang sudah 100%.

### Breakdown / Pecah Nominal Transaksi (Opsional)
> Status: **Draft**
- Memecah satu struk belanja (misal Rp 200.000) ke beberapa pos alokasi agar progres tiap pos tetap presisi.

### Goals (Target Keuangan)
> Status: **Draft**
- Menetapkan target tabungan/impian (Dana Darurat, Laptop, Liburan) dengan progress bar dan estimasi tercapai.
