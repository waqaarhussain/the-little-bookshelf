#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tools/prepare_resources.py
xcodebuild -project ios/LittleBookshelf.xcodeproj -scheme LittleBookshelf -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build
APP=build/DerivedData/Build/Products/Release-iphoneos/BookshelfNative.app
test -x "$APP/BookshelfNative"
test -f "$APP/Bookshelf.pack"
test -f "$APP/Assets.car"
file "$APP/BookshelfNative" | grep -E 'Mach-O.*arm64'
rm -rf build/Payload
mkdir -p build/Payload
ditto "$APP" build/Payload/BookshelfNative.app
rm -f build/The-Little-Bookshelf-v1.0.0-build-4.ipa
(cd build && zip -q -r The-Little-Bookshelf-v1.0.0-build-4.ipa Payload)
python3 tools/verify_ipa.py build/The-Little-Bookshelf-v1.0.0-build-4.ipa
