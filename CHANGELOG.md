# Changelog

## v1.7.0 — Redesign "Field Instrument"

- Header baru: logo petir gradien amber, judul + status offline, tombol tema & info.
- Urutan halaman Hitung diubah: input dulu, hasil langsung di bawahnya, preset skenario pindah ke bawah (tidak lagi mendorong input).
- Kartu input: judul + petunjuk clamp meter, tombol kosongkan pindah ke kartu, label panel lebih besar.
- Field fasa R/S/T jadi kotak berwarna fasa (merah/kuning/hitam) dengan angka 24pt + satuan "A" — lebih terbaca di lapangan.
- Pemilih rumus dua baris: nama rumus + formulanya.
- Tombol simpan: "SIMPAN KE RIWAYAT" + keterangan hasil terhitung otomatis.
- Kartu hasil: persen unbalance besar (36pt), gauge ambang 0–15%+ (hijau <5%, kuning 5–10%, merah >10%) dengan penanda posisi.
- Bar per fasa R/S/T dengan nilai ampere dan deviasi ±% dari rata-rata.
- Metrik cepat 4 kotak: rata-rata, selisih, estimasi netral, total (netral kini tampil juga di halaman Hitung).
- Preset: titik status + persen unbalance + deskripsi skenario.
- Navigasi bawah/rail: tab aktif pil amber penuh.
- Label fasa diseragamkan R/S/T di riwayat, salinan clipboard, dan grafik vektor; warna fasa T lebih terang di mode gelap.
- Ikon aplikasi baru (petir + bar R/S/T di atas navy) digenerate `tool/generate_icons.py` (Python stdlib saja) saat build.
- Repo GitHub + CI: build APK & IPA unsigned, publish release versi + `latest`.

## v1.6.1

- Hotfix bottom navigation dock yang meregang setinggi layar di iPhone/iOS.

## v1.6.0

- Layout adaptif HP/tablet: bottom navigation, navigation rail, dua kolom kalkulator di layar lebar.
- Grafik vektor responsif, riwayat & panduan grid 2 kolom di tablet.
