"""Don't Drop It material library generator. Original, deterministic, no downloads.

    python3 art/rebuild/materials/gen.py                 # everything, 3 processes
    python3 art/rebuild/materials/gen.py court_teal bark # some
    python3 art/rebuild/materials/gen.py --sheet         # only rebuild the contact sheets

Writes <name>/{color,normal,roughness[,metalness]}.png, 1024 px. Normal maps are OpenGL (+Y up), which is
what both Blender and Roblox SurfaceAppearance expect. "Hand painted" here means: big readable shapes first,
colour that shifts cool in the darks and warm in the lights, painted edge light, and very little fine noise.
"""
import json
import math
import sys
import zlib
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SHEETS = ROOT / "renders" / "rebuild"
MATS = {k: v for k, v in json.loads((HERE / "materials.json").read_text()).items() if not k.startswith("_")}
N = 1024
WEAR = .25              # share of the original chips, cracks, stains and scratches that is left
F = np.float32
YY, XX = np.meshgrid(np.arange(N, dtype=F), np.arange(N, dtype=F), indexing="ij")
U, W = XX / N, YY / N  # W runs down the image; texture V = 1 - W


# ---------------------------------------------------------------- toolbox
def rare(q):
    """Quantile above which a chip shows: keeps WEAR of the area the original quantile q gave."""
    return 1 - (1 - q) * WEAR


def rng(*k):
    return np.random.default_rng(zlib.crc32("/".join(map(str, k)).encode()))


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    if getattr(t, "ndim", 0) == 2 and (np.ndim(a) in (1, 3) or np.ndim(b) in (1, 3)):
        t = t[..., None]
    return a * (1 - t) + b * t


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], F)


def noise(key, fx, fy=None):
    """Periodic smooth noise, about -1..1, fx by fy cells per tile."""
    fy = fy or fx
    g = rng(key, fx, fy).uniform(-1, 1, (fy, fx)).astype(F)
    c = [(YY + .5) * fy / N, (XX + .5) * fx / N]
    return map_coordinates(g, c, order=3, mode="grid-wrap", output=F) * 1.35


def fbm(key, fx, fy=None, oct=3, gain=.5):
    fy = fy or fx
    out, a, s = np.zeros((N, N), F), 1.0, 0
    for o in range(oct):
        if fx << o > N or fy << o > N:
            break
        out += a * noise(f"{key}.{o}", fx << o, fy << o)
        s += a
        a *= gain
    return out / s


def blur(a, s):
    return gaussian_filter(a, (s, s, 0) if a.ndim == 3 else s, mode="wrap")


def warp(a, dx, dy, order=1):
    return map_coordinates(a, [YY + dy, XX + dx], order=order, mode="grid-wrap", output=F)


def cells(key, nx, ny=None, jitter=.85, wx=0, wy=0):
    """Periodic Voronoi. Returns (edge distance-ish f2-f1, f1, id) in units of one cell."""
    ny = ny or nx
    r = rng(key, nx, ny)
    gx, gy = np.meshgrid(np.arange(nx), np.arange(ny))
    p = np.stack([gx.ravel() + .5 + r.uniform(-.5, .5, nx * ny) * jitter,
                  gy.ravel() + .5 + r.uniform(-.5, .5, nx * ny) * jitter], 1)
    p = np.mod(p, [nx, ny])
    q = np.stack([np.mod((U * nx + wx), nx).ravel(), np.mod((W * ny + wy), ny).ravel()], 1)
    d, i = cKDTree(p, boxsize=[nx, ny]).query(q, k=2, workers=1)
    d = d.astype(F)
    return (d[:, 1] - d[:, 0]).reshape(N, N), d[:, 0].reshape(N, N), i[:, 0].reshape(N, N)


def per_id(key, ids, lo=-1, hi=1):
    return rng(key, "id").uniform(lo, hi, int(ids.max()) + 1).astype(F)[ids]


class Pen:
    """Wrapped, 2x supersampled mask drawing in tile pixels."""

    def __init__(self):
        self.im = Image.new("L", (N * 2, N * 2), 0)
        self.d = ImageDraw.Draw(self.im)

    def _each(self, pts, pad):
        a = np.asarray(pts, float) * 2
        lo, hi = a.min(0) - pad * 2, a.max(0) + pad * 2
        for ox in (-2 * N, 0, 2 * N):
            for oy in (-2 * N, 0, 2 * N):
                if hi[0] + ox > 0 and lo[0] + ox < 2 * N and hi[1] + oy > 0 and lo[1] + oy < 2 * N:
                    yield [(x + ox, y + oy) for x, y in a]

    def line(self, pts, w, v=255):
        for p in self._each(pts, w):
            self.d.line(p, fill=v, width=max(1, int(round(w * 2))), joint="curve")

    def poly(self, pts, v=255):
        for p in self._each(pts, 1):
            self.d.polygon(p, fill=v)

    def dot(self, x, y, r, v=255):
        for (a, b), (c, d) in self._each([(x - r, y - r), (x + r, y + r)], 1):
            self.d.ellipse((a, b, c, d), fill=v)

    def get(self, soft=0):
        a = np.asarray(self.im.resize((N, N), Image.BOX), F) / 255
        return blur(a, soft) if soft else a


def strokes(key, n, length, width, curve=.4, angle=None, spread=math.pi, soft=1.0):
    """Curved scuffs and scratches."""
    r, p = rng(key, "strokes"), Pen()
    for _ in range(n):
        x, y = r.uniform(0, N, 2)
        a = r.uniform(-spread, spread) + (angle or 0)
        L, k = r.uniform(*length), r.uniform(-curve, curve)
        w = r.uniform(*width)
        pts = [(x, y)]
        for _ in range(14):
            x, y = x + math.cos(a) * L / 14, y + math.sin(a) * L / 14
            a += k / 14
            pts.append((x, y))
        p.line(pts, w, int(r.uniform(110, 255)))
    return p.get(soft)


def cracks(key, n, length, width=2.2, wander=.5):
    r, p = rng(key, "cracks"), Pen()
    for _ in range(n):
        x, y = r.uniform(0, N, 2)
        a = r.uniform(0, 2 * math.pi)
        for branch in range(2):
            bx, by, ba, L = x, y, a + branch * r.uniform(.6, 1.2), r.uniform(*length) * (1 - .5 * branch)
            seg = max(6, int(L / 18))
            pts = [(bx, by)]
            for _ in range(seg):
                ba += r.normal(0, wander)
                bx, by = bx + math.cos(ba) * 18, by + math.sin(ba) * 18
                pts.append((bx, by))
            for i in range(len(pts) - 1):
                p.line(pts[i:i + 2], width * (1 - .75 * i / len(pts)))
    return p.get(.5)


def tone(base, t):
    """Painterly value shift: darks go cool and rich, lights go warm."""
    base = np.asarray(base, F)
    dark = base * .42 + np.array([.045, .03, .10], F)
    light = base + (np.array([1, .96, .84], F) - base) * .5
    t = np.clip(t, -1, 1)[..., None]
    return np.where(t < 0, base * (1 + t) - dark * t, base * (1 - t) + light * t)


