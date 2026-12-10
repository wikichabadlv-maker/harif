"""Shrinks the bundled pictures in place for a small build: fewer colours for
pictures with transparency, smaller and more compressed photographs.
Run on the build machine only; the repository keeps the full pictures."""
import glob, os, sys
from PIL import Image

root = sys.argv[1]
before = after = 0
for path in glob.glob(os.path.join(root, "**", "*.*"), recursive=True):
    kind = path.rsplit(".", 1)[-1].lower()
    if kind not in ("png", "jpg", "jpeg") or "AppIcon" in path:
        continue
    before += os.path.getsize(path)
    image = Image.open(path)
    image.load()
    image.thumbnail((520, 700))
    if kind == "png":
        image.convert("RGBA").quantize(colors=160, method=Image.Quantize.FASTOCTREE).save(path, "PNG", optimize=True)
    else:
        image.convert("RGB").save(path, "JPEG", quality=58, optimize=True)
    after += os.path.getsize(path)
print(f"pictures: {before / 1e6:.1f} MB -> {after / 1e6:.1f} MB")
