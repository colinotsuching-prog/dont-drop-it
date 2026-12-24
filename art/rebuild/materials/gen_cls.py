"""Classroom additions to the material library. Run through gen.py (python3 gen.py cls_board ...), which hooks
every cls_* and wood_paint_* name here. Same toolbox and output format as gen.py. Original drawings, no words."""
import math

import numpy as np
from PIL import Image, ImageDraw

import gen as g
from gen import F, N, U, W, balloon, blur, cracks, disc, fbm, grad, mix, noise, per_id, rgb, rng, rot, save, smooth_band, ss, star, strokes, tone

R = {}


# ------------------------------------------------------------------ tiling surfaces
def cls_floor(name):
    """Honey herringbone: planks 1 x 4 units, 16 units a tile, walked pale in soft patches."""
    b = g.base_hex(name)
    u = 16
    w1, w2 = .035 * fbm(name + "a", 9), .035 * fbm(name + "b", 9)
    x, y = np.mod(U * u + w1, u), np.mod(W * u + w2, u)
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    k = np.mod(i - j, 8)
    hor = k < 4
    i0, j0 = np.where(hor, np.mod(i - k, u), i), np.where(hor, j, np.mod(j - (7 - k), u))
    ids = i0 * u + j0 + hor * u * u
    fx, fy = x - i, y - j
    along = np.where(hor, k + fx, (7 - k) + fy)
    across = np.where(hor, fy, fx)
    e = np.minimum(np.minimum(across, 1 - across), np.minimum(along, 4 - along)) * N / u
    ph = per_id(name + "p", ids, 0, 1)
    gh, gv = fbm(name + "gh", 5, 60, 3), fbm(name + "gv", 60, 5, 3)
    sh, sv = np.sin((W * 74 + 1.3 * fbm(name + "sh", 5, 3, 2)) * 6.283), np.sin((U * 74 + 1.3 * fbm(name + "sv", 3, 5, 2)) * 6.283)
    grain = np.where(hor, .6 * gh + .35 * sh, .6 * gv + .35 * sv)
    t1 = per_id(name, ids)
    walk = ss(-.05, .6, fbm(name + "walk", 3, oct=3))
    scr = strokes(name, 34, (30, 190), (1, 2.6), .5, soft=.5)
    dark = ss(.35, .9, fbm(name + "dirt", 5, oct=4))
    gap, hl = ss(2.6, .8, e), ss(2, 4, e) * ss(9, 4.5, e)
    t = .15 * t1 + .13 * grain + .15 * (walk - .4) - .15 * dark - .80 * gap + .14 * hl + .16 * scr * walk
    warm = np.stack([.03 * (ph - .5), .0 * ph, -.05 * (ph - .5)], -1)
    h = .8 * grain * .6 - 4 * gap + .6 * t1 - .8 * scr
    save(name, tone(b, t) + warm, blur(h, .7), .36 + .20 * walk + .12 * dark + .06 * grain, k=.5)


def painted_wood(name):
    """Tongue and groove boards (4 a tile, like wood_warm) under old brushed paint."""
    b = g.base_hex(name)
    x = np.mod(U * 4, 1)
    ids = np.floor(U * 4).astype(int)
    e = np.minimum(x, 1 - x) * N / 4
    grain = fbm(name + "g", 70, 4, 3)
    ring = np.sin((U * 26 + 1.8 * fbm(name + "r", 6, 2, 3)) * 6.283)
    brush = fbm(name + "br", 120, 3, 2)
    big = fbm(name + "big", 3, oct=3)
    groove = ss(7, 2, e)
    hl = ss(6, 9, e) * ss(20, 11, e)
    q = fbm(name + "chip", 14, 5, 5, .62) + .22 * ss(18, 5, e)
    lim = np.quantile(q, .985)
    chip = ss(lim, lim + .03, q)
    rim = np.clip(ss(lim - .08, lim - .01, q) - chip, 0, 1)
    rub = ss(.2, .9, fbm(name + "rub", 4, 7, 3))
    t = .10 * per_id(name, ids) + .10 * grain + .05 * ring + .06 * brush + .14 * big - .55 * groove + .24 * hl + .3 * rim + .12 * rub
    raw = tone(rgb("B98552"), .35 * grain + .2 * ring - .1)
    col = mix(tone(b, t), raw, chip * .9)
    save(name, col, blur(.9 * grain + .5 * ring - 7 * ss(10, 1, e) - 2.2 * chip, .8), .50 + .08 * rub + .22 * chip, k=.5)


# ------------------------------------------------------------------ painted cells
def paint(w, h, draw, bg):
    """Run a drawing with gen.Wall on a w x h canvas; returns the rgb array."""
    old = g.MW, g.MH, g.MX, g.MY
    g.MW, g.MH = w, h
    g.MY, g.MX = np.meshgrid(np.arange(h, dtype=F), np.arange(w, dtype=F), indexing="ij")
    c = g.Wall(np.broadcast_to(rgb(bg), (h, w, 3)).copy())
    draw(c, w, h)
    g.MW, g.MH, g.MX, g.MY = old
    return np.clip(c.c, 0, 1)