def normal_map(h, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5 * k
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5 * k
    n = np.stack([-gx, gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * .5 + .5


def cavity(h, s=7, k=1.0):
    return np.clip((h - blur(h, s)) * k, -1, 1)


def save(name, col, h, rough, metal=None, k=1.0, alpha=None, match=.85):
    """match pulls the average toward the fallback colour, so near/far LODs and untextured clients agree."""
    d = HERE / name
    d.mkdir(exist_ok=True)
    if match:
        want = rgb(MATS[name]["fallback"]["color"])
        w = alpha if alpha is not None else np.ones((N, N), F)
        mean = (col * w[..., None]).sum((0, 1)) / w.sum()
        col = col + (want - mean) * match
    c = (np.clip(col, 0, 1) * 255 + .5).astype(np.uint8)
    if alpha is not None:
        c = np.dstack([c, (np.clip(alpha, 0, 1) * 255 + .5).astype(np.uint8)])
    Image.fromarray(c).save(d / "color.png", optimize=True)
    Image.fromarray((normal_map(h, k) * 255 + .5).astype(np.uint8)).save(d / "normal.png", optimize=True)
    Image.fromarray((np.clip(rough, 0.03, 1) * np.ones((N, N), F) * 255).astype(np.uint8)).save(d / "roughness.png", optimize=True)
    if metal is not None:
        Image.fromarray((np.clip(metal, 0, 1) * np.ones((N, N), F) * 255).astype(np.uint8)).save(d / "metalness.png", optimize=True)


def slabs(rects, r, wx=0, wy=0):
    """Signed distance (px, positive inside) and id for periodic rounded rects given as (x0,y0,x1,y1) in 0..1."""
    best, ids = np.full((N, N), -1e9, F), np.zeros((N, N), np.int32)
    for i, (x0, y0, x1, y1) in enumerate(rects):
        dx = np.abs(np.mod(XX + wx - (x0 + x1) / 2 * N + N / 2, N) - N / 2) - (x1 - x0) / 2 * N + r
        dy = np.abs(np.mod(YY + wy - (y0 + y1) / 2 * N + N / 2, N) - N / 2) - (y1 - y0) / 2 * N + r
        d = r - (np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0))
        m = d > best
        best[m], ids[m] = d[m], i
    return best, ids


def base_hex(name):
    return rgb(MATS[name]["fallback"]["color"])


# ---------------------------------------------------------------- ground
def court(name):
    b = base_hex(name)
    big = fbm(name + "big", 3, oct=3)
    roll = fbm(name + "roll", 3, 22, 2)                    # roller passes
    patch = ss(-.4, .6, fbm(name + "patch", 3, oct=2))     # sun fade, one soft shape
    agg = fbm(name + "agg", 170, oct=2)
    edge = fbm(name + "chipA", 7, oct=5, gain=.62)
    lim = np.quantile(edge, rare(.984))                           # rare chips; a repeat every 16 studs must not read as spots
    chip = ss(lim, lim + .035, edge)
    rim = ss(lim - .05, lim, edge) - chip
    scuff = strokes(name, 26, (60, 320), (2, 9), .9, soft=1.6) * ss(-.5, .4, noise(name + "sm", 9))
    dark = strokes(name + "d", 12, (40, 170), (3, 8), 1.4, soft=1.4) * ss(-.3, .5, noise(name + "dm", 12))
    ck = cracks(name, 1, (120, 260), 1.6)
    t = .09 * big + .04 * roll + .10 * (patch - .3) + .03 * agg + WEAR * (.30 * scuff - .42 * dark + .35 * rim) - .12 * ck
    col = tone(b, t)
    grey = tone(rgb("8D8B88"), .45 * fbm(name + "g", 90, oct=2) + .2 * big)
    col = mix(col, mix(grey, b, .22), chip * .4)
    h = .35 * agg + .5 * roll - 2.0 * chip + .8 * rim - 3 * ck
    rough = .56 + .10 * big + .05 * agg + .28 * chip - .07 * patch + .1 * scuff
    save(name, col, blur(h, .7), rough, k=.55)


def paint_line(name):
    b = base_hex(name)
    roll = fbm(name, 26, 3, 3)
    e = fbm(name + "c", 9, oct=5, gain=.65)
    lim = np.quantile(e, rare(.982))
    chip = ss(lim, lim + .04, e)
    ck = cracks(name, 2, (80, 200), 1.4)
    dirt = ss(.1, .9, fbm(name + "d", 4, oct=3))
    col = tone(b, .08 * roll - .20 * WEAR * dirt - .12 * ck)
    col = mix(col, tone(rgb("9AA19D"), .3 * fbm(name + "g", 80, oct=2)), chip * .8)
    save(name, col, 1.4 * roll - 4 * chip - 2 * ck, .5 + .3 * chip + .08 * roll, k=.5)


def asphalt(name):
    b = base_hex(name)
    big = fbm(name, 3, oct=3)
    e, f1, i = cells(name, 74)
    stone = ss(.5, .2, f1) * (per_id(name, i, 0, 1) > .45)
    seal = cracks(name + "tar", 1, (300, 560), 9, .28)
    seal = ss(.25, .6, blur(seal, 3))
    ck = cracks(name, 1, (150, 300), 2)
    t = .24 * big + .10 * stone * per_id(name + "s", i, .1, 1) - .12 * ck + .04 * fbm(name + "f", 200, oct=1)
    col = mix(tone(b, t), rgb("34363F"), seal * .3)
    h = 1.4 * stone * (1 - seal) - 4 * ck + 2.2 * seal
    save(name, col, blur(h, .8), .82 - .28 * seal + .05 * big, k=.6)


def concrete(name):
    b = base_hex(name)
    big = fbm(name, 3, oct=4)
    form = fbm(name + "form", 40, 3, 2)                       # board-form texture, soft
    seam = np.minimum(np.abs(np.mod(W * 2 + .25, 1) - .5), 1) * N / 2
    seam = ss(5, 1.5, seam + 2 * noise(name + "sw", 24))
    bug = np.zeros((N, N), F)
    r, p = rng(name), Pen()
    for _ in range(12):
        p.dot(*r.uniform(0, N, 2), r.uniform(1.5, 5))
    bug = p.get(.7)
    e = fbm(name + "chip", 6, oct=5, gain=.6)
    lim = np.quantile(e, rare(.991))
    chip = ss(lim, lim + .04, e)
    rim = ss(lim - .06, lim, e) - chip
    stain = ss(.0, .9, fbm(name + "st", 9, 2, 3)) * ss(-.3, .7, noise(name + "sb", 3))
    ck = cracks(name, 1, (140, 300), 1.8)
    t = .26 * big + .05 * form - .24 * WEAR * stain - .22 * seam - .3 * bug + .12 * rim - .25 * ck
    col = tone(b, t)
    col = mix(col, tone(rgb("A08D77"), .4 * fbm(name + "in", 60, oct=2) - .1), chip * .75)
    col = mix(col, rgb("8E8F6E"), .16 * WEAR * ss(.3, 1, fbm(name + "mo", 5, oct=3)))
    h = .8 * form + 1.5 * big - 3 * seam - 3 * bug - 5 * chip * (1 - .25 * fbm(name + "in", 60, oct=2)) - 4 * ck
    save(name, col, blur(h, .8), .80 + .1 * chip - .06 * big, k=.62)


def paver_layout(key, rows, cuts):
    out, r = [], rng(key)
    y = 0
    for hgt, cs in zip(rows, cuts):
        off = r.uniform(0, 1)
        x = off
        for c in cs:
            out.append((x, y, x + c, y + hgt))
            x += c
        y += hgt
    return out


def paver_stone(name):
    wx, wy = 7 * fbm(name + "wx", 7, oct=3), 7 * fbm(name + "wy", 7, oct=3)
    rects = paver_layout(name + "7", (.40, .25, .35), ((.42, .58), (.30, .40, .30), (.55, .45)))
    d, i = slabs(rects, 26, wx, wy)
    nick = fbm(name + "nick", 20, oct=4, gain=.6)
    d = d - 9 - 9 * ss(.25, .8, nick)
    stone = ss(-1.5, 2.5, d)
    bevel = ss(0, 20, d)
    big, mid = fbm(name, 4, oct=3), fbm(name + "m", 13, oct=3)
    t1, tx, ty = per_id(name + "a", i), per_id(name + "b", i), per_id(name + "c", i)
    lx = ss(-1, 1, tx * (U - .5) * 4 + ty * (W - .5) * 4) - .5
    facet = ss(-.06, .06, fbm(name + "f", 6, oct=2)) - .5      # broad chiselled planes
    pit = ss(.66, .85, fbm(name + "pit", 38, oct=3)) * stone
    ck = cracks(name, 1, (120, 260), 2.6, .42) * stone
    rimlight = ss(1, 6, d) * ss(20, 8, d)
    t = .13 * t1 + .22 * big + .06 * mid + .14 * facet + .26 * rimlight - .12 * pit - .4 * ck
    base = np.stack([rgb("9C9A93"), rgb("A39C8D"), rgb("8F949A"), rgb("A6A096")])[(per_id(name + "h", i, 0, 3.99)).astype(int)]
    col = tone(base, t)
    sand = ss(.15, .75, fbm(name + "sand", 4, oct=4))
    col = mix(col, tone(rgb("C9B189"), .2 * mid), sand * .22)
    gap = tone(rgb("5B5344"), .35 * fbm(name + "gap", 60, oct=2) - .1)
    moss = ss(.25, .6, fbm(name + "moss", 5, oct=3))
    tuft = fbm(name + "tuft", 80, oct=2)
    gap = mix(gap, tone(rgb("66803A"), .5 * tuft), moss)
    creep = moss * ss(17, 0, d + 10 * nick)
    col = mix(gap, mix(col, tone(rgb("7C9A3E"), .4 * tuft), creep * .6), stone)
    h = 11 * bevel * stone + 1.6 * facet + 2.5 * lx + 1.2 * mid - 2.5 * pit - 5 * ck + (1 - stone) * moss * (3 + 2 * tuft)
    save(name, col, blur(h, .9), .78 + .12 * (1 - stone) - .10 * bevel + .06 * mid, k=.62)


def sand_court(name):
    b = base_hex(name)
    big, mid = fbm(name, 3, oct=3), fbm(name + "m", 11, oct=3)
    rip = np.sin((W * 22 + .55 * fbm(name + "w", 4, oct=2) + .12 * mid) * 2 * math.pi) * ss(-.1, .6, noise(name + "ra", 3))
    drag = strokes(name, 22, (90, 340), (8, 24), .8, soft=5)
    r, p, q = rng(name), Pen(), Pen()
    for _ in range(70):
        x, y, s = *r.uniform(0, N, 2), r.uniform(1.6, 5)
        p.dot(x, y, s)
        q.dot(x + s * .5, y + s * .7, s)
    peb, sh = p.get(.6), q.get(1.2)
    grain = fbm(name + "g", 256, oct=1)
    t = .24 * big + .12 * mid + .09 * rip - .16 * drag + .05 * grain - .35 * sh * (1 - peb) + .28 * peb
    col = mix(tone(b, t), tone(rgb("A98D67"), .4 * mid), peb * .6)
    save(name, col, blur(1.6 * rip + 2 * mid - 3.5 * drag + 3 * peb + .3 * grain, .9), .9, k=.6)


def soil(name):
    b = base_hex(name)
    w1, w2 = .25 * fbm(name + "w", 14), .25 * fbm(name + "w2", 14)
    e, f1, i = cells(name, 15, wx=w1, wy=w2)
    e2, f2, i2 = cells(name + "s", 40, wx=w1 * 2, wy=w2 * 2)
    clump, small = ss(.02, .4, e), ss(.02, .45, e2)
    r, p = rng(name), Pen()
    for _ in range(46):
        x, y, s = *r.uniform(0, N, 2), r.uniform(4, 11)
        a = r.uniform(0, 6.28)
        p.poly([(x + s * (1.2 + .3 * r.uniform()) * math.cos(a + k), y + s * .9 * math.sin(a + k)) for k in np.linspace(0, 6.28, 8)[:-1]])
    peb = p.get(.8)
    root = strokes(name, 9, (90, 260), (2.5, 5), 1.6, soft=.6)
    t = .30 * per_id(name, i) + .5 * (clump - .75) + .14 * per_id(name + "x", i2) + .25 * (small - .7) + .15 * fbm(name + "b", 4)
    col = tone(b, t)
    col = mix(col, tone(rgb("8C7A68"), .3 * fbm(name + "p", 40)), peb * .85)
    col = mix(col, rgb("9A754A"), root * .6)
    save(name, col, blur(8 * np.sqrt(clump) + 3 * small + 5 * peb + 3 * root, 1.1), .93, k=.6)


def snow(name):
    b = base_hex(name)
    d = fbm(name, 4, 5, 3)
    crust = fbm(name + "c", 18, oct=3)
    e, f1, i = cells(name, 64)
    sp = ss(.16, .05, f1) * (per_id(name, i, 0, 1) > .8)
    lee = np.roll(d, 26, 0) - d
    col = b + np.array([.55, .38, .12], F) * np.clip(-.30 * lee[..., None] + .10 * d[..., None] - .05, -.4, .1) + sp[..., None] * .06
    save(name, col, blur(9 * d + 1.6 * crust + .8 * sp, 1), .62 + .1 * crust - .4 * sp, k=.6)


# ---------------------------------------------------------------- masonry
def brick_rects(nx, ny):
    out = []
    for j in range(ny):
        for i in range(nx):
            x = (i + (.5 if j % 2 else 0)) / nx
            out.append((x, j / ny, x + 1 / nx, (j + 1) / ny))
    return out


def brickwork(name, nx=4, ny=10, gap=7):
    wx, wy = 3.5 * fbm(name + "wx", 12, oct=3), 3.5 * fbm(name + "wy", 12, oct=3)
    d, i = slabs(brick_rects(nx, ny), 13, wx, wy)
    nick = fbm(name + "n", 24, oct=4, gain=.6)
    d = d - gap - 9 * ss(.35, .9, nick)
    return d, i, nick


def brick_red(name):
    b = base_hex(name)
    d, i, nick = brickwork(name)
    st, bev = ss(-1, 2, d), ss(0, 12, d)
    mid = fbm(name + "m", 9, 14, 3)
    pit = ss(.5, .8, fbm(name + "p", 40, oct=2))
    hue = per_id(name + "h", i, 0, 1)
    base = mix(mix(np.broadcast_to(b, (N, N, 3)), rgb("C66A45"), ss(.55, .7, hue)), rgb("8E3F36"), ss(.22, .1, hue))
    t = .20 * per_id(name, i) + .20 * mid + .34 * ss(0, 5, d) * ss(15, 6, d) - .3 * pit + .1 * fbm(name + "b", 3)
    mortar = tone(rgb("C2AE98"), .3 * fbm(name + "mo", 50, oct=2) - .22)
    col = mix(mortar, tone(base, t), st)
    save(name, col, blur(9 * bev * st + 1.8 * mid - 2.5 * pit * st + 1.5 * per_id(name + "z", i) * st, .9), .82 + .1 * (1 - st), k=.6)


def brick_painted(name):
    b = base_hex(name)
    d, i, nick = brickwork(name, gap=5)
    st, bev = ss(-2, 4, d), ss(0, 12, d)
    mid = fbm(name + "m", 6, 9, 3)
    e = fbm(name + "peel", 5, oct=5, gain=.6) + .10 * (bev - .5)
    lim = np.quantile(e, .996)
    peel = ss(lim, lim + .04, e)
    rim = ss(lim - .04, lim, e) - peel
    drip = ss(.2, .9, fbm(name + "dr", 26, 2, 2)) * ss(0, .8, noise(name + "db", 4))
    t = .10 * per_id(name, i) + .14 * mid + .22 * ss(0, 5, d) * ss(15, 6, d) - .20 * (1 - st) - .16 * WEAR * drip + .12 * rim
    raw = mix(tone(rgb("B9A690"), -.2 + .2 * nick), tone(rgb("B4553C"), .25 * per_id(name + "r", i) + .2 * mid), st)
    col = mix(tone(b, t), mix(raw, rgb("CDBFA8"), .7), peel * .6)
    save(name, col, blur(8 * bev + 1.2 * mid - 2 * peel, .9), .68 + .2 * peel, k=.6)


def stucco(name):
    b = base_hex(name)
    wx, wy = 60 * fbm(name + "wx", 4, oct=2), 60 * fbm(name + "wy", 4, oct=2)
    trowel = warp(fbm(name + "t", 9, 26, 3), wx, wy)
    big = fbm(name + "b", 3, oct=3)
    fade = ss(-.2, .7, fbm(name + "f", 3, 2, 2))
    # rare chips: only the top of one low-frequency field survives
    e = fbm(name + "chip", 4, oct=5, gain=.58)
    lim = np.quantile(e, rare(.985))
    chip, rim = ss(lim, lim + .035, e), ss(lim - .10, lim, e) - ss(lim, lim + .035, e)
    ck = cracks(name, 1, (100, 240), 1.5)
    streak = ss(.25, 1, fbm(name + "s", 30, 2, 2)) * ss(.1, .9, noise(name + "sb", 4))
    t = .05 * trowel + .13 * big + .16 * (fade - .35) - .24 * WEAR * streak - .2 * ck + .10 * np.clip(rim, 0, 1)
    d, i, _ = brickwork("brick_red", 6, 15, 5)
    raw = mix(np.broadcast_to(rgb("D8CBB6"), (N, N, 3)), tone(b, .35 + .1 * per_id(name, i)), .55)     # bare plaster, no red brick
    col = mix(tone(b, t), raw * (.72 + .28 * ss(lim, lim + .12, e))[..., None], chip)
    h = 2.6 * trowel + 2 * big - 3 * ck - chip * (7 - 4 * ss(0, 8, d))
    save(name, col, blur(h, 1), .80 - .06 * trowel + .1 * chip, k=.24)


# ---------------------------------------------------------------- roofs
def roof_corrugated(name):
    b = base_hex(name)
    wave = np.sin(U * 12 * 2 * math.pi)
    lap = np.mod(W * 2 + .02 * 0, 1)
    sheet = (np.floor(W * 2) + 7 * np.floor(U * 2)).astype(int)
    lapsh = ss(.0, .05, lap)
    seam = ss(.012, .004, np.abs(np.mod(U * 2 + .5, 1) - .5))
    e = fbm(name + "r", 6, 3, 5, .6) + .35 * ss(.7, 1, lap)
    q = np.quantile(e, .95)
    rust = ss(q, q + .30, e)
    deep = ss(q + .3, q + .5, e)
    big = fbm(name, 4, 2, 3)
    p = Pen()
    for j in range(2):
        for i in range(12):
            p.dot((i + .25) / 12 * N, (j + .06) / 2 * N, 6)
    screw = p.get(.6)
    t = .30 * wave + .18 * big + .14 * per_id(name, sheet) - .5 * (1 - lapsh) - .4 * seam
    col = mix(tone(b, t), tone(rgb("8A4526"), .3 * wave + .4 * fbm(name + "rr", 30, oct=3)), rust * .6)
    col = mix(col, tone(rgb("5A2E20"), .25 * wave), deep * .5)
    col = mix(col, rgb("B9B4AE"), screw * .75)
    h = 13 * wave + 5 * lapsh - 3 * seam + 5 * screw - 1.0 * rust + fbm(name + "rr", 30, oct=3) * rust
    save(name, col, blur(h, .8), .50 + .36 * rust, metal=.45 * (1 - rust) + .4 * screw, k=.5)


def roof_tile(name):
    b = base_hex(name)
    nx, ny = 8, 8
    best_h, ids, edge = np.full((N, N), -1e9, F), np.zeros((N, N), int), np.zeros((N, N), F)
    pw, ph = N / nx, N / ny
    wob = 3 * fbm(name + "w", 16, oct=2)
    for j in range(ny):
        shift = .5 * (j % 2)
        cx = np.mod(XX / pw + shift, 1) - .5                  # across one tile
        ix = np.mod(np.floor(XX / pw + shift), nx).astype(int)
        y = np.mod(YY + wob - j * ph + N / 2, N) - N / 2       # down from the top of this course
        tip = ph * 1.0 + ph * .42 * np.sqrt(np.clip(1 - (cx * 2) ** 2, 0, 1)) - ph * .12
        inside = (y > -ph * .5) & (y < tip)
        hh = np.where(inside, (y / ph) * 9 + 9 * np.sqrt(np.clip(1 - (cx * 1.9) ** 2, 0, 1)), -1e9)
        m = hh > best_h
        best_h[m] = hh[m]
        ids[m] = (j * nx + ix)[m]
        edge[m] = (tip - y)[m]
    h = blur(best_h, 1.2)
    mid = fbm(name, 12, oct=3)
    lip = ss(16, 6, edge) * ss(0, 4, edge)
    t = .26 * per_id(name, ids) + .16 * mid + .34 * lip + .06 * cavity(h, 14)
    t = t - .55 * ss(0, 9, blur(best_h, 9) - best_h)
    moss = ss(.45, .8, fbm(name + "mo", 5, oct=4))
    col = mix(tone(b, t), tone(rgb("7F8447"), .4 * mid), moss * .4)
    save(name, col, h, .74 + .08 * mid, k=.5)


# ---------------------------------------------------------------- wood
def wood(name, boards, rings, gap=3.0, knots=.6, contrast=1.0, stagger=False, wear=.0, rough=.62):
    b = base_hex(name)
    r = rng(name)
    t, h, sat = np.zeros((N, N), F), np.zeros((N, N), F), np.zeros((N, N), F)
    wn = [fbm(name + "w0", 4, 2, 3), fbm(name + "w1", 9, 3, 2)]
    fib = fbm(name + "fib", 256, 10, 1)
    bw = N / boards
    for k in range(boards):
        c0, c1 = int(round(k * bw)), int(round((k + 1) * bw))
        off = int(r.integers(0, N))
        x = (XX[:, c0:c1] - k * bw) / bw                        # 0..1 across
        yy = np.mod(YY[:, c0:c1] + off, N)
        n0 = np.roll(wn[0], off, 0)[:, c0:c1]
        n1 = np.roll(wn[1], off, 0)[:, c0:c1]
        f = (x + r.uniform(-.3, .3)) * rings + 1.5 * n0 + .35 * n1
        kn = np.zeros_like(x)
        for _ in range(1 + int(r.uniform() < knots) if knots else 0):
            if r.uniform() > knots + .15:
                continue
            kx, ky, R = r.uniform(.28, .72), r.uniform(0, N), r.uniform(.20, .30)
            dy = (np.mod(yy - ky + N / 2, N) - N / 2) / bw
            d = np.hypot((x - kx), dy * .42)
            w = np.exp(-(d / R) ** 2 * 1.3)
            f = f * (1 - w) + (d * rings * 1.9 + .2 * n1) * w
            kn = np.maximum(kn, ss(.075, .035, d))
        p = f - np.floor(f)
        aa = ss(0, .10, p)                                      # crisp start, soft tail: painted grain
        line = p ** 2.6 * aa + (1 - aa) * .55
        tb = r.uniform(-1, 1)
        tt = contrast * (.20 - .62 * line) + .17 * tb + .16 * n0 + .05 * fib[:, c0:c1] - .75 * kn
        hh = -2.4 * line + .4 * fib[:, c0:c1] - 1.5 * kn
        ex = np.minimum(x, 1 - x) * bw
        if stagger:
            jy = np.abs(np.mod(yy - r.uniform(0, N) + N / 2, N) - N / 2)
            ex = np.minimum(ex, jy)
        ex = ex + 1.5 * n1
        if gap:
            g = ss(gap + 1.5, gap - 1, ex)
            hl = ss(gap + 1, gap + 4, ex) * ss(gap + 13, gap + 5, ex)
            tt = tt * (1 - g) - .95 * g + .26 * hl
            hh = hh - 7 * ss(gap + 6, gap - 1, ex)
        t[:, c0:c1], h[:, c0:c1], sat[:, c0:c1] = tt, hh, tb
    if wear:
        s = strokes(name, int(26 * wear), (30, 150), (1.5, 4), .5, math.pi / 2, .8, .7)
        dent = ss(.55, .75, fbm(name + "dent", 12, oct=3))
        t = t + .34 * s - .22 * dent * wear
        h = h - 1.6 * s - 2 * dent * wear
    t = t + .10 * fbm(name + "wash", 3, oct=2)
    warmth = np.stack([.035 * sat, .0 * sat, -.03 * sat], -1)
    save(name, tone(b, t) + warmth, blur(h, .7), rough - .10 * t, k=.6)


# ---------------------------------------------------------------- metal and manufactured
def enamel(name):
    b = base_hex(name)
    big = fbm(name, 3, oct=2)
    peel = fbm(name + "op", 60, oct=1)
    e = fbm(name + "chip", 8, oct=5, gain=.62)
    lim = np.quantile(e, rare(.985))
    chip = ss(lim, lim + .03, e)
    rim = np.clip(ss(lim - .07, lim - .01, e) - chip, 0, 1)
    scr = strokes(name, 20, (40, 230), (1, 2.4), .3, soft=.5) * ss(-.3, .4, noise(name + "sm", 8))
    grime = ss(.1, .9, fbm(name + "gr", 7, 3, 3))
    col = tone(b, .12 * big - .12 * WEAR * grime + WEAR * (.34 * rim + .32 * scr))
    steel = tone(rgb("8D939C"), .5 * fbm(name + "st", 26, oct=3))
    steel = mix(steel, rgb("8A5236"), .55 * ss(.0, .7, fbm(name + "ru", 20, oct=3)))
    col = mix(col, steel, chip)
    save(name, col, .5 * peel - 3 * chip + .6 * rim - .3 * scr, .36 + .14 * grime + .22 * chip + .18 * scr, metal=.75 * chip, k=.6)


def bare_metal(name, warm=False):
    b = base_hex(name)
    big = fbm(name, 3, oct=3)
    brush = fbm(name + "br", 3, 190, 2)
    scr = strokes(name, 34, (40, 260), (1, 2.2), .3, soft=.5)
    blot = ss(.2, .8, fbm(name + "bl", 6, oct=4))
    t = .20 * big + .08 * brush + WEAR * (.28 * scr - .30 * blot)
    col = tone(b, t)
    if warm:
        col = mix(col, tone(rgb("8F6A35"), .2 * big), .4 * WEAR * blot)
    save(name, col, .6 * brush - .3 * scr + .5 * big, .38 + .12 * brush * .5 + .22 * blot + .08 * scr, metal=.88 - .25 * blot, k=.5)


def hazard(name):
    n = 3
    wob = .035 * fbm(name + "w", 9, oct=3)
    p = np.mod((U - W) * n + wob, 1)
    aa = .008
    navy = ss(.5 - aa, .5 + aa, p) * ss(1, 1 - aa, p) + ss(aa, 0, p) * .5
    big, grime = fbm(name, 3, oct=3), ss(.1, .9, fbm(name + "g", 6, oct=4))
    e = fbm(name + "c", 9, oct=5, gain=.62) + .16 * ss(.05, .0, np.minimum(np.abs(p - .5), np.minimum(p, 1 - p)))
    lim = np.quantile(e, rare(.978))
    chip = ss(lim, lim + .03, e)
    rim = np.clip(ss(lim - .07, lim, e) - chip, 0, 1)
    scr = strokes(name, 30, (50, 260), (1.2, 4), .4, soft=.7)
    t = .14 * big + WEAR * (-.20 * grime + .3 * rim + .28 * scr)
    col = mix(tone(rgb("F7B526"), t), tone(rgb("25304F"), t + .05), navy)
    col = mix(col, tone(rgb("8B8983"), .5 * fbm(name + "st", 30, oct=2)), chip)
    save(name, col, 1.2 * navy - 3 * chip - scr + .5 * rim, .46 + .12 * grime + .2 * chip + .1 * scr, metal=.5 * chip, k=.6, match=0)


def chainlink(name):
    n, hw = 6, 7.8
    b = base_hex(name)
    a, c = np.mod((U + W) * n, 1), np.mod((U - W) * n, 1)
    px = N / n / math.sqrt(2)
    # each wire bends slightly around its neighbour
    k = np.sin((U - W) * n * 2 * math.pi)
    k2 = np.sin((U + W) * n * 2 * math.pi)
    da = (a - .5) * px + 1.8 * k
    dc = (c - .5) * px - 1.8 * k2
    ha = np.sqrt(np.clip(1 - (da / hw) ** 2, 0, 1)) * hw * .8 + 2.5 * np.sin((U - W) * n * math.pi * 2 + 1.57)
    hc = np.sqrt(np.clip(1 - (dc / hw) ** 2, 0, 1)) * hw * .8 + 2.5 * np.sin((U + W) * n * math.pi * 2 + 1.57 + math.pi)
    ia, ic = np.abs(da) < hw, np.abs(dc) < hw
    top_a = np.where(ia, ha, -99) >= np.where(ic, hc, -99)
    h = np.maximum(np.where(ia, ha, -4), np.where(ic, hc, -4))
    dist = np.minimum(np.abs(da), np.abs(dc))
    alpha = np.clip(hw - dist + .5, 0, 1)
    side = np.where(top_a, da, dc) / hw
    rust = WEAR * ss(.35, .7, fbm(name, 6, oct=3))
    shade = .30 - .55 * np.clip(np.abs(side), 0, 1.0) ** 2 + .18 * fbm(name + "b", 5, oct=2)
    under = ((~top_a) & ia) | (top_a & ic)
    shade = shade - .3 * under
    col = mix(tone(b, shade), tone(rgb("9A6440"), shade), rust * .45)
    save(name, col, blur(h, .8), .42 + .3 * rust, metal=.7 * (1 - rust), k=.8, alpha=alpha, match=.5)


def rubber_black(name):
    b = base_hex(name)
    big = fbm(name, 4, oct=3)
    e, f1, i = cells(name, 52)
    scr = strokes(name, 22, (30, 200), (1.5, 6), .7, soft=1)
    dust = ss(.0, .8, fbm(name + "d", 5, oct=4))
    col = mix(tone(b, .25 * big + .2 * scr + .08 * ss(.5, .1, f1)), rgb("7A7268"), WEAR * (.20 * dust + .12 * scr))
    save(name, col, 1.6 * ss(.55, .1, f1) - scr, .72 + .16 * dust, k=.6)


def plastic_white(name):
    b = base_hex(name)
    big = fbm(name, 3, oct=2)
    grime = ss(.2, .9, fbm(name + "g", 6, 4, 4))
    scr = strokes(name, 18, (30, 190), (1, 3), .5, soft=.7)
    col = mix(tone(b, .08 * big - .12 * scr), rgb("CFC6B4"), .38 * WEAR * grime)
    save(name, col, fbm(name + "op", 70, oct=1) * .15 - scr, .36 + .14 * grime + .16 * scr, k=.5)


def leather_brown(name):
    b = base_hex(name)
    w1 = .35 * fbm(name + "w", 16)
    e, f1, i = cells(name, 44, wx=w1, wy=-w1)
    peb = ss(.0, .35, e)
    crease = strokes(name, 14, (120, 420), (3, 7), 1.0, soft=1.6)
    big = fbm(name, 3, oct=3)
    rub = ss(.2, .8, fbm(name + "r", 4, oct=3))
    t = .24 * big + .22 * (peb - .8) + .08 * per_id(name, i) - .4 * crease + .28 * rub
    save(name, tone(b, t), blur(3.2 * peb - 3.5 * crease, 1), .52 - .12 * rub + .1 * (1 - peb), k=.6)


def fabric(name):
    b = base_hex(name)
    n = 56
    wob = .25 * fbm(name + "w", 10, oct=2)
    warp_, weft = U * n + wob, W * n + wob
    over = np.mod(np.floor(warp_) + np.floor(weft), 4) < 2        # 2/2 twill
    a = np.sin(np.mod(warp_, 1) * math.pi)
    c = np.sin(np.mod(weft, 1) * math.pi)
    th = np.where(over, a, c * .85)
    fold = fbm(name + "f", 3, 2, 3)
    pill = strokes(name, 40, (8, 30), (1, 2), 2, soft=.6)
    fade = ss(.1, .8, fbm(name + "fd", 5, oct=3))
    slub = noise(name + "sl", 56, 4) * .5 + noise(name + "sl2", 4, 56) * .5
    t = .30 * (th - .75) + .22 * fold + .12 * slub + .12 * fade + .16 * pill
    save(name, tone(b, t), blur(2.4 * th + 5 * fold, .7), .88, k=.55)


def carpet_grey(name):
    b = base_hex(name)
    w1 = .3 * fbm(name + "w", 12)
    e, f1, i = cells(name, 66, 66, .5, w1, -w1)
    tuft = ss(.62, .1, f1)
    big = fbm(name, 3, oct=3)
    nap = ss(-.05, .05, fbm(name + "nap", 4, oct=2)) - .5
    fleck = (per_id(name + "fl", i, 0, 1) > .93)
    t = .42 * (tuft - .6) + .15 * per_id(name, i) + .14 * big + .14 * nap
    col = mix(tone(b, t), tone(rgb("5C7FA8"), t), fleck * .6)
    save(name, col, blur(4.5 * tuft, .8), .95, k=.55)


def terracotta(name):
    b = base_hex(name)
    big = fbm(name, 3, oct=3)
    ring = fbm(name + "r", 2, 34, 2)
    ring2 = np.sin((W * 14 + .10 * fbm(name + "rw", 3)) * 2 * math.pi)
    salt = ss(.25, .8, fbm(name + "s", 5, 4, 4))
    e = fbm(name + "c", 8, oct=5, gain=.6)
    lim = np.quantile(e, rare(.985))
    chip = ss(lim, lim + .03, e)
    t = .24 * big + .12 * ring + .08 * ring2 + .3 * np.clip(ss(lim - .07, lim, e) - chip, 0, 1)
    col = mix(tone(b, t), rgb("E6C9AE"), .30 * WEAR * salt)
    col = mix(col, tone(rgb("D98B5E"), .3 * ring), chip * .8)
    save(name, col, blur(1.6 * ring + 1.8 * ring2 - 4 * chip, 1), .80 + .06 * salt, k=.6)


def glass_window(name):
    b = base_hex(name)
    # painted sky reflection: broad diagonal bands plus cloud shapes
    d = np.mod((U * 1 - W * 1) + .05 * fbm(name + "w", 3), 1)
    band = ss(.16, .20, d) * ss(.40, .36, d) + .6 * ss(.46, .48, d) * ss(.55, .53, d)
    cloud = ss(-.1, .6, fbm(name, 3, 4, 2))
    dirt = ss(.2, 1, fbm(name + "d", 6, 4, 4))
    col = tone(b, .30 * cloud + .30 * band - .18 + .12 * fbm(name + "b", 2, oct=2))
    save(name, col, fbm(name + "n", 5, oct=1) * 1.5, .10 + .16 * dirt, metal=np.full((N, N), .15, F), k=.4)


def window_warm(name):
    b = base_hex(name)
    fold = np.sin((U * 14 + .7 * fbm(name + "w", 3, 2)) * 2 * math.pi)
    glow = fbm(name, 3, 2, 3)
    col = tone(b, .16 * glow + .06 * fold + .05) * (1 + .06 * glow)[..., None]
    save(name, col, 1.5 * fold, .5, k=.4)


def bulb_warm(name):
    b = base_hex(name)
    g = fbm(name, 5, oct=2)
    save(name, tone(b, .22 + .22 * g), g, .3, k=.2)


# ---------------------------------------------------------------- plants
def leaf_broad(name):
    b = base_hex(name)
    v = 1 - W
    x = U - .5
    ax = np.abs(x)
    side = (x > 0) * .5
    wob = .012 * fbm(name + "w", 5, oct=2)
    q = (v - .62 * ax - .55 * ax ** 2 + wob) * 9 + side
    fr = np.mod(q, 1)
    dv = np.minimum(fr, 1 - fr) / 9                          # distance to a side vein, in leaf units
    vein = ss(.0085 * (1.25 - 2 * ax) + .004, .001, dv)
    mid = ss(.026, .012, ax * (1 + .6 * v))
    puff = np.sin(fr * math.pi) ** .7
    fine = ss(.35, .0, cells(name, 34, wx=.4 * wob * 30)[0])
    edge = ss(.40, .495, ax) + ss(.955, 1, v) * .5
    big = fbm(name, 3, oct=3)
    spot = ss(.62, .8, fbm(name + "sp", 14, oct=2))
    t = .28 * (puff - .6) + .20 * big + .42 * edge - .06 * fine - .15 * ss(.16, 0, ax) - .12 * spot
    col = tone(b, t)
    col = mix(col, tone(rgb("8FC94F"), .1 * big), .28 * edge + .22 * ss(.2, .8, fbm(name + "y", 3)))
    col = mix(col, rgb("B9DD7B"), np.clip(vein * .55 + mid * .85, 0, 1))
    h = 6 * puff * (1 - mid) - 3 * vein + 7 * mid - .8 * fine
    save(name, col, blur(h, 1.4), .48 + .1 * big, k=.6)


def bark(name):
    b = base_hex(name)
    w1, w2 = .55 * fbm(name + "w", 6, 4, 3), .35 * fbm(name + "w2", 6, 5, 3)
    e, f1, i = cells(name, 8, 4, .9, w1, w2)
    plate = ss(.04, .26, e)
    groove = 1 - plate
    lines = warp(fbm(name + "l", 40, 4, 3), 30 * w1, 0)
    step = ss(-.08, .08, fbm(name + "st", 9, 12, 2)) - .5
    lit = np.clip(np.roll(plate, 5, 1) - np.roll(plate, -5, 1), -1, 1)
    t = .22 * per_id(name, i) + .28 * lines + .20 * step - .85 * groove + .30 * np.abs(lit) * plate
    moss = ss(.4, .8, fbm(name + "m", 4, oct=3)) * plate
    col = mix(tone(b, t), tone(rgb("6E8142"), .5 * lines), moss * .35)
    save(name, col, blur(14 * np.sqrt(plate) + 2.5 * lines + 2 * step, 1.1), .9, k=.55)


def needles(name):
    S = 2
    r = rng(name)
    im = Image.new("RGB", (N * S, N * S), (47, 127, 75))
    al, ht = Image.new("L", im.size, 0), Image.new("L", im.size, 0)
    dc, da, dh = ImageDraw.Draw(im), ImageDraw.Draw(al), ImageDraw.Draw(ht)
    b = base_hex(name)

    def needle(x, y, a, L, w, t, z):
        c = tone(np.broadcast_to(b, (1, 1, 3)), np.full((1, 1), t, F))[0, 0]
        c = tuple(int(255 * v) for v in np.clip(c + np.array([.10, .04, -.02]) * max(t, 0), 0, 1))
        ca, sa = math.cos(a), math.sin(a)
        pts = [(x - sa * w * .5, y + ca * w * .5), (x + ca * L * .55 - sa * w * .62, y + sa * L * .55 + ca * w * .62),
               (x + ca * L, y + sa * L), (x + ca * L * .55 + sa * w * .62, y + sa * L * .55 - ca * w * .62), (x + sa * w * .5, y - ca * w * .5)]
        for d, f in ((dc, c), (da, 255), (dh, z)):
            d.polygon([(p * S, q * S) for p, q in pts], fill=f)
        dc.line([(x * S, y * S), ((x + ca * L * .85) * S, (y + sa * L * .85) * S)], fill=tuple(min(255, int(v * 1.16 + 5)) for v in c), width=S)

    def twig(x, y, a, L, layer, wd=7):
        n = int(L / 6.5)
        droop = r.uniform(.05, .28) * (1 if math.cos(a) > 0 else -1)
        pts = []
        for i in range(n):
            f = i / n
            pts.append((x, y, a + droop * f))
            x += math.cos(a + droop * f) * L / n
            y += math.sin(a + droop * f) * L / n
        if len(pts) > 1:
            for d, c in ((dc, (112, 78, 50)), (da, 255), (dh, 90)):
                d.line([(p[0] * S, p[1] * S) for p in pts], fill=c, width=int(wd * S))
        for i, (px, py, pa) in enumerate(pts):
            f = i / n
            for s in (-1, 1):
                ang = pa + s * (.85 - .45 * f + r.normal(0, .10))
                t = -.55 + .42 * layer + .30 * f + r.normal(0, .13)
                needle(px, py, ang, (54 - 20 * f) * r.uniform(.85, 1.1), 7.2, t, int(90 + 60 * layer + 40 * f))
        needle(*pts[-1][:2], pts[-1][2], 42, 8, .5, 220)

    for layer in (0, 1, 2):
        cnt = (8, 9, 7)[layer]
        for i in range(cnt):
            f = (i + (.0, .5, .25)[layer]) / cnt
            y = 905 - 740 * f
            Ls = (395 - 250 * f) * (1, .92, .66)[layer]
            for s in (-1, 1):
                a = -math.pi / 2 + s * (1.06 - .35 * f + r.normal(0, .05))
                twig(512, y + r.uniform(-12, 12), a, Ls * r.uniform(.9, 1.02), layer)
    twig(512, 985, -math.pi / 2, 890, 2, 13)
    A = np.asarray(al.resize((N, N), Image.LANCZOS), F) / 255
    C = np.asarray(im.resize((N, N), Image.BOX), F) / 255
    H = np.asarray(ht.resize((N, N), Image.BOX), F) / 255 * 9
    A[:4], A[-4:], A[:, :4], A[:, -4:] = 0, 0, 0, 0
    idx = distance_transform_edt(A < .9, return_distances=False, return_indices=True)
    C = C[idx[0], idx[1]]
    far = distance_transform_edt(A < .5)
    C = mix(C, b, ss(6, 40, far))
    save(name, C, blur(H, 1), .72, k=.5, alpha=A, match=.5)


# ---------------------------------------------------------------- murals: painted for 2:1 walls, stored squeezed to 1024 x 1024
MW, MH = 2048, 1024
MY, MX = np.meshgrid(np.arange(MH, dtype=F), np.arange(MW, dtype=F), indexing="ij")
INK = rgb("17233F")


class Wall:
    def __init__(self, img):
        self.c = np.ascontiguousarray(img.astype(F))

    def put(self, a, col, box=None):
        y0, y1, x0, x1 = box or (0, MH, 0, MW)
        reg = self.c[y0:y1, x0:x1]
        col = np.asarray(col, F)
        self.c[y0:y1, x0:x1] = reg * (1 - a[..., None]) + col * a[..., None]

    def shape(self, polys, fill, ink=9, inkcol=INK, holes=(), drop=None, grow=0):
        """Filled polygons with an even outline. fill: colour, or f(x, y, inside_distance, bbox) -> rgb array."""
        pts = np.concatenate([np.asarray(p, float) for p in polys])
        pad = int(ink + grow + (max(map(abs, drop[0])) if drop else 0) + 6)
        x0, y0 = np.maximum(np.floor(pts.min(0)).astype(int) - pad, 0)
        x1, y1 = np.minimum(np.ceil(pts.max(0)).astype(int) + pad, [MW, MH])
        if x1 <= x0 or y1 <= y0:
            return
        im = Image.new("L", (int(x1 - x0) * 2, int(y1 - y0) * 2), 0)
        d = ImageDraw.Draw(im)
        for p in polys:
            d.polygon([((x - x0) * 2, (y - y0) * 2) for x, y in p], fill=255)
        for p in holes:
            d.polygon([((x - x0) * 2, (y - y0) * 2) for x, y in p], fill=0)
        self.mask(np.asarray(im.resize((x1 - x0, y1 - y0), Image.BOX), F) / 255, (y0, y1, x0, x1), fill, ink, inkcol, drop, grow)

    def mask(self, m, box, fill, ink=9, inkcol=INK, drop=None, grow=0):
        inside, outside = distance_transform_edt(m > .5).astype(F), distance_transform_edt(m <= .5).astype(F)
        sd = np.where(m > .5, inside - .5, .5 - outside) + grow
        if drop:
            (dx, dy), dcol = drop
            n = int(max(abs(dx), abs(dy)) / 3) + 1
            ext = np.full_like(sd, -1e3)
            for i in range(1, n + 1):
                ext = np.maximum(ext, np.roll(sd, (int(dy * i / n), int(dx * i / n)), (0, 1)))
            self.put(np.clip(ext + ink + .5, 0, 1), inkcol, box)
            self.put(np.clip(ext + .5, 0, 1), dcol, box)
        if ink:
            self.put(np.clip(sd + ink + .5, 0, 1), inkcol, box)
        y0, y1, x0, x1 = box
        col = fill(MX[y0:y1, x0:x1], MY[y0:y1, x0:x1], sd, box) if callable(fill) else fill
        self.put(np.clip(sd + .5, 0, 1), col, box)


def rot(pts, cx, cy, a):
    c, s = math.cos(a), math.sin(a)
    return [(cx + x * c - y * s, cy + x * s + y * c) for x, y in pts]


def smooth_band(pts, w0, w1=None):
    """Polygon for a thick curved stroke, tapering w0 -> w1."""
    w1 = w0 if w1 is None else w1
    p = np.asarray(pts, float)
    t = np.gradient(p, axis=0)
    n = np.stack([-t[:, 1], t[:, 0]], 1) / (np.linalg.norm(t, axis=1, keepdims=True) + 1e-6)
    w = np.linspace(w0, w1, len(p))[:, None] / 2
    return list(map(tuple, p + n * w)) + list(map(tuple, (p - n * w)[::-1]))


def disc(cx, cy, r, ry=None, a=0, n=48):
    ry = ry or r
    return rot([(r * math.cos(t), ry * math.sin(t)) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)], cx, cy, a)


def star(cx, cy, R, a=0, n=5, k=.46):
    return rot([((R if i % 2 == 0 else R * k) * math.sin(i * math.pi / n), -(R if i % 2 == 0 else R * k) * math.cos(i * math.pi / n)) for i in range(2 * n)], cx, cy, a)


def grad(top, bot, key=None):
    a, b = rgb(top), rgb(bot)

    def f(x, y, sd, box):
        t = np.clip((y - y.min()) / max(1.0, float(np.ptp(y))), 0, 1)
        return mix(np.broadcast_to(a, (*t.shape, 3)), b, ss(.1, .9, t))
    return f


def balloon(w, cx, cy, R, a, hexcol, ink=11, string=None):
    b = rgb(hexcol)
    if string:
        s = np.linspace(0, 1, 60)
        x0, y0 = rot([(0, R * 1.42)], cx, cy, a)[0]
        px = x0 + (string[0] - x0) * s + 26 * np.sin(s * 9) * s * (1.2 - s)
        py = y0 + (string[1] - y0) * s
        w.shape([smooth_band(np.stack([px, py], 1), 9)], rgb("FFFFFF"), ink=6)
    out = []
    for t in np.linspace(0, 2 * math.pi, 80, endpoint=False):
        x, y = math.sin(t), -math.cos(t)
        if y > 0:
            out.append((R * x * (1 - .16 * y * y), R * 1.24 * y))
        else:
            out.append((R * x, R * 1.04 * y))
    knot = [(-R * .06, R * 1.18), (R * .06, R * 1.18), (R * .17, R * 1.42), (R * .02, R * 1.36), (-R * .17, R * 1.42)]
    w.shape([rot(knot, cx, cy, a)], b * .8, ink)

    def fill(x, y, sd, box):
        ca, sa = math.cos(-a), math.sin(-a)
        lx, ly = ((x - cx) * ca - (y - cy) * sa) / R, ((x - cx) * sa + (y - cy) * ca) / R
        d = np.hypot(lx + .30, ly + .38)
        col = mix(np.broadcast_to(np.clip(b * 1.08 + .05, 0, 1), (*d.shape, 3)), b * np.array([.62, .5, .74], F), ss(.75, 1.42, d))
        col = mix(col, np.clip(b + .30, 0, 1), .75 * ss(R * .13, R * .09, sd) * ss(R * .04, R * .06, sd) * ss(.1, .5, lx) * ss(.0, .4, ly))
        return col
    w.shape([rot(out, cx, cy, a)], fill, ink)
    hl = [(math.cos(t) * .66, math.sin(t) * .70) for t in np.linspace(math.pi * 1.06, math.pi * 1.44, 24)]
    p = np.asarray(rot([(x * R, y * R) for x, y in hl], cx, cy, a))
    w.shape([smooth_band(p, R * .15, R * .10), disc(*p[0], R * .075), disc(*p[-1], R * .05)], rgb("FFFFFF"), 0)
    q = rot([(-.60 * R, .16 * R)], cx, cy, a)[0]
    w.shape([disc(*q, R * .06)], rgb("FFFFFF"), 0)


def arc_bounce(w, x0, y0, spans, col, width=16, ink=7, dash=True):
    """Bounce path of thick dashes: every span is (length, height)."""
    pts = []
    for L, hgt in spans:
        for s in np.linspace(0, 1, 40, endpoint=False):
            pts.append((x0 + L * s, y0 - hgt * 4 * s * (1 - s)))
        x0 += L
    pts.append((x0, y0))
    p = np.asarray(pts)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])      # even dashes by true length
    q = np.arange(0, s[-1], 6.0)
    p = np.stack([np.interp(q, s, p[:, 0]), np.interp(q, s, p[:, 1])], 1)
    polys = [smooth_band(p[i:i + 8], width) for i in range(0, len(p) - 8, 13)] if dash else [smooth_band(p, width)]
    w.shape(polys, rgb(col), ink)


