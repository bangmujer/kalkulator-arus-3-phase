#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
bash setup_platforms.sh --platforms-only
python3 tool/generate_icons.py
flutter pub get
flutter build ios --release --no-codesign
rm -rf build/ipa && mkdir -p build/ipa/Payload
cp -R build/ios/iphoneos/Runner.app build/ipa/Payload/
(cd build/ipa && zip -qr Kalkulator-Arus-3-Phase.ipa Payload)
echo "IPA (unsigned): build/ipa/Kalkulator-Arus-3-Phase.ipa"
