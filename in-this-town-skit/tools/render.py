"""Render every frame of the episode from Roblox Studio (run in the background; Studio must stay visible).

    .venv/bin/python render.py [--fps 30] [--start 0] [--end <frames>]
Frames go to episodes/<ep>/frames/%05d.jpg (9:16 crop of the viewport). Existing frames are skipped, so it resumes.
"""
import argparse
import io
import json
import sys
import time
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio, StudioError  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ep", default="ep01-roblox-club")
    ap.add_argument("--fps", type=int, default=30)
    ap.add_argument("--start", type=int, default=0)
    ap.add_argument("--end", type=int)
    a = ap.parse_args()
    lines = json.loads((ROOT / "episodes" / a.ep / "voice" / "lines.json").read_text())
    dur = lines[-1]["end"] + 0.8
    n = a.end or int(dur * a.fps)
    out = ROOT / "episodes" / a.ep / "frames"
    out.mkdir(parents=True, exist_ok=True)
    st = Studio()
    st.luau('settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21; return "q"')
    t0 = time.time()
    done = 0
    try:
        first = True
        for i in range(a.start, n):
            f = out / f"{i:05d}.jpg"
            if f.exists():
                continue
            t = i / a.fps
            for attempt in range(5):
                try:
                    camstr = st.luau(f"return _G.ITT.ep.frame({t:.4f})")
                    cam = [float(v) for v in camstr.split(",")]
                    if first:  # warm-up capture: a swapped texture can show one capture late
                        st.capture(cam[:3], cam[3:])
                        first = False
                    img = st.capture(cam[:3], cam[3:])
                    break
                except (StudioError, ValueError) as e:
                    print(f"frame {i} attempt {attempt}: {e}", flush=True)
                    time.sleep(1.0)
            else:
                raise SystemExit(f"frame {i} failed 5 times")
            im = Image.open(io.BytesIO(img)).convert("RGB")
            w, h = im.size
            cw = int(h * 9 / 16)
            x0 = (w - cw) // 2
            im.crop((x0, 0, x0 + cw, h)).save(f, quality=92)
            done += 1
            if done % 50 == 0:
                el = time.time() - t0
                print(f"{i + 1}/{n} frames, {el / done:.2f} s/frame, eta {(n - i - 1) * el / done / 60:.1f} min", flush=True)
    finally:
        try:
            st.luau("_G.ITT.restoreCamera(); return 1")
        except Exception:
            pass
        st.close()
    print("render done:", n, "frames in", out, flush=True)


if __name__ == "__main__":
    main()
