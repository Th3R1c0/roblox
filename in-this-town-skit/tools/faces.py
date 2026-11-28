"""Draw the channel's own face set as transparent 1024x1024 PNGs (our own drawings, no copied faces).

Rules from the In This Town skill: features inside the middle ~70 %, eyes at ~40-45 % height, mouth at ~62-68 %,
thick strokes drawn as filled polygons (rendered at 4x and downsampled for clean edges), expressions bigger than life.

Usage: .venv/bin/python faces.py [out_dir]   (default ../roblox/faces) -> <variant>_<expression>.png + faces_sheet.png
Variants: m (default) and f (small lashes, finer brows).
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

S = 4  # supersampling
W = 1024 * S
INK = (24, 20, 22, 255)
WHITE = (255, 255, 255, 255)


def P(x, y):
    return (x * W, y * W)


class Face:
    def __init__(self, female=False):
        self.im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.female = female

    # ---- primitives ----
    def stroke(self, pts, width, color=INK):
        """Thick polyline as a filled polygon with round caps. pts in 0..1 face units, width in face units."""
        pts = [P(*p) for p in pts]
        w = width * W / 2
        left, right = [], []
        for i, (x, y) in enumerate(pts):
            x0, y0 = pts[max(0, i - 1)]
            x1, y1 = pts[min(len(pts) - 1, i + 1)]
            dx, dy = x1 - x0, y1 - y0
            n = math.hypot(dx, dy) or 1
            nx, ny = -dy / n, dx / n
            left.append((x + nx * w, y + ny * w))
            right.append((x - nx * w, y - ny * w))
        self.d.polygon(left + right[::-1], fill=color)
        for x, y in (pts[0], pts[-1]):
            self.d.ellipse([x - w, y - w, x + w, y + w], fill=color)

    def curve(self, a, c, b, width, n=40, color=INK):
        pts = [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t ** 2 * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t ** 2 * b[1])
               for t in (i / n for i in range(n + 1))]
        self.stroke(pts, width, color)
        return pts

    def ellipse(self, cx, cy, rx, ry, color=INK):
        self.d.ellipse([*P(cx - rx, cy - ry), *P(cx + rx, cy + ry)], fill=color)

    def poly(self, pts, color=INK):
        self.d.polygon([P(*p) for p in pts], fill=color)

    def closed_curve(self, top, bottom, color=INK, n=40):
        """Filled mouth shape between two quadratic curves sharing end points: top=(a,c1,b), bottom=(a,c2,b)."""
        def q(a, c, b):
            return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t ** 2 * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t ** 2 * b[1])
                    for t in (i / n for i in range(n + 1))]
        pts = q(*top) + q(*bottom)[::-1]
        self.poly(pts, color)

    # ---- parts ----
    def eyes(self, rx=0.048, ry=0.075, y=0.42, dx=0.135, look=(0, 0), shine=True):
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            self.ellipse(cx + look[0], y + look[1], rx, ry)
            if shine:
                self.ellipse(cx + look[0] + rx * 0.35, y + look[1] - ry * 0.4, rx * 0.32, rx * 0.32, WHITE)
            if self.female:
                # two small lashes on the outer side
                ox = cx + sx * rx * 0.85
                self.stroke([(ox, y - ry * 0.55), (ox + sx * 0.035, y - ry * 0.95)], 0.014)
                self.stroke([(ox - sx * 0.01, y - ry * 0.85), (ox + sx * 0.012, y - ry * 1.3)], 0.014)

    def big_eyes(self, y=0.42, dx=0.14, r=0.085, pupil=0.03):
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            self.ellipse(cx, y, r + 0.016, r * 1.12 + 0.016)
            self.ellipse(cx, y, r, r * 1.12, WHITE)
            self.ellipse(cx, y, pupil, pupil)

    def closed_eyes(self, y=0.43, dx=0.135, happy=True):
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            if happy:  # ^ ^
                self.curve((cx - 0.06, y + 0.02), (cx, y - 0.07), (cx + 0.06, y + 0.02), 0.03)
            else:  # - -  (sleepy / blink)
                self.curve((cx - 0.06, y), (cx, y + 0.025), (cx + 0.06, y), 0.03)

    def brows(self, inner_dy=0.0, outer_dy=0.0, y=0.31, dx=0.135, width=None):
        w = width or (0.022 if self.female else 0.034)
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            inner = (cx - sx * 0.06, y + inner_dy)
            outer = (cx + sx * 0.065, y + outer_dy)
            mid = ((inner[0] + outer[0]) / 2, (inner[1] + outer[1]) / 2 - 0.012)
            self.curve(inner, mid, outer, w)

    def smile(self, wide=0.13, depth=0.06, y=0.64, w=0.03):
        self.curve((0.5 - wide, y), (0.5, y + depth * 2), (0.5 + wide, y), w)

    def frown(self, wide=0.1, depth=0.045, y=0.69, w=0.03):
        self.curve((0.5 - wide, y), (0.5, y - depth * 2), (0.5 + wide, y), w)

    def open_mouth(self, wide=0.14, top=0.62, bottom=0.78, tongue=True):
        self.closed_curve(((0.5 - wide, top), (0.5, top + 0.02), (0.5 + wide, top)),
                          ((0.5 - wide, top), (0.5, bottom + (bottom - top) * 0.5), (0.5 + wide, top)))
        if tongue:
            self.ellipse(0.5, bottom - 0.035, wide * 0.5, 0.035, (232, 82, 98, 255))

    def o_mouth(self, rx=0.045, ry=0.06, y=0.69):
        self.ellipse(0.5, y, rx, ry)

    def flat_mouth(self, wide=0.08, y=0.67, tilt=0.0):
        self.stroke([(0.5 - wide, y + tilt), (0.5 + wide, y - tilt)], 0.03)

    def blush(self):
        for sx in (-1, 1):
            self.ellipse(0.5 + sx * 0.22, 0.56, 0.055, 0.03, (255, 120, 130, 150))

    def tear(self, side=-1, y=0.5):
        x = 0.5 + side * 0.15
        self.poly([(x, y - 0.03), (x - 0.025, y + 0.02), (x + 0.025, y + 0.02)], (90, 170, 255, 255))
        self.ellipse(x, y + 0.025, 0.026, 0.03, (90, 170, 255, 255))

    def tear_streams(self):
        for sx in (-1, 1):
            x = 0.5 + sx * 0.135
            self.poly([(x - 0.022, 0.47), (x + 0.022, 0.47), (x + 0.03, 0.82), (x - 0.03, 0.82)], (90, 170, 255, 230))

    def sweat(self):
        self.poly([(0.79, 0.22), (0.76, 0.29), (0.82, 0.29)], (120, 190, 255, 255))
        self.ellipse(0.79, 0.30, 0.03, 0.032, (120, 190, 255, 255))

    def teeth_grit(self, wide=0.13, y=0.66, h=0.07):
        self.d.rounded_rectangle([*P(0.5 - wide, y - h / 2), *P(0.5 + wide, y + h / 2)], radius=int(0.02 * W), fill=INK)
        self.d.rounded_rectangle([*P(0.5 - wide + 0.015, y - h / 2 + 0.015), *P(0.5 + wide - 0.015, y + h / 2 - 0.015)],
                                 radius=int(0.012 * W), fill=WHITE)
        for i in range(1, 5):
            x = 0.5 - wide + i * (2 * wide / 5)
            self.stroke([(x, y - h / 2 + 0.015), (x, y + h / 2 - 0.015)], 0.008)

    def heart_eyes(self, y=0.42, dx=0.14):
        red = (235, 50, 80, 255)
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            self.ellipse(cx - 0.032, y - 0.02, 0.04, 0.04, red)
            self.ellipse(cx + 0.032, y - 0.02, 0.04, 0.04, red)
            self.poly([(cx - 0.07, y - 0.01), (cx + 0.07, y - 0.01), (cx, y + 0.08)], red)

    def x_eyes(self, y=0.42, dx=0.135):
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            self.stroke([(cx - 0.05, y - 0.05), (cx + 0.05, y + 0.05)], 0.03)
            self.stroke([(cx - 0.05, y + 0.05), (cx + 0.05, y - 0.05)], 0.03)

    def lids(self, amount=0.5, y=0.42, dx=0.135, rx=0.048, ry=0.075):
        """Heavy lids: cover the top part of each eye with a straight lid line."""
        for sx in (-1, 1):
            cx = 0.5 + sx * dx
            top = y - ry + 2 * ry * amount
            self.d.rectangle([*P(cx - rx - 0.01, y - ry - 0.01), *P(cx + rx + 0.01, top)], fill=(0, 0, 0, 0))
            self.stroke([(cx - rx - 0.012, top), (cx + rx + 0.012, top)], 0.026)

    def save(self, path):
        self.im.resize((1024, 1024), Image.LANCZOS).save(path)


def draw(expr, female=False):
    f = Face(female)
    e = expr
    if e == "neutral":
        f.eyes(); f.brows(); f.smile(0.09, 0.025)
    elif e in ("talk_a", "talk_b", "talk_c"):
        f.eyes(); f.brows()
        if e == "talk_a":
            f.open_mouth(0.09, 0.63, 0.7, tongue=False)
        elif e == "talk_b":
            f.o_mouth(0.04, 0.05, 0.67)
        else:
            f.open_mouth(0.12, 0.62, 0.74)
    elif e == "blink":
        f.closed_eyes(happy=False); f.brows(); f.smile(0.09, 0.025)
    elif e == "smile":
        f.eyes(); f.brows(-0.01, 0.01); f.smile(0.13, 0.06)
    elif e == "grin":
        f.eyes(); f.brows(-0.015, 0.01); f.closed_curve(((0.36, 0.62), (0.5, 0.64), (0.64, 0.62)), ((0.36, 0.62), (0.5, 0.8), (0.64, 0.62)), INK)
        f.closed_curve(((0.38, 0.635), (0.5, 0.65), (0.62, 0.635)), ((0.38, 0.635), (0.5, 0.69), (0.62, 0.635)), WHITE)
    elif e == "laugh":
        f.closed_eyes(); f.brows(-0.02, 0.01); f.open_mouth(0.15, 0.6, 0.8); f.blush()
    elif e == "happy":
        f.closed_eyes(); f.brows(-0.01, 0.01); f.smile(0.14, 0.07); f.blush()
    elif e == "smug":
        f.eyes(ry=0.06); f.lids(0.45, ry=0.06); f.brows(0.01, -0.02); f.curve((0.42, 0.67), (0.55, 0.69), (0.63, 0.62), 0.03)
    elif e == "side_eye":
        f.eyes(look=(0.035, 0.0), ry=0.065); f.lids(0.4, ry=0.065); f.brows(0.02, 0.0); f.flat_mouth(0.07, 0.67, 0.012)
    elif e == "bored":
        f.eyes(ry=0.06); f.lids(0.55, ry=0.06); f.brows(0.02, 0.02); f.flat_mouth(0.08, 0.68)
    elif e == "worried":
        f.eyes(); f.brows(-0.05, 0.02); f.frown(0.08, 0.02); f.sweat()
    elif e == "sad":
        f.eyes(ry=0.065); f.brows(-0.055, 0.025); f.frown(0.09, 0.035)
    elif e == "cry":
        f.closed_eyes(happy=False); f.brows(-0.06, 0.03); f.open_mouth(0.1, 0.66, 0.76, tongue=False); f.tear_streams()
    elif e == "tear":
        f.eyes(ry=0.065); f.brows(-0.055, 0.025); f.frown(0.08, 0.03); f.tear(-1, 0.53)
    elif e == "angry":
        f.eyes(ry=0.065); f.brows(0.05, -0.02); f.frown(0.1, 0.03)
    elif e == "furious":
        f.eyes(rx=0.04, ry=0.05); f.brows(0.07, -0.03, width=0.045); f.teeth_grit()
    elif e == "shocked":
        f.big_eyes(pupil=0.022); f.brows(-0.03, -0.03, y=0.25); f.o_mouth(0.06, 0.085, 0.7)
    elif e == "scared":
        f.big_eyes(r=0.075, pupil=0.018); f.brows(-0.06, 0.01, y=0.26); f.teeth_grit(0.11, 0.69, 0.06); f.sweat()
    elif e == "surprised":
        f.eyes(rx=0.05, ry=0.085); f.brows(-0.03, -0.03, y=0.27); f.o_mouth(0.035, 0.045, 0.69)
    elif e == "suspicious":
        f.eyes(look=(-0.02, 0), ry=0.06); f.lids(0.5, ry=0.06); f.brows(0.03, -0.01); f.flat_mouth(0.06, 0.68, -0.015)
    elif e == "determined":
        f.eyes(ry=0.07); f.brows(0.04, -0.015); f.curve((0.4, 0.67), (0.5, 0.66), (0.6, 0.65), 0.03)
    elif e == "nervous":
        f.eyes(look=(0.0, 0.0), ry=0.07); f.brows(-0.04, 0.02); f.curve((0.38, 0.68), (0.44, 0.64), (0.5, 0.68), 0.025)
        f.curve((0.5, 0.68), (0.56, 0.64), (0.62, 0.68), 0.025); f.sweat()
    elif e == "sleepy":
        f.closed_eyes(happy=False); f.brows(0.01, 0.02); f.o_mouth(0.025, 0.03, 0.69)
    elif e == "evil":
        f.eyes(rx=0.045, ry=0.055); f.brows(0.06, -0.04); f.curve((0.35, 0.62), (0.5, 0.74), (0.65, 0.62), 0.03)
        f.closed_curve(((0.38, 0.635), (0.5, 0.67), (0.62, 0.635)), ((0.38, 0.635), (0.5, 0.7), (0.62, 0.635)), INK)
    elif e == "confused":
        f.eyes(look=(0, 0)); f.brows(-0.03, 0.0)
        f.curve((0.5 + 0.135 - 0.06, 0.31 + 0.02), (0.5 + 0.135, 0.26), (0.5 + 0.135 + 0.065, 0.3), 0.03)
        f.curve((0.4, 0.68), (0.5, 0.64), (0.6, 0.69), 0.03)
    elif e == "embarrassed":
        f.closed_eyes(); f.brows(-0.04, 0.02); f.curve((0.42, 0.67), (0.5, 0.7), (0.58, 0.67), 0.025); f.blush(); f.sweat()
    elif e == "love":
        f.heart_eyes(); f.brows(-0.02, 0.01); f.smile(0.12, 0.06); f.blush()
    elif e == "dead":
        f.x_eyes(); f.flat_mouth(0.07, 0.68, 0.0)
    else:
        raise ValueError(e)
    return f


EXPRESSIONS = ["neutral", "talk_a", "talk_b", "talk_c", "blink", "smile", "grin", "laugh", "happy", "smug", "side_eye", "bored",
               "worried", "sad", "tear", "cry", "angry", "furious", "shocked", "scared", "surprised", "suspicious", "determined",
               "nervous", "sleepy", "evil", "confused", "embarrassed", "love", "dead"]


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "roblox" / "faces"
    out.mkdir(parents=True, exist_ok=True)
    for variant, fem in (("m", False), ("f", True)):
        for e in EXPRESSIONS:
            draw(e, fem).save(out / f"{variant}_{e}.png")
    # contact sheet on a skin-yellow background at phone size (~128 px)
    cols, size = 10, 128
    sheet = Image.new("RGBA", (cols * size, 6 * size), (245, 205, 48, 255))
    for r, variant in enumerate(("m", "f")):
        for i, e in enumerate(EXPRESSIONS):
            im = Image.open(out / f"{variant}_{e}.png").resize((size, size), Image.LANCZOS)
            x, y = (i % cols) * size, (r * 3 + i // cols) * size
            sheet.alpha_composite(im, (x, y))
    sheet.save(out / "faces_sheet.png")
    print(f"wrote {2 * len(EXPRESSIONS)} faces to {out}")


if __name__ == "__main__":
    main()
