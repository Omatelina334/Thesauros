# Prompt 01 · Design System "Warm Brutal"

Tempel aturan umum dari `00_README.md`, lalu prompt di bawah ini.

---

## Tugas

Buat design system baru Thesauros 2.0 bernama **Warm Brutal** dan pasang ke `ThemeData`. Tugas ini hanya membuat token dan komponen dasar plus halaman katalog untuk mengeceknya. Layar-layar app belum diubah di tugas ini.

## 1. Token warna (`lib/theme/app_colors.dart`)

Palet tetap sama dengan 1.x, ditambah dua tint baru. Tidak boleh ada warna lain.

| Token | Hex | Pemakaian |
|---|---|---|
| `cream` | `#FBF8F1` | Latar semua layar |
| `paper` | `#FFFDF8` | Isi kartu standar, input, sheet |
| `ink` | `#1C1D1A` | Border, teks utama, bayangan keras, kartu hero |
| `inkSoft` | `#4A4A44` | Teks sekunder (kontras ≥ 7:1 di atas cream) |
| `olive` | `#8FA85E` | Aksi utama, tab aktif, bar progres aman |
| `oliveDark` | `#4A5D28` | Teks di atas `oliveTint`, angka pemasukan |
| `oliveTint` | `#EDF2E1` | Isi kartu "aman", chip terpilih |
| `gold` | `#F5B82E` | Koin, paruh Thesy, bayangan kartu hero, sorotan |
| `goldDeep` | `#D97706` | Cincin koin, ikon peringatan ringan |
| `goldTint` | `#FCF1D6` | **Baru.** Isi kartu sorotan (Aman dibelanjakan, insight Thesy) |
| `terracotta` | `#A84A3B` | Pos jebol, saldo minus, hapus |
| `terracottaTint` | `#F6E3DF` | **Baru.** Isi kartu peringatan |

Mode gelap: `cream → #22231F`, `paper → #2C2D28`, **border dan teks memakai `#FBF8F1`**. Bayangan keras tidak boleh memakai `ink` di mode gelap karena nyaris tidak terlihat di atas latar gelap (kontras 1,07:1); pakai `oliveDark #4A5D28` sebagai warna bayangan. Olive, emas, dan terracotta tetap. Sediakan `AppColors.of(context)` yang memilih set sesuai tema, termasuk `shadow`.

## 2. Font (wajib offline)

- Judul dan angka besar: **Bricolage Grotesque** (ExtraBold 800, Bold 700)
- Teks isi: **Plus Jakarta Sans** (Regular 400, SemiBold 600, Bold 700). Font ini dibuat oleh studio Indonesia (Tokotype), cocok untuk identitas app lokal.

Keduanya berlisensi SIL Open Font License. Unduh file TTF statisnya, taruh di `assets/fonts/`, daftarkan di `pubspec.yaml` sebagai family `Bricolage` dan `Jakarta`. **Jangan pakai package `google_fonts` dalam mode unduh runtime.** Sertakan file `OFL.txt` di `assets/fonts/` dan tampilkan lisensinya lewat `LicenseRegistry.addLicense` supaya muncul di `showLicensePage`.

Skala teks (`lib/theme/app_type.dart`):

| Gaya | Font | Ukuran / tebal | Pemakaian |
|---|---|---|---|
| `display` | Bricolage | 34 / 800, letterSpacing −0.8 | Saldo hero |
| `title` | Bricolage | 22 / 800, −0.4 | Judul layar |
| `section` | Bricolage | 17 / 700 | Judul bagian |
| `body` | Jakarta | 14 / 500 | Teks isi |
| `bodyStrong` | Jakarta | 14 / 700 | Nama transaksi, label tombol |
| `caption` | Jakarta | 12 / 600 | Subjudul, tanggal |
| `amount` | Bricolage | sesuai konteks, **tabularFigures** | Semua angka Rupiah |

## 3. Token bentuk (`lib/theme/app_shape.dart`)

- Border: **2 dp** `ink` di semua kartu, tombol, chip, input. Chip kecil boleh 1,5 dp.
- Bayangan keras: `BoxShadow(color: colors.shadow, offset: Offset(3, 3), blurRadius: 0)` (`ink` di mode terang, `oliveDark` di mode gelap). Kartu besar (hero, sheet) memakai offset `(4, 4)`. **Tidak ada bayangan blur di mana pun.**
- Pengecualian khas Thesauros: **kartu hero saldo memakai bayangan `gold`**, bukan ink. Ini satu-satunya tempat bayangan berwarna, jadi tetap terasa istimewa.
- Radius: kartu 20, tombol 16, input 14, chip dan dock 999.
- Spasi: kelipatan 4 (4, 8, 12, 16, 20, 24, 32).

