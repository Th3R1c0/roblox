"""Portrait grab helpers for the rolled camera (see roblox/luau/v3_cam.lua)."""
import io
from PIL import Image


def upright(jpg_bytes):
    im = Image.open(io.BytesIO(jpg_bytes)).convert("RGB")
    im = im.rotate(90, expand=True)  # counter-clockwise: the rolled camera's ground comes out at the bottom
    w, h = im.size
    cw = round(h * 9 / 16)
    if cw > w:  # viewport wider than 16:9 portrait allows: crop height instead
        ch = round(w * 16 / 9)
        y0 = (h - ch) // 2
        return im.crop((0, y0, w, y0 + ch))
    x0 = (w - cw) // 2
    return im.crop((x0, 0, x0 + cw, h))


def final(im, size=(1080, 1920)):
    return im.resize(size, Image.LANCZOS)
