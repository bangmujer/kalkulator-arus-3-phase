.PHONY: setup run-android run-ios apk ipa analyze test

setup:
	bash setup_platforms.sh

run-android:
	flutter run -d android

run-ios:
	flutter run -d ios

apk:
	bash build_android.sh

ipa:
	bash build_ios.sh

analyze:
	flutter analyze

test:
	flutter test
