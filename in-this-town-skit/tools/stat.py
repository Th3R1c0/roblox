"""Append one step record to episodes/<ep>/stats.jsonl.
    python stat.py '{"step": "...", ...}'          (start/end as ISO local time; duration_s computed if both given)
"""
import json, sys
from datetime import datetime
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
rec = json.loads(sys.argv[1])
ep = rec.pop("ep", "ep01-v3")
if "start" in rec and "end" in rec and "duration_s" not in rec:
    rec["duration_s"] = round((datetime.fromisoformat(rec["end"]) - datetime.fromisoformat(rec["start"])).total_seconds(), 1)
rec.setdefault("logged_at", datetime.now().isoformat(timespec="seconds"))
with (ROOT / "episodes" / ep / "stats.jsonl").open("a") as f:
    f.write(json.dumps(rec, ensure_ascii=False) + "\n")
print("logged", rec.get("step"))
