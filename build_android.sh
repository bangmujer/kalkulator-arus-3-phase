#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
bash setup_platforms.sh --platforms-only
python3 tool/generate_icons.py
flutter pub get
flutter build apk --release
echo "APK: build/app/outputs/flutter-apk/app-release.apk"
