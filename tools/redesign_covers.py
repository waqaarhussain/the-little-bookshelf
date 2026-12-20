"""Build colour-led covers for the web reader and its matching printable PDFs."""
import argparse
import hashlib
from io import BytesIO
import json
from itertools import combinations
import math
from pathlib import Path

import fitz
from PIL import Image, ImageOps
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas

root = Path(__file__).resolve().parent.parent
dist = root / "dist"
design_path = root / "tools" / "book-covers.json"
catalog_path = dist / "catalog.js"
catalog_prefix = "window.shelfCatalog = "


def rgb(colour):
    value = HexColor(colour)
    return (value.red, value.green, value.blue)


def linear(colour):
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb(colour)]


def luminance(colour):
    return sum(channel * weight for channel, weight in zip(linear(colour), (0.2126, 0.7152, 0.0722)))


def lab(colour):
    r, g, b = linear(colour)
    xyz = ((.41246*r + .35758*g + .18044*b) / .95047,
           (.21267*r + .71515*g + .07218*b),
           (.01933*r + .11919*g + .95030*b) / 1.08883)
    x, y, z = (c ** (1/3) if c > .008856 else 7.787*c + 16/116 for c in xyz)
    return (116*y-16, 500*(x-y), 200*(y-z))


def validate(catalog, designs):
    ids = {book["id"] for book in catalog["books"]}
    if ids != designs.keys():
        raise ValueError(f"Cover specifications must match the catalogue: {sorted(ids ^ designs.keys())}")
    for book in catalog["books"]:
        key = book["id"]
        design = designs[key]
        if " ".join(design["title"]) != book["title"]:
            raise ValueError(f"{key}: the cover title must match the catalogue title")
        light, dark = sorted((luminance(design["background"]), luminance(design["ink"])), reverse=True)
        if (light + .05) / (dark + .05) < 4.5:
            raise ValueError(f"{key}: choose a more readable title and background combination")
        if not design["direction"].strip():
            raise ValueError(f"{key}: describe its individual art direction")
    for (first, a), (second, b) in combinations(designs.items(), 2):
        if math.dist(lab(a["background"]), lab(b["background"])) < 17:
            raise ValueError(f"{first} and {second}: choose more distinct dominant cover colours")


def get_art(original, replacement):
    if replacement and replacement.is_file():
        with Image.open(replacement) as source:
            return ImageOps.exif_transpose(source).convert("RGB")
    picture, = original[0].get_images()
    with Image.open(BytesIO(original.extract_image(picture[0])["image"])) as source:
        return source.convert("RGB")


def draw_cover(size, design, artwork):
    width, height = size
    output = BytesIO()
    pdf = canvas.Canvas(output, pagesize=size, pageCompression=1)
    pdf.setFillColor(HexColor(design["background"]))
    pdf.rect(0, 0, width, height, fill=1, stroke=0)

    x, y, side = design["art"]
    shape = design["shape"]
    art = ImageOps.fit(artwork, (800, 800), method=Image.Resampling.LANCZOS)
    jpg = BytesIO()
    art.save(jpg, "JPEG", quality=92, optimize=True)
    jpg.seek(0)
    if shape != "full":
        pdf.saveState()
        frame = pdf.beginPath()
        if shape == "circle":
            frame.circle(x + side/2, y + side/2, side/2)
        else:
            frame.roundRect(x, y, side, side, 62 if shape == "arch" else 19)
        pdf.clipPath(frame, stroke=0, fill=0)
    pdf.drawImage(ImageReader(jpg), x, y, side, side)
    if shape != "full":
        pdf.restoreState()

    pdf.setFillColor(HexColor(design["ink"]))
    pdf.setFont("CoverTitle", design["size"])
    for index, line in enumerate(design["title"]):
        y = design["start"] - index * design["step"]
        if pdfmetrics.stringWidth(line, "CoverTitle", design["size"]) > width - 55:
            raise ValueError(f"Title line is too wide: {line}")
        if design["alignment"] == "left":
            pdf.drawString(32, y, line)
        else:
            pdf.drawCentredString(width / 2, y, line)
    pdf.showPage()
    pdf.save()
    return output.getvalue()


def cover_key(image_path, design):
    digest = hashlib.sha256(json.dumps(design, sort_keys=True).encode("utf-8"))
    digest.update((dist / image_path).read_bytes())
    return digest.hexdigest()[:10]


def validate_assets(catalog, designs):
    for book in catalog["books"]:
        image_path, _, query = book["pages"][0]["file"].partition("?")
        key = cover_key(image_path, designs[book["id"]])
        if query != f"v={key}":
            raise ValueError(f"{book['id']}: rebuild the cover from its current design")


def update_cover(book, design, art_dir):
    path = dist / book["pdf"]
    target = path.with_name(f".{path.stem}-cover-update.pdf")
    with fitz.open(path) as original:
        artwork = get_art(original, art_dir / f'{book["id"]}.jpg' if art_dir else None)
        jacket = draw_cover(tuple(original[0].rect)[2:], design, artwork)
        with fitz.open("pdf", jacket) as cover, fitz.open() as result:
            result.insert_pdf(cover)
            result.insert_pdf(original, from_page=1)
            result.set_metadata(original.metadata)
            result.save(target, deflate=True)
    target.replace(path)
    with fitz.open(path) as result:
        pix = result[0].get_pixmap(matrix=fitz.Matrix(1.8, 1.8), alpha=False)
    image_path = book["pages"][0]["file"].split("?", 1)[0]
    image = Image.frombytes("RGB", (pix.width, pix.height), pix.samples)
    image.save(dist / image_path, "WEBP", quality=88, method=5)
    key = cover_key(image_path, design)
    book["pages"][0] = {"file": f"{image_path}?v={key}", "text": book["title"]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--art-dir", type=Path, help="Square JPG cover art named by book ID")
    parser.add_argument("--check", action="store_true", help="Check cover designs without writing assets")
    parser.add_argument("books", nargs="*", help="Book IDs to render. Omit to regenerate every cover.")
    args = parser.parse_args()
    designs = json.loads(design_path.read_text())
    catalog = json.loads(catalog_path.read_text().removeprefix(catalog_prefix).rstrip().removesuffix(";"))
    validate(catalog, designs)
    if args.check:
        validate_assets(catalog, designs)
        return
    ids = set(args.books) if args.books else set(designs)
    if ids - designs.keys():
        parser.error(f"Unknown book IDs: {sorted(ids - designs.keys())}")
    pdfmetrics.registerFont(TTFont("CoverTitle", str(dist / "fonts" / "Nunito_700Bold.ttf")))
    for book in catalog["books"]:
        if book["id"] in ids:
            update_cover(book, designs[book["id"]], args.art_dir)
    catalog_path.write_text(catalog_prefix + json.dumps(catalog, ensure_ascii=False, indent=2) + ";\n")


if __name__ == "__main__":
    main()
