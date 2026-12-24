"""Shared pieces for the full outdoor lobby: merging, recolouring, block letters, cheap row houses, palms, wires.
Imported by build_lobby_assets.py. Merging matters because every material of every placed asset is one MeshPart."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_district_kit import coll, Kit, T, R, V, TAU, Matrix  # noqa: E402
from build_district_bldg import House, UP  # noqa: E402
from build_district_props import emblem, lamp_head  # noqa: E402
import dd  # noqa: E402

B2 = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))        # Roblox -> Blender

# remember which tag drew each face, so a trimmed copy can leave whole features out
_add = Kit.add


def _tagged(self, *a, **k):
    n = len(self.f)
    _add(self, *a, **k)
    if not hasattr(self, "ft"):
        self.ft = []
    self.ft += [self.tag] * (len(self.f) - n)


Kit.add = _tagged


def strip(k, *tags):
    keep = [i for i, t in enumerate(k.ft) if t not in tags]
    k.f, k.uv, k.mi, k.ft = ([a[i] for i in keep] for a in (k.f, k.uv, k.mi, k.ft))
    k.log = {}
    for f, t in zip(k.f, k.ft):
        k.log[t] = k.log.get(t, 0) + len(f) - 2
    return k


def compact(k):
    """Drop vertices and materials nothing uses any more."""
    used = sorted({i for f in k.f for i in f})
    m = {o: n for n, o in enumerate(used)}
    k.v = [k.v[i] for i in used]
    k.f = [[m[i] for i in f] for f in k.f]
    ms = sorted(set(k.mi))
    k.mats, k.mi = [k.mats[i] for i in ms], [ms.index(i) for i in k.mi]
    return k


def remap(k, table):
    """Recolour after building. Old and new material should share a tile size (stucco 12, metal 8, court 16, wood 8, fabric 6)."""
    names = [table.get(m, m) for m in k.mats]
    out = list(dict.fromkeys(names))
    k.mi = [out.index(names[i]) for i in k.mi]
    k.mats = out
    return compact(k)


def yaw_of(m):
    return math.degrees(math.atan2(m[1][0], m[0][0]))


def moved(c, M):
    d = dict(c)
    p = M @ (B2 @ V(c["pos"]))
    d["pos"] = dd.b2r(p)
    d["dyaw"] = round(c.get("dyaw", 0) + yaw_of(M), 3)
    return d


class Set(House):
    """One big asset made of many small ones. cs = colliders, ls = lights."""
    def __init__(self, seed=1):
        super().__init__(seed)
        self.alias = {}
        self.cs, self.ls = [], []

    def solid(self, c, s):
        self.cs.append(moved(coll(c, s), self.M))

    def light(self, p, rng=22, power=1.8, color="#FFB964", **e):
        d = {"pos": dd.b2r(self.M @ V(p)), "color": color, "range": rng, "brightness": power, **e}
        if "dir" in e:
            d["dir"] = dd.b2r(self.M.to_3x3() @ V(e["dir"]))
        self.ls.append(d)

    def merge(self, made, M=None, table=None, solid=True, lights=0, drop=()):
        """made = what a district builder returns: (kit, name, budget, colliders, extra)."""
        k, _, _, cols, extra = made
        if drop:
            strip(k, *drop)
        if table:
            remap(k, table)
        W = self.M @ (M or Matrix.Identity(4))
        b = len(self.v)
        self.v += [W @ p for p in k.v]
        for m in k.mats:
            if m not in self.mats:
                self.mats.append(m)
        ids = [self.mats.index(m) for m in k.mats]
        self.f += [[b + i for i in f] for f in k.f]
        self.uv += k.uv
        self.mi += [ids[i] for i in k.mi]
        self.ft = getattr(self, "ft", []) + list(k.ft)
        n = k.tris()
        self.log[made[1]] = self.log.get(made[1], 0) + n
        if solid:
            self.cs += [moved(c, W) for c in cols]
        for L in extra.get("lights", [])[:lights]:
            self.ls.append({**L, "pos": dd.b2r(W @ (B2 @ V(L["pos"])))})

    # ---- lettering: chunky strokes, drawn on a drawing plane (x right, y up, z towards the viewer)
    def text(self, mat, s, m, h=2.0, depth=.3, t=None, gap=.34, bev=0.0, center=True):
        t = t or h * .21
        W = {"M": 1.0, "W": 1.0, "I": .22, "!": .22, " ": .45}
        ws = [W.get(c, .68) * h * .92 for c in s]
        total = sum(ws) + gap * h * .62 * (len(s) - 1)
        x = -total / 2 if center else 0
        self.push(m)
        for c, w in zip(s, ws):
            for x0, y0, x1, y1 in GLYPH.get(c, ()):
                a = V((x + t / 2 + x0 * (w - t), t / 2 + y0 * (h - t), 0))
                b = V((x + t / 2 + x1 * (w - t), t / 2 + y1 * (h - t), 0))
                d = b - a
                self.box(mat, (d.length + t * (.98 if abs(d.x * d.y) < 1e-6 else .75), t, depth), (a + b) / 2 + V((0, 0, depth / 2)),
                         (0, 0, math.degrees(math.atan2(d.y, d.x))), skip="z", bev=bev, off=(0, 0))
            x += w + gap * h * .62
        self.pop()
        return total

    # ---- greenery
    def palm_tree(self, x, y, h=15, z=0, lean=(1.4, .6), n=9, L=6.2, pot=False):
        self.tag = "palm"
        top = V((x + lean[0], y + lean[1], z + h))
        pts = [V((x + lean[0] * t * t, y + lean[1] * t * t, z + h * t)) for t in (0, .2, .42, .64, .84, 1)]
        self.lathe("concrete", [(1.55, 0), (1.45, .7), (1.05, .7)], 8, T(x, y, z), (0, 0))
        self.quad("leaf_broad", [(x + 1.05 * math.cos(TAU * i / 8), y + 1.05 * math.sin(TAU * i / 8), z + .6) for i in range(8)], [(.5, .5)] * 8)
        for a, b, r0, r1 in zip(pts, pts[1:], (.62, .52, .46, .42, .40), (.44, .39, .35, .32, .34)):
            self.cyl("wood_warm", a, b + (b - a) * .06, r1, 7, r0 * 1.0, caps=(0, 0))
        a0 = self.rnd.uniform(0, 6)
        for i in range(n):
            a = a0 + TAU * i / n + self.rnd.uniform(-.15, .15)
            up = .55 if i % 2 else .22
            l = L * self.rnd.uniform(.86, 1.1)
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            rows = []
            for t, w in ((0, .25), (.28, .95), (.58, 1.0), (.84, .62), (1, .04)):
                c = top + d * l * t + V((0, 0, l * (up * 1.7 * t - (up + .62) * 1.35 * t * t)))
                rows.append((c - s * w * 1.05 - V((0, 0, w * .38)), c, c + s * w * 1.05 - V((0, 0, w * .38)), t))
            vs = [p for r in rows for p in r[:3]]
            fs, us = [], []
            for j in range(4):
                for q in (0, 1):
                    f = (3 * j + q, 3 * j + q + 1, 3 * j + q + 4, 3 * j + q + 3)
                    u = [(q / 2, rows[j][3]), (q / 2 + .5, rows[j][3]), (q / 2 + .5, rows[j + 1][3]), (q / 2, rows[j + 1][3])]
                    fs += [f, f[::-1]]
                    us += [u, u[::-1]]
            self.add(vs, fs, "leaf_broad", uvs=us)
        self.solid((x, y, z + 4), (1.5, 1.5, 8))
        self.tag = "misc"

    def planter(self, x, y, w=5, d=2, z=0, yaw=0, mat="wood_warm", h=1.7, n=3):
        self.tag = "planter"
        self.push(T(x, y, z) @ R("Z", yaw))
        self.box(mat, (w, d, h), (0, 0, h / 2), skip="zZ", taper=(1.05, 1.1), grain=0)
        self.box("concrete", (w + .3, d + .3, .3), (0, 0, h - .1), bev=.06, skip="z")
        for i in range(n):
            c = (-w / 2 + w * (i + .5) / n, 0, h - .1)
            self.clump(c, 1.25, 8, 1.0)
            self.clump((c[0] + .3, .2, c[2]), .9, 5, 1.7)
        self.solid((0, 0, h / 2 + .1), (w, d, h + .2))
        self.pop()
        self.tag = "misc"

    def bench(self, x, y, yaw=0, w=6.4, z=0):
        self.tag = "bench"
        self.push(T(x, y, z) @ R("Z", yaw))
        for s in (-1, 1):
            self.box("metal_navy", (.35, 1.9, 1.6), (s * (w / 2 - .6), 0, .8), skip="z")
            self.box("metal_navy", (.35, .3, 2.0), (s * (w / 2 - .6), -.95, 2.4), (12, 0, 0))
        for i in range(3):
            self.box("wood_warm", (w, .58, .24), (0, -.62 + i * .66, 1.7), bev=.05)
        for i in range(2):
            self.box("wood_warm", (w, .22, .62), (0, -1.02 - i * .14, 2.35 + i * .78), (12, 0, 0), bev=.05)
        self.solid((0, -.1, 1), (w, 2.2, 2))
        self.pop()
        self.tag = "misc"

    def string(self, a, b, sag=2.4, bulbs=11, flags=("metal_yellow", "metal_teal", "plastic_white", "metal_blue"), light=False):
        """Festoon between two hooks, bulbs and pennants."""
        self.tag = "wires"
        a, b = V(a), V(b)
        f = lambda t: a.lerp(b, t) - V((0, 0, 4 * sag * t * (1 - t)))
        n = max(8, bulbs)
        self.tube("rubber_black", [f(i / n) for i in range(n + 1)], .08, 3, False)
        for i in range(1, bulbs + 1):
            t = i / (bulbs + 1)
            self.ball("bulb_warm", f(t) - V((0, 0, .45)), .42, 6, 4)
        if flags:
            for i in range(bulbs + 1):
                p, q = f((i + .2) / (bulbs + 1)), f((i + .8) / (bulbs + 1))
                self.quad(flags[i % len(flags)], [p, q, (p + q) / 2 - V((0, 0, 1.5))], two=True)
        if light:
            self.light(f(.5) - V((0, 0, 1)), 26, 1.4)
        self.tag = "misc"

    def lamp(self, x, y, yaw=0, z=0, h=13.4, light=True):
        """Lighter relative of street_lamp: 330 triangles."""
        self.tag = "lamp"
        self.push(T(x, y, z) @ R("Z", yaw))
        self.lathe("concrete", [(1.0, 0), (.95, .5), (.7, .7)], 8, None, (0, 1))
        self.lathe("metal_teal", [(.5, .7), (.46, 1.7), (.3, 2.0), (.24, h)], 8, None, (0, 0))
        for zz in (2.0, h * .52, h - 1):
            self.lathe("metal_yellow", [(.42, zz - .16), (.42, zz + .16)], 8, None, (1, 1))
        self.tube("metal_teal", [(0, 0, h - .3), (0, .4, h + .9), (0, 1.5, h + 1.4), (0, 3.0, h + .7)], .16, 6)
        lamp_head(self, (0, 3.0, h - .35), 1.0)
        self.solid((0, 0, 7), (1.2, 1.2, 14))
        if light:
            self.light((0, 3.0, h - 1.0), 28, 2.0)
        self.pop()
        self.tag = "misc"

    def frame(self, mat, x, z, w, h, y0, y1, t=.6, bev=.1):
        """Picture frame round a w x h opening centred at (x, z); depth y0..y1. Never covers the opening."""
        yy, d = (y0 + y1) / 2, y1 - y0
        g = .08
        for s in (-1, 1):
            self.box(mat, (w + 2 * (t + g), d, t), (x, yy, z + s * (h / 2 + t / 2 + g)), bev=bev, off=(0, 0))
            self.box(mat, (t, d, h + 2 * g), (x + s * (w / 2 + t / 2 + g), yy, z), skip="zZ", off=(0, 0))


GLYPH = {   # strokes in a unit box
    "A": [(0, 0, 0, .72), (1, 0, 1, .72), (0, .72, .28, 1), (.28, 1, .72, 1), (.72, 1, 1, .72), (0, .42, 1, .42)],
    "B": [(0, 0, 0, 1), (0, 1, .8, 1), (0, .52, .9, .52), (0, 0, .85, 0), (.88, .6, .88, .92), (1, .08, 1, .44)],
    "C": [(0, .1, 0, .9), (.1, 1, 1, 1), (.1, 0, 1, 0), (1, .8, 1, 1), (1, 0, 1, .2)],
    "D": [(0, 0, 0, 1), (0, 1, .7, 1), (0, 0, .7, 0), (.7, 1, 1, .7), (.7, 0, 1, .3), (1, .3, 1, .7)],
    "E": [(0, 0, 0, 1), (0, 1, 1, 1), (0, .5, .8, .5), (0, 0, 1, 0)],
    "G": [(0, .1, 0, .9), (.1, 1, 1, 1), (.1, 0, 1, 0), (1, 0, 1, .45), (.55, .45, 1, .45)],
    "H": [(0, 0, 0, 1), (1, 0, 1, 1), (0, .5, 1, .5)],
    "I": [(.5, 0, .5, 1)],
    "L": [(0, 0, 0, 1), (0, 0, 1, 0)],
    "M": [(0, 0, 0, 1), (1, 0, 1, 1), (0, 1, .5, .42), (.5, .42, 1, 1)],
    "N": [(0, 0, 0, 1), (1, 0, 1, 1), (0, 1, 1, 0)],
    "O": [(0, .1, 0, .9), (1, .1, 1, .9), (.1, 1, .9, 1), (.1, 0, .9, 0)],
    "P": [(0, 0, 0, 1), (0, 1, 1, 1), (0, .45, 1, .45), (1, .45, 1, 1)],
    "R": [(0, 0, 0, 1), (0, 1, 1, 1), (0, .48, 1, .48), (1, .48, 1, 1), (.45, .48, 1, 0)],
    "S": [(0, 1, 1, 1), (0, .5, 0, 1), (0, .5, 1, .5), (1, 0, 1, .5), (0, 0, 1, 0)],
    "T": [(.5, 0, .5, 1), (0, 1, 1, 1)],
    "Y": [(.5, 0, .5, .5), (0, 1, .5, .5), (1, 1, .5, .5)],
    "!": [(.5, .4, .5, 1), (.5, 0, .5, .06)],
}


def row_house(k, x, w, floors, pal, roof="flat", shop="shop", y=0.0, d=13, z=0.0, yaw=0.0, lean=.5, solid=True, h0=9.4, hf=8.0):
    """Cheap street house, 900 to 1900 triangles, front only. pal: walls (one per floor), trim, shutter, awning, door, glass.
    x is the centre of the front, front at y facing local +Y."""
    start = len(k.v)
    k.push(T(x, y, z) @ R("Z", yaw))
    inv = k.M.inverted()
    walls, trim, shut, awn, dr, gl = pal
    H = h0
    rnd = k.rnd
    q = w / 4
    if shop == "shop":
        k.storey(walls[0], 0, 0, w, d, 0, h0, front=[(-q * .8, 2.4, w * .40, 4.6, .8), (q * 1.05, 0, 3.8, 7.1, .7)], over=.35)
        k.on("front")
        k.window(-q * .8, 2.4, w * .40, 4.6, gl, trim, depth=.8)
        k.door(q * 1.05, 3.8, 7.1, dr, trim)
        k.tag = "awning"
        k.stripes(w * .52, 3.2, T(-q * .8, .1, 8.7) @ R("X", -24), (awn, "plastic_white"), max(5, round(w * .52 / 1.5)))
        k.pop()
    elif shop == "garage":
        g = w * .46
        k.storey(walls[0], 0, 0, w, d, 0, h0, front=[(-q * .7, 0, g, 7.4, .8), (q * 1.15, 0, 3.6, 7.0, .7)], over=.35)
        k.on("front")
        k.tag = "garage"
        for i in range(8):
            k.box(shut, (g, .26, .9), (-q * .7, -.6 + .06 * (i % 2), 7.0 - i * .92), skip="xXyzZ")
        k.box("concrete", (g + 1.2, .6, .8), (-q * .7, .15, 7.9), bev=.1)
        k.door(q * 1.15, 3.6, 7.0, dr, trim)
        k.pop()
    else:
        k.storey(walls[0], 0, 0, w, d, 0, h0, front=[(-q, 0, 3.8, 7.1, .7), (q * .9, 2.8, 4.6, 4.2)], over=.35)
        k.on("front")
        k.door(-q, 3.8, 7.1, dr, trim)
        k.window(q * .9, 2.8, 4.6, 4.2, gl, trim, shutter=shut, open_deg=14)
        k.pop()
    for f in range(1, floors):
        zz = h0 + .65 + (f - 1) * (hf + .65)
        wall = walls[f % len(walls)]
        k.push(T(rnd.uniform(-.3, .3), .35 * f, 0) @ R("Z", rnd.uniform(-1.3, 1.3)))
        bal = (f + floors) % 2 == 0
        hs = [(-q, .2 if bal else 2.3, 3.6 if bal else 4.0, 6.6 if bal else 4.2, .7), (q, 2.3, 4.0, 4.2, .7)]
        k.storey(wall, 0, 0, w - .5, d, zz, hf, front=hs, over=.35)
        k.on("front")
        if bal:
            k.door(-q, 3.6, 6.4, dr, trim, step=0, z=.2)
            k.tag = "balcony"
            k.box("concrete", (6.4, 2.4, .45), (-q, 1.1, 0), bev=.1)
            k.rail(shut, [(-q - 3.0, .2, .2), (-q - 3.0, 2.1, .2), (-q + 3.0, 2.1, .2), (-q + 3.0, .2, .2)], 2.7, 1.5)
            k.window(q, 2.3, 4.0, 4.2, gl, trim, shutter=shut, open_deg=16)
        else:
            for i, s in enumerate((-1, 1)):
                k.window(s * q, 2.3, 4.0, 4.2, gl, trim, shutter=shut, open_deg=12 + 5 * i)
        k.pop()
        k.pop()
        H = zz + hf
    top = H + .65
    yf = .35 * (floors - 1)
    if roof == "flat":
        k.parapet(walls[-1], 0, yf, w - .3, d, top, 2.3, "flr")
        k.tag = "plants"
        k.vine((w * .3, yf + .1, top + 2.5), 4, 6, .9)
    elif roof == "tank":
        k.parapet(walls[-1], 0, yf, w - .3, d, top, 1.9, "flr")
        k.tag = "tank"
        k.lathe("metal_blue", [(1.7, 0), (1.95, 1.6), (2.0, 3.0), (2.15, 3.2), (1.0, 3.8), (0, 3.9)], 12, T(-w * .22, yf - 4, top + 1.2), (0, 0))
        k.box("wood_dark", (4.4, 4.0, .4), (-w * .22, yf - 4, top + 1.0))
        for sx in (-1, 1):
            k.box("wood_dark", (.5, 3.6, 1.0), (-w * .22 + sx * 1.5, yf - 4, top + .4), skip="z")
    elif roof == "tin":
        k.tag = "roof"
        k.corrugated(w + 1.4, d + 2.6, T(0, yf - d - .6, top + 2.8) @ R("X", -11), under=True)
        for sx in (-1, 1):
            k.prism(walls[-1], [(yf - d, top - .3), (yf, top - .3), (yf, top + .3), (yf - d, top + 2.6)], .5, T(sx * (w / 2 - .5) - .25, 0, 0) @ AX, back=True, off=(0, 0))
        k.box("wood_dark", (w + .6, .4, .5), (0, yf + .4, top + .2))
    else:                                                       # pitched, painted boards or tiles: roof is a material name
        k.tag = "roof"
        a = math.degrees(math.atan2(4.6, d / 2))
        L = math.hypot(4.6, d / 2) + 1.4
        n = len(k.mats)
        k.alias = {"roof_tile": roof}
        k.tiles(w + 1.2, L, T(0, yf - d / 2, top + 4.6) @ R("X", -a), ridge=False)
        k.tiles(w + 1.2, L, T(0, yf - d / 2, top + 4.6) @ R("Z", 180) @ R("X", -a), ridge=False)
        k.alias = {}
        for sx in (-1, 1):
            k.prism(walls[-1], [(yf - d, top - .3), (yf, top - .3), (yf - d / 2, top + 4.5)], .5, T(sx * (w / 2 - .5) - .25, 0, 0) @ AX, back=True, off=(0, 0))
        k.box("concrete", (1.7, 1.7, 4.2), (w * .27, yf - d * .62, top + 4.2), skip="z", off=(0, 0))
    M = k.M.copy()
    # hand-built wobble in the house's own space
    ph = rnd.uniform(0, 6)
    tall = max(top, 1)
    for i in range(start, len(k.v)):
        p = inv @ k.v[i]
        t = max(0, p.z) / tall
        p = V((p.x * (1 + .02 * math.sin(t * 6 + ph)) + lean * t + .25 * math.sin(t * 5 + ph) * min(1, t * 3), p.y, p.z + .010 * p.x * math.sin(t * 4 + ph) * min(1, t * 3)))
        k.v[i] = M @ p
    k.pop()
    if solid:
        k.cs.append(moved(coll((0, -d / 2, top / 2), (w, d, top)), M))
    k.tag = "misc"
    return top


AX = dd.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))      # drawing (y, z) extruded along X