def shrink(a, w, h):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS), F) / 255


def wave(x0, x1, y, amp, n, w, taper=1):
    x = np.linspace(x0, x1, 60)
    return smooth_band(np.stack([x, y + amp * np.sin(np.linspace(0, n * 6.283, 60))], 1), w, w * taper)


def cloud(c, x, y, s, col="FFFFFF", ink=9):
    c.shape([disc(x, y, 60 * s), disc(x + 66 * s, y - 22 * s, 72 * s), disc(x + 140 * s, y, 58 * s), disc(x + 70 * s, y + 14 * s, 100 * s, 44 * s)], rgb(col), ink)


def hill_town(c, w, y, key, k=1.0):
    """The coloured hillside houses from the lobby."""
    r = rng(key)
    cols = ["F2B93B", "EE6A55", "2FA7A0", "8262C9", "F0E3C8"]
    for row in range(3):
        n = 6 - row
        for i in range(n):
            s = w / 7.2
            x, yy = w / 2 + (i - (n - 1) / 2) * s * 1.05 + r.uniform(-8, 8), y - row * s * .72
            hh = s * r.uniform(.8, 1.15)
            c.shape([[(x - s * .5, yy), (x - s * .5, yy - hh), (x + s * .5, yy - hh), (x + s * .5, yy)]], rgb(cols[(i * 2 + row) % 5]), 7 * k)
            c.shape([[(x - s * .58, yy - hh), (x, yy - hh - s * .42), (x + s * .58, yy - hh)]], rgb("C4502F"), 7 * k)
            for q in (-.22, .22):
                c.shape([[(x + s * (q - .11), yy - hh * .32), (x + s * (q - .11), yy - hh * .68), (x + s * (q + .11), yy - hh * .68), (x + s * (q + .11), yy - hh * .32)]], rgb("FFE9A8"), 4 * k)


def P_red(c, w, h):
    g.rays(c, "FFD766", w / 2, h * .42, 18, .8)
    c.shape([[(0, h), (0, h * .86), (w, h * .82), (w, h)]], rgb("12867C"), 10)
    balloon(c, w * .5, h * .38, w * .30, -.08, "8A6BD8", 14, string=(w * .46, h * .96))
    for x, y, s, a in ((.14, .14, 46, .2), (.86, .16, 54, -.2), (.13, .62, 40, .1), (.87, .66, 48, .3)):
        c.shape([star(w * x, h * y, s, a)], rgb("FFFFFF"), 9)


def P_hotair(c, w, h):
    c.shape([disc(w * .8, h * .16, 80)], rgb("FFE27A"), 9)
    cloud(c, w * .06, h * .26, .95)
    cloud(c, w * .62, h * .50, .7)
    hill_town(c, w, h * .93, "posterhill")
    c.shape([[(0, h), (0, h * .91), (w, h * .93), (w, h)]], rgb("2E8B57"), 9)
    cx, cy, q = w * .42, h * .30, w * .27
    c.shape([disc(cx, cy, q, q * 1.08)], rgb("F2A93A"), 12)
    for s, col in ((.62, "FFF3DC"), (.24, "F2A93A")):
        c.shape([disc(cx, cy, q * s, q * 1.06)], rgb(col), 5)
    c.shape([[(cx - 60, cy + q * 1.02), (cx + 60, cy + q * 1.02), (cx + 44, cy + q * 1.28), (cx - 44, cy + q * 1.28)]], rgb("12B5A6"), 9)
    for s in (-1, 1):
        c.shape([smooth_band([(cx + s * 48, cy + q * 1.26), (cx + s * 40, cy + q * 1.52)], 8)], rgb("17233F"), 0)
    c.shape([[(cx - 50, cy + q * 1.5), (cx + 50, cy + q * 1.5), (cx + 42, cy + q * 1.84), (cx - 42, cy + q * 1.84)]], rgb("B77A45"), 9)