def drips(w, key, n, y0, col, x0=0, x1=MW, L=(40, 190), wd=(8, 20)):
    r = rng(key, "drip")
    for _ in range(n):
        x, l, d = r.uniform(x0, x1), r.uniform(*L), r.uniform(*wd)
        y = y0(x) if callable(y0) else y0
        w.shape([[(x - d / 2, y - 14), (x + d / 2, y - 14), (x + d * .4, y + l), (x - d * .4, y + l)], disc(x, y + l, d * .62)], rgb(col), 0)


def splat(w, key, n, col, box, size=(3, 15)):
    r = rng(key, "splat")
    x0, x1, y0, y1 = box
    w.shape([disc(r.uniform(x0, x1), r.uniform(y0, y1), r.uniform(size[0] ** .5, size[1] ** .5) ** 2, n=18) for _ in range(n)], rgb(col), 0)


def halftone(w, col, cx, cy, R, step=30, a=.6):
    m = np.zeros((MH, MW), F)
    gx, gy = np.mod(MX + (np.floor(MY / step) % 2) * step / 2, step) - step / 2, np.mod(MY, step) - step / 2
    rad = step * .52 * ss(R, R * .15, np.hypot(MX - cx, MY - cy))
    m = np.clip(rad - np.hypot(gx, gy) + .5, 0, 1) * (rad > 1)
    w.put(m * a, rgb(col))


