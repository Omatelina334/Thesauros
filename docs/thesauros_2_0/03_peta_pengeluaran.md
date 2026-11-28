# Prompt 03 · Peta Pengeluaran (fitur unggulan 2.0)

Prasyarat: Prompt 01 dan 02 sudah selesai. Tempel aturan umum dari `00_README.md`, lalu prompt di bawah ini. Kerjakan dalam **dua sesi**: Bagian A (data + test) dulu, baru Bagian B (UI).

---

## Konsep

Daftar transaksi menjawab "apa saja yang aku beli". Peta Pengeluaran menjawab tiga pertanyaan yang lebih berguna:

1. **Ke mana uangku pergi?** Pembagian pengeluaran per pos, digambar sebagai treemap (luas blok = besar pengeluaran).
2. **Sesuai rencana atau tidak?** Jatah setiap pos dibandingkan dengan yang benar-benar terpakai.
3. **Kapan dan di mana kebocorannya?** Hari-hari paling boros dan tempat belanja yang paling sering muncul.

Satu layar, empat bagian, semuanya bisa ditap untuk menggali lebih dalam (drill-down).

---

## Bagian A · Layanan data (sesi 1)

Buat `lib/services/spending_map_service.dart` berisi **fungsi murni** (tanpa Flutter, tanpa database) supaya mudah dites. Input: daftar `TransactionItem` periode terpilih, daftar `AllocationBucket` efektif periode itu, `effectiveCapital`, dan transaksi periode sebelumnya.

### A1. Transaksi yang dihitung
Hanya `type == expense`. Kecualikan `isOpening`, `source == 'adjustment'`, dan `type == transfer`. Pengeluaran tanpa pos masuk grup **"Tanpa Pos"**. Pengeluaran di pos sistem Biaya Admin (kalau sudah ada) masuk grup **"Biaya Admin"**.

### A2. Normalisasi tempat belanja (`merchantKey`)
Judul transaksi dipakai sebagai nama tempat belanja. Satukan variasi penulisan:
```dart
String merchantKey(String title) {
  var s = title.toLowerCase().trim();
  s = s.replaceAll(RegExp(r'\d{3,}'), '');                 // nomor transaksi/rekening
  s = s.replaceAll(RegExp(r'\b(pembayaran|bayar|qris|di|ke|via|ke merchant)\b'), ' ');
  s = s.replaceAll(RegExp(r'[^a-z0-9& ]'), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}
```
Nama yang ditampilkan untuk satu `merchantKey` = penulisan asli yang paling sering muncul. Judul kosong atau hasil normalisasinya kurang dari 2 huruf masuk "Lainnya".

### A3. Model keluaran
```dart
class SpendingMap {
  final double total;                        // total pengeluaran periode
  final List<BucketSpend> buckets;           // urut dari terbesar
  final List<DaySpend> days;                 // satu entri per tanggal di periode
  final List<MerchantSpend> topMerchants;    // maksimal 8, urut nominal
  final List<HabitInsight> habits;           // merchant yang muncul >= 3x
  final SpendingInsight? headline;           // 1 kalimat untuk Thesy
}

class BucketSpend {
  final int? bucketId;                       // null = Tanpa Pos
  final String name;
  final int colorValue;
  final double spent, allocated;             // allocated 0 untuk Tanpa Pos / Biaya Admin
  final double previousSpent;                // periode lalu, untuk delta
  final List<MerchantSpend> merchants;       // drill-down
  double get usage => allocated <= 0 ? 0 : spent / allocated;
}
class DaySpend { final DateTime date; final double spent; final int count; }
class MerchantSpend { final String key, label; final double spent; final int count; final int? dominantBucketId; }
class HabitInsight { final String label; final int count; final double spent; final double halfSaving; }
```

### A4. Headline Thesy (aturan berurutan, ambil yang pertama cocok)
1. Ada pos `usage >= 1.0` → "Pos {nama} sudah lewat jatah {x}%."
2. Ada pos yang naik ≥ 30% dibanding periode lalu (dan periode lalu > 0) → "{nama} naik {x}% dari periode lalu."
3. Ada kebiasaan dengan `count >= 5` → "{label} sudah {count}x periode ini, total {Rp}."
4. Hari terboros > 3× rata-rata harian → "{tanggal} jadi hari paling boros: {Rp}."
5. Selain itu → "Pengeluaranmu periode ini masih sesuai rencana."

Semua kalimat disimpan di `lib/content/thesy_lines.dart` supaya mudah diedit dan diterjemahkan.

### A5. Algoritma treemap
Buat `lib/utils/squarify.dart`: implementasi **squarified treemap** (Bruls, Huizing, van Wijk) yang menerima daftar nilai positif dan sebuah `Rect`, lalu mengembalikan daftar `Rect` dengan urutan yang sama. Aturan tambahan:
- Blok dengan porsi < 4% total digabung ke satu blok "Lainnya" supaya tidak ada kotak yang terlalu kecil untuk ditap.
- Beri jarak 6 dp antar-blok (kurangi tiap rect 3 dp di setiap sisi).

### A6. Test (wajib, `test/spending_map_test.dart`)
- Adjustment, transfer, dan Saldo Awal tidak ikut dihitung.
- `merchantKey('Pembayaran QRIS di Kopi Kenangan 123456')` == `merchantKey('KOPI KENANGAN')`.
- Kebiasaan muncul hanya kalau `count >= 3`, dan `halfSaving == spent / 2`.
- Headline mengikuti urutan prioritas A4 (satu test per aturan).
- `squarify`: jumlah luas rect = luas area (toleransi 1%), tidak ada rect yang saling tumpang tindih, dan rasio sisi rata-rata < 3 untuk data acak 8 nilai.
- Periode dengan siklus gajian (tanggal mulai 25) mengambil transaksi 25 Nov s.d. 24 Des dengan benar.