def P_dog(c, w, h):
    g.halftone(c, "FF9EB4", w * .5, h * .5, w * .8, 40, .7)
    red = grad("6FA8F0", "2C5FC4")                                    # blue dog: the only red balloon is the live one
    y = h * .52
    # twisted balloon dog, facing left
    for p in ([(w * .30, y - 10), (w * .72, y - 10)], ):
        c.shape([smooth_band(np.linspace(p[0], p[1], 20), 118)] + [disc(*q, 59) for q in p], red, 12)
    for x, a in ((.27, -.05), (.37, .05), (.66, -.05), (.77, .06)):
        c.shape([disc(w * x, y + 128, 44, 104, a)], red, 12)
    c.shape([disc(w * .30, y - 116, 44, 92, .12)], red, 12)
    for x, a in ((.33, .35), (.42, .75)):
        c.shape([disc(w * x, y - 262, 36, 82, a)], red, 12)
    c.shape([disc(w * .20, y - 196, 98, 48, -.08)], red, 12)
    c.shape([disc(w * .80, y - 130, 32, 98, .5)], red, 12)
    for x, yy, r1 in ((.18, y - 214, 12), (.31, y - 140, 13), (.30, y - 34, 18), (.69, y - 34, 18)):
        c.shape([disc(w * x, yy, r1 * 2.4, r1)], rgb("FFFFFF"), 0)
    c.shape([disc(w * .50, h * .74, w * .40, 26)], rgb("E2788F"), 0)
    for x, yy, s in ((.12, .12, 44), (.86, .10, 54), (.80, .86, 48), (.14, .88, 40)):
        c.shape([star(w * x, h * yy, s, x)], rgb("FFC531"), 9)


def P_planets(c, w, h):
    r = rng("planets")
    c.shape([star(r.uniform(0, w), r.uniform(0, h), r.uniform(5, 13), 0, 4, .4) for _ in range(46)], rgb("FFF3DC"), 0)
    for q in (.30, .50, .70, .92):
        c.shape([smooth_band([(w * .5 + w * q * .62 * math.cos(t), h * .46 + h * q * .48 * math.sin(t)) for t in np.linspace(0, 6.29, 90)], 6)], rgb("4C62A8"), 0)
    balloon(c, w * .5, h * .43, w * .135, 0, "FFC531", 11)
    for q, a, s, col in ((.30, 2.5, 26, "EE6A55"), (.50, .5, 38, "2FA7A0"), (.70, 3.7, 58, "FF8A3D"), (.92, 1.05, 48, "8A5CFF"), (.92, 4.4, 40, "5DB4FF")):
        x, y = w * .5 + w * q * .62 * math.cos(a), h * .46 + h * q * .48 * math.sin(a)
        c.shape([disc(x, y, s)], rgb(col), 9)
        c.shape([disc(x - s * .3, y - s * .35, s * .3, s * .18, -.6)], rgb("FFFFFF"), 0)
        if s > 50:
            c.shape([smooth_band([(x + 1.7 * s * math.cos(t), y + .45 * s * math.sin(t)) for t in np.linspace(-.35, 3.5, 40)], 13)], rgb("FFE27A"), 6)


def P_hand(c, w, h):
    g.rays(c, "7FD8CE", w * .5, h * .34, 14, .7)
    glove = grad("FFD766", "F2A51E")
    cx, y = w * .5, h * .74
    c.shape([smooth_band([(cx - 20, h * 1.02), (cx, y + 60)], 190, 160)], rgb("2E6FC9"), 12)
    polys = [disc(cx, y, 128, 118)]
    for a, L in ((-.52, 175), (-.18, 215), (.16, 212), (.48, 172)):
        p = [(cx + math.sin(a) * 70, y - math.cos(a) * 60), (cx + math.sin(a) * L * 1.1, y - math.cos(a) * L * 1.12)]
        polys += [smooth_band(np.linspace(*p, 12), 74, 64), disc(*p[1], 33)]
    polys += [smooth_band(np.linspace((cx - 80, y + 40), (cx - 205, y - 40), 12), 78, 64), disc(cx - 205, y - 40, 33)]
    c.shape(polys, glove, 13)
    balloon(c, w * .5, h * .27, w * .24, .1, "F6E3B4", 13)
    for s in (-1, 1):
        for k in range(2):
            c.shape([smooth_band([(cx + s * (w * .31 + k * 44), h * .40), (cx + s * (w * .33 + k * 50), h * (.27 - .02 * k))], 20, 12)], rgb("FFFFFF"), 8)


def P_leaf(c, w, h):
    """Seed to plant to balloon flower: a growing chart in four steps."""
    c.shape([[(0, h), (0, h * .72), (w, h * .70), (w, h)]], rgb("7A4A2C"), 10)
    r = rng("leafp")
    c.shape([disc(r.uniform(0, w), r.uniform(h * .76, h), r.uniform(6, 14)) for _ in range(26)], rgb("A56B42"), 0)
    for i, (x, H) in enumerate(((.14, .05), (.36, .16), (.60, .29), (.84, .42))):
        px, top = w * x, h * (.71 - H)
        c.shape([smooth_band([(px, h * .74), (px + 8, (top + h * .72) / 2), (px, top)], 16)], rgb("2E8B57"), 7)
        for k in range(i + 1):
            yy = h * .68 - k * h * .085
            for s in (-1, 1):
                if yy > top - 6:
                    c.shape([disc(px + s * 40, yy - 16, 40, 17, -s * .5)], rgb("4FB06A"), 7)
        if i == 3:
            balloon(c, px - 4, top - 62, 62, 0, "F2803A", 10)
        if i == 2:
            c.shape([disc(px, top - 12, 26, 34)], rgb("EE6A55"), 8)
    c.shape([disc(w * .2, h * .16, 74)], rgb("FFC531"), 10)
    for t in np.linspace(0, 6.283, 10)[:-1]:
        c.shape([smooth_band([(w * .2 + 96 * math.cos(t), h * .16 + 96 * math.sin(t)), (w * .2 + 130 * math.cos(t), h * .16 + 130 * math.sin(t))], 18, 10)], rgb("FFC531"), 7)


