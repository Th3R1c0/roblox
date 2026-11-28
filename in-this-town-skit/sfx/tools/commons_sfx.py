"""Find and fetch public-domain / CC0 sound files from Wikimedia Commons, with licence metadata.

search:  python3 commons_sfx.py search "door slam" [--limit 15]
fetch:   python3 commons_sfx.py fetch "File:Some sound.ogg" out_name [--start 0.2 --dur 1.5]

Only files whose Commons licence is CC0 or public domain are listed and fetched. Every fetch is recorded
in ../licenses.json (source page, author, licence), from which LICENSES.md is generated.
"""
import json
import subprocess
import sys
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://commons.wikimedia.org/w/api.php"
UA = "in-this-town-sfx-collector/1.0 (local research script)"
ROOT = Path(__file__).resolve().parent.parent
OK_LICENSES = ("cc0", "public domain", "pd")


def api(params):
    params = {**params, "format": "json"}
    req = urllib.request.Request(API + "?" + urllib.parse.urlencode(params), headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def strip_html(s):
    import re
    return re.sub(r"<[^>]+>", "", s or "").strip()


def info(titles):
    d = api({
        "action": "query",
        "titles": "|".join(titles),
        "prop": "imageinfo",
        "iiprop": "url|extmetadata|size|mime",
    })
    out = []
    for p in d.get("query", {}).get("pages", {}).values():
        ii = (p.get("imageinfo") or [{}])[0]
        md = ii.get("extmetadata", {})
        lic = strip_html(md.get("LicenseShortName", {}).get("value", ""))
        out.append({
            "title": p.get("title"),
            "url": ii.get("url"),
            "page": ii.get("descriptionurl"),
            "mime": ii.get("mime"),
            "duration": ii.get("duration"),
            "license": lic,
            "author": strip_html(md.get("Artist", {}).get("value", ""))[:120],
            "desc": strip_html(md.get("ImageDescription", {}).get("value", ""))[:160],
        })
    return out


def is_free(lic):
    l = lic.lower()
    return any(k in l for k in OK_LICENSES) and "by" not in l.replace("public domain", "")


def search(q, limit=15):
    d = api({"action": "query", "list": "search", "srsearch": f"{q} filetype:audio", "srnamespace": 6, "srlimit": 40})
    titles = [x["title"] for x in d["query"]["search"]]
    rows = []
    for i in range(0, len(titles), 20):
        rows += info(titles[i:i + 20])
    rows = [r for r in rows if is_free(r["license"])]
    for r in rows[:limit]:
        print(json.dumps(r, ensure_ascii=False))


def fetch(title, name, start=None, dur=None):
    r = info([title])[0]
    if not is_free(r["license"]):
        sys.exit(f"refusing: licence is {r['license']!r}")
    raw = ROOT / "_src" / ("commons_" + Path(urllib.parse.unquote(r["url"])).name.replace(" ", "_"))
    raw.parent.mkdir(exist_ok=True)
    req = urllib.request.Request(r["url"], headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=120) as resp:
        raw.write_bytes(resp.read())
    out = ROOT / f"{name}.wav"
    cmd = ["ffmpeg", "-y", "-loglevel", "error"]
    if start is not None:
        cmd += ["-ss", str(start)]
    cmd += ["-i", str(raw)]
    if dur is not None:
        cmd += ["-t", str(dur)]
    cmd += ["-af", "afade=t=in:d=0.005,areverse,afade=t=in:d=0.03,areverse,loudnorm=I=-16:TP=-1.5", "-ar", "48000", "-ac", "2", str(out)]
    subprocess.run(cmd, check=True)
    lj = ROOT / "licenses.json"
    data = json.loads(lj.read_text()) if lj.exists() else {}
    data[out.name] = {"source": r["page"], "title": r["title"], "author": r["author"], "license": r["license"],
                      "trim": {"start": start, "dur": dur}}
    lj.write_text(json.dumps(data, indent=1, ensure_ascii=False))
    print(f"saved {out.name}  ({r['license']}, {r['author']})")


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("search"); s.add_argument("q"); s.add_argument("--limit", type=int, default=15)
    f = sp.add_parser("fetch"); f.add_argument("title"); f.add_argument("name")
    f.add_argument("--start", type=float); f.add_argument("--dur", type=float)
    a = ap.parse_args()
    search(a.q, a.limit) if a.cmd == "search" else fetch(a.title, a.name, a.start, a.dur)
