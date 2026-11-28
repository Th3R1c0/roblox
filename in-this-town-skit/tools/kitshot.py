"""Capture a contact sheet of kits from ServerStorage.Kits (placed alone at x=3000).
    .venv/bin/python kitshot.py Name1 Name2 ... --out sheet.jpg
"""
import argparse, io, sys
from pathlib import Path
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio

ap = argparse.ArgumentParser(); ap.add_argument("names", nargs="+"); ap.add_argument("--out", required=True); a = ap.parse_args()
st = Studio()
tiles = []
for n in a.names:
    cam = st.luau(f'''
local f=workspace:FindFirstChild("KitShot") if f then f:Destroy() end
f=Instance.new("Folder") f.Name="KitShot" f.Parent=workspace
local g=Instance.new("Part") g.Anchored=true g.Size=Vector3.new(2000,1,2000) g.Position=Vector3.new(3000,-0.5,0) g.Color=Color3.fromRGB(110,150,90) g.Parent=f
local m=game.ServerStorage.Kits["{n}"]:Clone()
local cf,sz=m:GetBoundingBox()
m:PivotTo(m:GetPivot()+(Vector3.new(3000,sz.Y/2,0)-cf.Position)) m.Parent=f
local r=math.max(sz.X,sz.Y,sz.Z)
local look=Vector3.new(3000,sz.Y*0.45,0)
local pos=look+Vector3.new(r*0.9,r*0.35,r*1.1)
return string.format("%f,%f,%f,%f,%f,%f",pos.X,pos.Y,pos.Z,look.X,look.Y,look.Z)''')
    v = [float(x) for x in cam.split(",")]
    st.capture(v[:3], v[3:])
    im = Image.open(io.BytesIO(st.capture(v[:3], v[3:]))).convert("RGB")
    im.thumbnail((560, 400)); d = ImageDraw.Draw(im); d.text((6, 6), n, fill=(255, 255, 0))
    tiles.append(im)
st.luau('local f=workspace:FindFirstChild("KitShot") if f then f:Destroy() end return 1')
st.close()
cols = 4; tw, th = tiles[0].size; rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * tw, rows * th))
for i, t in enumerate(tiles): sheet.paste(t, ((i % cols) * tw, (i // cols) * th))
sheet.save(a.out, quality=85); print(a.out)