def rays(w, col, cx, cy, n, a=1.0, ph=0, twist=0.0):
    ang = np.arctan2(MY - cy, MX - cx)
    d = np.hypot(MX - cx, MY - cy)
    p = np.mod((ang + ph + twist * d / 1000) * n / (2 * math.pi), 1)
    aa = n / (2 * math.pi * np.maximum(d, 20)) * 1.5
    w.put(np.clip((.25 - np.abs(p - .5)) / aa + .5, 0, 1) * a, rgb(col))


# chunky block letters drawn as thick strokes in a 0..1 x 0..1.25 box
def _arc(cx, cy, rx, ry, a0, a1, n=20):
    return [(cx + rx * math.cos(t), cy + ry * math.sin(t)) for t in np.linspace(math.radians(a0), math.radians(a1), n)]


GLYPH = {
    "D": [[(.2, .17), (.2, 1.08)], [(.2, .17)] + _arc(.42, .625, .40, .455, -90, 90) + [(.2, 1.08)]],
    "O": [_arc(.5, .625, .36, .455, 0, 360, 40)],
    "N": [[(.16, 1.08), (.16, .17), (.82, 1.08), (.82, .17)]],
    "T": [[(.08, .17), (.92, .17)], [(.5, .17), (.5, 1.08)]],
    "R": [[(.2, 1.08), (.2, .17)] + _arc(.5, .42, .32, .25, -90, 90) + [(.2, .67)], [(.46, .67), (.84, 1.08)]],
    "P": [[(.2, 1.08), (.2, .17)] + _arc(.5, .44, .33, .27, -90, 90) + [(.2, .71)]],
    "I": [[(.5, .17), (.5, 1.08)]],
    "'": [[(.5, .06), (.42, .34)]],
}


