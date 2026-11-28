"""Load the drawn face PNGs into Roblox Studio as EditableImages (no upload, nothing written into the Studio app bundle).

They live in _G.ITT.faces[name] for this Studio session only, so run this again after a Studio restart:
    python faces_to_studio.py [names...]     (default: all faces in ../roblox/faces)
"""
import base64
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio  # noqa: E402

SIZE = 512
ROWS_PER_CHUNK = 128
FACES = Path(__file__).resolve().parent.parent / "roblox" / "faces"

LUAU_SETUP = r"""
_G.ITT = _G.ITT or {}
_G.ITT.faces = _G.ITT.faces or {}
if not _G.ITT.b64 then
  local map = {}
  local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for i = 1, 64 do map[string.byte(chars, i)] = i - 1 end
  _G.ITT.b64 = function(s)
    local n = #s
    local pad = 0
    if string.sub(s, -2) == "==" then pad = 2 elseif string.sub(s, -1) == "=" then pad = 1 end
    local out = buffer.create(n // 4 * 3 - pad)
    local o = 0
    for i = 1, n, 4 do
      local a, b, c, d = string.byte(s, i, i + 3)
      local v = map[a] * 262144 + map[b] * 4096 + (map[c] or 0) * 64 + (map[d] or 0)
      buffer.writeu8(out, o, v // 65536); o += 1
      if o < buffer.len(out) then buffer.writeu8(out, o, (v // 256) % 256); o += 1 end
      if o < buffer.len(out) then buffer.writeu8(out, o, v % 256); o += 1 end
    end
    return out
  end
end
return "ok"
"""


def load(st, name, path):
    im = Image.open(path).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    raw = im.tobytes()
    row_bytes = SIZE * 4
    for y0 in range(0, SIZE, ROWS_PER_CHUNK):
        chunk = raw[y0 * row_bytes:(y0 + ROWS_PER_CHUNK) * row_bytes]
        b64 = base64.b64encode(chunk).decode()
        code = f"""
local name, y0, h = "{name}", {y0}, {ROWS_PER_CHUNK}
local img = _G.ITT.faces[name]
if not img or y0 == 0 then
  if img then img:Destroy() end
  img = game:GetService("AssetService"):CreateEditableImage({{Size = Vector2.new({SIZE}, {SIZE})}})
  _G.ITT.faces[name] = img
end
img:WritePixelsBuffer(Vector2.new(0, y0), Vector2.new({SIZE}, h), _G.ITT.b64("{b64}"))
return "ok"
"""
        r = st.luau(code)
        if "ok" not in r:
            raise RuntimeError(f"{name}: {r}")


def main():
    st = Studio()
    print(st.luau(LUAU_SETUP))
    names = sys.argv[1:] or sorted(p.stem for p in FACES.glob("[mf]_*.png"))
    for n in names:
        load(st, n, FACES / f"{n}.png")
        print("loaded", n)
    st.close()


if __name__ == "__main__":
    main()
