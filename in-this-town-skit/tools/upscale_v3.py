"""Native 974x1731 frames -> 1080x1920 (Lanczos + light unsharp mask) for the edit. Skips frames already done.
    python upscale_v3.py
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from PIL import Image, ImageFilter
ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "episodes" / "ep01-v3" / "frames"
DST = ROOT / "public" / "ep01v3" / "frames"

def one(name):
    out = DST / name
    if out.exists():
        return 0
    im = Image.open(SRC / name).convert("RGB").resize((1080, 1920), Image.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=1.2, percent=45, threshold=2))
    im.save(out, quality=95, subsampling=0)
    return 1

if __name__ == "__main__":
    DST.mkdir(parents=True, exist_ok=True)
    names = sorted(p.name for p in SRC.glob("*.jpg"))
    with ProcessPoolExecutor(6) as ex:
        n = sum(ex.map(one, names, chunksize=16))
    print("upscaled", n, "of", len(names))
