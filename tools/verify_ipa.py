#!/usr/bin/env python3
import hashlib
import json
import plistlib
import sys
from pathlib import Path
import zipfile

ipa = Path(sys.argv[1])
prefix = "Payload/LittleBookshelf.app/"
with zipfile.ZipFile(ipa) as z:
    assert z.testzip() is None
    plist = plistlib.loads(z.read(prefix + "Info.plist"))
    assert plist["CFBundleIdentifier"] == "com.waqaar.littlebookshelf"
    assert plist["CFBundlePackageType"] == "APPL"
    assert plist["CFBundleShortVersionString"] == "1.0.0"
    assert plist["CFBundleVersion"] == "2"
    assert "UIApplicationSceneManifest" in plist
    binary = z.read(prefix + plist["CFBundleExecutable"])
    assert binary[:4] == bytes.fromhex("cffaedfe"), "Expected 64-bit Mach-O"
    assert int.from_bytes(binary[4:8], "little") == 0x100000c, "Expected ARM64 device code"
    catalog = json.loads(z.read(prefix + "Resources/catalog.json"))
    pages = 0
    for book in catalog["books"]:
        assert z.read(prefix + "Resources/" + book["pdf"]).startswith(b"%PDF-")
        for page in book["pages"]:
            path = page["file"].split("?")[0]
            assert z.read(prefix + "Resources/" + path).startswith(b"RIFF")
            pages += 1
    for font in plist["UIAppFonts"]:
        assert z.read(prefix + font)
    assert z.read(prefix + "Assets.car")
    print(f"Validated ARM64 IPA: {len(catalog['books'])} books, {pages} pages; SHA-256 {hashlib.sha256(ipa.read_bytes()).hexdigest()}")
