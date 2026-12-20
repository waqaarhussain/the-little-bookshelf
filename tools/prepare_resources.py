#!/usr/bin/env python3
"""Restore the original website and generate the native offline catalogue."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct
import zipfile

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / "dist"
NATIVE = ROOT / "ios" / "Resources"
ARCHIVE = ROOT / "bookshelf-assets.zip"

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--web-only", action="store_true")
    args = parser.parse_args()
    expected = (ROOT / "bookshelf-assets.sha256").read_text().split()[0]
    assert hashlib.sha256(ARCHIVE.read_bytes()).hexdigest() == expected, "Asset archive hash mismatch"
    with zipfile.ZipFile(ARCHIVE) as z:
        for name in z.namelist():
            path = Path(name)
            assert not path.is_absolute() and ".." not in path.parts
            assert path.parts[0] in ("books", "fonts")
        assert z.testzip() is None, "Corrupt asset"
        z.extractall(WEB)
    raw = (WEB / "catalog.js").read_text(encoding="utf-8")
    catalog = json.loads(raw[raw.index("{"):raw.rindex("}")+1])
    collections = {c["id"] for c in catalog["collections"]}
    ids = set()
    pages = 0
    for book in catalog["books"]:
        assert book["id"] not in ids
        ids.add(book["id"])
        assert book["collection"] in collections
        assert (WEB / book["pdf"]).is_file(), book["pdf"]
        assert (WEB / book["pdf"]).read_bytes().startswith(b"%PDF-")
        assert len(book["pages"]) > 1
        for page in book["pages"]:
            file = WEB / page["file"].split("?")[0]
            assert file.is_file(), file
            assert file.read_bytes()[:4] == b"RIFF", file
            pages += 1
        if "quiz" in book:
            for question, options, correct in book["quiz"]["questions"]:
                assert question and options and 0 <= correct < len(options)
    if not args.web_only:
        # Generate one flat resource pack; avoid transferring hundreds of
        # nested individual book files through the sideload install service.
        if NATIVE.exists():
            shutil.rmtree(NATIVE)
        NATIVE.mkdir(parents=True)
        payload = bytearray()
        index = {}
        def add(name, content):
            index[name] = {"offset": len(payload), "length": len(content)}
            payload.extend(content)
        add("catalog.json", json.dumps(catalog, ensure_ascii=False, indent=2).encode("utf-8"))
        for book_file in sorted((WEB / "books").rglob("*")):
            if book_file.is_file():
                add(book_file.relative_to(WEB).as_posix(), book_file.read_bytes())
        header = json.dumps(index, sort_keys=True, separators=(",", ":")).encode("utf-8")
        (NATIVE / "Bookshelf.pack").write_bytes(b"TLBPACK1" + struct.pack(">Q", len(header)) + header + payload)
        for file in (WEB / "fonts").iterdir():
            if file.is_file():
                shutil.copyfile(file, NATIVE / file.name)
    print(f"Validated {len(ids)} books, {pages} pages, PDFs and quiz data.")

if __name__ == "__main__":
    main()
