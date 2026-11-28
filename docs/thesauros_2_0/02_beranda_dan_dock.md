# Prompt 02 · Beranda Baru + Dock

Prasyarat: Prompt 01 sudah selesai (komponen `lib/widgets/brutal/` tersedia). Tempel aturan umum dari `00_README.md`, lalu prompt di bawah ini.

---

## Tugas

Redesain `lib/screens/dashboard_screen.dart` dan dock navigasi di `lib/screens/home_shell.dart` ke gaya Warm Brutal. **Logika provider tidak berubah**, kecuali perbaikan bug di bagian 5.

## 1. Dock navigasi baru

Ganti pill 3 tab + tombol bulat terpisah dengan satu dock:

```
[ Beranda ]  [ Peta ]  ( + )  [ Alokasi ]  [ Riwayat ]
```

- Dock: `BrutalBox` pill penuh, isi `paper`, tinggi 64 dp, margin 16 dp dari tepi, bayangan `(3, 3)`.
- Tab: ikon 22 dp + label `caption`. Tab aktif berupa blok `ink` dengan ikon dan teks cream yang meluncur antar-tab (AnimatedPositioned 240 ms). Tab "Peta" adalah layar baru dari Prompt 03. Untuk sementara arahkan ke placeholder "Segera".
- Tombol `+` di tengah: lingkaran 56 dp, isi `olive`, border 2 dp, bayangan `(3, 3)`, sedikit menonjol 8 dp ke atas dari dock. Tap membuka sheet catat (Prompt 04). Tekan lama tetap membuka pilihan cepat Keluar/Masuk/Pindah.
- `IndexedStack` sekarang 4 layar. Pertahankan `FlyingCoinOverlay` dan perbarui titik asalnya ke posisi `+` yang baru.

## 2. Struktur Beranda (urutan dari atas)

**AppBar**
- Kiri: emblem 34 dp di dalam `BrutalBox` kecil (radius 10) + teks "Thesauros" gaya `title`.
- Kanan: `MonthPill` versi brutal (isi `paper`, border 2 dp, tanpa bayangan).

**a. Kartu Hero Saldo**
- `BrutalBox` isi `ink`, radius 24, **bayangan `gold` offset (4, 4)**.
- Isi: label "Saldo saat ini" (`caption`, cream 70%), angka saldo `display` warna cream lewat `AnimatedRupiah`, lalu baris Pemasukan (angka `gold`) | Pengeluaran (angka cream).
- Badge mood di kanan atas memakai `BrutalSticker` (Aman = olive, Menipis = gold, Jebol/Minus = terracotta).
- Thesy mengintip di tepi atas kanan memakai `BlinkingPeekMascot` yang dibungkus `ThesySprite` (bayangan ink). Semua perilaku yang ada (kedip, bubble nasehat, kesal/marah, geser kiri ke Sarang) tetap.
- Swipe kiri/kanan di badan kartu tetap untuk ganti periode.

**b. Kartu "Aman dibelanjakan hari ini"**
- `BrutalBox` isi `goldTint`. Angka besar per hari, baris kecil "Sisa belanja Rp X · N hari lagi · Tabungan aman".
- Di kanan: ikon koin 40 dp (aset `icon_coin.png`, lihat Prompt 06).

**c. Antrean "Belum dialokasikan"** (hanya muncul kalau ada)
- `BrutalBox` isi `terracottaTint` ringan dengan `BrutalSticker` "PERLU DIATUR".
- Satu transaksi teratas + chip pos 1-tap (`BrutalChip`) + tombol "Pindah ke akunku" untuk transaksi Auto-Catat yang terdeteksi sebagai kemungkinan transfer.

**d. Mini Peta** (pintu masuk ke fitur unggulan)
- `SectionHeader` "Ke mana uangmu pergi" + aksi "Buka Peta →".
- Isi: treemap mini tinggi 120 dp dengan maksimal 4 blok (pos terbesar), memakai widget `SpendingTreemap` dari Prompt 03 dalam mode `compact`. Sebelum Prompt 03 selesai, tampilkan 4 `BrutalProgressBar` per pos seperti sekarang.
- Tap di mana saja membuka tab Peta.

**e. Transaksi terbaru**
- `SectionHeader` "Transaksi terbaru" + "Semua →".
- Satu `BrutalBox` berisi maksimal 4 baris. Setiap baris: ikon pos dalam kotak 36 dp (radius 10, border 1,5 dp, isi tint warna pos), judul `bodyStrong`, subjudul `caption` (pos · tanggal), nominal kanan (pengeluaran ink, pemasukan `oliveDark` dengan tanda +). Pemisah garis 1,5 dp ink 15%.
- Transaksi Auto-Catat diberi titik kecil gold di samping judul.

**f. Kartu rekap periode lalu** tetap ada (kalau aktif), diubah ke `BrutalBox` isi `oliveTint`.

**Empty state** (belum ada transaksi dan saldo 0): satu `BrutalBox` dengan `thesy_empty_chest.png` 120 dp, judul "Petimu masih kosong", satu `BrutalButton.primary` "Catat pemasukan pertama".

Padding bawah konten = tinggi dock + 32 dp, supaya baris terakhir tidak tertutup dock.

## 3. Detail gerak

- Kartu-kartu muncul sekali saat Beranda pertama tampil per sesi: fade + geser naik 12 dp, bertahap 40 ms per kartu, total maksimal 400 ms. Tidak diulang saat pindah tab.
- Angka memakai `AnimatedRupiah`. Bar memakai animasi lebar dari `BrutalProgressBar`.

## 4. Aksesibilitas

- Kartu hero: `Semantics(label: 'Saldo saat ini Rp …, pemasukan …, pengeluaran …')`.
- Mode sembunyikan nominal: semua angka di Beranda diganti `Rp ••••••`, termasuk Mini Peta (blok treemap tetap tampil tanpa angka).

## 5. Perbaikan bug yang ikut dikerjakan

Di `FinanceProvider._recomputePeriodCache()`, transaksi `source == 'adjustment'` (Koreksi Saldo) dan `type == TransactionType.transfer` saat ini ikut dihitung sebagai pemasukan/pengeluaran. Tambahkan tepat setelah `periodTx.add(t);`:

```dart
if (t.source == 'adjustment' || t.type == TransactionType.transfer) continue;
```

Lalu kecualikan `source == 'adjustment'` dari `uncategorizedPeriodExpenses` dan `findPossibleDuplicate`. Di Kotlin, tambahkan `AND source <> 'adjustment'` pada query rekap di `MonthlyRecapScheduler` dan query periode di `ThesaurosWidgetStore.readState`.

Test baru (harus lulus):
```dart
test('Koreksi saldo hanya mengubah saldo, bukan statistik periode', () async {
  final provider = await createTestProvider(fixedNow: DateTime(2026, 11, 20, 14, 30));
  await provider.recordOpeningBalance(500000);
  await provider.adjustBalanceTo(625000);
  await provider.adjustBalanceTo(550000);
  expect(provider.totalBalance, 550000);
  expect(provider.monthlyIncome, 0);
  expect(provider.monthlyExpense, 0);
  expect(provider.uncategorizedPeriodExpenses, isEmpty);
});
```

## Kriteria selesai

- Beranda dan dock memakai komponen brutal, tidak ada warna atau bayangan hardcode.
- Widget test: dock menampilkan 4 tab + tombol tengah, tap "Peta" mengganti index, kartu hero tetap menampilkan saldo, dan mode sembunyikan nominal menyembunyikan semua angka.
- Test bug Koreksi Saldo di atas lulus.
- `flutter analyze` 0 issue, `flutter test` lulus semua.
