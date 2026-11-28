# Thesauros 2.0 · Paket Prompt untuk AI Coding

Paket ini memecah redesign Thesauros 2.0 menjadi 6 prompt terpisah. Setiap file adalah satu tugas yang bisa ditempel ke AI coding (agent yang bekerja langsung di repo `D:\Groct\Automation\thesauros`). Kerjakan satu file per sesi, jangan digabung, supaya setiap tahap bisa dicek dan di-rollback sendiri-sendiri.

## Arah 2.0 dalam satu paragraf

Gaya visual berubah ke **neo-brutalism hangat**: border charcoal tebal, bayangan keras tanpa blur, bentuk membulat, tipografi tebal. Tapi palet **tetap** cream + charcoal + olive + emas (tidak ada ungu, pink, atau pastel ramai seperti kompetitor). Fitur unggulan yang dijual di 2.0 adalah **Peta Pengeluaran**: pengguna bisa melihat ke mana uangnya pergi per pos, per tempat belanja, dan per hari, lalu membandingkannya dengan rencana alokasi. Itu yang membedakan Thesauros dari app pencatat lain yang hanya menampilkan daftar transaksi.

## Posisi terhadap kompetitor (Mucuans)

| | Mucuans | Thesauros 2.0 |
|---|---|---|
| Penyimpanan | Akun + cloud, wajib login | 100% di HP, tanpa izin internet, tanpa login |
| Gaya | Neo-brutal pastel ramai, foto idol | Neo-brutal hangat, cream/olive/emas, Thesy |
| Kekuatan | AI scan struk, widget foto, multi-device | Alokasi persen per pos, siklus gajian, Auto-Catat notifikasi, **Peta Pengeluaran** |

Jangan meniru fitur atau tampilan khas mereka (foto idol, warna ungu/pink, maskot beruang, bahasa slang berlebihan). Nada bahasa Thesauros: hangat, tenang, sedikit jenaka lewat Thesy.

## Urutan pengerjaan

| # | File | Tergantung pada | Isi |
|---|---|---|---|
| 1 | `01_design_system.md` | – | Token warna, font offline, komponen dasar neo-brutal |
| 2 | `06_aset_gambar.md` | – | Prompt untuk AI gambar (bisa dikerjakan paralel dengan #1) |
| 3 | `02_beranda_dan_dock.md` | 1 | Beranda baru + dock 4 tab dengan tombol + di tengah |
| 4 | `03_peta_pengeluaran.md` | 1, 3 | Fitur unggulan: layanan data, treemap, layar Peta |
| 5 | `04_catat_cepat.md` | 1 | Sheet catat: Keluar / Masuk / Pindah Dana + numpad |
| 6 | `05_sarang_thesy.md` | 1, 3 | Panel menu saat Thesy digeser ke kiri |

## Aturan umum untuk setiap prompt (tempel di awal sesi AI coding)

```
Kamu bekerja di repo Flutter Thesauros (offline-first, SQLite via sqflite,
state via provider, native Android Kotlin untuk widget & Auto-Catat).
Aturan:
1. Jangan menambah izin INTERNET dan jangan memakai package yang mengambil
   data dari internet saat runtime (termasuk google_fonts mode online).
2. Jangan mengubah skema database atau logika saldo kecuali prompt ini
   memintanya secara eksplisit. Kalau perlu migrasi, naikkan _dbVersion dan
   tulis langkah onUpgrade yang aman untuk data lama.
3. Semua warna, radius, border, bayangan, dan durasi animasi diambil dari
   token di lib/theme/ (lihat 01_design_system.md). Tidak boleh ada nilai
   hardcode di layar.
4. Hormati MediaQuery.disableAnimations lewat context.reduceMotion yang
   sudah ada.
5. Setiap elemen yang bisa ditekan minimal 48x48 dp dan punya Semantics.
6. Di akhir tugas: jalankan `flutter analyze` (harus 0 issue) dan
   `flutter test` (semua lulus), tambahkan test baru yang disebut di prompt,
   lalu tulis ringkasan perubahan + daftar file yang diubah.
```

## Aset gambar

Semua kebutuhan gambar baru dikumpulkan di `06_aset_gambar.md`. Prompt layar menyebut nama file aset yang dipakai. Kalau asetnya belum ada saat AI coding bekerja, minta AI itu memakai placeholder `Container` berwarna `AppColors.oliveTint` dengan ukuran yang sama dan menulis TODO, jangan menggambar ilustrasi sendiri dengan kode.