def letter(w, ch, cx, cy, s, a, fill, ink=12, drop=((16, 18), INK), wt=.30):
    S = 2
    y0, y1, x0, x1 = max(0, int(cy - s)), min(MH, int(cy + s)), max(0, int(cx - s)), min(MW, int(cx + s))
    im = Image.new("L", ((x1 - x0) * S, (y1 - y0) * S), 0)
    d = ImageDraw.Draw(im)
    for st in GLYPH[ch]:
        p = [((x - x0) * S, (y - y0) * S) for x, y in rot([((u - .5) * s, (v - .625) * s) for u, v in st], cx, cy, a)]
        d.line(p, fill=255, width=int(wt * s * S), joint="curve")
        for q in p:
            r = wt * s * S / 2
            d.ellipse((q[0] - r, q[1] - r, q[0] + r, q[1] + r), fill=255)
    m = np.asarray(im.resize((x1 - x0, y1 - y0), Image.BOX), F) / 255
    f = grad(*fill)

    def paint(x, y, sd, box):
        c = f(x, y, sd, box)
        up = np.roll(sd, 7, 0)
        shine = ss(4, 7, sd) * ss(20, 16, sd) * ss(-2, -8, np.roll(sd, 13, 0) - sd)
        c = mix(c, np.ones(3, F), .8 * np.clip(shine, 0, 1))
        return c
    w.mask(m, (y0, y1, x0, x1), paint, ink, INK, drop)