def cls_posters(name):
    """3 x 2 posters, each cell 2:3. Order: red balloon, hot air, balloon dog / planets, hand, growing."""
    img = np.zeros((N, N, 3), F)
    xs = [0, 341, 683, 1024]
    for i, (fn, bg) in enumerate(((P_red, "FFC531"), (P_hotair, "7CC8F0"), (P_dog, "FFC9D3"), (P_planets, "1C2A5A"), (P_hand, "1FA396"), (P_leaf, "FFF0D2"))):
        a = paint(684, 1024, fn, bg)
        bd = 26                                                       # paper margin
        m = np.zeros(a.shape[:2], F)
        m[bd:-bd, bd:-bd] = 1
        a = mix(np.broadcast_to(rgb("FFF7E6"), a.shape), a, m)
        c, r = i % 3, i // 3
        img[r * 512:(r + 1) * 512, xs[c]:xs[c + 1]] = shrink(a, xs[c + 1] - xs[c], 512)
    fold = fbm(name + "f", 7, oct=3)
    fib = fbm(name + "p", 150, oct=2)
    crease = cracks(name, 6, (90, 240), 1.6, .15)
    fade = ss(.1, .9, fbm(name + "fade", 3, oct=3))
    grey = img.mean(-1, keepdims=True)
    img = (grey + (img - grey) * .86) * .94                          # printed paper stays calmer than the live balloon
    col = img * (1 + .05 * fold + .025 * fib)[..., None]
    col = mix(col, col * .84 + .15, .32 * fade)
    col = mix(col, rgb("FFFFFF"), crease * .28)
    save(name, col, blur(2.5 * fold + .3 * fib - 1.5 * crease, .8), .66 + .06 * fold, k=.4, match=0)


# ------------------------------------------------------------------ chalkboard
class Chalk:
    def __init__(self, s, w=1024, h=1024):
        self.S = s
        self.w, self.h = w, h
        self.layers = {}

    def line(self, pts, col="FFFFFF", w=7):
        im, d = self.layers.setdefault((col, 1), (lambda i: (i, ImageDraw.Draw(i)))(Image.new("L", (self.w, self.h), 0)))
        r = rng(self.S, len(pts), int(pts[0][0]), int(pts[0][1]))
        p = [(x + r.uniform(-1.4, 1.4), y + r.uniform(-1.4, 1.4)) for x, y in pts]
        d.line(p, fill=255, width=w, joint="curve")
        for q in (p[0], p[-1]):
            d.ellipse((q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2), fill=255)

    def loop(self, poly, col="FFFFFF", w=7):
        self.line(list(poly) + [poly[0], poly[1]], col, w)

    def fill(self, poly, col, step=17, a=-.7, w=9):
        """Side-of-the-chalk hatching inside a polygon."""
        im, _ = self.layers.setdefault((col, .62), (lambda i: (i, ImageDraw.Draw(i)))(Image.new("L", (self.w, self.h), 0)))
        m = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255)
        hh = Image.new("L", (self.w, self.h), 0)
        d = ImageDraw.Draw(hh)
        L = self.w + self.h
        r = rng(self.S, "f", len(poly), int(poly[0][0]))
        for k in range(-L, L, step):
            o = r.uniform(-3, 3)
            d.line([(k + o, 0), (k + o - math.tan(a) * self.h, self.h)], fill=235, width=w)
        im.paste(hh, (0, 0), m)

    def balloon(self, x, y, R_, col, a=0, string=None, fill=True):
        out = []
        for t in np.linspace(0, 6.283, 50, endpoint=False):
            px, py = math.sin(t), -math.cos(t)
            out.append((R_ * px * (1 - .16 * py * py), R_ * 1.24 * py) if py > 0 else (R_ * px, R_ * 1.04 * py))
        o = rot(out, x, y, a)
        if fill:
            self.fill(o, col)
        self.loop(o, col, 9)
        self.loop(rot([(0, R_ * 1.22), (R_ * .14, R_ * 1.42), (-R_ * .14, R_ * 1.42)], x, y, a), col, 6)
        self.line(rot([(-.62 * R_, -.18 * R_), (-.52 * R_, -.46 * R_), (-.3 * R_, -.68 * R_)], x, y, a), "FFFFFF", 9)
        if string:
            s = np.linspace(0, 1, 26)
            x0, y0 = rot([(0, R_ * 1.42)], x, y, a)[0]
            self.line([(x0 + (string[0] - x0) * q + 16 * math.sin(q * 9) * q, y0 + (string[1] - y0) * q) for q in s], "FFFFFF", 5)


