#!/usr/bin/env python3
"""Set the native display name / bundle id after `flutter create` seeds
the android/ and ios/ shells. Safe to run repeatedly."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP_NAME = "Kalkulator Arus 3 Phase"
BUNDLE_ID = "com.mjr.phasecalc"


def patch(path: pathlib.Path, fn) -> None:
    if not path.exists():
        print(f"skip (missing): {path.relative_to(ROOT)}")
        return
    text = path.read_text()
    new = fn(text)
    if new != text:
        path.write_text(new)
        print(f"patched: {path.relative_to(ROOT)}")
    else:
        print(f"ok: {path.relative_to(ROOT)}")


def android_manifest(text: str) -> str:
    return re.sub(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', text)


def info_plist(text: str) -> str:
    if "<key>CFBundleDisplayName</key>" in text:
        text = re.sub(
            r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)",
            rf"\g<1>{APP_NAME}\g<2>",
            text,
        )
    else:
        text = text.replace(
            "<key>CFBundleName</key>",
            f"<key>CFBundleDisplayName</key>\n\t<string>{APP_NAME}</string>\n\t<key>CFBundleName</key>",
            1,
        )
    return text


def pbxproj(text: str) -> str:
    # Main app target only; RunnerTests keeps its .RunnerTests suffix.
    return re.sub(
        r"PRODUCT_BUNDLE_IDENTIFIER = com\.mjr\.phasecalc;",
        f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};",
        text,
    )


def main() -> int:
    patch(ROOT / "android/app/src/main/AndroidManifest.xml", android_manifest)
    patch(ROOT / "ios/Runner/Info.plist", info_plist)
    patch(ROOT / "ios/Runner.xcodeproj/project.pbxproj", pbxproj)
    return 0


if __name__ == "__main__":
    sys.exit(main())