def finish_mural(name, w):
    """Age it, put it on painted brick, squeeze to the square texture."""
    img = np.asarray(Image.fromarray((np.clip(w.c, 0, 1) * 255).astype(np.uint8)).resize((N, N), Image.LANCZOS), F) / 255
    d, i, nick = brickwork("mural", 8, 10, 3)            # wall is 2:1, so 8 squeezed bricks read as 4 per square
    st = ss(-2, 5, d)
    mid = fbm(name + "m", 8, 5, 3)
    e = fbm(name + "wear", 10, 6, 5, .62)
    lim = np.quantile(e, rare(.994))
    chip = ss(lim, lim + .03, e)
    shade = 1 + .06 * mid + .05 * per_id(name, i) - .10 * (1 - st)
    col = img * shade[..., None]
    fade = ss(.2, .9, fbm(name + "f", 4, 3, 3))
    col = mix(col, col * .82 + .17, .35 * WEAR * fade)
    col = mix(col, tone(rgb("C9BBA6"), .3 * nick), chip * .85)
    save(name, col, blur(6 * ss(0, 10, d) + mid - 2 * chip, .9), .62 + .2 * chip + .08 * fade, k=.45, match=0)


def cloud_puffs(w, key, n, y, col, ink=0, size=(50, 130)):
    r = rng(key, "cloud")
    polys = [disc(MW * (i + .5) / n + r.uniform(-30, 30), y + r.uniform(-20, 30), r.uniform(*size)) for i in range(n)]
    polys.append([(0, y), (MW, y), (MW, MH), (0, MH)])
    w.shape(polys, rgb(col) if isinstance(col, str) else col, ink)


def mural_1(name):
    w = Wall(mix(np.broadcast_to(rgb("F0508C"), (MH, MW, 3)), rgb("7B3FC4"), ss(100, 1000, MY + .12 * MX)))
    rays(w, "FF7FA9", 1010, 560, 22, .55, twist=.35)
    halftone(w, "FFC531", 260, 860, 640, 34, .8)
    halftone(w, "5DB4FF", 1860, 170, 620, 34, .8)
    # big splash cloud behind the words
    r = rng(name)
    blob = [disc(1010 + 850 * math.cos(t) * r.uniform(.86, 1.03), 520 + 350 * math.sin(t) * r.uniform(.88, 1.05), r.uniform(70, 130)) for t in np.linspace(0, 6.28, 26)]
    w.shape(blob + [disc(1010, 520, 850, 350)], grad("23386F", "17233F"), 14, rgb("12B5A6"))
    drips(w, name, 15, lambda x: 820 + 40 * math.cos((x - 1000) / 320), "12B5A6", 330, 1700, (50, 170), (12, 26))
    top, bot = ("FFF3B0", "FFB01F"), ("8CF5E4", "12B5A6")
    for ch, x, y, s, a in (("D", 420, 350, 300, -.10), ("O", 680, 318, 290, .05), ("N", 945, 330, 300, -.04), ("'", 1130, 300, 290, .10), ("T", 1275, 330, 300, .07)):
        letter(w, ch, x, y, s, a, top, drop=((18, 20), rgb("C2410C")))
    for ch, x, y, s, a in (("D", 545, 700, 290, .05), ("R", 795, 690, 290, -.06), ("P", 1262, 700, 290, .06)):
        letter(w, ch, x, y, s, a, bot, drop=((18, 20), rgb("0B5F6E")))
    for ch, x, y, s, a in (("I", 1505, 690, 290, -.05), ("T", 1680, 670, 300, .08)):
        letter(w, ch, x, y, s, a, ("FFC4D3", "FF3B4E"), drop=((18, 20), rgb("7A1634")))
    balloon(w, 1030, 680, 128, .06, "FF3B4E", 13, string=(1070, 1030))
    for x, y, R, a in ((130, 190, 95, .3), (1890, 760, 110, -.2), (1700, 140, 70, .2), (240, 560, 52, -.3), (1880, 440, 48, .2)):
        w.shape([star(x, y, R, a)], rgb("FFC531"), 10)
    splat(w, name, 60, "FFFFFF", (30, 2010, 30, 990), (2, 11))
    finish_mural(name, w)


