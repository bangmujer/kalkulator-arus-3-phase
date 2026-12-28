#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: Flutter SDK belum tersedia di PATH."
  echo "Install Flutter terlebih dahulu, lalu jalankan script ini lagi."
  exit 1
fi

FORCE=0
PLATFORMS_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    --platforms-only) PLATFORMS_ONLY=1 ;;
  esac
done

NEED_ANDROID=0
NEED_IOS=0
[[ ! -d android ]] && NEED_ANDROID=1
[[ ! -d ios ]] && NEED_IOS=1

if [[ "$FORCE" -eq 1 ]]; then
  NEED_ANDROID=1
  NEED_IOS=1
fi

if [[ "$NEED_ANDROID" -eq 1 || "$NEED_IOS" -eq 1 ]]; then
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  echo "[1/5] Membuat shell native dari Flutter SDK yang terpasang..."
  flutter create \
    --platforms=android,ios \
    --org com.mjr \
    --project-name phasecalc \
    "$TMP_DIR/phasecalc_seed"

  if [[ "$NEED_ANDROID" -eq 1 ]]; then
    rm -rf android
    cp -R "$TMP_DIR/phasecalc_seed/android" ./android
    echo "      Android shell dibuat."
  else
    echo "      Android shell sudah ada, tidak ditimpa."
  fi

  if [[ "$NEED_IOS" -eq 1 ]]; then
    rm -rf ios
    cp -R "$TMP_DIR/phasecalc_seed/ios" ./ios
    echo "      iOS shell dibuat."
  else
    echo "      iOS shell sudah ada, tidak ditimpa."
  fi
else
  echo "[1/5] Android + iOS shell sudah ada, tidak ditimpa."
fi

echo "[2/5] Mengatur nama aplikasi native..."
python3 tool/configure_native.py

if [[ "$PLATFORMS_ONLY" -eq 1 ]]; then
  echo "[3/5] Mode --platforms-only: pub get/analyze/test dilewati."
else
  echo "[3/5] Mengambil dependency Flutter..."
  flutter pub get

  echo "[4/5] Menjalankan flutter analyze..."
  flutter analyze

  echo "[5/5] Menjalankan unit test..."
  flutter test
fi

echo
echo "SELESAI. Project native siap."
echo "Android: flutter run -d android / flutter build appbundle"
echo "iOS:     flutter run -d ios / flutter build ipa"
echo
echo "Gunakan './setup_platforms.sh --force' hanya bila ingin membuat ulang shell native."
