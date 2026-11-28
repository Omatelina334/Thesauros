# Paket Review Thesauros untuk Claude

## File yang Perlu Di-upload ke Claude
1. `01_hp_beranda_live.png` — Screenshot asli aplikasi yang berjalan di HP Samsung M22
2. *(Opsional tapi disarankan)* Screenshot tab **Alokasi**, **Riwayat**, dan bottom sheet **Catat Cepat** langsung dari HP kamu (cukup 3 screenshot tambahan)
3. `02_figcraft_design_overview.png` — Mockup desain FigCraft (5 layar termasuk Onboarding)

*(Kalau mau sekalian kasih kode ke Claude, cukup lampirkan 5 file inti ini dari `lib/`)*:
- `lib/theme/app_theme.dart`
- `lib/screens/dashboard_screen.dart`
- `lib/screens/allocation_screen.dart`
- `lib/screens/transactions_screen.dart`
- `lib/widgets/add_transaction_sheet.dart`

---

## Prompt Siap Copy-Paste ke Claude

```text
Aku lagi bangun aplikasi mobile finance tracker offline-first (Flutter + SQLite) bernama "Thesauros" (bahasa Yunani: θῆσαυρός / Peti Harta).

KONSEP & FILOSOFI:
- Target: simple, cepat (catat < 5 detik), dan nyaman dipakai harian.
- Filosofi Maskot:
  • Peti Harta = saldo utama & tabungan yang dijaga.
  • Burung = aliran koin (terbang keluar saat pengeluaran, menjaga peti saat aman).
- Desain saat ini sengaja dibuat Lean MVP dulu (belum memasukkan multi-dompet, breakdown item, dark mode, export CSV, atau goals — semua itu sengaja ditunda ke v1.5/v2 supaya fondasinya kuat dan nggak over-engineered).
- Palet: 60% Warm Cream (#FBF8F1 / #F2ECE1), 30% Charcoal Ink (#1C1D1A) & Putih, 10% Soft Olive (#8FA85E / #EDF2E1) + aksen Gold (#F5B82E).
- Navigasi: Floating Pill Dock berisi 3 tab (Beranda, Alokasi, Riwayat) + tombol bulat "+" di kanan bawah.

FITUR AKTIF DI VERSI INI:
1. Onboarding: Set modal awal (opsional) + pilih pola persentase awal (Standar 4 Pos atau 50/30/20).
2. Beranda: 1 Saldo Peti Utama (tanpa multi-dompet), ringkasan Masuk/Keluar, progress bar sisa alokasi, dan transaksi terbaru.
3. Alokasi Modal: Set modal aktif (otomatis dari pemasukan bulan ini atau nominal manual) → pecah ke pos-pos pakai persentase (%) → otomatis hitung jatah Rupiah, terpakai, dan sisa. Bisa tambah/edit/hapus pos.
4. Riwayat: Bar horizontal pengeluaran per pos, filter (Semua / Pengeluaran / Pemasukan), edit/swipe hapus transaksi, plus kartu insight "Catatan Si Burung".
5. Catat Cepat (Bottom Sheet): Mode Keluar/Masuk, nominal besar di tengah, keterangan, pilih pos pakai chip, tanggal.

TUGASMU:
Berikan kritik jujur, tajam, dan spesifik (jangan cuma memuji!) terhadap screenshot aplikasi nyata & mockup ini dari sudut pandang Senior Mobile Product Designer + Design Engineer:
1. Hierarki Visual & Tipografi: Mana bagian yang masih terasa sempit, kurang kontras, terlalu formal, atau jaraknya kurang pas?
2. Ergonomi Jempol (Thumb Zone) & Alur Pakai: Apakah ada gesekan saat pengguna mencatat cepat atau mengatur persentase?
3. Integrasi Maskot Burung: Apakah penempatan maskotnya sudah natural atau masih ada yang janggal/terpotong/kurang hidup?
4. Celah Logika Produk (Edge Cases): Misalnya kalau pengeluaran lebih besar dari modal, kalau total persentase != 100%, atau pengalaman saat saldo 0 / bulan berganti.
5. Prioritas Perbaikan Top 5 yang paling berdampak sebelum kita lanjut bikin fitur tahap berikutnya (Goals & Breakdown opsional).

Format jawaban pakai poin yang konkret (Masalah → Kenapa itu masalah → Solusi spesifiknya).
```
