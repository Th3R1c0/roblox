"""Render every frame of ep01 v3 from Studio with the rolled portrait camera (run in the background; Studio must stay visible).
    .venv/bin/python render_v3.py [--start N] [--end N]
Frames: episodes/ep01-v3/frames/%05d.jpg at native capture size (974x1731, upright 9:16). Existing frames are skipped (resumes).
"""
import argparse, json, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio, StudioError
from grab import upright

ROOT = Path(__file__).resolve().parent.parent
EP = ROOT / "episodes" / "ep01-v3"
ap = argparse.ArgumentParser(); ap.add_argument("--fps", type=int, default=30); ap.add_argument("--start", type=int, default=0); ap.add_argument("--end", type=int)
a = ap.parse_args()
lines = json.loads((EP / "voice" / "lines.json").read_text())
n = a.end or int((lines[-1]["end"] + 0.8) * a.fps)
out = EP / "frames"; out.mkdir(parents=True, exist_ok=True)
st = Studio()
st.luau('settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level21; return "q"')
t0 = time.time(); done = 0; first = True
try:
    for i in range(a.start, n):
        f = out / f"{i:05d}.jpg"
        if f.exists():
            continue
        t = i / a.fps
        for attempt in range(5):
            try:
                st.luau(f"return _G.ITT.v3.frame({t:.4f})")
                if first:
                    st.capture(); first = False
                img = st.capture()
                break
            except StudioError as e:
                print(f"frame {i} attempt {attempt}: {e}", flush=True); time.sleep(1.0)
        else:
            raise SystemExit(f"frame {i} failed 5 times")
        upright(img).save(f, quality=95, subsampling=0)
        done += 1
        if done % 50 == 0:
            el = time.time() - t0
            print(f"{i + 1}/{n} frames, {el / done:.2f} s/frame, eta {(n - i - 1) * el / done / 60:.1f} min", flush=True)
finally:
    try: st.luau("_G.ITT.restoreCamera(); return 1")
    except Exception: pass
    st.close()
print("render done:", n, "frames in", out, flush=True)
