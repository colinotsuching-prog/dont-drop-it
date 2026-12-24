"""Mesh kit for the `supermarket` agent: build_props_common.Kit plus the produce, goods and sign atlases. Imported, not run by itself."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from build_props_common import Kit, Matrix, R, S, T, V, X, Y, Z, align, smoothpath  # noqa: E402,F401
import dd  # noqa: E402

FR, GD, SG, AW = "mkt_fresh", "mkt_goods", "mkt_signs", "mkt_awning"
SW = {n: i for i, n in enumerate(["green", "leaf", "lime", "yellow", "gold", "cream", "white", "teal", "navy", "grape", "pink", "brown", "crust", "card", "black", "red"])}
SKIN = {n: i + 16 for i, n in enumerate(["lemon", "limes", "apple", "pear", "orange", "avocado", "potato", "onion", "plum", "blueberry", "aubergine", "tomato", "corn", "broccoli", "cauli", "cabbage",
                                         "redcab", "banana", "cucumber", "carrot", "ggrape", "peach", "coconut", "squash", "loaf", "baguette", "bun", "cheese", "rind", "icing", "choc", "radish"])}
SKIN.update(melon=48, lettuce=49, holey=50, cut=51)
for _n in SW:                                       # swatch names work wherever a material name does (this process only)
    dd.MATERIALS.setdefault(_n, {"tile": 8, "uv": "custom"})
for _n in (FR, GD, SG, AW):
    dd.MATERIALS[_n]["tile"] = 8
LX, RX, FY, RY, CZ = -43.7, 43.7, 41.7, -41.7, 21.9  # inner faces of the collision walls, underside of the ceiling


def wallframe(right, normal, origin):
    m = Matrix((V(right), Z, V(normal))).transposed().to_4x4()
    m.translation = V(origin)
    return m


REAR, FRONT = wallframe((1, 0, 0), (0, -1, 0), (0, FY, 0)), wallframe((-1, 0, 0), (0, 1, 0), (0, RY, 0))
LEFT, RIGHT = wallframe((0, 1, 0), (1, 0, 0), (LX, 0, 0)), wallframe((0, -1, 0), (-1, 0, 0), (RX, 0, 0))


def cell(x, y, w, h, pad=3):
    return ((x + pad) / 1024, 1 - (y + h - pad) / 1024, (x + w - pad) / 1024, 1 - (y + pad) / 1024)


def skin(name):
    i = SKIN[name]
    return cell((i - 48) * 256, 768, 256, 256, 4) if i >= 48 else cell(i % 8 * 128, i // 8 * 128, 128, 128, 5)


def board(i):
    return cell(i % 2 * 512, i // 2 * 384, 512, 384, 2)


TAG = {n: i for i, n in enumerate(["lemon", "fish", "smile", "glass", "apple", "bread", "grapes", "balloon", "banana", "leaf", "corn", "pear", "cheese", "milk", "carrot", "star"])}


def tag(n):
    i = TAG[n]
    return cell(i % 8 * 128, 768 + i // 8 * 128, 128, 128, 2)


class MKit(Kit):
    ink = "white"

    def add(self, verts, faces, mat, M=None, uvs=None, raw=False, **kw):
        """A swatch name as material lands inside that swatch of mkt_fresh, so any shape can take any of the 16 colours."""
        if mat in SW:
            self.ink, mat = mat, FR
            i = SW[self.ink]
            L = [V(a) for a in verts]
            a, b = [p.x + .37 * p.z for p in L], [p.y * .6 + p.z for p in L]
            a0, b0 = min(a), min(b)
            s = 108 / max(max(a) - a0, max(b) - b0, 1.6)
            ox, oy = i % 8 * 128 + 10, i // 8 * 128 + 10
            q = [((ox + (u - a0) * s) / 1024, 1 - (oy + (v - b0) * s) / 1024) for u, v in zip(a, b)]
            uvs = [[q[k] for k in f] for f in faces]
        super().add(verts, faces, mat, M, uvs=uvs, **kw)

    def flat(self, mat, size, loc, skip="", M=None, grain=None, dens=1.0, uvo=None):
        h = [s / 2 for s in size]
        vs = [(loc[0] + x * h[0], loc[1] + y * h[1], loc[2] + z * h[2]) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
        fs = {"z": (0, 2, 3, 1), "Z": (4, 5, 7, 6), "y": (0, 1, 5, 4), "Y": (3, 2, 6, 7), "x": (2, 0, 4, 6), "X": (1, 3, 7, 5)}
        self.add(vs, [f for k, f in fs.items() if k not in skip], mat, M, grain=grain, dens=dens, uvo=uvo, smooth=20)

    def slab(self, mat, x0, x1, y0, y1, z0, z1, bevel=.06, **kw):
        self.box((x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), mat, bevel=bevel, **kw)

    def quadcard(self, mat, uv, w, h, M, two=False):
        """Picture in the local XY plane, facing +Z, centred."""
        u0, v0, u1, v1 = uv
        vs = [(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)]
        us = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        self.add(vs, [(0, 1, 2, 3)], mat, M, uvs=[us], smooth=20)
        if two:
            self.add(vs, [(3, 2, 1, 0)], mat, M @ T(0, 0, -.05), uvs=[[us[2], us[3], us[0], us[1]]], smooth=20)

    # ---- produce
    def orb(self, name, c, r, lo=-90, seg=8, rings=4, sq=(1, 1, 1), rot=(0, 0, 0), wob=0, n=5):
        """Ball or dome (lo = start latitude) with its skin wrapped once, stem mark on top."""
        u0, v0, u1, v1 = skin(name)
        ph = self.rng.uniform(0, 6.28)
        vs, us, rows = [], [], []
        for i in range(rings + 1):
            a = math.radians(lo + (90 - lo) * i / rings)
            top = i == rings
            row = []
            for j in range(seg + 1):
                t = math.tau * j / seg
                k = 1 + wob * math.sin(n * t + ph) * math.cos(a)
                row.append(len(us))
                us.append((u0 + (u1 - u0) * j / seg, v0 + (v1 - v0) * (math.sin(a) + 1) / 2))
                vs.append((0, 0, r) if top else (r * k * math.cos(a) * math.cos(t), r * k * math.cos(a) * math.sin(t), r * math.sin(a)))
            rows.append(row)
        ids = [[r_[j % seg] if i < rings else r_[0] for j in range(seg + 1)] for i, r_ in enumerate(rows)]
        fs, uu = [], []
        for i in range(rings):
            for j in range(seg):
                f = [ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j]]
                u = [us[rows[i][j]], us[rows[i][j + 1]], us[rows[i + 1][j + 1]], us[rows[i + 1][j]]]
                if i == rings - 1:
                    f, u = f[:3], u[:3]
                elif lo <= -90 and i == 0:
                    f, u = [f[0], f[2], f[3]], [u[0], u[2], u[3]]
                fs.append(f)
                uu.append(u)
        if lo <= -90:                                # all bottom corners share one point
            for f in fs[:seg]:
                f[0] = rows[0][0]
            for j in rows[0]:
                vs[j] = (0, 0, -r)
        self.add(vs, fs, FR, T(*c) @ R("Z", rot[2]) @ R("Y", rot[1]) @ R("X", rot[0]) @ S(*sq), uvs=uu, smooth=80)

    def dome(self, name, c, r, h, seg=8, rings=3, sq=(1, 1), yaw=0, wob=0, n=5, tilt=(0, 0)):
        """Plump cushion: full round sides, soft top. c = centre of its foot."""
        u0, v0, u1, v1 = skin(name)
        ph = self.rng.uniform(0, 6.28)
        vs, fs, us = [], [], []
        for i in range(rings):
            a = math.pi / 2 * i / rings
            for j in range(seg):
                t = math.tau * j / seg
                k = r * math.cos(a) ** .62 * (1 + wob * math.sin(n * t + ph))
                vs.append((k * math.cos(t) * sq[0], k * math.sin(t) * sq[1], h * math.sin(a) ** .85))
        vs.append((0, 0, h))
        uv = lambda i, j: (u0 + (u1 - u0) * j / seg, v0 + (v1 - v0) * (.30 + .70 * i / rings))
        for i in range(rings):
            for j in range(seg):
                q = (j + 1) % seg
                if i == rings - 1:
                    fs.append((i * seg + j, i * seg + q, rings * seg))
                    us.append([uv(i, j), uv(i, j + 1), uv(rings, j + .5)])
                else:
                    fs.append((i * seg + j, i * seg + q, (i + 1) * seg + q, (i + 1) * seg + j))
                    us.append([uv(i, j), uv(i, j + 1), uv(i + 1, j + 1), uv(i + 1, j)])
        self.add(vs, fs, FR, T(*c) @ R("Z", yaw) @ R("X", tilt[0]) @ R("Y", tilt[1]), uvs=us, smooth=85)

    def pod(self, name, pts, rs, seg=6):
        """Long produce along a path, V runs along it (stem mark at the end)."""
        P, u = [V(p) for p in pts], skin(name)
        n = len(P)
        vs, fs, us = [], [], []
        for i in range(n):
            d = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
            s = d.cross(Z)
            s = s.normalized() if s.length > .05 else X.copy()
            t = s.cross(d)
            for j in range(seg):
                a = math.tau * j / seg
                vs.append(P[i] + (s * math.cos(a) + t * math.sin(a)) * rs[i])
        uv = lambda i, j: (u[0] + (u[2] - u[0]) * j / seg, u[1] + (u[3] - u[1]) * (.25 + .75 * i / (n - 1)))
        for i in range(n - 1):
            for j in range(seg):
                k = (j + 1) % seg
                fs.append((i * seg + j, i * seg + k, (i + 1) * seg + k, (i + 1) * seg + j))
                us.append([uv(i, j), uv(i, j + 1), uv(i + 1, j + 1), uv(i + 1, j)])
        fs += [tuple(range(seg))[::-1], tuple((n - 1) * seg + j for j in range(seg))]
        us += [[uv(0, 0)] * seg, [uv(n - 1, 0)] * seg]
        # wind outwards whatever the path direction was
        a, b, c = (vs[q] for q in fs[0][:3])
        if (b - a).cross(c - a).dot((a + c) / 2 - (P[0] + P[1]) / 2) < 0:
            fs, us = [f[::-1] for f in fs], [q[::-1] for q in us]
        self.add(vs, fs, FR, uvs=us, smooth=70)

    def fill(self, kind, x0, x1, y0, y1, z, size=1.0):
        """Pack a tray whose rim is at z. Everything peaks .06 to .14 above it; the tissue lies .14 below."""
        r_ = self.rng
        liner = "brown" if kind in ("lemon", "pear", "potato", "onion", "corn", "loaf", "bun", "baguette", "banana", "squash", "limes", "apple") else "leaf"
        self.flat(liner, (x1 - x0, y1 - y0, .02), ((x0 + x1) / 2, (y0 + y1) / 2, z - .15), skip="xXyYz")
        sizes = dict(lemon=.43, limes=.38, apple=.46, pear=.45, orange=.45, avocado=.42, potato=.45, onion=.44, plum=.38, tomato=.36, peach=.46, cabbage=.72, redcab=.72, cauli=.66,
                     broccoli=.60, squash=.70, melon=.80, coconut=.56, ggrape=.29, blueberry=.29, bun=.52, lettuce=.70, radish=.30)
        if kind in sizes:
            r = sizes[kind] * size
            sq = {"lemon": (1.18, .92), "potato": (1.2, .88), "avocado": (1.2, .88), "melon": (1.16, .92)}.get(kind, (1, 1))
            wob = {"cabbage": .07, "redcab": .07, "lettuce": .15, "squash": .09, "broccoli": .10, "cauli": .09, "potato": .06}.get(kind, 0)
            nx, ny = max(1, round((x1 - x0) / (r * 1.98))), max(1, round((y1 - y0) / (r * 1.80)))
            sx, sy = (x1 - x0) / nx, (y1 - y0) / ny
            for j in range(ny):
                odd = j % 2 and nx > 2
                for i in range(nx - (1 if odd else 0)):
                    x = x0 + sx * (i + (1.0 if odd else .5)) + r_.uniform(-.06, .06) * r
                    y = y0 + sy * (j + .5) + r_.uniform(-.06, .06) * r
                    top = z + r_.uniform(.07, .14)
                    big = r > .54
                    foot = (x, y, z - .16)
                    self.dome(kind, foot, r, top - z + .16, seg=6 if r < .33 else 12 if big else 8, rings=2 if r < .33 else 3, sq=sq, yaw=r_.uniform(0, 360), wob=wob, n=7 if kind == "lettuce" else 5,
                              tilt=(r_.uniform(-3, 3), r_.uniform(-3, 3)) if not big else (0, 0))
                    if kind in ("broccoli", "cauli"):
                        for q in range(5):
                            t = q * 1.257 + r_.random()
                            self.dome(kind, (x + .58 * r * math.cos(t), y + .58 * r * math.sin(t), z - .05), .36 * r, .17, seg=6, rings=2)
                    if kind == "lettuce":                                           # an inner ring of paler leaves
                        self.dome("cabbage", (x, y, top - .10), r * .55, .11, seg=10, rings=2, wob=.18, n=4)
        elif kind == "banana":
            n = max(1, round((x1 - x0) / 1.75))
            for i in range(n):
                for j, y in enumerate((y0 + (y1 - y0) * .27, y0 + (y1 - y0) * .75)):
                    cx = x0 + (x1 - x0) * (i + .5) / n
                    for q in range(5):
                        o, f = (q - 2) * .29, 1 if j else -1
                        L = (y1 - y0) * .23
                        self.pod("banana", [(cx + o * 1.0, y - f * L, z - .02), (cx + o * 1.15, y - f * L * .4, z - .07), (cx + o * 1.05, y + f * L * .3, z - .06), (cx + o * .55, y + f * L * .85, z - .02), (cx + o * .28, y + f * L * 1.08, z + .02)],
                                 [.07, .17, .18, .13, .07], 6)
        else:                                          # long things side by side
            L, r = dict(cucumber=(1.7, .20), carrot=(1.75, .20), corn=(1.75, .27), aubergine=(1.7, .36), baguette=(3.3, .34), loaf=(1.75, .46))[kind]
            rows = max(1, round((y1 - y0) / (L * 1.03)))
            L = (y1 - y0) / rows * .97
            n = int((x1 - x0) / (r * (2.1 if kind in ("baguette", "loaf") else 1.86)))
            prof = dict(cucumber=(.55, .95, 1, .95, .4), carrot=(.16, .55, .8, 1, .7), corn=(.35, .85, 1, .95, .55), aubergine=(.65, 1, .95, .62, .28), baguette=(.35, .92, 1, .92, .35), loaf=(.42, .95, 1.02, .95, .42))[kind]
            for j in range(rows):
                for i in range(n):
                    x, y = x0 + (x1 - x0) * (i + .5) / n, y0 + (y1 - y0) * (j + .5) / rows
                    f = 1 if (i + j) % 2 or kind in ("baguette", "loaf") else -1
                    a, zz = r_.uniform(-.06, .06), z + r_.uniform(.05, .11) - r
                    self.pod(kind, [(x + a * q, y + f * L / 2 * q, zz) for q in (-1, -.62, 0, .6, 1)], [r * p for p in prof], 7)

    def heap(self, kind, x, y, z, r=.42, n=3):
        """Small pyramid that breaks the flat top."""
        for i in range(n):
            a = math.tau * i / n + self.rng.random()
            self.orb(kind, (x + r * 1.0 * math.cos(a), y + r * 1.0 * math.sin(a), z + r * .78), r, seg=11, rings=7, rot=(self.rng.uniform(-30, 30), 20, self.rng.uniform(0, 360)))
        self.orb(kind, (x, y, z + r * 2.1), r, seg=11, rings=7, rot=(12, -10, self.rng.uniform(0, 360)))

    # ---- shelf goods, all facing +Y with their front at y
    def pbox(self, i, w, h, d, x, y, z):
        i %= 8
        u = cell(i * 128, 0, 128, 256, 3)
        side = cell(i * 128 + 20, 4, 60, 14, 2)
        a = w / 2
        vs = [(-a, 0, 0), (a, 0, 0), (a, 0, h), (-a, 0, h), (-a, -d, 0), (a, -d, 0), (a, -d, h), (-a, -d, h)]
        sq = [(side[0], side[1]), (side[2], side[1]), (side[2], side[3]), (side[0], side[3])]
        self.add(vs, [(1, 0, 3, 2), (0, 4, 7, 3), (5, 1, 2, 6), (3, 7, 6, 2)], GD, T(x, y, z) @ R("Z", self.rng.uniform(-3, 3)),
                 uvs=[[(u[0], u[1]), (u[2], u[1]), (u[2], u[3]), (u[0], u[3])], sq, sq, sq], smooth=20)

    def round(self, uv, prof, x, y, z, seg=8, top=None):
        """prof = [(r, z, v)...]; the label repeats twice round and faces +Y."""
        u0, v0, u1, v1 = uv
        vs, fs, us = [], [], []
        for r, h, v in prof:
            for j in range(seg):
                t = math.tau * j / seg
                vs.append((r * math.cos(t), r * math.sin(t), h))
        H = seg // 2
        uv_ = lambda j, v: (u1 - (u1 - u0) * (j / H), v0 + (v1 - v0) * v)
        for i in range(len(prof) - 1):
            for j in range(seg):
                k, jj = (j + 1) % seg, j % H
                fs.append((i * seg + j, i * seg + k, (i + 1) * seg + k, (i + 1) * seg + j))
                a, b = prof[i][2], prof[i + 1][2]
                us.append([uv_(jj, a), uv_(jj + 1, a), uv_(jj + 1, b), uv_(jj, b)])
        n = len(prof) - 1
        fs.append(tuple(n * seg + j for j in range(seg)))
        us.append([uv_(.2, top if top is not None else prof[-1][2])] * seg)
        self.add(vs, fs, GD, T(x, y - max(p[0] for p in prof), z), uvs=us, smooth=50)

    def product(self, kind, i, x, y, z, h):
        i %= 8
        if kind == "box":
            self.pbox(i, .98, h, .6, x, y, z)
        elif kind == "bottle":
            r = .30
            self.round(cell(i * 128, 256, 128, 256, 3), [(r, 0, .02), (r, h * .62, .74), (r * .42, h * .82, .84), (r * .42, h * .92, .9), (r * .5, h * .92, .97), (r * .5, h, .98)], x, y, z)
        elif kind == "can":
            self.round(cell(i * 128, 512, 128, 128, 2), [(.36, 0, 0), (.36, .82, 1)], x, y, z, top=.985)
            if h > 1.72:
                self.round(cell((i + 3) % 8 * 128, 512, 128, 128, 2), [(.36, 0, 0), (.36, .82, 1)], x, y, z + .82, top=.985)
        elif kind == "jar":
            self.round(cell(i * 128, 640, 128, 128, 2), [(.36, 0, 0), (.38, .72, .93), (.30, .82, .97), (.36, .83, .99), (.36, 1.02, 1)], x, y, z, top=.985)
        elif kind == "carton":
            i %= 4
            u = cell(i * 128, 768, 128, 256, 3)
            w, d, hb = .74, .7, h * .82
            a = w / 2
            vs = [(-a, 0, 0), (a, 0, 0), (a, 0, hb), (-a, 0, hb), (-a, -d, 0), (a, -d, 0), (a, -d, hb), (-a, -d, hb), (-a, -d / 2, h), (a, -d / 2, h)]
            q = lambda b, t: [(u[0], u[1] + (u[3] - u[1]) * b), (u[2], u[1] + (u[3] - u[1]) * b), (u[2], u[1] + (u[3] - u[1]) * t), (u[0], u[1] + (u[3] - u[1]) * t)]
            c = [q(.9, .92)[0]] * 4
            self.add(vs, [(1, 0, 3, 2), (0, 4, 7, 3), (5, 1, 2, 6), (2, 3, 8, 9), (7, 6, 9, 8), (3, 7, 8), (6, 2, 9)], GD, T(x, y, z), uvs=[q(0, .84), q(0, .84), q(0, .84), q(.84, 1), q(.84, 1), c[:3], c[:3]], smooth=20)
        elif kind == "sack":
            i = i % 4 + 4
            u = cell(i * 128, 768, 128, 256, 3)
            w, d = 1.16, .8
            pr = [(.86, .7, 0), (1, 1, .16), (1, 1, .74), (.80, .62, .92), (.92, .2, 1)]
            vs = [(sx * w / 2 * a, -d / 2 + sy * d / 2 * b, h * t) for a, b, t in pr for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
            fs, us = [], []
            for j in range(4):
                v0, v1 = (u[1] + (u[3] - u[1]) * pr[j + q][2] for q in (0, 1))
                for q in range(4):
                    k = (q + 1) % 4
                    fs.append((j * 4 + q, j * 4 + k, j * 4 + 4 + k, j * 4 + 4 + q))
                    us.append([(u[0], v0), (u[2], v0), (u[2], v1), (u[0], v1)] if q == 0 else [(u[0], v0)] * 2 + [(u[0], v1)] * 2)
            self.add(vs, fs, GD, T(x, y, z), uvs=us, smooth=50)

    WID = dict(box=1.02, bottle=.64, can=.76, jar=.80, carton=.80, sack=1.2)

    def goods(self, x0, x1, y, z, h, kinds):
        """Fill a shelf from x0 to x1 with runs of the same product, like a real shop."""
        r_, x = self.rng, x0 + .06
        while x < x1 - .5:
            kind = r_.choice(kinds)
            i, w = r_.randrange(8), self.WID[kind]
            hh = h * r_.uniform(.78, .94)
            for _ in range(r_.randint(2, 4)):
                if x + w > x1:
                    if x1 - x < .64:
                        return
                    kind, w = "bottle", self.WID["bottle"]
                self.product(kind, i, x + w / 2, y - r_.uniform(0, .06), z, hh)
                x += w
            x += r_.uniform(.0, .10)

    # ---- things made of wood
    def tagpin(self, n, x, y, z, yaw=0, s=.95):
        """Picture price tag on a short stick, readable from both sides."""
        self.push(T(x, y, z) @ R("Z", yaw + self.rng.uniform(-6, 6)) @ R("Y", self.rng.uniform(-3, 3)))
        self.flat("brown", (.09, .07, .62), (0, 0, .28), skip="zZ")
        self.box((s + .12, .09, s + .12), (0, 0, .5 + s / 2), "wood_dark", bevel=.03)
        self.quadcard(SG, tag(n), s, s, T(0, .055, .5 + s / 2) @ R("Z", 180) @ R("X", 90))
        self.quadcard(SG, tag(n), s, s, T(0, -.055, .5 + s / 2) @ R("X", 90))
        self.pop()

    def sign(self, i, w, M, frame="wood_dark"):
        """Painted board, local XY plane, facing +Z, 4:3."""
        h = w * .75
        self.push(M)
        for s in (-1, 1):
            self.box((.34, h + .5, .30), (s * w / 2, 0, .02), frame, bevel=.07, grain=1)
            self.box((w + .5, .34, .32), (0, s * h / 2, .02), frame, bevel=.07, grain=0)
        self.quadcard(SG, board(i), w, h, T(0, 0, .10))
        self.pop()

    def awning(self, w, depth, drop, val=1.1, colour=0, seg=5):
        """Wall awning, top edge at the origin on the wall (local x along it, y up, z out). Two sided. colour 0 green, 1 yellow."""
        v0 = .5 if colour == 0 else 0
        uu = lambda x, t: ((x + w / 2) / 6.4, v0 + .015 + .47 * (1 - t))
        n = max(2, 2 * round(w / 1.6))
        dx = w / n
        prof = [(-drop * i / seg - .22 * math.sin(i / seg * math.pi), depth * i / seg) for i in range(seg + 1)]
        c = n // 2 + 1
        vs = [(-w / 2 + j * dx * 2, yy + .05 * math.sin(j * 1.7), zz) for yy, zz in prof for j in range(c)]
        fs, us = [], []
        for i in range(seg):
            for j in range(c - 1):
                f = (i * c + j, (i + 1) * c + j, (i + 1) * c + j + 1, i * c + j + 1)
                u = [uu(vs[q][0], .8 * k) for q, k in zip(f, (i / seg, (i + 1) / seg, (i + 1) / seg, i / seg))]
                fs += [f, f[::-1]]
                us += [u, u[::-1]]
        self.add(vs, fs[::2], AW, uvs=us[::2], smooth=60)
        self.add([(a, b - .05, z) for a, b, z in vs], fs[1::2], AW, uvs=us[1::2], smooth=60)
        yb, zb = prof[-1]
        for j in range(n):                             # scalloped valance, one tongue a stripe
            x0, x1 = -w / 2 + j * dx, -w / 2 + (j + 1) * dx
            m, L = (x0 + x1) / 2, val * self.rng.uniform(.95, 1.05)
            pts = [(x0, 0), (x0, -L * .62), (x0 + dx * .2, -L * .9), (m, -L), (x1 - dx * .2, -L * .9), (x1, -L * .62), (x1, 0)]
            p3 = [(x, yb + y + .02, zb + .03 + .05 * math.sin(-y * 2)) for x, y in pts]
            u = [uu(x, .8 + .2 * -y / (val * 1.05)) for x, y in pts]
            f = tuple(range(7))
            self.add(p3, [f], AW, uvs=[u], smooth=20)
            self.add([(a, b, z - .05) for a, b, z in p3], [f[::-1]], AW, uvs=[u[::-1]], smooth=20)
        self.cyl((-w / 2 - .15, yb - .06, zb - .10), (w / 2 + .15, yb - .06, zb - .10), .11, "wood_dark", seg=6, bevel=0)
        for s in (-1, 1):
            self.cyl((s * (w / 2 - .12), yb - .06, zb - .10), (s * (w / 2 - .12), -drop - .5, .1), .10, "wood_dark", seg=6, bevel=0)
            p = [(s * w / 2, a, b) for a, b in prof] + [(s * w / 2, yb, 0)]
            f = tuple(range(len(p)))
            u = [uu(-w / 2 + .3 + .02 * q[2], .5) for q in p]
            self.add(p, [f, f[::-1]], AW, uvs=[u, u[::-1]], smooth=20)


def export(k, name, extra=None, tags=("supermarket",)):
    n, big = k.tris(), {}
    for f, m in zip(k.f, k.m):
        big[k.mats[m]] = big.get(k.mats[m], 0) + len(f) - 2
    if max(big.values()) > 10000:
        raise RuntimeError(f"{name}: a part is over 10k {big}")
    ob = k.object(name)
    dd.export_multi(ob, name, "room", "supermarket", tags=list(tags), extra=extra, preview=False, keep_uvs=tuple(dd.MATERIALS))
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)
    return n
