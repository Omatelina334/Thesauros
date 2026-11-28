# Prompt 05 · Sarang Thesy (menu)

Prasyarat: Prompt 01 dan 02 selesai. File yang sudah ada: `lib/widgets/thesy_nest_sheet.dart`. Tempel aturan umum dari `00_README.md`, lalu prompt di bawah ini.

---

## Tugas

Redesain Sarang Thesy ke gaya Warm Brutal. Cara membukanya **tidak berubah**: geser Thesy ke kiri, tekan lama Thesy, chevron `‹` di samping Thesy, atau aksi aksesibilitas "Buka Sarang Thesy".

## 1. Bentuk panel

- Panel dari kanan, lebar 88% layar, tinggi penuh, isi `cream`, border kiri 2 dp ink, sudut kiri radius 28, bayangan `(-4, 4)` ink.
- Latar di belakangnya: `ink` 45%.
- Masuk: `SlideTransition` dari kanan 280 ms `easeOut`. Thesy di Beranda ikut bergeser 24 dp ke kiri lalu kembali, seolah "mendorong" panelnya. Keluar: swipe kanan, tap latar, atau tombol back.

## 2. Isi (dari atas)

**a. Kepala sarang**
- `thesy_nest.png` 96 dp lewat `ThesySprite`, duduk di atas garis bawah kartu.
- Sapaan sesuai jam + nama panggilan: "Selamat pagi, {nickname}" (05–10), "siang" (10–15), "sore" (15–18), "malam" (18–05). Tanpa nama panggilan: "Halo, penjaga peti".
- Satu baris ringkas: "Periode ini: {n} catatan · Tabungan {Rp} aman di peti".

**b. Dua toggle cepat** (berdampingan, masing-masing `BrutalBox` 64 dp)
- 👁 **Sembunyikan nominal** (on/off)
- 🌙 **Tema** (Terang / Gelap / Sistem, tap untuk berganti)

**c. Grid menu 2 kolom** (`BrutalBox` 104 dp, ikon 40 dp di atas, label `bodyStrong`, deskripsi `caption` satu baris)

| Ikon (aset) | Label | Deskripsi | Tujuan |
|---|---|---|---|
| `icon_settings.png` | Pengaturan | Periode, modal, bahasa | `SettingsScreen` |
| `icon_backup.png` | Backup & Export | Simpan dan pindahkan data | Layar backup (placeholder kalau belum ada) |
| `icon_autocatat.png` | Auto-Catat | Baca notifikasi bank | Pengaturan Auto-Catat yang sudah ada |
| `icon_fee.png` | Pindah Dana | Top up & biaya admin | Sheet catat mode Pindah (Prompt 04) |
| `icon_guide.png` | Panduan | Putar ulang tur | `GuideController.start(beranda, replay: true)` |
| `icon_privacy.png` | Tentang & Privasi | Versi, lisensi, data | Halaman Tentang |

Saat menu dipilih: panel menutup dulu, baru layar tujuan dibuka. Untuk Panduan: tutup panel → pindah ke tab Beranda → tunggu satu frame → mulai tur.

**d. Kaki sarang**
- `BrutalSticker` olive "100% OFFLINE" + teks kecil "Tanpa izin internet. Datamu hanya ada di HP ini."
- Versi app `caption` `inkSoft`.

## 3. Detail

- Item grid masuk bertahap 30 ms per item (fade + naik 8 dp), total ≤ 250 ms, hanya saat panel dibuka.
- Setiap kali Sarang dibuka, tambah `nestOpenCount` (sudah ada). Setelah 3 kali, chevron petunjuk di Beranda disembunyikan permanen.
- Semua item punya `Semantics(button: true, label: '{label}. {deskripsi}')`.
- Mode gelap: panel memakai `paper` gelap, border cream.

## Kriteria selesai

- Widget test: panel terbuka lewat tekan lama Thesy dan lewat aksi semantics; 6 item grid tampil; tap Panduan menutup panel, pindah ke tab Beranda, lalu memulai tur; toggle sembunyikan nominal langsung memengaruhi Beranda.
- `flutter analyze` 0 issue, `flutter test` lulus semua.