def board_town(c):
    r = rng("chalktown")
    cols = ["FFD966", "FF9A8C", "8FE3D8", "C6B0FF", "FFFFFF"]
    y = 900
    c.line([(40, y + 8), (320, y - 4), (700, y + 6), (985, y)], "FFFFFF", 9)
    for row, n in ((0, 5), (1, 4), (2, 2)):
        for i in range(n):
            s = 168
            x, yy = 512 + (i - (n - 1) / 2) * s * 1.06, y - row * 142
            hh = r.uniform(120, 158)
            col = cols[(i + row * 2) % 5]
            q = [(x - s * .44, yy), (x - s * .44, yy - hh), (x + s * .44, yy - hh), (x + s * .44, yy)]
            c.fill(q, col, 20)
            c.loop(q, col, 8)
            c.line([(x - s * .52, yy - hh), (x, yy - hh - 62), (x + s * .52, yy - hh)], "FFFFFF", 8)
            for k in (-.2, .2):
                c.loop([(x + s * (k - .1), yy - hh * .3), (x + s * (k - .1), yy - hh * .66), (x + s * (k + .1), yy - hh * .66), (x + s * (k + .1), yy - hh * .3)], "FFFFFF", 5)
    c.loop(disc(158, 168, 78), "FFD966", 9)
    for t in np.linspace(0, 6.283, 11)[:-1]:
        c.line([(158 + 104 * math.cos(t), 168 + 104 * math.sin(t)), (158 + 142 * math.cos(t), 168 + 142 * math.sin(t))], "FFD966", 8)
    c.balloon(560, 210, 84, "FF7F88", .1, (545, 470))
    c.balloon(850, 260, 62, "8FD0FF", -.12, (820, 520))
    c.balloon(715, 130, 46, "8FE3D8", .05)


def board_bounce(c):
    # the game explained: a balloon hopping between raised hands, never touching the ground
    y = 880
    c.line([(40, y), (400, y + 10), (985, y - 4)], "FFFFFF", 10)
    for k in range(13):
        c.line([(70 + k * 72, y + 14), (44 + k * 72, y + 52)], "FFFFFF", 6)
    peaks = [(-30, 470), (250, 590), (520, 590), (790, 590), (1050, 500)]
    for a, b in zip(peaks, peaks[1:]):
        t = np.linspace(0, 1, 60)
        H = 330
        p = [(a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q - H * 4 * q * (1 - q) * .62) for q in t]
        for i in range(2, 56, 7):
            c.line(p[i:i + 5], "FFD966", 9)
    for x in (250, 520, 790):
        c.loop(disc(x, 742, 30), "FFFFFF", 8)
        c.line([(x, 772), (x, 838)], "FFFFFF", 9)
        c.line([(x - 30, y - 4), (x, 836), (x + 30, y - 4)], "FFFFFF", 9)
        c.line([(x - 46, 690), (x, 790), (x + 46, 690)], "FFFFFF", 9)
        for q in (-1, 1):
            c.line([(x + q * 24, 640), (x + q * 40, 664)], "8FE3D8", 6)
    c.balloon(655, 250, 118, "FF7F88", .12, (600, 560))
    for x, yy, s, col in ((130, 180, 52, "FFD966"), (900, 150, 60, "FFD966"), (330, 130, 34, "8FE3D8"), (890, 380, 30, "C6B0FF")):
        c.loop(star(x, yy, s, .2), col, 7)


def board_shapes(c):
    c.loop([(110, 420), (330, 420), (220, 180)], "FF9A8C", 9)
    c.fill([(110, 420), (330, 420), (220, 180)], "FF9A8C", 22)
    q = [(420, 205), (620, 190), (632, 400), (430, 412)]
    c.loop(q, "8FE3D8", 9)
    c.fill(q, "8FE3D8", 22)
    c.loop(disc(805, 300, 116), "FFD966", 9)
    c.fill(disc(805, 300, 116), "FFD966", 22)
    # noughts and crosses, played
    ox, oy, s = 130, 560, 104
    for i in (1, 2):
        c.line([(ox + i * s, oy - 8), (ox + i * s + 5, oy + 3 * s)], "FFFFFF", 8)
        c.line([(ox - 8, oy + i * s), (ox + 3 * s, oy + i * s + 5)], "FFFFFF", 8)
    for i, j in ((0, 0), (1, 1), (2, 2), (0, 2)):
        x, y = ox + (i + .5) * s, oy + (j + .5) * s
        c.line([(x - 27, y - 27), (x + 27, y + 27)], "FF7F88", 9)
        c.line([(x + 27, y - 27), (x - 27, y + 27)], "FF7F88", 9)
    for i, j in ((1, 0), (2, 1), (0, 1)):
        c.loop(disc(ox + (i + .5) * s, oy + (j + .5) * s, 30), "8FD0FF", 9)
    c.line([(ox + 10, oy + 6), (ox + 3 * s - 8, oy + 3 * s - 4)], "FFD966", 8)
    # smiling balloon and a flower
    c.balloon(730, 640, 112, "C6B0FF", -.06, (700, 940))
    for q in (-1, 1):
        c.loop(disc(730 + q * 38, 610, 12), "FFFFFF", 8)
    c.line([(730 + 58 * math.cos(t), 650 + 46 * math.sin(t)) for t in np.linspace(.3, 2.8, 16)], "FFFFFF", 9)
    for t in np.linspace(0, 6.283, 7)[:-1]:
        c.loop(disc(925 + 34 * math.cos(t), 740 + 34 * math.sin(t), 21, n=20), "FF9A8C", 7)
    c.line([(925, 790), (915, 860), (925, 935)], "8FE3D8", 8)


