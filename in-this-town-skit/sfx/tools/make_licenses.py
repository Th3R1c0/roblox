"""Regenerate ../LICENSES.md from ../licenses.json (run after synth_sfx.py or commons_sfx.py fetch)."""
import json
from pathlib import Path

root = Path(__file__).resolve().parent.parent
data = json.loads((root / "licenses.json").read_text())
lines = [
    "# Sound effects: sources and licences",
    "",
    "Every file in this folder is listed here. Synthesised files are this project's own work, released under CC0 1.0",
    "(no attribution needed, free for commercial use). Files fetched from Wikimedia Commons are accepted only if",
    "their Commons licence is CC0 or public domain; the source page is linked for proof.",
    "",
    "| File | What it sounds like | Typical use in a skit | Source | Licence |",
    "|---|---|---|---|---|",
]
for name in sorted(data):
    d = data[name]
    src = d["source"] if not d["source"].startswith("http") else f"[{d.get('title', 'source')}]({d['source']}) by {d.get('author', '?')}"
    lines.append(f"| `{name}` | {d.get('description', '')} | {d.get('use', '')} | {src} | {d['license']} |")
lines += [
    "",
    "Not included on purpose: copyrighted meme sounds (for example the 'vine boom', 'bruh', the Windows XP error, or TV",
    "show stings). Use the original-sound equivalents above, or the platform's licensed sound library inside TikTok or YouTube.",
]
(root / "LICENSES.md").write_text("\n".join(lines) + "\n")
print("wrote LICENSES.md with", len(data), "files")
