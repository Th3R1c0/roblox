"""Pose the episode at a list of times, capture each from that frame's camera, and lay them out on one 9:16 sheet.

    .venv/bin/python stills.py 0.5 3.4 5.5 ...   [--out sheet.jpg]   (or --lines 1-17 to take the middle of each script line)
"""
import argparse
import io
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


def crop916(im):
    w, h = im.size
    cw = int(h * 9 / 16)
    x0 = (w - cw) // 2
    return im.crop((x0, 0, x0 + cw, h))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("times", nargs="*", type=float)
    ap.add_argument("--lines")
    ap.add_argument("--ep", default="ep01-roblox-club")
    ap.add_argument("--out", default=str(ROOT / "episodes" / "ep01-roblox-club" / "stills" / "sheet.jpg"))
    ap.add_argument("--cols", type=int, default=8)
    ap.add_argument("--h", type=int, default=420)
    a = ap.parse_args()
    times = list(a.times)
    labels = [f"{t:.1f}s" for t in times]
    if a.lines:
        lines = json.loads((ROOT / "episodes" / a.ep / "voice" / "lines.json").read_text())
        lo, hi = (int(x) for x in a.lines.split("-"))
        for i in range(lo, hi + 1):
            l = lines[i - 1]
            times.append((l["start"] + l["end"]) / 2)
            labels.append(f"L{i} {times[-1]:.1f}s")
    st = Studio()
    st.luau('settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21; return "q"')
    tiles = []
    for idx, t in enumerate(times):
        for attempt in range(2):  # warm-up: a swapped texture can show one capture late
            camstr = st.luau(f"return _G.ITT.ep.frame({t:.4f})")
            try:
                cx, cy, cz, lx, ly, lz = (float(v) for v in camstr.split(","))
            except ValueError:
                raise SystemExit(f"frame({t}) failed: {camstr}")
            img = st.capture((cx, cy, cz), (lx, ly, lz))
        im = crop916(Image.open(io.BytesIO(img)).convert("RGB"))
        im = im.resize((int(a.h * 9 / 16), a.h))
        ImageDraw.Draw(im).text((6, 6), labels[idx], fill=(255, 255, 0))
        tiles.append(im)
        print("captured", labels[idx], flush=True)
    st.luau("_G.ITT.restoreCamera(); return 1")
    st.close()
    tw, th = tiles[0].size
    cols = min(a.cols, len(tiles))
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * tw, rows * th), (0, 0, 0))
    for i, im in enumerate(tiles):
        sheet.paste(im, ((i % cols) * tw, (i // cols) * th))
    out = Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, quality=88)
    print("sheet:", out)


if __name__ == "__main__":
    main()
