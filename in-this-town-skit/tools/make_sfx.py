"""Render the episode's sound-effect cues with earshot (free, MIT; everything it renders is ours to use) and write the
cue list the Remotion edit reads.

    ../sfx/tools/.venv/bin/python make_sfx.py [ep]
Reads episodes/<ep>/sfx_cues.json ({line, offset, name, prompt, vol}) and voice/lines.json.
Writes public/ep01/sfx/<name>.wav and src/ep01-sfx.json ([{at, file, vol}]), and appends the files to sfx/LICENSES.md.
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ep = sys.argv[1] if len(sys.argv) > 1 else "ep01-roblox-club"
EARSHOT = ROOT / "sfx" / "tools" / ".venv" / "bin" / "earshot"


def main():
    if not EARSHOT.exists():
        raise SystemExit("earshot is not installed in sfx/tools/.venv (see README)")
    cues = json.loads((ROOT / "episodes" / ep / "sfx_cues.json").read_text())
    lines = json.loads((ROOT / "episodes" / ep / "voice" / "lines.json").read_text())
    out_dir = ROOT / "public" / "ep01" / "sfx"
    out_dir.mkdir(parents=True, exist_ok=True)
    rendered = {}
    plan = []
    for c in cues:
        if c["prompt"] not in rendered:
            f = out_dir / f"{c['name']}.wav"
            r = subprocess.run([str(EARSHOT), "make", c["prompt"], "-o", str(f)], capture_output=True, text=True)
            print(r.stdout.strip().splitlines()[0] if r.stdout.strip() else r.stderr.strip()[:200])
            made = sorted(out_dir.glob(f"{c['name']}*.wav"))
            if not made:
                print("  no file for", c["name"])
                continue
            if made[0] != f:
                shutil.move(made[0], f)
            rendered[c["prompt"]] = f.name
        at = max(0.0, lines[c["line"] - 1]["start"] + c["offset"])
        plan.append({"at": round(at, 3), "file": rendered[c["prompt"]], "vol": c["vol"]})
    (ROOT / "src" / "ep01-sfx.json").write_text(json.dumps(plan, indent=1))
    lic = ROOT / "sfx" / "LICENSES.md"
    with lic.open("a") as fh:
        fh.write(f"\n## Episode {ep} cues (rendered with earshot v1.0.0, MIT; rendered sounds belong to the renderer, no credit needed)\n\n")
        for p, name in rendered.items():
            fh.write(f"- `public/ep01/sfx/{name}`: \"{p}\"\n")
    print("cues:", len(plan), "files:", len(rendered))


if __name__ == "__main__":
    main()