## 4. Komponen dasar (`lib/widgets/brutal/`)

### `BrutalBox`
Wadah dasar semua komponen.
```dart
class BrutalBox extends StatelessWidget {
  const BrutalBox({
    super.key,
    required this.child,
    this.fill,
    this.shadowColor,
    this.shadowOffset = const Offset(3, 3),
    this.radius = 20,
    this.padding = const EdgeInsets.all(16),
    this.pressed = false,
  });
  // Saat pressed: geser child sejauh shadowOffset dan bayangan jadi 0,
  // sehingga terlihat "tertekan masuk". Durasi 90 ms, curve AppMotion.easeOut.
}
```

### `BrutalButton`
Menggantikan `PressableScale` untuk tombol. Efek tekan bukan lagi skala 0.97, melainkan **bergeser 3 dp ke kanan-bawah dan bayangan hilang** (bereaksi di `onPointerDown`, kembali di `onPointerUp/Cancel`), plus `HapticFeedback.selectionClick()`. Varian: `primary` (isi olive, teks ink), `dark` (isi ink, teks cream), `ghost` (isi paper), `danger` (isi terracottaTint, teks terracotta). Tinggi 52 dp.

### `BrutalChip`
Pill 36 dp, border 1,5 dp. Terpilih: isi `oliveTint`, border `ink`, bayangan `(2, 2)`. Tidak terpilih: isi `paper`, tanpa bayangan. Bisa membawa ikon di kiri.

### `BrutalSegmented`
Toggle 2–3 pilihan dalam satu pill. Pilihan aktif berupa blok `ink` berteks cream yang **meluncur** (AnimatedAlign 200 ms) ke posisi baru.

### `BrutalSticker`
Label kecil miring −4° (contoh: "JEBOL", "BARU", "AMAN"), isi gold/terracotta/olive, border 1,5 dp, teks `caption` kapital. Dipakai hemat, maksimal satu per kartu.

### `BrutalProgressBar`
Tinggi 12 dp, border 1,5 dp, track `paper`. Isi `olive` di bawah 80%, `gold` 80–99%, `terracotta` ≥ 100%. Animasi lebar 400 ms saat nilai berubah.

### `SectionHeader`
Judul `section` di kiri, aksi teks `bodyStrong` + panah di kanan, dengan area tap 48 dp.

### `ThesySprite`
Wrapper semua gambar Thesy. Karena PNG Thesy tidak punya bayangan, buat bayangan keras dengan **menggambar ulang PNG yang sama di belakangnya**, diwarnai `ink` lewat `ColorFiltered(colorFilter: ColorFilter.mode(ink, BlendMode.srcIn))` dan digeser `(3, 3)`. Hasilnya siluet Thesy punya bayangan yang seragam dengan komponen lain. Parameter: `asset`, `size`, `withShadow` (default true).

## 5. Motion

Perbarui `AppMotion`: `press 90 ms`, `quick 160 ms`, `base 240 ms`, `slow 400 ms`, curve tetap `easeOut (0.23, 1, 0.32, 1)`. Semua durasi lewat `context.motion(...)` supaya mati saat pengguna menonaktifkan animasi.

## 6. Halaman katalog (dev only)

Buat `lib/dev/design_catalog_screen.dart` yang menampilkan semua token dan komponen di atas, dalam mode terang dan gelap, plus satu contoh kartu transaksi. Buka lewat tekan lama 5 detik pada teks versi di halaman Tentang, hanya di build debug (`kDebugMode`).

## Kriteria selesai

- `ThemeData` memakai token baru. Layar lama tetap jalan walau belum diredesain.
- Font terbaca tanpa internet: uji dengan mode pesawat di HP.
- Test baru: golden test atau widget test untuk `BrutalButton` (offset berubah saat ditekan), `BrutalProgressBar` (warna sesuai ambang 80% dan 100%), dan `AppColors.of` (mode gelap memakai border cream dan bayangan `oliveDark`).
- Kontras teks sudah dicek: `inkSoft` di atas cream 8,4:1, `oliveDark` di atas `oliveTint` 6,4:1, `terracotta` di atas `terracottaTint` 4,6:1. Jangan menurunkan warna teks di bawah angka itu.
- `flutter analyze` 0 issue, `flutter test` lulus semua.
