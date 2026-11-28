# Prompt 06 · Aset Gambar (untuk AI gambar)

File ini untuk AI pembuat gambar (Gemini, ChatGPT, dll.), bukan AI coding. Hasilnya ditaruh di `assets/mascot/` dan `assets/icons/`, lalu didaftarkan di `pubspec.yaml` oleh AI coding.

## Daftar aset yang dibutuhkan

| File | Ukuran | Dipakai di |
|---|---|---|
| `assets/mascot/thesy_map.png` | 512×512 | Kartu insight & empty state Peta |
| `assets/mascot/thesy_nest.png` | 512×512 | Kepala Sarang Thesy, banner mode Pindah |
| `assets/mascot/thesy_fly_coin.png` | 512×512 | Banner mode Keluar |
| `assets/mascot/thesy_happy.png` | 512×512 | Banner mode Masuk |
| `assets/mascot/thesy_empty_chest.png` | 512×512 | Empty state Beranda |
| `assets/icons/icon_coin.png` | 256×256 | Kartu Aman dibelanjakan |
| `assets/icons/icon_settings.png` | 256×256 | Sarang: Pengaturan |
| `assets/icons/icon_backup.png` | 256×256 | Sarang: Backup & Export |
| `assets/icons/icon_autocatat.png` | 256×256 | Sarang: Auto-Catat |
| `assets/icons/icon_fee.png` | 256×256 | Sarang: Pindah Dana |
| `assets/icons/icon_guide.png` | 256×256 | Sarang: Panduan |
| `assets/icons/icon_privacy.png` | 256×256 | Sarang: Tentang & Privasi |

Frame kedip yang sudah ada (`mascot_peek_open/half/closed.png`) **tidak perlu dibuat ulang**.

## Aturan penting untuk semua aset

- **Background transparan** (PNG dengan alpha). Kalau AI-nya tidak bisa transparan, minta latar putih polos `#FFFFFF`, lalu hapus latarnya dengan alat remove background.
- **Jangan ada bayangan.** Bayangan keras dibuat oleh kode (`ThesySprite`), jadi gambar yang sudah berbayangan akan punya bayangan dobel.
- Selalu lampirkan `mascot_guard.png` dan `mascot_peek_open.png` sebagai referensi supaya wajah Thesy konsisten.
- Simpan dengan nama file persis seperti di tabel.

## Blok gaya maskot (tempel di awal setiap prompt Thesy)

```
Flat 2D vector mascot illustration, playful minimalist, thick rounded organic
shapes, clean edges, no texture, no gradients, no shadows, no 3D.
Character: Thesy, a small round charcoal-black bird (#1C1D1A) exactly like
the attached reference images: big cream eyes (#FBF8F1) with dark pupils and
a small highlight, a tuft of two feathers on top of the head, short
orange-gold beak (#F5B82E), soft olive wings (#8FA85E).
Every object has a uniform 2.5% thick charcoal (#1C1D1A) outline, and the
bird itself has a thin cream (#FBF8F1) sticker gap around its silhouette so
it never merges with dark objects.
Allowed colors only: #1C1D1A, #FBF8F1, #8FA85E, #EDF2E1, #F5B82E, #D97706.
Transparent background, character centered with 8% empty margin,
512x512 px, no text, no letters, no numbers.
```

## Prompt per maskot (tambahkan setelah blok gaya)

**thesy_map.png**
```
Thesy holding an unfolded paper map with both wings, looking at it curiously
with its head slightly tilted. The map is light olive (#EDF2E1) with a few
simple charcoal dashed paths and one small gold coin marker (#F5B82E).
```

**thesy_nest.png**
```
Thesy sitting comfortably inside a small round nest made of simple curved
olive (#8FA85E) twig strokes, a closed treasure chest (charcoal body, gold
rim and lock) tucked beside the nest. Thesy has relaxed happy eyes.
```

**thesy_fly_coin.png**
```
Thesy flying to the upper right with both olive wings raised, carrying one
gold coin (#F5B82E with a #D97706 inner ring) in its beak. Two short curved
charcoal motion lines behind it. Slightly surprised wide eyes.
```

**thesy_happy.png**
```
Thesy standing, both wings raised in celebration, eyes closed as upward
curved smiling arcs, beak open in a smile. Three small four-point olive
sparkles around its head.
```

**thesy_empty_chest.png**
```
Thesy leaning over the edge of an open, completely empty treasure chest
(charcoal body, gold rim and gold lock), peeking inside with a curious head
tilt. One small charcoal question mark floating above the chest.
```

## Blok gaya ikon (tempel di awal setiap prompt ikon)

```
Single flat icon, chunky duotone style: uniform thick charcoal (#1C1D1A)
outline (6% of icon width) with rounded caps, fills only in light olive
(#EDF2E1), olive (#8FA85E) or gold (#F5B82E). Simple geometric shape that is
recognizable at 24x24 px, maximum 3 shapes. Centered with 12% margin,
transparent background, 256x256 px. No shadow, no gradient, no text,
no letters, no numbers.
```

## Prompt per ikon (tambahkan setelah blok gaya)

| File | Tambahan prompt |
|---|---|
| `icon_coin.png` | `A single round coin, gold fill, a darker gold (#D97706) inner ring, one small cream highlight arc at the top-left.` |
| `icon_settings.png` | `A rounded gear with 6 soft teeth, light olive fill, small gold circle in the center.` |
| `icon_backup.png` | `A small treasure chest with an upward curved arrow above it, chest in light olive, arrow in gold.` |
| `icon_autocatat.png` | `A notification bell with a small gold coin overlapping its bottom right corner, bell in light olive.` |
| `icon_fee.png` | `Two coins side by side with a curved arrow from the left coin to the right coin, coins gold, arrow charcoal.` |
| `icon_guide.png` | `An open book with a small four-point sparkle above it, pages in light olive, sparkle in gold.` |
| `icon_privacy.png` | `A rounded shield with a small closed padlock in the middle, shield in light olive, padlock in gold.` |

## Cek sebelum dipakai

1. Buka semua ikon berdampingan di ukuran 48×48 px. Tebal garis harus terlihat sama di semua ikon. Kalau ada yang jauh lebih tipis atau tebal, generate ulang ikon itu.
2. Tempel setiap gambar Thesy di atas latar cream dan latar charcoal. Siluet Thesy harus tetap jelas di keduanya (garis tepi cream bekerja).
3. Pastikan tidak ada huruf atau angka yang muncul di gambar. Model gambar sering menambahkan teks acak.
