"""Mesh kit for the `livingroom` agent: build_props_common.Kit plus upholstery, drapes, books, plants and arched walls. Imported, not run."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from mathutils.geometry import tessellate_polygon  # noqa: E402
from build_props_common import Kit, Matrix, R, S, T, V, X, Y, Z, align, smoothpath  # noqa: E402,F401
import dd  # noqa: E402

SW = {n: i for i, n in enumerate(["red", "teal", "yellow", "blue", "grape", "green", "orange", "white",
                                  "cream", "navy", "pink", "maroon", "pine", "black", "card", "gold"])}
P = "cls_paper"                      # shared atlas: 16 colour swatches and 16 book spines
SPINES = (1, 2, 3, 5, 6, 9, 10, 11, 13, 1, 5, 2, 13, 14)       # the red and orange spines stay out: the hero balloon is red
for _n in SW:
    dd.MATERIALS.setdefault(_n, {"tile": 8, "uv": "custom"})
dd.MATERIALS[P]["tile"] = 8
dd.MATERIALS["lvg_art"]["tile"] = dd.MATERIALS["lvg_rug"]["tile"] = 8
LX, RX, FY, BY, CZ = -35.0, 35.0, -34.0, 34.0, 32.0           # inner faces of the collision shell


def wallframe(right, normal, origin):
    m = Matrix((V(right), Z, V(normal))).transposed().to_4x4()
    m.translation = V(origin)
    return m


# local x = right along the wall, y = up, z = out into the room
WEST, EAST = wallframe((0, 1, 0), (1, 0, 0), (LX, 0, 0)), wallframe((0, -1, 0), (-1, 0, 0), (RX, 0, 0))
NORTH, SOUTH = wallframe((1, 0, 0), (0, -1, 0), (0, BY, 0)), wallframe((-1, 0, 0), (0, 1, 0), (0, FY, 0))

LAND = (.002, .502, .998, .998)


def portrait(i):
    return (i / 3 + .002, .002, (i + 1) / 3 - .002, .498)


def rrect(w, h, r, n=4):
    out = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def arch(x, hw, sill, spring, rise, n=14):
    """Closed loop, starts bottom left, goes up over the arch and down."""
    return [(x - hw, sill)] + [(x + hw * math.cos(math.pi * (1 - i / n)), spring + rise * max(0, math.sin(math.pi * i / n)) ** .86) for i in range(n + 1)] + [(x + hw, sill)]


def rect(x0, x1, y0, y1):
    return [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]


class LKit(Kit):
    ink = "white"

    def add(self, verts, faces, mat, M=None, uvs=None, raw=False, **kw):
        if mat in SW:
            self.ink, mat = mat, P
        if mat == P and not raw:
            i = SW[self.ink]
            L = [V(a) for a in verts]
            a, b = [p.x + .37 * p.z for p in L], [p.y * .6 + p.z for p in L]
            a0, b0 = min(a), min(b)
            s = 112 / max(max(a) - a0, max(b) - b0, 1.6)
            ox, oy = i % 8 * 128 + 8, i // 8 * 128 + 8
            q = [((ox + (u - a0) * s) / 1024, 1 - (oy + (v - b0) * s) / 1024) for u, v in zip(a, b)]
            uvs = [[q[k] for k in f] for f in faces]
        super().add(verts, faces, mat, M, uvs=uvs, **kw)

    def pick(self, *names):
        return self.rng.choice(names)

    def slab(self, mat, x0, x1, y0, y1, z0, z1, bevel=.06, **kw):
        self.box((x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), mat, bevel=bevel, **kw)

    def flat(self, mat, size, loc, skip="", M=None, grain=None, dens=1.0, uvo=None):
        """12 triangle box. skip: letters of faces to leave out, capital = positive side."""
        h = [s / 2 for s in size]
        vs = [(loc[0] + x * h[0], loc[1] + y * h[1], loc[2] + z * h[2]) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
        fs = {"z": (0, 2, 3, 1), "Z": (4, 5, 7, 6), "y": (0, 1, 5, 4), "Y": (3, 2, 6, 7), "x": (2, 0, 4, 6), "X": (1, 3, 7, 5)}
        self.add(vs, [f for k, f in fs.items() if k not in skip], mat, M, grain=grain, dens=dens, uvo=uvo, smooth=20)

    def fslab(self, mat, x0, x1, y0, y1, z0, z1, **kw):
        self.flat(mat, (x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), **kw)

    def card(self, mat, uv, w, h, x=0, y=0, z=.05, M=None):
        u0, v0, u1, v1 = uv
        self.add([(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)], [(0, 1, 2, 3)], mat, M,
                 uvs=[[(u0, v0), (u1, v0), (u1, v1), (u0, v1)]], raw=True)

    # ---- upholstery
    def soft(self, size, loc, mat, r=.3, s=2, puff=.05, rot=None, dens=1.0, grain=None, sag=0):
        """Stuffed box: rounded edges with s steps, faces domed by puff (inwards for the top if sag)."""
        h = [a / 2 for a in size]
        r = min(r, min(h) * .98)
        grid = []
        for a in h:
            q = [a - r + r * math.tan(math.pi / 4 * k / s) for k in range(s + 1)]
            grid.append([-v for v in q[::-1]] + ([0] if a - r > .4 else []) + q if a - r > .02 else [-v for v in q[::-1]] + q[1:])
        ids, vs, fs = {}, [], []

        def vid(p, ax, sg):
            inner = [max(-(h[i] - r), min(h[i] - r, p[i])) for i in range(3)]
            d = V([p[i] - inner[i] for i in range(3)])
            q = V(inner) + d.normalized() * r
            o = [i for i in range(3) if i != ax]
            f = 1
            for i in o:
                f *= max(0, 1 - (p[i] / h[i]) ** 2)
            q[ax] += sg * f * (puff if not (sag and ax == 2 and sg > 0) else -sag)
            key = tuple(round(c, 4) for c in q)
            if key not in ids:
                ids[key] = len(vs)
                vs.append(q)
            return ids[key]
        for ax in range(3):
            o = [i for i in range(3) if i != ax]
            for sg in (-1, 1):
                A_, B_ = grid[o[0]], grid[o[1]]
                for i in range(len(A_) - 1):
                    for j in range(len(B_) - 1):
                        q = []
                        for a, b in ((A_[i], B_[j]), (A_[i + 1], B_[j]), (A_[i + 1], B_[j + 1]), (A_[i], B_[j + 1])):
                            p = [0, 0, 0]
                            p[ax], p[o[0]], p[o[1]] = sg * h[ax], a, b
                            q.append(vid(p, ax, sg))
                        q = [c for n, c in enumerate(q) if c not in q[:n]]
                        if len(q) < 3:
                            continue
                        nn = (V(vs[q[1]]) - V(vs[q[0]])).cross(V(vs[q[2]]) - V(vs[q[0]]))
                        fs.append(q if nn[ax] * sg > 0 else q[::-1])
        m = Matrix.Translation(loc)
        if rot is not None:
            m = m @ R("Z", rot[2]) @ R("Y", rot[1]) @ R("X", rot[0])
        self.add(vs, fs, mat, m, smooth=85, dens=dens, grain=grain)

    def piping(self, w, h, r, z, mat, t=.06, M=None, n=3):
        self.tube([(x, y, z) for x, y in rrect(w, h, r, n)], t, mat, 5, M=M, closed=True)

    def cushion(self, w, h, t, M, mat, trim=None):
        """Scatter cushion in the local XY plane, pinched corners."""
        n = 6
        pin = lambda a, c: 1 - .09 * (1 - abs(a * c)) * max(abs(a), abs(c)) ** 4
        vs, fs = [], []
        for sg in (1, -1):
            b = len(vs)
            for j in range(n + 1):
                for i in range(n + 1):
                    a, c = -1 + 2 * i / n, -1 + 2 * j / n
                    k = (max(0, 1 - abs(a) ** 2.6) * max(0, 1 - abs(c) ** 2.6)) ** .55
                    vs.append((a * w / 2 * pin(a, c), c * h / 2 * pin(a, c), sg * t / 2 * k))
            for j in range(n):
                for i in range(n):
                    q = (b + j * (n + 1) + i, b + j * (n + 1) + i + 1, b + (j + 1) * (n + 1) + i + 1, b + (j + 1) * (n + 1) + i)
                    fs.append(q if sg > 0 else q[::-1])
        self.add(vs, fs, mat, M, smooth=70, grain=1)
        if trim:
            q = [-1, -.5, 0, .5]
            lp = [(a, -1) for a in q] + [(1, a) for a in q] + [(-a, 1) for a in q] + [(-1, -a) for a in q]
            self.tube([(a * w / 2 * pin(a, c), c * h / 2 * pin(a, c), 0) for a, c in lp], .055, trim, 4, M=M, closed=True)

    def drape(self, path, width, mat, M=None, n=8, th=.07, wav=.035, fringe=None, dens=1.0):
        """Blanket following path [(y, z)...] in local YZ, width along X. Lies on the left-hand side of the path."""
        p = [V((0, a, b)) for a, b in path]
        m = len(p)
        t = dd.MATERIALS[mat]["tile"] / dens
        nr = []
        for i in range(m):
            d = (p[min(i + 1, m - 1)] - p[max(i - 1, 0)]).normalized()
            nr.append(V((0, -d.z, d.y)))
        ln = [0]
        for a, b in zip(p, p[1:]):
            ln.append(ln[-1] + (b - a).length)
        vs, us = [], []
        for i in range(m):
            for j in range(n + 1):
                f = j / n - .5
                end = max(0, 1 - 3.2 * min(i, m - 1 - i) / m)
                q = p[i] + nr[i] * (th + wav * math.sin(j * 1.9 + i * .35) * (1 + 1.2 * end))
                q.x = f * width * (1 + .03 * math.sin(i * 1.3)) + .10 * math.sin(i * .9)
                vs.append(q)
                us.append((f * width / t, ln[i] / t))
        g = n + 1
        fs = [(i * g + j, (i + 1) * g + j, (i + 1) * g + j + 1, i * g + j + 1) for i in range(m - 1) for j in range(n)]
        c = (vs[fs[0][1]] - vs[fs[0][0]]).cross(vs[fs[0][2]] - vs[fs[0][0]])
        if c.dot(nr[0]) < 0:
            fs = [f[::-1] for f in fs]
        rim = [i * g for i in range(m)] + [(m - 1) * g + j for j in range(1, g)] + [i * g + n for i in range(m - 2, -1, -1)] + [j for j in range(n - 1, 0, -1)]
        b = len(vs)
        for k in rim:
            vs.append(vs[k] - nr[k // g] * (th + .04))
            us.append((us[k][0] + .02, us[k][1] + .02))
        L = len(rim)
        for k in range(L):
            q = (rim[k], rim[(k + 1) % L], b + (k + 1) % L, b + k)
            fs += [q, q[::-1]]
        self.add(vs, fs, mat, M, uvs=[[us[k] for k in f] for f in fs], smooth=60)
        if fringe:
            if M is not None:
                self.push(M)
            for i, i2 in ((0, 1), (m - 1, m - 2)):
                d = (p[i] - p[i2]).normalized()
                for j in range(2 * n + 1):
                    f = j / 2
                    e = min(int(f), n - 1)
                    a = vs[i * g + e].lerp(vs[i * g + e + 1], f - e) - nr[i] * .03
                    self.cyl(a, a + d * .34 + V((self.rng.uniform(-.05, .05), 0, 0)), .045, fringe, r1=.07, seg=4, bevel=0, caps=(0, 1))
            if M is not None:
                self.pop()

    # ---- things
    def book(self, i, w, h, d, x, y, z, lean=0):
        """Standing book, spine towards +Y at y. Origin = bottom centre of the spine."""
        i %= 16
        u0, u1 = (i * 64 + 2) / 1024, (i * 64 + 62) / 1024
        a, b = w / 2, .05
        vs = [(-a, 0, 0), (a, 0, 0), (a, 0, h), (-a, 0, h), (-a, -d, 0), (a, -d, 0), (a, -d, h), (-a, -d, h), (0, b, 0), (0, b, h)]
        cc = [(u0 + .012, .56), (u0 + .014, .56), (u0 + .014, .57), (u0 + .012, .57)]
        um = (u0 + u1) / 2
        fs = [(1, 8, 9, 2), (8, 0, 3, 9), (3, 0, 4, 7), (1, 2, 6, 5)]
        us = [[(u0, .502), (um, .502), (um, .748), (u0, .748)], [(um, .502), (u1, .502), (u1, .748), (um, .748)], cc, cc]
        page = [(968 / 1024, 1 - 60 / 1024), (980 / 1024, 1 - 60 / 1024), (980 / 1024, 1 - 72 / 1024), (968 / 1024, 1 - 72 / 1024)]
        fs.append((3, 7, 6, 2))
        us.append(page)
        self.add(vs, fs, P, T(x, y, z) @ R("Y", lean), uvs=us, raw=True, smooth=45)

    def books(self, x0, x1, y, z, hmax, depth, full=1.0, k=1.0):
        """Shelf of books from x0 to x1, with gaps, leaning ones and flat piles. k scales the thickness."""
        r = self.rng
        x = x0 + .05
        while x < x1 - .5 * k:
            q = r.random()
            if q > full:
                x += r.uniform(.6, 1.5)
                continue
            if q < .13 and x1 - x > 1.7 * k:
                zz = z
                for _ in range(r.randint(2, 4)):
                    t = r.uniform(.22, .36) * k
                    if zz + t > z + hmax:
                        break
                    self.fslab(r.choice(["teal", "yellow", "pine", "navy", "cream", "card", "green"]), x + .05, x + r.uniform(1.4, 1.65) * k, y - depth * .85, y - r.uniform(.02, .2), zz, zz + t - .02)
                    zz += t
                x += 1.75 * k
                continue
            for _ in range(r.randint(3, 7)):
                w = r.uniform(.26, .50) * k
                if x + w > x1 - .04:
                    return
                self.book(r.choice(SPINES), w - .014, hmax * r.uniform(.68, .96), depth * r.uniform(.7, .9), x + w / 2, y - r.uniform(0, .10), z)
                x += w
            if q > .80 * full and x < x1 - 1.0 * k:
                w = r.uniform(.3, .4) * k
                self.book(r.choice(SPINES), w, hmax * .8, depth * .8, x + w / 2 + .04, y, z, lean=-10)
                x += w + hmax * .16

    def pot(self, r, h, mat, x=0, y=0, z=0, band=None):
        prof = [(0, 0), (r * .70, 0), (r * .76, .05), (r * .96, h * .74), (r * .98, h * .75), (r * 1.10, h * .77), (r * 1.10, h - .05), (r * 1.04, h), (r * .90, h), (r * .86, h * .86)]
        self.lathe(prof, mat, 14, T(x, y, z), smooth=38)
        self.lathe([(r * .88, h * .87), (0, h * .92)], "soil", 10, T(x, y, z), smooth=80)
        if band:
            self.lathe([(r * .86, h * .36), (r * .90, h * .38), (r * .955, h * .60), (r * .93, h * .62)], band, 14, T(x, y, z), smooth=30)

    def leaves(self, c, h, n, spread, w=.36, droop=.55, seg=5, upright=.9, across=2):
        """Rosette of arching leaves from point c."""
        r = self.rng
        for i in range(n):
            a = i * 2.399 + r.uniform(-.25, .25)
            q = (i + .5) / n
            L = h * r.uniform(.75, 1.08) * (.62 + .38 * (1 - q))
            out = spread * (.35 + .85 * q) * r.uniform(.8, 1.15)
            d = V((math.cos(a), math.sin(a), 0))
            pts = []
            for j in range(seg):
                f = j / (seg - 1)
                pts.append(V(c) + d * (out * f ** 1.25 + .06 * f) + Z * (L * (f * upright - droop * q * f * f)))
            ww = [w * L / 3 * k for k in ([.25, .8, 1, .72, 0] if seg == 5 else [.3, 1, .75, 0])]
            self.blade(pts, ww, side=(-d.y, d.x, 0), cup=.35, thick=.02, across=across, under=True)

    def trail(self, p, L, n, d=(0, 1, 0), w=.42):
        """Hanging stem with leaves; d = direction away from the wall."""
        r, ph = self.rng, self.rng.uniform(0, 6)
        d = V(d)
        sd = d.cross(Z)
        path = [V(p) + sd * (.22 * math.sin(ph + i * 1.4)) + d * (.10 * math.sin(math.pi * min(i / 2, 1))) - Z * L * i / 5 for i in range(6)]
        self.tube(path, .035, "leaf_broad", 3, caps=False)
        for i in range(n):
            t = (i + .4) / n * 5
            k = min(int(t), 4)
            c = path[k].lerp(path[k + 1], t - k)
            s = -1 if i % 2 else 1
            q = w * r.uniform(.8, 1.25) * (1.1 - .07 * t)
            e = (sd * s * r.uniform(.6, 1) + d * .35 - Z * r.uniform(.5, .9)).normalized()
            self.blade([c, c + e * q + d * .06, c + e * q * 1.9 - Z * .12], [q * .25, q * .55, 0], side=e.cross(d), cup=.3, thick=.015, across=2)

    # ---- architecture
    def holed(self, mat, outer, holes, depth=0, reveal=None, z=0, dens=1.0, back=False):
        """Wall face in the local XY plane with real openings, and reveals going back by depth."""
        loops = [[V((a, b, 0)) for a, b in lp] for lp in [outer] + list(holes)]
        pts = [p + V((0, 0, z)) for lp in loops for p in lp]
        fs = []
        for a, b, c in tessellate_polygon(loops):
            n = (pts[b] - pts[a]).cross(pts[c] - pts[a])
            if n.length > 1e-7:
                fs.append((a, b, c) if (n.z > 0) != back else (c, b, a))
        self.add(pts, fs, mat, smooth=20, dens=dens, grain=1)
        for lp in holes if depth else ():
            n = len(lp)
            c = V((sum(a for a, _ in lp) / n, sum(b for _, b in lp) / n, z - depth / 2))
            vs = [V((a, b, zz)) for a, b in lp for zz in (z, z - depth)]
            out = []
            for i in range(n):
                k = (i + 1) % n
                f = (2 * i, 2 * i + 1, 2 * k + 1, 2 * k)
                nn = (vs[f[1]] - vs[f[0]]).cross(vs[f[2]] - vs[f[0]])
                mid = (vs[f[0]] + vs[f[2]]) / 2
                out.append(f if nn.dot(c - mid) > 0 else f[::-1])
            self.add(vs, out, reveal or mat, smooth=50, dens=dens)

    def trim(self, lp, w, d, mat, z=0, closed=True, bevel=.08):
        """Boards along a loop."""
        n = len(lp)
        for i in range(n if closed else n - 1):
            p, q = V((*lp[i], 0)), V((*lp[(i + 1) % n], 0))
            e = q - p
            if e.length < .01:
                continue
            self.box((e.length + w * .55, w, d), (p + q) / 2 + V((0, 0, z)), mat, bevel=min(bevel, w * .3), grain=0, rot=(0, 0, math.degrees(math.atan2(e.y, e.x))))

    def frame(self, x, y, w, h, uv, mat="wood_dark", rot=0, mw=.5, z=0, mount="cream"):
        """Picture: outer size w x h, frame and mount, .30 deep, no words."""
        self.push(T(x, y, z) @ R("Z", rot))
        self.slab(mat, -w / 2, w / 2, h / 2 - mw, h / 2, 0, .30, .09, grain=0)
        self.slab(mat, -w / 2, w / 2, -h / 2, -h / 2 + mw, 0, .30, .09, grain=0)
        for s in (-1, 1):
            a, b = sorted((s * w / 2, s * (w / 2 - mw)))
            self.slab(mat, a, b, -h / 2 + mw * .9, h / 2 - mw * .9, 0, .28, .09, grain=1)
        iw, ih = w - 2 * mw + .06, h - 2 * mw + .06
        self.fslab(mount, -iw / 2, iw / 2, -ih / 2, ih / 2, 0, .07, skip="xXyYz")
        m = min(iw, ih) * .07
        self.card("lvg_art", uv, iw - 2 * m, ih - 2 * m, z=.115)
        self.pop()

    def balloon(self, c, r, mat, string=None, seg=14):
        pr = [(.14 * r, -1.40 * r), (.05 * r, -1.25 * r)]
        for i in range(1, 10):
            t = math.pi * i / 9
            y = -math.cos(t)
            pr.append((math.sin(t) * (1 - .16 * y * y if y < 0 else 1) * r if i < 9 else 0, y * r * (1.24 if y < 0 else 1.04)))
        self.lathe(pr, mat, seg, T(*c), smooth=80)
        if string:
            self.tube(smoothpath([V(c) - Z * 1.38 * r, V(c).lerp(V(string), .5) + V((.18, .1, 0)), V(string)], 7), .03, "white", 3, caps=False)


A = {}


def asset(seed=1):
    def deco(fn):
        def go():
            k = LKit(seed)
            e = fn(k)
            return export(k, fn.__name__, extra=e if isinstance(e, dict) else None)
        A[fn.__name__] = go
        return fn
    return deco


def export(k, name, extra=None):
    big = {}
    for f, m in zip(k.f, k.m):
        big[k.mats[m]] = big.get(k.mats[m], 0) + len(f) - 2
    if max(big.values()) > 10000:
        raise RuntimeError(f"{name}: a part is over 10k {big}")
    ob = k.object(name)
    dd.export_multi(ob, name, "room", "living_room", tags=["living_room"], extra=extra, preview=False, keep_uvs=tuple(dd.MATERIALS))
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)
