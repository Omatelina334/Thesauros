# Prompt 04 · Sheet Catat Cepat

Prasyarat: Prompt 01 selesai. Tempel aturan umum dari `00_README.md`, lalu prompt di bawah ini.

---

## Tujuan

Mencatat satu pengeluaran harus selesai dalam **≤ 5 detik** dan **≤ 3 tap** untuk kasus paling umum (nominal → pos → simpan). Redesain `lib/widgets/add_transaction_sheet.dart` ke gaya Warm Brutal dan tambahkan mode ketiga **Pindah Dana**.

## 1. Struktur sheet (dari atas)

1. **Handle + `BrutalSegmented`** tiga pilihan: **Keluar | Masuk | Pindah**. Default Keluar, atau sesuai tombol pemicu (tekan lama `+`).
2. **Banner Thesy kecil**: `ThesySprite` 48 dp + satu kalimat sesuai mode (Keluar: `thesy_fly_coin.png` "Koin siap terbang keluar"; Masuk: `thesy_happy.png` "Masuk ke peti!"; Pindah: `thesy_nest.png` "Cuma pindah tempat, isi peti tetap").
3. **Nominal besar** di tengah, `display` 40, dengan `ThousandsSeparatorFormatter` yang sudah ada. Kalau kosong tampil "Rp 0" abu (`inkSoft` 40%).
4. **Chip ulang cepat** (hanya mode Keluar, maksimal 3): transaksi yang paling sering diulang 30 hari terakhir, contoh "☕ Kopi · 20rb". Tap = isi nominal + judul + pos sekaligus.
5. **Pos** (mode Keluar): baris chip horizontal `BrutalChip` dengan ikon pos. Pos terakhir dipakai terpilih otomatis. Chip terakhir "Tanpa pos".
6. **Keterangan**: input satu baris dengan saran otomatis dari judul-judul sebelumnya yang cocok dengan pos terpilih (maksimal 4 saran sebagai chip di bawah input).
7. **Tanggal**: tiga chip **Hari ini | Kemarin | 📅 Pilih**. Default mengikuti periode yang sedang dibuka (logika yang sudah ada).
8. **Tombol simpan**: `BrutalButton.dark` full width, label "Simpan pengeluaran / pemasukan / pindah dana".

## 2. Numpad di dalam sheet

Ganti keyboard sistem untuk kolom nominal dengan numpad sendiri, supaya sheet tidak melompat saat keyboard muncul dan tombol simpan selalu terlihat:

```
 1   2   3
 4   5   6
 7   8   9
000  0   ⌫
```

- Tombol 56 dp, `BrutalBox` radius 14, isi `paper`, efek tekan brutal (geser + bayangan hilang) + `HapticFeedback.selectionClick()`.
- Tekan lama `⌫` = hapus semua.
- Numpad tampil saat kolom nominal aktif, dan diganti keyboard sistem saat kolom Keterangan ditap.
- Batas nominal 12 digit.

## 3. Mode Pindah Dana

Untuk top up bank → e-wallet, tarik tunai, atau transfer ke rekening sendiri. Isi peti tidak berkurang, hanya biaya admin yang dihitung sebagai pengeluaran.

- Kolom: nominal, **Dari** dan **Ke** (teks bebas dengan saran dari riwayat, contoh "BCA" → "GoPay"), dan **Biaya admin**.
- Biaya admin: chip nominal cepat yang daftarnya diatur di Pengaturan (default `0`, `1.000`, `2.500`, `6.500`, plus "Lainnya" untuk input manual). Jangan tulis nama bank atau jenis transfer di chip, cukup angka, karena tarif setiap bank berbeda dan bisa berubah.
- Saat disimpan, buat **dua baris dalam satu transaksi database**, dihubungkan kolom baru `group_id` (TEXT, UUID):
  1. `type: transfer`, `amount: nominal`, `walletId` dan `toWalletId` = Peti Utama, `title: "{Dari} → {Ke}"`, `source: 'manual'`. Efek saldo nol.
  2. Kalau biaya > 0: `type: expense`, `amount: biaya`, `title: "Biaya admin {Dari} → {Ke}"`, masuk pos sistem **Biaya Admin**.
- Pos sistem Biaya Admin: buat lewat migrasi (`is_system = 1`, tidak punya persentase, tidak bisa dihapus atau diarsipkan, tidak tampil di pilihan pos mode Keluar). Pengeluarannya tetap mengurangi "Aman dibelanjakan".
- Edit atau hapus salah satu baris dalam satu `group_id` = edit atau hapus keduanya.
- Naikkan `_dbVersion` untuk kolom `group_id` dan `is_system`. Data lama tidak berubah.

## 4. Gerak dan umpan balik

- Ganti mode: blok aktif `BrutalSegmented` meluncur, banner Thesy berganti dengan crossfade 160 ms, bagian form yang tidak relevan menutup dengan `AnimatedSize`.
- Nominal kosong saat simpan: kolom nominal bergoyang horizontal 300 ms + `HapticFeedback.heavyImpact()` (sudah ada, pertahankan).
- Simpan berhasil: teks tombol berubah jadi "✓ Tersimpan" 250 ms, sheet tertutup, lalu `FlyingCoinOverlay` jalan di Beranda (hanya mode Keluar).
- Guard `_saving` anti tap ganda tetap ada.

## Kriteria selesai

- Test unit: Pindah Dana Rp 100.000 + biaya Rp 1.000 → saldo berkurang tepat Rp 1.000, `monthlyExpense` bertambah Rp 1.000, `monthlyIncome` tidak berubah, transfer tidak muncul di antrean belum dialokasikan, dan menghapus salah satu baris menghapus keduanya.
- Test unit: chip ulang cepat mengembalikan 3 transaksi yang paling sering, tanpa duplikat judul.
- Widget test: numpad mengetik "1", "5", "000" → tampilan "Rp 15.000"; tekan lama ⌫ mengosongkan; mode Pindah menyembunyikan pilihan pos.
- `flutter analyze` 0 issue, `flutter test` lulus semua.
