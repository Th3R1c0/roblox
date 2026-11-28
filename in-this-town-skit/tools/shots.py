"""Stills sheet from explicit cameras: each arg "cx,cy,cz,lx,ly,lz[,fov]".  Or --frames t1 t2 ... to use _G.ITT.v3.frame(t).
    .venv/bin/python shots.py --out sheet.jpg [--full dir] CAM ...
"""
import argparse, sys
from pathlib import Path
from PIL import ImageDraw, Image
sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio
from grab import upright, final

ap = argparse.ArgumentParser()
ap.add_argument("cams", nargs="*")
ap.add_argument("--frames", nargs="*", type=float, default=[])
ap.add_argument("--out", required=True)
ap.add_argument("--full", help="also save full-size 1080x1920 frames here")
ap.add_argument("--h", type=int, default=560)
ap.add_argument("--cols", type=int, default=6)
a = ap.parse_args()
st = Studio()
st.luau('settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21; return 1')
tiles = []
jobs = [("cam", c) for c in a.cams] + [("t", t) for t in a.frames]
for kind, v in jobs:
    if kind == "cam":
        p = [float(x) for x in v.split(",")]
        fov = p[6] if len(p) > 6 else 60
        r = st.luau(f"return _G.ITT.v3.cam(Vector3.new({p[0]},{p[1]},{p[2]}), Vector3.new({p[3]},{p[4]},{p[5]}), {fov})")
        label = v
    else:
        r = st.luau(f"return _G.ITT.v3.frame({v:.4f})")
        label = f"{v:.2f}s"
    st.capture()
    im = upright(st.capture())
    if a.full:
        Path(a.full).mkdir(parents=True, exist_ok=True)
        final(im).save(Path(a.full) / f"{label.replace(',', '_')}.png")
    t = im.resize((round(a.h * 9 / 16), a.h), Image.LANCZOS)
    ImageDraw.Draw(t).text((6, 6), label[:40], fill=(255, 255, 0))
    tiles.append(t)
    print("ok", label, im.size, r[:80], flush=True)
st.close()
tw, th = tiles[0].size
cols = min(a.cols, len(tiles)); rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * tw, rows * th))
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % cols) * tw, (i // cols) * th))
Path(a.out).parent.mkdir(parents=True, exist_ok=True)
sheet.save(a.out, quality=88)
print(a.out)
