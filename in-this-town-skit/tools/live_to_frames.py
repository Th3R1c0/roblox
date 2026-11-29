"""Turn live-recorded segments (1/SLOW speed, black sync mark before and after the motion) into upright 1080x1920 frames
at 30 fps of story time.
    python live_to_frames.py --live ../episodes/ep01-v4/live --segments 0:6.9,... --out ../public/ep01v4/frames --end 40.5
"""
import argparse, json, subprocess, tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter


def marks(f):
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-vf", "scale=64:32,format=gray", "-f", "rawvideo", "-"], capture_output=True).stdout
    m = np.frombuffer(out, dtype=np.uint8).reshape(-1, 32, 64).mean(axis=(1, 2))
    first = int(np.argmax(m > 12))
    after = np.where(m[first:] < 6)[0]
    last = first + int(after[0]) if len(after) else len(m)
    return first, last


def convert(args):
    src, dst = args
    im = Image.open(src).convert("RGB").rotate(90, expand=True)
    w, h = im.size
    ch = round(w * 16 / 9)
    if ch <= h:
        y0 = (h - ch) // 2
        im = im.crop((0, y0, w, y0 + ch))
    else:
        cw = round(h * 9 / 16); x0 = (w - cw) // 2
        im = im.crop((x0, 0, x0 + cw, h))
    im = im.resize((1080, 1920), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=1.4, percent=55, threshold=2))
    im.save(dst, quality=95, subsampling=0)
    return 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--live", required=True); ap.add_argument("--segments", required=True); ap.add_argument("--out", required=True)
    ap.add_argument("--end", type=float, required=True); ap.add_argument("--fps", type=int, default=30)
    a = ap.parse_args()
    live, out = Path(a.live), Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    segs = [tuple(float(x) for x in s.split(":")) for s in a.segments.split(",")]
    jobs, info = [], {}
    tmp = Path(tempfile.mkdtemp(dir=str(live)))
    for i, (t0, t1) in enumerate(segs):
        f = live / f"seg{i:02d}_raw.mp4"
        first, last = marks(f)
        n = last - first
        d = tmp / f"s{i}"; d.mkdir()
        subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-vf", "setpts=N/(15*TB)", "-q:v", "1", "-fps_mode", "passthrough", str(d / "%05d.jpg")], check=True)
        nfiles = len(list(d.glob("*.jpg")))
        last = min(last, nfiles); n = last - first
        info[i] = {"first": first, "last": last, "moving_frames": n, "story_s": t1 - t0, "effective_fps": round(n / (t1 - t0), 1)}
        j0 = int(round(t0 * a.fps)); j1 = int(round(min(t1, a.end) * a.fps))
        for j in range(j0, j1):
            k = first + int(round((j / a.fps - t0) / (t1 - t0) * (n - 1)))
            jobs.append((str(d / f"{k + 1:05d}.jpg"), str(out / f"{j:05d}.jpg")))
    with ProcessPoolExecutor(6) as ex:
        done = sum(ex.map(convert, jobs, chunksize=8))
    (live / "frames_info.json").write_text(json.dumps(info, indent=1))
    print("frames", done, json.dumps(info))


if __name__ == "__main__":
    main()
