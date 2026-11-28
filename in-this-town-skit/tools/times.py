"""Write roblox/luau/<ep>_times.lua from the episode's voice/lines.json: ITT.ep.L[i] = {start, end} per script line."""
import json
import sys
from pathlib import Path

ep = sys.argv[1] if len(sys.argv) > 1 else "ep01-roblox-club"
root = Path(__file__).resolve().parent.parent
lines = json.loads((root / "episodes" / ep / "voice" / "lines.json").read_text())
out = ["local EP = _G.ITT.ep", "EP.L = {"]
for i, l in enumerate(lines, 1):
    out.append(f"\t{{{l['start']:.3f}, {l['end']:.3f}}}, -- {i} {l['text'][:50]}")
out.append("}")
out.append(f"EP.DUR = {lines[-1]['end'] + 0.8:.3f}")
out.append('return "times loaded"')
(root / "roblox" / "luau" / "ep01_times.lua").write_text("\n".join(out) + "\n")
print("ok", len(lines), "lines")