def cls_board(name):
    """2 x 2 cells of green board: town, bouncing, shapes, blank wiped slate. All share one dusty surface."""
    b = g.base_hex(name)
    big, mid = fbm(name, 3, oct=3), fbm(name + "m", 12, oct=3)
    wipe = strokes(name + "w", 60, (120, 460), (14, 46), .8, soft=9)
    grit = fbm(name + "grit", 220, oct=2)
    t = .10 * big + .05 * mid + .05 * wipe
    col = tone(b, t)
    dust = np.clip(.10 + .13 * wipe + .10 * ss(-.2, .8, big), 0, 1)
    col = mix(col, rgb("B9D2C2"), dust * .55)
    hh = .4 * grit
    for i, fn in enumerate((board_town, board_bounce, board_shapes)):
        c = Chalk(name + fn.__name__)
        fn(c)
        x0, y0 = (i % 2) * 512, (i // 2) * 512
        for (hx, a), (im, _) in sorted(c.layers.items(), key=lambda q: q[0][1]):
            m = np.asarray(im.resize((512, 512), Image.LANCZOS), F) / 255
            loc = grit[y0:y0 + 512, x0:x0 + 512]
            m = m * a * np.clip(.86 + .55 * loc, .25, 1)
            soft = blur(m, 5) * .16
            m = np.clip(m + soft, 0, 1)[..., None]
            col[y0:y0 + 512, x0:x0 + 512] = col[y0:y0 + 512, x0:x0 + 512] * (1 - m) + rgb(hx) * m
            hh[y0:y0 + 512, x0:x0 + 512] += .8 * m[..., 0]
    save(name, col, blur(hh, .6), .78 + .06 * mid, k=.3, match=0)


# ------------------------------------------------------------------ paper goods atlas
SWATCH = ["E5394B", "12A596", "FFC23A", "3E86DE", "8A5CFF", "46B06A", "F2803A", "FBF6EA",
          "F3E2BE", "1D2B4F", "FF9EB4", "A3262F", "0C6E68", "2A2C33", "B98A58", "D9A441"]


def kid(c, w, h, i):
    """Crayon drawings by children: wobbly outlines, scribbled fill."""
    r = rng("kid", i)

    def wob(p, k=5):
        return [(x + r.uniform(-k, k), y + r.uniform(-k, k)) for x, y in p]

    def scrib(x0, x1, y0, y1, col, n=16, wd=13):
        p = [(x0 + (x1 - x0) * (q % 2) + r.uniform(-12, 12), y0 + (y1 - y0) * q / n) for q in range(n + 1)]
        c.shape([smooth_band(p[q:q + 2], wd) for q in range(n)], rgb(col), 0)

    def crayon(poly, fill, line="2A2C33", wd=9):
        c.shape([wob(poly)], mix(rgb(fill), rgb("FFFFFF"), .12), 0)
        q = wob(poly, 4)
        q = q + q[:2]
        c.shape([smooth_band(q[k:k + 2], wd) for k in range(len(q) - 1)], rgb(line), 0)
    if i == 0:                                                        # house, sun, balloon
        scrib(0, w, 0, h * .34, "8FD0FF")
        scrib(0, w, h * .82, h * .98, "46B06A", 9)
        crayon([(120, 420), (120, 250), (300, 250), (300, 420)], "FFC23A")
        crayon([(95, 250), (210, 140), (325, 250)], "E5394B")
        crayon([(185, 420), (185, 330), (238, 330), (238, 420)], "3E86DE")
        crayon(disc(430, 78, 44, n=16), "FFC23A", "F2803A")
        crayon(disc(405, 240, 48, 58, n=16), "E5394B")
        c.shape([smooth_band([(405, 300), (396, 350), (412, 420)], 6)], rgb("2A2C33"), 0)
    elif i == 1:                                                      # family holding balloons
        scrib(0, w, h * .84, h * .98, "46B06A", 9)
        for k, (x, s, col) in enumerate(((105, 1.0, "3E86DE"), (235, 1.12, "E5394B"), (350, .72, "12A596"))):
            y = 440
            crayon([(x - 34 * s, y - 60 * s), (x - 22 * s, y - 160 * s), (x + 22 * s, y - 160 * s), (x + 34 * s, y - 60 * s)], col)
            crayon(disc(x, y - 200 * s, 38 * s, n=14), "F3C9A0")
            for q in (-1, 1):
                c.shape([smooth_band([(x + q * 14 * s, y - 60 * s), (x + q * 16 * s, y)], 9), smooth_band([(x + q * 20 * s, y - 145 * s), (x + q * 62 * s, y - 190 * s)], 9)], rgb("2A2C33"), 0)
                c.shape([disc(x + q * 13 * s, y - 206 * s, 5)], rgb("2A2C33"), 0)
        c.shape([smooth_band([(395, 300), (425, 200)], 6)], rgb("2A2C33"), 0)
        crayon(disc(432, 130, 54, 66, n=16), "FFC23A")
    elif i == 2:                                                      # cat
        c.shape([[(0, 0), (w, 0), (w, h), (0, h)]], rgb("FFE9C2"), 0)
        crayon(disc(256, 340, 120, 120, n=18), "F2803A")
        crayon([(160, 190), (150, 70), (230, 130)], "F2803A")
        crayon([(352, 190), (362, 70), (282, 130)], "F2803A")
        crayon(disc(256, 200, 108, 92, n=18), "F2803A")
        for q in (-1, 1):
            crayon(disc(256 + q * 40, 185, 15, 20, n=10), "46B06A", wd=6)
            for k in (-1, 0, 1):
                c.shape([smooth_band([(256 + q * 40, 232 + k * 6), (256 + q * 130, 226 + k * 24)], 5)], rgb("2A2C33"), 0)
        crayon([(240, 215), (272, 215), (256, 234)], "FF9EB4", wd=6)
        for k in range(3):
            c.shape([smooth_band([(190, 310 + k * 36), (256, 326 + k * 36), (322, 310 + k * 36)], 11)], rgb("A3462F"), 0)
    elif i == 3:                                                      # rainbow
        scrib(0, w, h * .80, h * .98, "46B06A", 10)
        for k, col in enumerate(("E5394B", "F2803A", "FFC23A", "46B06A", "3E86DE", "8A5CFF")):
            q = 210 - k * 25
            c.shape([smooth_band(wob([(256 + q * math.cos(t), 390 - q * 1.15 * math.sin(t)) for t in np.linspace(0, 3.1416, 24)], 3), 24)], rgb(col), 0)
        for x in (70, 440):
            crayon(disc(x, 395, 62, 36, n=14), "FFFFFF", "7FA9CF")
        crayon(disc(256, 330, 30, 36, n=12), "E5394B")
    elif i == 4:                                                      # fish and balloon in the sea
        scrib(0, w, 0, h, "7FC9E8", 24, 20)
        crayon([(110, 290), (190, 210), (330, 220), (380, 290), (330, 360), (190, 370)], "FFC23A")
        crayon([(380, 290), (460, 220), (460, 360)], "F2803A")
        crayon(disc(180, 270, 16, n=10), "FFFFFF", wd=6)
        for k in range(3):
            crayon(disc(90 + 22 * k, 190 - 52 * k, 12 + 5 * k, n=10), "FFFFFF", "3E86DE", 5)
        crayon(disc(330, 100, 44, 52, n=16), "E5394B")
        for x in (60, 250, 420):
            c.shape([smooth_band([(x, 512), (x + 18, 450), (x - 8, 400)], 14, 6)], rgb("2E8B57"), 0)


def clockface(c, w, h):
    c.shape([disc(w / 2, h / 2, w * .5)], rgb("FBF6EA"), 0)
    for k in range(12):
        t = k * math.pi / 6
        a, b = (.36, .45) if k % 3 else (.33, .46)
        c.shape([smooth_band([(w / 2 + w * a * math.sin(t), h / 2 - h * a * math.cos(t)), (w / 2 + w * b * math.sin(t), h / 2 - h * b * math.cos(t))], 11 if k % 3 else 22)], rgb("E5394B" if k % 3 == 0 else "1D2B4F"), 0)
    for t, L, wd in ((math.radians(256), .24, 24), (math.radians(204), .36, 16)):   # about half past eight
        c.shape([smooth_band([(w / 2, h / 2), (w / 2 + w * L * math.sin(t), h / 2 - h * L * math.cos(t))], wd, wd * .6)], rgb("1D2B4F"), 0)
    c.shape([disc(w / 2, h / 2, 22)], rgb("E5394B"), 0)


def globemap(c, w, h):
    """Made-up seas and lands, wraps left to right."""
    y, x = np.meshgrid(np.linspace(0, 1, h, dtype=F), np.linspace(0, 1, w, dtype=F), indexing="ij")
    f = sum(a * np.sin(6.283 * (kx * x + ph) + 2.2 * np.sin(ky * y * 6.283 + ph * 9)) * np.cos(ky * (y - .5) * 3.1 + ph * 4)
            for a, kx, ky, ph in ((1, 2, 1.0, .1), (.7, 3, 2.1, .45), (.5, 5, 3.3, .8), (.3, 9, 5.0, .3)))
    land = ss(.28, .34, f)
    sea = mix(np.broadcast_to(rgb("2F8FC4"), (h, w, 3)), rgb("5CC0DA"), ss(-.4, .3, f))
    lands = mix(np.broadcast_to(rgb("F2C25A"), (h, w, 3)), rgb("6DB35C"), ss(-.2, .3, np.sin(9 * x + 5 * y)))
    lands = mix(lands, rgb("E5745A"), ss(.6, .8, np.sin(17 * x - 8 * y)))
    col = mix(sea, lands, land)
    col = mix(col, rgb("FFFFFF"), .8 * ss(.42, .46, np.abs(y - .5)))
    grid = np.maximum(ss(.06, .02, np.abs(np.mod(x * 12 + .5, 1) - .5)), ss(.05, .02, np.abs(np.mod(y * 6 + .5, 1) - .5)))
    c.c[:] = mix(col, rgb("FFFFFF"), .22 * grid)


def spines(name):
    """16 cloth book spines, 64 x 256 each, bands and small motifs instead of titles."""
    out = np.zeros((256, 1024, 3), F)
    r = rng(name, "spines")
    cols = ["A3262F", "0C6E68", "E0A02E", "2D5FA8", "C8532F", "F3E2BE", "3E7D4C", "5B3E96", "E5394B", "1D2B4F", "12A596", "8A4B2C", "F2803A", "D9CBA4", "3E86DE", "7A1E3A"]
    for i, hx in enumerate(cols):
        b = rgb(hx)
        im = Image.new("RGB", (128, 512), tuple(int(v * 255) for v in b))
        d = ImageDraw.Draw(im)
        light = b.mean() > .6
        acc = tuple(int(v * 255) for v in (rgb("7A1E3A") if light else rgb("F6DFA0")))
        for y in (r.integers(28, 60), r.integers(440, 480)):
            d.rectangle((0, y, 128, y + r.integers(6, 18)), fill=acc)
        k = i % 4
        cy = int(r.integers(150, 330))
        if k == 0:
            d.ellipse((38, cy - 32, 90, cy + 32), fill=acc)
            d.line((64, cy + 32, 64, cy + 80), fill=acc, width=5)
        elif k == 1:
            d.rectangle((26, cy - 60, 102, cy + 60), fill=acc)
            d.rectangle((38, cy - 46, 90, cy + 46), fill=tuple(int(v * 200) for v in b))
        elif k == 2:
            for q in (-40, 0, 40):
                d.polygon([(64, cy + q - 18), (84, cy + q), (64, cy + q + 18), (44, cy + q)], fill=acc)
        else:
            d.line((40, cy - 80, 40, cy + 80), fill=acc, width=8)
            d.line((88, cy - 80, 88, cy + 80), fill=acc, width=8)
        a = np.asarray(im.resize((64, 256), Image.LANCZOS), F) / 255
        x = np.linspace(-1, 1, 64, dtype=F)
        out[:, i * 64:(i + 1) * 64] = a * (1.08 - .38 * np.abs(x) ** 3)[None, :, None]
    return out


def cls_paper(name):
    """Atlas, top to bottom in 1024 px: 2 x 8 colour swatches (128), 16 book spines (64 x 256), then 256 cells:
    five drawings, clock, and a 512 x 256 globe map."""
    img = np.zeros((N, N, 3), F)
    for i, hx in enumerate(SWATCH):
        x, y = (i % 8) * 128, (i // 8) * 128
        t = np.zeros((N, N), F)
        t[y:y + 128, x:x + 128] = 1
        img = mix(img, tone(rgb(hx), .10 * fbm(name + "sw", 14, oct=3) + .05 * fbm(name + "br", 60, 6, 2)), t)
    img[256:512] = spines(name)
    for i in range(5):
        a = paint(512, 512, lambda c, w, h, i=i: kid(c, w, h, i), "FFFBF0")
        x, y = (i % 4) * 256, 512 + (i // 4) * 256
        img[y:y + 256, x:x + 256] = shrink(a, 256, 256)
    img[768:1024, 256:512] = shrink(paint(512, 512, clockface, "FBF6EA"), 256, 256)
    img[768:1024, 512:1024] = paint(512, 256, globemap, "2F8FC4")
    fib = fbm(name + "fib", 170, oct=2)
    save(name, img * (1 + .035 * fib)[..., None], .5 * fib, .62 + .05 * fib, k=.35, match=0)


R.update(cls_floor=cls_floor, cls_posters=cls_posters, cls_board=cls_board, cls_paper=cls_paper)


def run(name):
    (R.get(name) or painted_wood)(name)