def mural_2(name):
    w = Wall(mix(np.broadcast_to(rgb("49C2F2"), (MH, MW, 3)), rgb("1E6FD0"), ss(900, 0, MY)))
    # sun disc with bands, and concentric bounce ripples
    for R, c in ((430, "8FE0FF"), (350, "FFE38A"), (270, "FFC531")):
        w.shape([disc(1480, 520, R, n=90)], rgb(c), 0)
    halftone(w, "FF7A3D", 1480, 640, 300, 28, .8)
    cloud_puffs(w, name + "a", 11, 830, "BFEAFF", 0, (70, 150))
    cloud_puffs(w, name + "b", 9, 910, "FFFFFF", 0, (60, 130))
    # court: teal floor in simple perspective with a key
    w.shape([[(0, 1024), (0, 930), (2048, 930), (2048, 1024)]], rgb("12B5A6"), 10)
    w.shape([smooth_band([(x, 972 + 18 * math.cos(x / 500)) for x in range(0, 2060, 40)], 12)], rgb("FFFFFF"), 0)
    arc_bounce(w, -40, 965, ((560, 300), (520, 230), (440, 170), (360, 120), (300, 70)), "FFC531", 24, 9)
    balloon(w, 430, 420, 215, -.16, "FF3B4E", 14, string=(560, 900))
    balloon(w, 965, 330, 185, .10, "FFC531", 14, string=(900, 900))
    balloon(w, 1520, 440, 235, .14, "8A5CFF", 14, string=(1400, 900))
    for x, y, R, a in ((190, 170, 60, .2), (700, 170, 46, -.2), (1230, 150, 64, .1), (1850, 210, 78, .3), (1240, 640, 44, 0), (700, 690, 54, .3), (1900, 660, 52, -.2)):
        w.shape([star(x, y, R, a)], rgb("FFF3B0"), 9)
    splat(w, name, 46, "FFFFFF", (30, 2010, 30, 800), (2, 9))
    finish_mural(name, w)


def mural_3(name):
    w = Wall(mix(np.broadcast_to(rgb("FFC93C"), (MH, MW, 3)), rgb("F2711C"), ss(200, 1050, MY)))
    rays(w, "FFE27A", 1180, 380, 26, .75, .1)
    w.shape([[(0, 1024), (0, 760), (520, 700), (980, 800), (1500, 720), (2048, 800), (2048, 1024)]], grad("E23A4B", "8F1F5B"), 12)
    halftone(w, "FF8A5C", 1700, 1000, 520, 32, .7)
    # a gloved hand reaching up to keep the balloon in the air
    glove = grad("5DB4FF", "2563C9")
    arm = smooth_band([(560 + 9 * i, 1060 - 14 * i) for i in range(18)], 210, 165)
    cuff = smooth_band([(655, 905), (692, 850)], 262)
    w.shape([arm], grad("8A5CFF", "4B2BA8"), 13)
    fingers = [([(655, 690), (600, 610), (560, 520)], 92), ([(730, 640), (715, 530), (708, 425)], 94), ([(810, 640), (835, 535), (858, 432)], 94),
               ([(880, 690), (940, 610), (990, 540)], 88)]
    palm = [disc(775, 735, 150, 140, .1)]
    polys = list(palm)
    for f, wd in fingers:
        p = np.asarray(f, float)
        t = np.linspace(0, 2, 24)
        q = np.stack([np.interp(t, [0, 1, 2], p[:, 0]), np.interp(t, [0, 1, 2], p[:, 1])], 1)
        polys += [smooth_band(q, wd, wd * .86), disc(*q[-1], wd * .45), disc(*q[0], wd * .5)]
    thumb = np.asarray([(690, 800), (600, 790), (510, 740)], float)
    polys += [smooth_band(thumb, 96, 80), disc(*thumb[-1], 42), disc(*thumb[0], 48)]
    w.shape(polys, glove, 14)
    w.shape([cuff], rgb("FFFFFF"), 13)
    for f, wd in fingers:
        w.shape([smooth_band(np.asarray(f[1:], float) - [wd * .16, 0], wd * .15, wd * .10)], rgb("BFE4FF"), 0)
    w.shape([star(780, 740, 74, .15)], rgb("FFC531"), 9)
    balloon(w, 1180, 330, 250, .22, "FF3B4E", 15, string=(1330, 905))
    arc_bounce(w, 1400, 900, ((380, 330), (270, 180), (170, 80)), "FFFFFF", 24, 9)
    for x, y, R, a in ((160, 180, 100, -.2), (360, 400, 56, .3), (1660, 170, 76, .1), (1900, 330, 104, .25), (1560, 620, 44, .1)):
        w.shape([star(x, y, R, a)], rgb("12B5A6"), 10)
    splat(w, name, 60, "FFF3B0", (30, 2010, 30, 990), (2, 11))
    finish_mural(name, w)


def mural_4(name):
    w = Wall(mix(np.broadcast_to(rgb("6A45DA"), (MH, MW, 3)), rgb("2E2A7E"), ss(0, 1100, MY)))
    # slanted colour blocks like a repainted court
    for pts, c in (([(0, 0), (520, 0), (240, 1024), (0, 1024)], "8A5CFF"), ([(1700, 0), (2048, 0), (2048, 1024), (1420, 1024)], "FF4F93"),
                   ([(1560, 0), (1700, 0), (1420, 1024), (1280, 1024)], "FFC531")):
        w.shape([pts], rgb(c), 0)
    halftone(w, "5DB4FF", 300, 200, 640, 36, .55)
    halftone(w, "FFC531", 1900, 900, 520, 34, .8)
    for R, a in ((470, .0), (395, .13)):
        w.shape([star(960, 500, R, a, 13, .66)], rgb("FFFFFF") if R > 400 else grad("FFE27A", "FF8A1F"), 14)
    # popped balloon: torn rubber pieces flying out
    r = rng(name)
    for i in range(9):
        a = i / 9 * 2 * math.pi + r.uniform(-.15, .15)
        d = r.uniform(255, 330)
        cx, cy, s = 960 + d * 1.15 * math.cos(a), 500 + d * math.sin(a), r.uniform(62, 96)
        k = r.uniform(.4, .9)
        piece = [(-s, -s * .3), (-s * .2, -s * .75), (s * .7, -s * .45), (s * 1.05, s * .15), (s * .35, s * k * .6), (-s * .1, s * .28), (-s * .65, s * .6)]
        w.shape([rot(piece, cx, cy, a + r.uniform(-.4, .4))], grad("FF7A86", "D81F3C"), 10)
    w.shape([star(960, 500, 190, .2, 9, .55)], rgb("FFFFFF"), 11)
    w.shape([star(960, 500, 112, .5, 7, .55)], rgb("FF3B4E"), 9)
    # two survivors and their path
    balloon(w, 270, 420, 170, -.2, "12B5A6", 13, string=(390, 1010))
    balloon(w, 1760, 390, 185, .16, "2F9BFF", 13, string=(1660, 1010))
    arc_bounce(w, -60, 960, ((620, 250), (520, 170), (520, 170), (620, 250)), "4FE08A", 26, 10)
    for x, y, R, a in ((560, 130, 70, .2), (1380, 150, 60, -.1), (540, 800, 58, .3), (1400, 830, 70, .1), (90, 130, 52, 0), (1980, 160, 60, .3)):
        w.shape([star(x, y, R, a)], rgb("FFC531"), 10)
    splat(w, name, 60, "FFFFFF", (30, 2010, 30, 990), (2, 11))
    finish_mural(name, w)


# ---------------------------------------------------------------- enchanted fountain
def _stars(key, n, size, soft=.6):
    """Four-point painted stars plus round specks."""
    r, p = rng(key, "stars"), Pen()
    for i in range(n):
        x, y = r.uniform(0, N, 2)
        s = r.uniform(*size) * (2.4 if i % 9 == 0 else 1)
        if i % 3 == 0:
            p.poly([(x + (s if j % 2 == 0 else s * .26) * math.cos(j * math.pi / 4), y + (s if j % 2 == 0 else s * .26) * math.sin(j * math.pi / 4)) for j in range(8)])
        else:
            p.dot(x, y, s * .32, int(r.uniform(130, 255)))
    return p.get(soft)


def starwater(name):
    wx, wy = 95 * fbm(name + "wx", 3, oct=2), 95 * fbm(name + "wy", 3, oct=2)
    cloud = warp(fbm(name + "c", 3, oct=4), wx, wy)
    veil = warp(fbm(name + "v", 4, oct=3), wy, wx)
    deep = mix(rgb("23146E"), rgb("4A2BC4"), ss(-.5, .4, cloud))
    col = mix(deep, rgb("A04BF0"), .85 * ss(.08, .55, cloud))
    col = mix(col, rgb("17B9C4"), .85 * ss(.10, .50, veil))
    col = mix(col, rgb("FF8AD8"), .55 * ss(.42, .75, cloud))
    col = mix(col, rgb("9CFFF0"), .6 * ss(.46, .62, veil))
    st = _stars(name, 150, (7, 17))
    halo = np.clip(blur(st, 9) * 2.6, 0, 1)
    col = mix(mix(col, rgb("FFE08A"), .5 * halo), rgb("FFFBE6"), st)
    save(name, col, 3 * cloud + 2 * veil, .16, k=.5, match=0)


