#!/usr/bin/env python3
import hashlib
import json
import plistlib
import struct
import sys
from pathlib import Path
import zipfile

ipa = Path(sys.argv[1])
root = Path(__file__).resolve().parents[1]
prefix = "Payload/BookshelfNative.app/"
with zipfile.ZipFile(ipa) as z, zipfile.ZipFile(root / "bookshelf-assets.zip") as source:
    assert z.testzip() is None
    assert all("/" not in n[len(prefix):].rstrip("/") for n in z.namelist() if n.startswith(prefix)), "Expected flat app bundle"
    plist = plistlib.loads(z.read(prefix + "Info.plist"))
    assert plist["CFBundleIdentifier"] == "com.waqaar.littlebookshelf"
    assert plist["CFBundlePackageType"] == "APPL"
    assert plist["CFBundleShortVersionString"] == "1.0.0"
    assert plist["CFBundleVersion"] == "4"
    assert "UIApplicationSceneManifest" in plist
    assert plist["CFBundleExecutable"] == "BookshelfNative"
    binary = z.read(prefix + plist["CFBundleExecutable"])
    assert binary[:4] == bytes.fromhex("cffaedfe"), "Expected 64-bit Mach-O"
    assert int.from_bytes(binary[4:8], "little") == 0x100000c, "Expected ARM64 device code"
    pack = z.read(prefix + "Bookshelf.pack")
    assert pack[:8] == b"TLBPACK1"
    length = struct.unpack_from(">Q", pack, 8)[0]
    start = 16 + length
    index = json.loads(pack[16:start])
    def get(name):
        entry = index[name.split("?")[0]]
        offset, count = entry["offset"], entry["length"]
        assert 0 <= offset <= len(pack) - start
        assert 0 <= count <= len(pack) - start - offset
        return pack[start + offset:start + offset + count]
    catalog = json.loads(get("catalog.json"))
    pages = 0
    for book in catalog["books"]:
        assert get(book["pdf"]).startswith(b"%PDF-")
        for page in book["pages"]:
            assert get(page["file"]).startswith(b"RIFF")
            pages += 1
    exact = 0
    for item in source.infolist():
        if item.is_dir():
            continue
        expected = source.read(item)
        actual = get(item.filename) if item.filename.startswith("books/") else z.read(prefix + Path(item.filename).name)
        assert actual == expected, item.filename
        exact += 1
    for font in plist["UIAppFonts"]:
        assert z.read(prefix + font)
    assert z.read(prefix + "Assets.car")
    print(f"Validated ARM64 IPA: {len(catalog['books'])} books, {pages} pages, {exact} byte-identical original assets, {len(z.namelist())} archive entries; SHA-256 {hashlib.sha256(ipa.read_bytes()).hexdigest()}")