Hasil dihitung ulang di `FinanceProvider` hanya saat transaksi atau periode berubah (cache), bukan di setiap `build`.

---

## Bagian B · Layar Peta (sesi 2)

File: `lib/screens/spending_map_screen.dart`, sambungkan ke tab "Peta" di dock.

### B1. Header
- Judul "Peta Pengeluaran" (`title`) + `MonthPill`.
- Kartu insight: `BrutalBox` isi `goldTint`, Thesy kecil (`thesy_map.png`, 56 dp, lewat `ThesySprite`) di kiri, `headline` di kanan. Toggle kecil `BrutalSegmented`: **Periode ini | vs Lalu**. Mode "vs Lalu" menambahkan chip delta (▲ terracotta / ▼ oliveDark) di setiap blok dan baris.

### B2. Bagian 1 · "Ke mana uangmu pergi"
- Widget `SpendingTreemap` (dipakai juga di Beranda mode `compact`). Tinggi 280 dp di layar Peta.
- Setiap blok: `BrutalBox` radius 14, isi tint warna pos (warna pos dicampur 20% dengan `paper`), border 2 dp. Isi blok (sembunyikan teks yang tidak muat): nama pos `bodyStrong`, nominal `amount`, persen dari total `caption`.
- Pos dengan `usage >= 1.0` diberi border `terracotta` dan `BrutalSticker` "JEBOL". Pos tabungan diberi sticker "TABUNG" olive.
- Animasi masuk: blok tumbuh dari pusat masing-masing (scale 0.92 → 1 + fade, bertahap 30 ms per blok).
- Tap blok → buka **Detail Pos** (B6). Tekan lama → tooltip angka lengkap.

### B3. Bagian 2 · "Rencana vs kenyataan"
- Satu `BrutalBox`, satu baris per pos (kecuali Tanpa Pos dan Biaya Admin), urut dari selisih terbesar.
- Setiap baris: nama pos dan "Rp terpakai / Rp jatah" di atas, lalu satu bar ganda: kotak outline ink selebar jatah, diisi warna sesuai `BrutalProgressBar` selebar pemakaian. Bagian yang melebihi jatah menonjol keluar dari outline dengan pola garis miring terracotta.
- Di bawah daftar: baris ringkas "Tanpa Pos Rp X · Biaya Admin Rp Y" dengan tombol "Atur →" yang membuka antrean belum dialokasikan.

### B4. Bagian 3 · "Peta waktu"
- Grid kalender periode (7 kolom, mengikuti siklus gajian), setiap sel kotak 36 dp radius 8.
- Warna sel berdasarkan kuantil pengeluaran harian periode itu: 0 = `paper`, lalu 4 tingkat dari `oliveTint` sampai `olive`, dan hari di atas 3× rata-rata = `gold` dengan border 2 dp.
- Hari ini diberi border tebal ink. Tap sel → bottom sheet daftar transaksi hari itu.
- Di bawah grid: legenda 5 kotak kecil "Sedikit → Banyak".

### B5. Bagian 4 · "Tempat & kebiasaan"
- Daftar `topMerchants` (maksimal 8): label, jumlah kali, total, dan chip pos dominan.
- Kebiasaan (`habits`) ditampilkan sebagai kartu kecil `BrutalBox` isi `oliveTint` yang bisa digeser horizontal: "Kopi Kenangan · 12x · Rp 240.000", baris kecil "Kurangi separuh → hemat Rp 120.000".
- Tap merchant → daftar transaksinya.

### B6. Layar Detail Pos
- Header warna pos, nama pos, `BrutalProgressBar` besar dengan teks "Rp terpakai dari Rp jatah".
- Treemap merchant di dalam pos itu (pakai `SpendingTreemap` yang sama).
- Bar chart kecil 4 periode terakhir (periode ini + 3 sebelumnya), batang brutal (border 2 dp, tanpa sumbu yang ramai, label nominal di atas batang).
- Daftar transaksi pos itu.

### B7. Empty state & mode khusus
- Belum ada pengeluaran: `thesy_map.png` 140 dp + "Petanya masih kosong. Catat pengeluaran pertamamu, nanti aku gambarkan ke mana uangmu pergi." + `BrutalButton.primary` "Catat pengeluaran".
- Mode sembunyikan nominal: semua angka jadi `••••`, tapi ukuran blok treemap dan warna heatmap tetap tampil, karena polanya tetap berguna tanpa angka.
- Mode gelap: tint blok dicampur dengan `paper` versi gelap.

### B8. Performa (target Samsung M22)
- Treemap dan kalender dibungkus `RepaintBoundary`.
- Hitung layout treemap di `LayoutBuilder` sekali per ukuran, simpan hasilnya selama data tidak berubah.
- Scroll di Peta harus tetap halus 60 fps dengan 2.000 transaksi dummy dalam satu periode. Buat skrip seed khusus debug untuk mengujinya.

## Kriteria selesai

- Semua test Bagian A lulus.
- Widget test: layar Peta menampilkan 4 bagian dengan data contoh; tap blok membuka Detail Pos; empty state muncul saat tidak ada pengeluaran; mode sembunyikan nominal tidak menampilkan angka.
- Mini Peta di Beranda sekarang memakai `SpendingTreemap(compact: true)`.
- `flutter analyze` 0 issue, `flutter test` lulus semua.
