# The Little Bookshelf

The original Little Bookshelf website and a native iPhone/iPad app. The website source, original ten illustrated books, covers, PDFs, Nunito font and interactive story questions are preserved from the source site. No WebView, PWA wrapper, remote content dependency or required account is used in the iOS app.

## iPhone and iPad

The SwiftUI app uses the original lavender, purple and yellow palette, fonts, book-cover art, featured shelf and collection names. Reading pages are displayed from bundled images, swipe and button navigation work offline, the last page contains the native interactive quiz, and PDFs open in PDFKit with the iOS share sheet. Supports iOS/iPadOS 16 and later.

The stable bundle identifier is `com.waqaar.littlebookshelf`. Version 1.0.0, build 4. The native bundle is flat: book data lives in a single lossless, indexed offline resource pack; fonts and metadata are top-level resources. This reduces installation transfer complexity without changing any book or the native UI.

### Build on macOS

1. Clone the repository and run `python3 tools/prepare_resources.py`.
2. Open `ios/LittleBookshelf.xcodeproj` in Xcode.
3. For a physical device choose a signing team in Xcode; select a connected iPhone or iPad and build.
4. For an unsigned ARM64 testing IPA run `bash tools/build_ipa.sh`. The resulting IPA is placed in `build/The-Little-Bookshelf-v1.0.0-build-4.ipa`.
5. Sign the unsigned IPA with your own signing tool/Apple account before installing on a device. An unsigned IPA cannot be installed directly on stock iOS.

### GitHub Actions

The **Build iOS IPA** workflow compiles the native app on a macOS runner, creates an unsigned device IPA, verifies its bundle, embedded resources and executable architecture, and uploads it as an artifact. Find the latest successful workflow under **Actions**. Download its artifact ZIP and extract the IPA.

## Website

Run `python3 tools/prepare_resources.py --web-only` followed by `python3 -m http.server 8080 --directory dist`. The source website is untouched and remains separately hosted. This repository is self-contained: all original binary assets are stored losslessly in `bookshelf-assets.zip` and verified against its SHA-256 checksum before extraction. No private hosting credentials or site project metadata are included.

When editing the books, update `dist/catalog.js` and the files extracted in `dist/books`, recreate the asset archive from `dist/books` and `dist/fonts`, and refresh the SHA-256 checksum. Then rerun the resource preparation script. The native catalogue is generated from the same website catalogue.

Original source snapshot: `abe215762797d2aeda2916338c65b55a220aa40b`.
