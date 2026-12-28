<div align="center">

# ⚡ Kalkulator Arus 3 Phase

**Kalkulator unbalance arus tiga fasa (R · S · T) untuk teknisi lapangan — 100% offline.**

[![Build IPA & APK](https://github.com/bangmujer/kalkulator-arus-3-phase/actions/workflows/build.yml/badge.svg)](https://github.com/bangmujer/kalkulator-arus-3-phase/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/bangmujer/kalkulator-arus-3-phase?label=release)](https://github.com/bangmujer/kalkulator-arus-3-phase/releases/latest)

Satu codebase Flutter untuk **Android** dan **iPhone/iPad**. Bukan WebView — UI dirender native oleh Flutter, seluruh kalkulasi dan riwayat tersimpan lokal di perangkat.

</div>

## 📥 Download

| Platform | File | Cara install |
|---|---|---|
| iPhone / iPad | [IPA (unsigned)](https://github.com/bangmujer/kalkulator-arus-3-phase/releases/latest) | TrollStore / Feather / ESign / AltStore |
| Android | [APK release](https://github.com/bangmujer/kalkulator-arus-3-phase/releases/latest) | Install langsung (izinkan sumber tidak dikenal) |

## ✨ Fitur

- **Input fasa R/S/T** dengan warna fasa (merah / kuning / hitam), satuan ampere, hasil terhitung otomatis saat angka diubah.
- **Status unbalance** aman (< 5%), waspada (5–10%), kritis (> 10%) dengan persen besar dan **gauge ambang** 0–15%+.
- **Bar per fasa** — perbandingan arus R/S/T plus deviasi ±% terhadap rata-rata.
- **Dua rumus**: Sederhana `(Max − Min) / Total` dan standar **NEMA** `Max Deviasi / Rata-rata`, lengkap dengan substitusi angka.
- **Metrik cepat**: rata-rata, selisih, estimasi arus netral, total.
- **Grafik vektor 120°** dengan resultan netral (estimasi teoretis).
- **Preset skenario lapangan**: sistem seimbang, batas peringatan, kondisi kritis.
- **Riwayat offline** — simpan per panel/trafo, muat ulang, salin hasil ke clipboard untuk laporan.
- **Panduan** ketidakseimbangan arus dan cara mengatasinya.
- Light/Dark mode tersimpan, layout adaptif HP + tablet (navigation rail & dua kolom di layar lebar), portrait + landscape.

## 🧮 Rumus

```text
Sederhana : unbalance = (Max − Min) / (R + S + T)
NEMA      : unbalance = deviasi terbesar dari rata-rata / rata-rata
Netral*   : √(R² + S² + T² − RS − ST − TR)   (*estimasi teoretis)
```

## 🛠️ Build sendiri

Butuh Flutter SDK (stable, Dart ≥ 3.9). Folder `android/` dan `ios/` tidak disimpan di repo — dibuat dari template Flutter yang terpasang supaya selalu cocok dengan versi SDK:

```bash
bash setup_platforms.sh        # buat shell Android+iOS, atur nama app, analyze + test
flutter run -d android      # atau: flutter run -d ios
bash build_android.sh          # APK release
bash build_ios.sh              # IPA unsigned (perlu macOS + Xcode)
```

Application ID / Bundle ID: `com.mjr.phasecalc` · Nama tampil: **Kalkulator Arus 3 Phase**

CI GitHub Actions (`.github/workflows/build.yml`) membangun APK + IPA unsigned setiap push ke `main`, lalu menerbitkannya ke release versi dan `latest`.

## 📁 Struktur

```text
lib/
├── main.dart
├── models/calculation.dart
├── services/   calculator_service · storage_service
├── views/      home_screen · history_view · guide_view
└── widgets/    glass_card · phase_vector_graph
tool/           configure_native.py · generate_icons.py
test/           calculator_service_test.dart
```

---

<div align="center">

Dibuat oleh **MJR** ⚡

</div>
