"""Search the Creator Store for free models and make a thumbnail preview sheet (to pick kits by eye, as the skill says).

    .venv/bin/python kit_search.py "clock tower" [--n 12] [--out ../roblox/kits/sheets]
Prints id | name | creator | votes | scripts, and writes <query>.png with numbered thumbnails.
"""
import argparse
import io
import json
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw

UA = {"User-Agent": "in-this-town-kit-search/1.0"}


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30) as r:
        return r.read()


def search(q, n):
    url = "https://apis.roblox.com/toolbox-service/v2/assets:search?" + urllib.parse.urlencode(
        {"searchCategoryType": "Model", "query": q, "maxPageSize": n})
    d = json.loads(get(url))
    out = []
    for a in d.get("creatorStoreAssets", [])[:n]:
        x, v, c = a.get("asset", {}), a.get("voting", {}), a.get("creator", {})
        out.append({"id": x.get("id"), "name": x.get("name", ""), "creator": c.get("name"),
                    "up": v.get("upVotes", 0), "down": v.get("downVotes", 0), "scripts": x.get("scriptCount", 0)})
    return out


def thumbs(ids):
    url = "https://thumbnails.roblox.com/v1/assets?" + urllib.parse.urlencode(
        {"assetIds": ",".join(map(str, ids)), "size": "420x420", "format": "Png", "returnPolicy": "PlaceHolder"})
    d = json.loads(get(url))
    return {e["targetId"]: e.get("imageUrl") for e in d.get("data", [])}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("query")
    ap.add_argument("--n", type=int, default=12)
    ap.add_argument("--out", default=str(Path(__file__).resolve().parent.parent / "roblox" / "kits" / "sheets"))
    a = ap.parse_args()
    rows = search(a.query, a.n)
    urls = thumbs([r["id"] for r in rows]) if rows else {}
    cols, size = 6, 220
    sheet = Image.new("RGB", (cols * size, ((len(rows) + cols - 1) // cols) * (size + 22)), (30, 30, 34))
    d = ImageDraw.Draw(sheet)
    for i, r in enumerate(rows):
        print(f"{i:2d} {r['id']} | {r['name'][:48]} | {r['creator']} | +{r['up']}/-{r['down']} | scripts {r['scripts']}")
        x, y = (i % cols) * size, (i // cols) * (size + 22)
        u = urls.get(r["id"])
        if u:
            try:
                im = Image.open(io.BytesIO(get(u))).convert("RGB").resize((size, size))
                sheet.paste(im, (x, y))
            except Exception:
                pass
        d.text((x + 4, y + size + 4), f"{i} +{r['up']} {r['name'][:26]}", fill=(255, 255, 255))
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    p = out / (a.query.replace(" ", "_") + ".png")
    sheet.save(p)
    print("sheet:", p)


if __name__ == "__main__":
    main()
