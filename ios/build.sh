#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
dest=$(mktemp -d)
app="$dest/Payload/Brisa.app"
mkdir -p "$app"
xcrun swiftc Brisa.swiftpm/Motion.swift Brisa.swiftpm/Stories.swift ios/Test.swift -o "$dest/test"
"$dest/test"
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
xcrun --sdk iphoneos swiftc -parse-as-library -swift-version 5 -O -sdk "$sdk" -target arm64-apple-ios16.0 -module-name Brisa Brisa.swiftpm/{Brisa,Motion,Stories}.swift -o "$app/Brisa"
cp -R Brisa.swiftpm/Scenes "$app/"
cp ios/Info.plist "$app/"
if test -d ios/assets; then cp -R ios/assets/. "$app/"; fi
plutil -lint "$app/Info.plist"
otool -L "$app/Brisa"
(cd "$dest" && zip -qr Brisa.ipa Payload)
cp "$dest/Brisa.ipa" .
unzip -tq Brisa.ipa
xcrun lipo -verify_arch arm64 "$app/Brisa"
test -x "$app/Brisa"
test -s "$app/AppIcon60x60@3x.png"
test -n "$(plutil -extract NSCameraUsageDescription raw "$app/Info.plist")"
shasum -a 256 Brisa.ipa > Brisa.ipa.sha256
cat Brisa.ipa.sha256
