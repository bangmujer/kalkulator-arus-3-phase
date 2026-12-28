.PHONY: setup run-android run-ios apk ipa analyze test

setup:
	./setup_platforms.sh

run-android:
	flutter run -d android

run-ios:
	flutter run -d ios

apk:
	./build_android.sh

ipa:
	./build_ios.sh

analyze:
	flutter analyze

test:
	flutter test
