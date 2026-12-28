# Migration Notes

## v1.7.0

- Redesign tampilan "Field Instrument" (lihat CHANGELOG.md). Rumus, struktur
  data riwayat, dan bundle id tidak berubah — riwayat lama tetap terbaca.
- Source dipindah ke repo GitHub `bangmujer/kalkulator-arus-3-phase`.
  Folder `android/`/`ios/` tidak disimpan di repo; CI membuatnya lewat
  `setup_platforms.sh --platforms-only` lalu `tool/generate_icons.py`.

## v1.6.1 iOS hotfix

- Memperbaiki bottom navigation dock yang dapat meregang setinggi layar pada
  iPhone/iOS karena nested `LayoutBuilder`.
- Bottom dock memiliki tinggi eksplisit 74 px dan lebar responsif maks 440 px.

## React/Vite to Flutter 1.6

- UI, kalkulasi, storage, history, dan grafik dipindahkan ke Dart/Flutter.
- Satu folder `lib/` menjadi source utama Android + iOS/iPadOS.
- Breakpoint: `<600` compact + bottom nav, `600–899` medium,
  `>=900` expanded + navigation rail + dua kolom.