def mosaic(name):
    e, f1, i = cells(name, 21, jitter=.42, wx=.22 * noise(name + "wx", 7), wy=.22 * noise(name + "wy", 7))
    v = 1 - W
    wave = .40 + .13 * np.sin(U * 4 * math.pi)
    wave2 = .22 + .10 * np.sin(U * 4 * math.pi + 1.4)
    z = np.zeros((N, N), F)
    z = np.where(v < wave2, 1, z)
    z = np.where((v >= wave2) & (v < wave - .07), 2, z)
    z = np.where((v >= wave - .07) & (v < wave), 3, z)
    p = Pen()
    for cx, cy, s in ((.125, .72, 118), (.625, .72, 118)):
        p.poly([(cx * N + (s if j % 2 == 0 else s * .46) * math.sin(j * math.pi / 5), cy * N - (s if j % 2 == 0 else s * .46) * math.cos(j * math.pi / 5)) for j in range(10)])
    for cx, cy, s in ((.375, .78, 70), (.875, .78, 70)):
        p.dot(cx * N, cy * N, s)
    star = p.get()[::-1]                                   # drawn in V-up space
    z = np.where(star > .5, 4, z)
    z = np.where((v > .945) | (v < .055), 5, z)
    votes = np.stack([np.bincount(i.ravel(), (z == c).ravel().astype(float), int(i.max()) + 1) for c in range(6)])
    zone = votes.argmax(0)[i]                              # one colour per tile
    pal = np.stack([rgb(c) for c in ("5B34B8", "0E8F8C", "25BFB0", "F6B62E", "FFD65C", "F1E6CF")])
    col = pal[zone]
    col = mix(col, np.stack([rgb(c) for c in ("8A5CFF", "12B5A6", "5CE0D0", "FFC531", "FFF0B0", "FFFFFF")])[zone], (per_id(name + "alt", i) > .35) * .8)
    tile = ss(.07, .15, e)
    bev = ss(.07, .32, e)
    t = .26 * per_id(name + "t", i) + .22 * (bev - .6) + .10 * fbm(name + "b", 5, oct=3) + .2 * ss(.35, .1, f1) * (per_id(name + "g", i) > .2)
    lost = per_id(name + "lost", i, 0, 1) < .03
    tile = tile * (1 - lost)
    grout = tone(rgb("A89F94"), .4 * fbm(name + "gr", 40, oct=3) - .1)
    col = mix(grout, tone(col, t), tile)
    save(name, col, 5 * bev * tile + 1.2 * per_id(name + "h", i) * tile, .70 - .46 * tile, k=.8, match=0)


def crystal(name):
    v = 1 - W
    fac = np.floor(U * 12)
    ph = np.random.default_rng(5).uniform(-1, 1, 12).astype(F)[fac.astype(int) % 12]
    lean = np.mod(U * 12, 1)
    ramp = np.clip(v + .05 * ph + .05 * fbm(name + "r", 4, oct=2), 0, 1)
    col = mix(rgb("3A1C9A"), rgb("8A4DF5"), ss(.0, .38, ramp))
    col = mix(col, rgb("C48BFF"), ss(.32, .66, ramp))
    col = mix(col, rgb("FFD9FB"), ss(.66, .98, ramp))
    col = mix(col, rgb("35DCD8"), .55 * ss(.25, .8, fbm(name + "t", 3, 2, 3)) * ss(.9, .5, v))
    plane = ss(-.03, .03, np.sin((v * 5 + lean * 1.3 + ph * 3) * math.pi) - .55)       # inner fracture planes
    edge = ss(.86, .97, lean) + ss(.10, .02, lean) * .6
    t = .20 * ph + .30 * plane + .45 * edge
    save(name, tone(col, t), 2 * plane + 2 * edge, .14 + .1 * plane, k=.5, match=0)


def balloon_dream(name):
    v = 1 - W
    neb = warp(fbm(name + "c", 3, 3, 4), 70 * fbm(name + "wx", 3), 70 * fbm(name + "wy", 3))
    col = mix(rgb("38E0D6"), rgb("8E63FF"), ss(.10, .48, v + .06 * neb))
    col = mix(col, rgb("FF86D6"), ss(.60, .98, v + .06 * neb))
    a = .20 + .16 * ss(.0, .6, neb) + .55 * ss(.24, .02, v) + .34 * ss(.80, 1.0, v)
    gloss = np.zeros((N, N), F)
    p = Pen()                                             # window highlight on the sunny shoulder, echoed at the back
    for cx in (.335, .835):
        for x0, x1, y0, y1, r in ((-.050, .010, .655, .80, .02), (.022, .046, .70, .80, .012)):
            pts = []
            for q in range(25):
                f = q / 24
                pts.append(((cx + x0 + .018 * math.sin(f * math.pi)) * N, (1 - (y0 + (y1 - y0) * f)) * N))
            for q in range(24, -1, -1):
                f = q / 24
                pts.append(((cx + x1 + .018 * math.sin(f * math.pi)) * N, (1 - (y0 + (y1 - y0) * f)) * N))
            p.poly(pts)
        p.dot((cx - .03) * N, (1 - .60) * N, 17)
    gloss = ss(.38, .62, p.get(15)) * .88
    low = ss(.30, .37, v) * ss(.45, .39, v) * ss(.10, .0, np.abs(np.mod(U + .25, .5) - .06)) * .45   # bounced light, low on the other side
    st = _stars(name, 46, (6, 13))
    col = mix(mix(col, rgb("FFF3C4"), st), rgb("FFFFFF"), np.clip(gloss + low, 0, 1))
    a = np.clip(np.maximum(np.maximum(a, .85 * st), np.maximum(.9 * gloss, low)), 0, 1)
    save(name, col, fbm(name + "h", 3), .07, k=.1, alpha=a, match=0)


def glow_flat(name):
    save(name, tone(base_hex(name), .05 * fbm(name, 3, oct=2)), np.zeros((N, N), F), .4, k=.1)


# ---------------------------------------------------------------- registry
R = {}
for _n in MATS:
    if _n.startswith("court_"):
        R[_n] = court
    elif _n.startswith("stucco_"):
        R[_n] = stucco
    elif _n in ("metal_steel", "metal_brass"):
        R[_n] = lambda n: bare_metal(n, n == "metal_brass")
    elif _n.startswith("metal_"):
        R[_n] = enamel
    elif _n.startswith(("glow_", "haze_")):
        R[_n] = glow_flat
    elif _n.startswith("fabric_"):
        R[_n] = fabric
    elif _n in globals():
        R[_n] = globals()[_n]
R["wood_warm"] = lambda n: wood(n, 4, 6, 2.4, .7)
R["wood_dark"] = lambda n: wood(n, 4, 6, 2.4, .7, .9)
R["wood_crate"] = lambda n: wood(n, 5, 5, 4.5, .55, 1.05, wear=1, rough=.75)
R["wood_floor"] = lambda n: wood(n, 8, 4, 2.2, .3, .8, stagger=True, rough=.45)
# classroom materials live in gen_cls.py (same toolbox)
for _n in MATS:
    if _n.startswith(("cls_", "wood_paint_")):
        R[_n] = lambda n: __import__("gen_cls").run(n)
# living room materials live in gen_lvg.py
for _n in MATS:
    if _n.startswith("lvg_"):
        R[_n] = lambda n: __import__("gen_lvg").run(n)
# supermarket materials live in gen_mkt.py
for _n in MATS:
    if _n.startswith("mkt_"):
        R[_n] = lambda n: __import__("gen_mkt").run(n)
# gym materials live in gen_gym.py
for _n in MATS:
    if _n.startswith("gym_"):
        R[_n] = lambda n: __import__("gen_gym").run(n)
FIRST = ["court_teal", "paver_stone", "concrete", "wood_warm", "wood_dark", "wood_crate", "wood_floor", "metal_red", "metal_blue",
         "metal_yellow", "metal_navy", "metal_teal", "metal_steel", "metal_brass", "hazard", "chainlink", "leaf_broad", "needles", "bark",
         "terracotta", "soil", "sand_court"]


def run(name):
    R[name](name)
    print("[mat]", name, flush=True)


def tile_ball(name, s=340):
    """Two views per material: the tile rolled by half (seams would cross the middle) and a lit 2x2 repeat."""
    d = HERE / name
    c = Image.open(d / "color.png")
    if c.mode == "RGBA":
        g = Image.new("RGB", c.size, (70, 96, 140))
        g.paste(c, mask=c.split()[3])
        c = g
    a = np.asarray(c, F) / 255
    n = np.asarray(Image.open(d / "normal.png"), F) / 255 * 2 - 1
    r = np.asarray(Image.open(d / "roughness.png"), F) / 255
    L = np.array([-.55, .5, .67], F)
    L /= np.linalg.norm(L)
    H = L + np.array([0, 0, 1], F)
    H /= np.linalg.norm(H)
    lit = a * (.35 + .95 * np.clip(n @ L, 0, 1))[..., None] + (np.clip(n @ H, 0, 1) ** (2 / (r ** 4 + .002)) * (1 - r) ** 2 * .6)[..., None]
    lit = Image.fromarray((np.clip(lit, 0, 1) * 255).astype(np.uint8))
    ra = Image.fromarray((np.roll(a, (N // 2, N // 2), (0, 1)) * 255).astype(np.uint8)).resize((s, s), Image.LANCZOS)
    if name.startswith("mural") or MATS[name]["uv"] == "custom":
        two = lit.resize((s, s), Image.LANCZOS)
        ra = c.resize((s, s), Image.LANCZOS)
    else:
        t = lit.resize((s // 2, s // 2), Image.LANCZOS)
        two = Image.new("RGB", (s, s))
        for i in range(4):
            two.paste(t, ((i % 2) * s // 2, (i // 2) * s // 2))
    return ra, two


def sheets(names=None, tag="materials_sheet", cols=4, s=340):
    names = [n for n in (names or FIRST + [m for m in MATS if m not in FIRST]) if (HERE / n / "color.png").exists()]
    SHEETS.mkdir(parents=True, exist_ok=True)
    per = cols * 3
    for p in range(0, len(names), per):
        sub = names[p:p + per]
        rows = math.ceil(len(sub) / cols)
        im = Image.new("RGB", (cols * (2 * s + 14), rows * (s + 26)), (24, 28, 40))
        d = ImageDraw.Draw(im)
        for i, n in enumerate(sub):
            x, y = (i % cols) * (2 * s + 14), (i // cols) * (s + 26)
            a, b = tile_ball(n, s)
            im.paste(a, (x, y + 22))
            im.paste(b, (x + s + 2, y + 22))
            d.text((x + 6, y + 5), f"{n}   (left: rolled half a tile, right: lit repeat)", fill=(255, 255, 255))
        im.save(SHEETS / f"{tag}_{p // per + 1}.png")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--sheet" in sys.argv:
        sheets(args or None, "materials_check" if args else "materials_sheet")
    else:
        todo = args or FIRST + [m for m in MATS if m not in FIRST]
        with Pool(min(3, len(todo)), maxtasksperchild=6) as pool:
            for _ in pool.imap_unordered(run, todo, chunksize=1):
                pass
