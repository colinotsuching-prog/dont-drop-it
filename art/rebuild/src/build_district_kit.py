"""Low-poly mesh kit for the `district` agent (buildings, street props, ground, skyline). Imported, not run by itself.

Plain vertex / face / UV arrays. UVs are written when a shape is added, at each material's tile size, so a whole building can
be bent afterwards (Kit.warp) without the plaster swimming. Faces are wound outwards by construction or by `centre` test."""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.geometry import tessellate_polygon

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import dd  # noqa: E402

V = Vector
TAU = math.tau


def T(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def R(axis, deg):
    return Matrix.Rotation(math.radians(deg), 4, axis)


def along(p0, d):
    m = V(d).to_track_quat("Z", "Y").to_matrix().to_4x4()
    m.translation = V(p0)
    return m


def balloon2d(r, n=22):
    out = []
    for i in range(n):
        t = TAU * i / n
        x, y = math.sin(t), math.cos(t)
        out.append((r * x * (1 - .16 * y * y), r * 1.24 * y) if y < 0 else (r * x, r * 1.04 * y))
    return out[::-1]


class Kit:
    def __init__(self, seed=1):
        self.v, self.f, self.uv, self.mi, self.mats = [], [], [], [], []
        self.rnd = random.Random(seed)
        self.M = Matrix.Identity(4)
        self.stack = []
        self.log = {}
        self.tag = "misc"
        self.alias = {}

    # ---- transforms
    def push(self, m):
        self.stack.append(self.M)
        self.M = self.M @ m

    def pop(self):
        self.M = self.stack.pop()

    # ---- core
    def add(self, verts, faces, mat, M=None, uvs=None, grain=None, off=None, centre=None, scale=1.0):
        """uvs: per face list of (u, v) (already 0-1 texture space). Otherwise box projection of the LOCAL verts.
        grain: local axis index that texture V should follow. centre: flip faces that look towards this point."""
        L = [V(p) for p in verts]
        mat = self.alias.get(mat, mat)
        if mat not in self.mats:
            self.mats.append(mat)
        mi = self.mats.index(mat)
        t = float(dd.MATERIALS[mat].get("tile") or 1) * scale
        ou, ov = off if off is not None else (0, 0)
        W = self.M @ M if M is not None else self.M
        b = len(self.v)
        self.v += [W @ p for p in L]
        seen = set()
        for i, f in enumerate(faces):
            f = list(f)
            if frozenset(f) in seen:                         # back side of a two-sided face: needs its own points, or importers drop it
                self.v += [W @ L[j] for j in f]
                f, L = list(range(len(L), len(L) + len(f))), L + [L[j] for j in f]
            seen.add(frozenset(f))
            n = V((0, 0, 0))
            for j in range(1, len(f) - 1):
                n += (L[f[j]] - L[f[0]]).cross(L[f[j + 1]] - L[f[0]])
            u = list(uvs[i]) if uvs else None
            if centre is not None:
                c = sum((L[k] for k in f), V((0, 0, 0))) / len(f)
                if n.dot(c - V(centre)) < 0:
                    f.reverse()
                    n = -n
                    if u:
                        u.reverse()
            if u is None:
                ax = max(range(3), key=lambda k: abs(n[k]))
                s = 1 if n[ax] >= 0 else -1
                u = []
                for k in f:
                    p = L[k]
                    if grain is not None:
                        g = grain if grain != ax else (2 if ax != 2 else 1)
                        o = [q for q in range(3) if q not in (ax, g)][0]
                        u.append(((p[o] * s + ou) / t, (p[g] + ov) / t))
                    elif ax == 0:
                        u.append(((p.y * s + ou) / t, (p.z + ov) / t))
                    elif ax == 1:
                        u.append(((-p.x * s + ou) / t, (p.z + ov) / t))
                    else:
                        u.append(((p.x + ou) / t, (p.y * s + ov) / t))
            self.f.append([b + k for k in f])
            self.uv.append(u)
            self.mi.append(mi)
            self.log[self.tag] = self.log.get(self.tag, 0) + len(f) - 2

    def roff(self, mat):
        if mat.startswith("wood"):                      # keep a board inside one printed plank
            t = dd.MATERIALS[mat]["tile"]
            return ((self.rnd.randrange(4) + .5) * t / 4, self.rnd.uniform(0, t))
        return (self.rnd.uniform(0, 8), self.rnd.uniform(0, 8))

    def box(self, mat, size, loc=(0, 0, 0), rot=(0, 0, 0), bev=0.0, skip="", taper=None, grain=None, off=None):
        """12 tris (bev=0) or 44 tris. skip: faces to leave out, letters from 'xXyYzZ' (lower = negative side)."""
        h = [abs(s) / 2 for s in size]
        if grain is None and mat.startswith("wood"):
            grain = max(range(3), key=lambda i: h[i])
        off = self.roff(mat) if off is None else off
        m = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        tx, ty = taper or (1, 1)

        def tp(p):
            return (p[0] * tx, p[1] * ty, p[2]) if p[2] > 0 else p
        if bev <= 0:
            vs = [tp((x * h[0], y * h[1], z * h[2])) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
            fs = {"z": (0, 2, 3, 1), "Z": (4, 5, 7, 6), "y": (0, 1, 5, 4), "Y": (3, 2, 6, 7), "x": (2, 0, 4, 6), "X": (1, 3, 7, 5)}
            self.add(vs, [f for k, f in fs.items() if k not in skip], mat, m, grain=grain, off=off)
            return
        b = min(bev, min(h) * .9)
        ids, vs, fs = {}, [], []
        for sg in [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]:
            for ax in range(3):
                ids[sg, ax] = len(vs)
                vs.append(tp(tuple(sg[i] * (h[i] - (0 if i == ax else b)) for i in range(3))))
        for ax in range(3):
            o = [i for i in range(3) if i != ax]
            for s in (-1, 1):
                if "xyz"[ax] in skip and s < 0 or "XYZ"[ax] in skip and s > 0:
                    continue
                q = []
                for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    sg = [0, 0, 0]
                    sg[ax], sg[o[0]], sg[o[1]] = s, a, c
                    q.append(ids[tuple(sg), ax])
                fs.append(q)
            for a in (-1, 1):
                for c in (-1, 1):
                    s0, s1 = [0] * 3, [0] * 3
                    s0[ax], s1[ax] = -1, 1
                    s0[o[0]] = s1[o[0]] = a
                    s0[o[1]] = s1[o[1]] = c
                    fs.append([ids[tuple(s0), o[0]], ids[tuple(s1), o[0]], ids[tuple(s1), o[1]], ids[tuple(s0), o[1]]])
        for sg in [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]:
            fs.append([ids[sg, k] for k in range(3)])
        self.add(vs, fs, mat, m, grain=grain, off=off, centre=(0, 0, 0))

    def quad(self, mat, pts, uvs=None, two=False, **kw):
        n = len(pts)
        self.add(pts, [tuple(range(n))] + ([tuple(range(n))[::-1]] if two else []), mat,
                 uvs=([uvs] + ([uvs[::-1]] if two else [])) if uvs else None, **kw)

    def lathe(self, mat, prof, n=12, M=None, caps=(0, 1), a0=0, wob=None):
        """prof [(r, z)...] bottom to top, outward faces. caps close flat ends."""
        vs, rows, fs, us = [], [], [], []
        t = float(dd.MATERIALS[mat].get("tile") or 1)
        rm = max(r for r, _ in prof)
        ucirc = max(1, round(TAU * rm / t * 2)) / 2 if TAU * rm > t * .4 else TAU * rm / t
        ln = [0]
        for a, b in zip(prof, prof[1:]):
            ln.append(ln[-1] + math.hypot(a[0] - b[0], a[1] - b[1]) / t)
        for r, z in prof:
            if r < 1e-5:
                rows.append([len(vs)] * n)
                vs.append((0, 0, z))
            else:
                rows.append(list(range(len(vs), len(vs) + n)))
                vs += [(r * math.cos(a0 + TAU * j / n), r * math.sin(a0 + TAU * j / n), z) for j in range(n)]
        for i in range(len(prof) - 1):
            for j in range(n):
                k = (j + 1) % n
                q = [(rows[i][j], j, i), (rows[i][k], j + 1, i), (rows[i + 1][k], j + 1, i + 1), (rows[i + 1][j], j, i + 1)]
                q = [e for x, e in enumerate(q) if e[0] not in [w[0] for w in q[:x]]]
                if len(q) > 2:
                    fs.append([e[0] for e in q])
                    us.append([(ucirc * e[1] / n, ln[e[2]]) for e in q])
        for c, row, r in ((caps[0], rows[0][::-1], prof[0][0]), (caps[1], rows[-1], prof[-1][0])):
            if c and r > 1e-5:
                fs.append(row)
                us.append([(vs[i][0] / t, vs[i][1] / t) for i in row])
        self.add(vs, fs, mat, M, uvs=us)

    def cyl(self, mat, p0, p1, r, n=8, r1=None, caps=(1, 1)):
        d = V(p1) - V(p0)
        self.lathe(mat, [(r, 0), (r if r1 is None else r1, d.length)], n, along(p0, d), caps)

    def ball(self, mat, c, r, n=12, m=7, M=None, drop=False):
        """drop=True draws a balloon with a knot, r = body radius."""
        prof = []
        if drop:
            prof = [(0, -1.42 * r), (.17 * r, -1.42 * r), (.06 * r, -1.22 * r)]
        for i in range(1 if drop else 0, m + 1):
            t = math.pi * i / m
            y = -math.cos(t)
            prof.append((0 if i in (0, m) else math.sin(t) * (1 - .16 * y * y if drop and y < 0 else 1) * r, y * r * ((1.24 if y < 0 else 1.04) if drop else 1)))
        self.lathe(mat, prof, n, T(*c) @ (M or Matrix.Identity(4)), (0, 0))

    def tube(self, mat, pts, r, n=5, caps=True):
        P = [V(p) for p in pts]
        tn = [(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized() for i in range(len(P))]
        u = V((0, 0, 1)) if abs(tn[0].z) < .9 else V((1, 0, 0))
        vs, fs, us, ln = [], [], [], 0
        t = float(dd.MATERIALS[mat].get("tile") or 1)
        for i, p in enumerate(P):
            u = (u - tn[i] * u.dot(tn[i])).normalized()
            s = tn[i].cross(u)
            vs += [p + (u * math.cos(TAU * j / n) + s * math.sin(TAU * j / n)) * r for j in range(n)]
        for i in range(len(P) - 1):
            d = (P[i + 1] - P[i]).length / t
            for j in range(n):
                k = (j + 1) % n
                fs.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
                a, b = TAU * r / t * j / n, TAU * r / t * (j + 1) / n
                us.append([(a, ln), (b, ln), (b, ln + d), (a, ln + d)])
            ln += d
        if caps:
            fs += [tuple(range(n))[::-1], tuple(range((len(P) - 1) * n, len(P) * n))]
            us += [[(.1, .1)] * n] * 2
        self.add(vs, fs, mat, uvs=us)

    def prism(self, mat, pts, depth, M=None, back=False, grain=None, bev=0, off=None):
        """2D outline in local XY extruded along +Z. bev insets the front rim."""
        p = [V((a, b, 0)) for a, b in pts]
        if sum(p[i].x * p[(i + 1) % len(p)].y - p[(i + 1) % len(p)].x * p[i].y for i in range(len(p))) < 0:
            p.reverse()
        n = len(p)
        top = p
        if bev:
            top = []
            for i in range(n):
                e0, e1 = (p[i] - p[i - 1]).normalized(), (p[(i + 1) % n] - p[i]).normalized()
                m = V((-e0.y - e1.y, e0.x + e1.x, 0))
                m = m.normalized() if m.length > 1e-6 else V((-e0.y, e0.x, 0))
                top.append(p[i] + m * bev / max(.5, m.dot(V((-e0.y, e0.x, 0)))))
        z = V((0, 0, 1))
        rings = [p, [q + z * (depth - bev) for q in p]] + ([[q + z * depth for q in top]] if bev else [])
        vs = [q for r in rings for q in r]
        fs = []
        for r in range(len(rings) - 1):
            for i in range(n):
                k = (i + 1) % n
                fs.append((r * n + i, r * n + k, (r + 1) * n + k, (r + 1) * n + i))
        base = (len(rings) - 1) * n
        for a, b, c in tessellate_polygon([[V(q) for q in top]]):
            f = (a, b, c) if (top[b] - top[a]).cross(top[c] - top[a]).z > 0 else (c, b, a)
            fs.append(tuple(base + i for i in f))
            if back:
                fs.append(f[::-1])
        self.add(vs, fs, mat, M, grain=grain, off=off)

    # ---- architecture. A "face" matrix has local +Y = out of the wall, X along it, Z up; wall plane at y = 0.
    def wall(self, mat, w, z0, z1, holes=(), depth=.7, x0=None):
        """Wall panel with real openings. holes: (x, z, w, h[, depth]) centre x, bottom z. Adds reveals, not panes."""
        xa, xb = (-w / 2, w / 2) if x0 is None else (x0, x0 + w)
        xs = sorted({xa, xb, *[h[0] + s * h[2] / 2 for h in holes for s in (-1, 1)]})
        zs = sorted({z0, z1, *[h[1] for h in holes], *[h[1] + h[3] for h in holes]})
        vs = [(x, 0, z) for z in zs for x in xs]
        nx, fs = len(xs), []
        for j in range(len(zs) - 1):
            run = None
            for i in range(nx - 1):
                cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
                if not any(abs(cx - h[0]) < h[2] / 2 and h[1] < cz < h[1] + h[3] for h in holes):
                    fs.append((j * nx + i + 1, j * nx + i, (j + 1) * nx + i, (j + 1) * nx + i + 1))
        self.add(vs, fs, mat)
        for h in holes:
            x, z, a, b = h[:4]
            d = h[4] if len(h) > 4 else depth
            l, r, o, t = x - a / 2, x + a / 2, z, z + b
            q = [(l, 0, o), (r, 0, o), (r, 0, t), (l, 0, t), (l, -d, o), (r, -d, o), (r, -d, t), (l, -d, t)]
            self.add(q, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat, centre=None)
            # reveals must look into the opening
            for k in range(1, 5):
                f, u = self.f[-k], self.uv[-k]
                c = V((x, -d / 2, z + b / 2))
                p = [q[i - (len(self.v) - 8)] for i in f]
                nn = (V(p[1]) - V(p[0])).cross(V(p[2]) - V(p[0]))
                if nn.dot(c - V(p[0])) < 0:
                    f.reverse()
                    u.reverse()

    def window(self, x, z, w, h, pane="window_warm", frame="wood_warm", depth=.7, shutter=None, sill="concrete", flowers=False, open_deg=0, curtain=None):
        self.tag = "window"
        d = -depth
        self.quad(pane, [(x + w / 2, d, z), (x - w / 2, d, z), (x - w / 2, d, z + h), (x + w / 2, d, z + h)], off=self.roff(pane))
        # chunky outer frame, proud of the wall
        t = .34
        self.box(frame, (w + .75, .34, t), (x, .08, z + h + t / 2 - .05), skip="y")
        for s in (-1, 1):
            self.box(frame, (t, .30, h), (x + s * (w / 2 + t / 2 - .06), .06, z + h / 2), skip="yzZ")
        if curtain:
            for s in (-1, 1):
                a, b = x + s * w / 2, x + s * w * .27
                q = [(a, d + .05, z + h), (b, d + .05, z + h), (x + s * w * .36, d + .05, z), (a, d + .05, z)]
                self.quad(curtain, q if s > 0 else q[::-1], off=(0, 0))
        self.box(sill, (w + 1.1, .85, .36), (x, .22, z - .16), bev=.08)
        # sash cross, set back so the reveal reads
        y = d + .16
        for s in (-1, 1):
            self.box(frame, (.22, .2, h), (x + s * (w / 2 - .11), y, z + h / 2), skip="yzZ")
        self.box(frame, (w, .2, .22), (x, y, z + h - .11), skip="yxXZ")
        self.box(frame, (w, .2, .2), (x, y + .01, z + h * .56), skip="yxX")
        self.box(frame, (.2, .2, h), (x, y, z + h / 2), skip="yzZ")
        if shutter:
            sw = w / 2 + .1
            for s in (-1, 1):
                a = open_deg if s > 0 else open_deg * .4
                self.push(T(x + s * (w / 2 + .3), .12, z + h / 2) @ R("Z", s * a))
                self.box(shutter, (sw, .2, h + .1), (s * sw / 2, .1, 0), skip="y")
                for q in (-.36, -.12, .12, .36):
                    self.box(shutter, (sw * .72, .14, h * .13), (s * sw / 2, .24, q * h), (-18, 0, 0), skip="yxX")
                self.pop()
        if flowers:
            self.tag = "plants"
            self.box("wood_dark", (w + .5, .9, .75), (x, .72, z - .5), skip="y", taper=(1.05, 1.12))
            self.clump((x - w * .22, .75, z - .15), .9, 6)
            self.clump((x + w * .25, .8, z - .15), .8, 6)
            for i in range(3):
                self.ball("metal_red", (x + (i - 1) * w * .32, 1.0, z + .42 + .12 * (i % 2)), .22, 6, 3)
        self.tag = "misc"

    def door(self, x, w=3.9, h=7.4, mat="wood_dark", frame="plastic_white", depth=.6, step=.45, z=0.0):
        self.tag = "door"
        d = -depth
        self.quad(mat, [(x + w / 2, d, z), (x - w / 2, d, z), (x - w / 2, d, z + h), (x + w / 2, d, z + h)], grain=2, off=self.roff(mat))
        for s in (-1, 1):
            self.box(frame, (.42, .36, h + .1), (x + s * (w / 2 + .15), .08, z + h / 2), skip="yz")
        self.box(frame, (w + 1.1, .46, .5), (x, .12, z + h + .2), skip="y")
        for zz, hh in ((h * .24, h * .30), (h * .68, h * .36)):
            self.box(mat, (w * .68, .22, hh), (x, d + .1, z + zz), skip="y", bev=.09)
        self.ball("metal_brass", (x - w * .36, d + .28, z + h * .45), .2, 6, 4)
        if step:
            self.box("concrete", (w + 1.6, 1.9, step), (x, .9, z + step / 2 - .02), skip="yz")
        self.tag = "misc"

    def clump(self, c, r, n=7, up=.6, hang=0):
        """Tuft of folded two-sided leaves. hang>0 lets it trail down."""
        a0 = self.rnd.uniform(0, 6)
        for i in range(n):
            a = a0 + TAU * i / n + self.rnd.uniform(-.25, .25)
            L = r * self.rnd.uniform(.85, 1.25)
            e = up * self.rnd.uniform(.6, 1.4)
            d = V((math.cos(a), math.sin(a), 0))
            s = V((-d.y, d.x, 0)) * r * .30
            p0 = V(c)
            p1 = p0 + d * L * .55 + V((0, 0, L * e))
            p2 = p0 + d * L * 1.1 + V((0, 0, L * (e * .55 - hang)))
            vs = [p0 - s * .3, p0 + s * .3, p1 - s, p1 + s, p2]
            u = [[(.35, 0), (.65, 0), (1, .55), (0, .55)], [(0, .55), (1, .55), (.5, 1)]]
            fs = [(0, 1, 3, 2), (2, 3, 4)]
            self.add(vs, fs + [f[::-1] for f in fs], "leaf_broad", uvs=u + [q[::-1] for q in u])

    def vine(self, p, length, n=7, w=.6):
        """Trailing plant down a wall (face-local, y is out): a stem with overlapping folded leaves."""
        x, y, z = p
        ph = self.rnd.uniform(0, 6)
        path = [V((x + .28 * math.sin(ph + i * 1.3), y + .08, z - length * i / 4)) for i in range(5)]
        self.tube("leaf_broad", path, .06, 3, False)
        for i in range(n):
            t = (i + .3) / n
            c = V((x + .28 * math.sin(ph + t * 5.2), y + .1, z - length * t))
            s = (-1 if i % 2 else 1)
            k = w * self.rnd.uniform(.8, 1.25) * (1.1 - .45 * t)
            d = V((s * self.rnd.uniform(.5, .9), .35, -self.rnd.uniform(.6, 1.0))).normalized() * k * 1.5
            side = V((-d.z, 0, d.x)).normalized() * k * .5
            m = c + d * .45
            m.y += .16
            u = [[(.5, 0), (1, .5), (.5, .5)], [(1, .5), (.5, 1), (.5, .5)], [(.5, 1), (0, .5), (.5, .5)], [(0, .5), (.5, 0), (.5, .5)]]
            vs = [c, c + d * .42 + side, c + d, c + d * .42 - side, m]
            f = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
            self.add(vs, f + [(3, 2, 1, 0)], "leaf_broad", uvs=u + [[(0, .5), (.5, 1), (1, .5), (.5, 0)]])

    def corrugated(self, w, L, M, under=True, mat="roof_corrugated"):
        """Rib sheet, local X across, Y down the slope from 0 to L, Z up. One texture rib = one modelled rib (1 stud)."""
        n = max(2, round(w * 2))
        vs, fs, us = [], [], []
        for j, y in enumerate((0, L)):
            vs += [(-w / 2 + w * i / n, y, .13 * (-1) ** i) for i in range(n + 1)]
        vs += [(x, y, z - .1) for x, y, z in vs]
        o, m = self.rnd.randrange(12), n + 1
        for i in range(n):
            u0, u1 = (o + i / 2) / 12 + .021, (o + i / 2 + .5) / 12 + .021
            uv = [(u0, 0), (u1, 0), (u1, -L / 8), (u0, -L / 8)]
            fs.append((i, i + 1, m + i + 1, m + i))
            us.append(uv)
            if under:
                fs.append((2 * m + i, 2 * m + i + 1, 3 * m + i + 1, 3 * m + i)[::-1])
                us.append(uv[::-1])
            fs.append((m + i, m + i + 1, 3 * m + i + 1, 3 * m + i))
            us.append([(u0, .1), (u1, .1), (u1, .12), (u0, .12)])
        self.add(vs, fs, mat, M, uvs=us)

    def tiles(self, w, L, M, row=1.25, ridge=True):
        """Stepped clay-tile slope with a scalloped eave. Same local frame as corrugated()."""
        n = max(2, round(L / row))
        r = L / n
        S = 8 * row
        t = .2
        vs, fs, us = [], [], []
        o = self.rnd.randrange(8) / 8
        for i in range(n):
            y0, y1 = i * r - .12, (i + 1) * r
            j = self.rnd.uniform(-.09, .09)
            b = len(vs)
            vs += [(-w / 2 + j, y0, .02), (w / 2 + j, y0, .02), (w / 2 + j, y1, t), (-w / 2 + j, y1, t), (-w / 2 + j, y1, -.1), (w / 2 + j, y1, -.1),
                   (-w / 2 + j, y0, -.1), (w / 2 + j, y0, -.1)]
            v0, v1 = o - i / 8 - .02, o - (i + 1) / 8 - .02
            ua, ub = (-w / 2) / S, (w / 2) / S
            fs += [(b, b + 3, b + 2, b + 1), (b + 3, b + 4, b + 5, b + 2), (b, b + 6, b + 4, b + 3), (b + 1, b + 2, b + 5, b + 7)]
            us += [[(ua, v0), (ua, v1), (ub, v1), (ub, v0)], [(ua, v1), (ua, v1 - .02), (ub, v1 - .02), (ub, v1)],
                   [(.1, .1), (.12, .1), (.12, .2), (.1, .2)], [(.1, .1), (.1, .2), (.12, .2), (.12, .1)]]
        self.add(vs, [f[::-1] for f in fs], "roof_tile", M, uvs=[u[::-1] for u in us])
        k = max(3, round(w / (row * 1.0)))
        a = w / k
        vs, fs, us = [], [], []
        for i in range(k):
            x = -w / 2 + (i + .5) * a
            b = len(vs)
            vs += [(x + a * .5 * math.cos(q), L + a * .42 * math.sin(q), t - .02 - .1 * math.sin(q)) for q in (0, math.pi / 4, math.pi / 2, 3 * math.pi / 4, math.pi)]
            f = tuple(range(b, b + 5))
            fs += [f, f[::-1]]
            u = [(.06 + .05 * math.cos(q), .2 - .05 * math.sin(q)) for q in (0, .8, 1.57, 2.35, 3.14)]
            us += [u, u[::-1]]
        self.add(vs, fs, "roof_tile", M, uvs=us)
        # underside
        self.add([(-w / 2, 0, -.1), (w / 2, 0, -.1), (w / 2, L, -.1), (-w / 2, L, -.1)], [(0, 1, 2, 3)[::-1]], "wood_dark", M, grain=1)
        if ridge:
            m = max(3, round(w / 1.7))
            for i in range(m):
                self.push(M)
                x = -w / 2 + (i + .5) * w / m
                self.lathe("terracotta", [(.36, -.95), (.46, .95)], 6, T(x, -.05, .1) @ R("Y", 90), (1, 1))
                self.pop()

    def rail(self, mat, pts, h=3.0, step=1.1, post=.28, thick=.16, bars=True, top=None):
        """Railing along a polyline of (x, y, z)."""
        self.tag = "rail"
        for a, b in zip(pts, pts[1:]):
            a, b = V(a), V(b)
            d = b - a
            yaw = math.degrees(math.atan2(d.y, d.x))
            c = (a + b) / 2
            pit = -math.degrees(math.atan2(d.z, math.hypot(d.x, d.y)))
            self.box(top or mat, (d.length + .3, .36, .26), c + V((0, 0, h)), (0, pit, yaw))
            self.box(mat, (d.length, .16, .16), c + V((0, 0, .45)), (0, pit, yaw), skip="xX")
            n = max(1, round(d.length / step))
            if bars:
                for i in range(1, n):
                    self.box(mat, (thick, thick, h - .5), a + d * i / n + V((0, 0, h / 2 + .2)), (0, 0, yaw), skip="zZ")
        for p in pts:
            self.box(mat, (post, post, h + .15), V(p) + V((0, 0, h / 2 + .05)), skip="z")
        self.tag = "misc"

    def brick_patch(self, x, z, w, h, mat="brick_red"):
        """Plaster has fallen off: courses of brick with a ragged edge (face-local)."""
        self.tag = "brick"
        n = max(2, round(h / .8))
        for i in range(n):
            f = math.sin(math.pi * (i + .8) / (n + .6)) ** .6
            l, r = x - w / 2 * f * self.rnd.uniform(.7, 1.05), x + w / 2 * f * self.rnd.uniform(.7, 1.05)
            z0 = z + i * .8
            self.box(mat, (r - l, .16, .8), ((l + r) / 2, .02, z0 + .4), skip="y", off=((l + r) / 2, z0 + .4))
        self.tag = "misc"

    def stripes(self, w, L, M, mats=("fabric_red", "plastic_white"), n=8, lip=.6):
        """Striped fabric awning with a scalloped front, local frame like corrugated()."""
        a = w / n
        for i in range(n):
            x0, x1 = -w / 2 + i * a, -w / 2 + (i + 1) * a
            sag = -.12
            c = (x0 + x1) / 2
            vs = [(x0, 0, 0), (x1, 0, 0), (x1, L * .55, sag), (x0, L * .55, sag), (x1, L, 0), (x0, L, 0),
                  (x1, L + .06, -lip * .6), (c, L + .06, -lip), (x0, L + .06, -lip * .6)]
            fs = [(0, 3, 2, 1), (3, 5, 4, 2), (5, 8, 7, 6, 4)]
            self.add(vs, fs + [f[::-1] for f in fs], mats[i % len(mats)], M)

    def cloth(self, mat, x, y, z, w, h, kind="sheet"):
        """Washing on a line running along X at height z, with a soft fold."""
        k = 3
        if kind == "shirt":
            o = [(-.5, 0), (.5, 0), (.82, -.28), (.62, -.46), (.45, -.32), (.45, -1), (-.45, -1), (-.45, -.32), (-.62, -.46), (-.82, -.28)]
            vs = [(x + a * w * .62, y + .1 * math.sin(a * 5) - b * .12, z + b * h) for a, b in o]
            fs = [(0, 1, 4, 5, 6, 7), (1, 2, 3, 4), (9, 0, 7, 8)]
        else:
            vs = [(x - w / 2 + w * i / k, y + (.16 * (-1) ** i if j else 0), z - h * j + (.06 if not i % 2 else 0)) for j in (0, 1) for i in range(k + 1)]
            fs = [(i, i + 1, k + 2 + i, k + 1 + i) for i in range(k)]
        self.add(vs, fs + [f[::-1] for f in fs], mat, off=self.roff(mat))

    def balloon(self, mat, c, r=1.0, tie=None, n=12, m=7):
        """Balloon at body centre c with a string to `tie`."""
        self.ball(mat, c, r, n, m, drop=True)
        if tie:
            a, b = V(c) - V((0, 0, 1.4 * r)), V(tie)
            mid = (a + b) / 2 + V((.15 * r, .1 * r, 0))
            self.tube("plastic_white", [a, mid, b], .045, 3, False)

    # ---- finish
    def warp(self, fn):
        self.v = [V(fn(p)) for p in self.v]

    def tris(self):
        return sum(len(f) - 2 for f in self.f)

    def object(self, name, angle=48):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in self.v], [], self.f)
        for m in self.mats:
            me.materials.append(dd.pbr(m))
        me.polygons.foreach_set("material_index", self.mi)
        uv = me.uv_layers.new(name="UVMap")
        if len(me.loops) != sum(len(f) for f in self.f):
            raise RuntimeError("loops lost")
        uv.data.foreach_set("uv", [c for f in self.uv for p in f for c in p])
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(angle))
        me.update()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        w = ob.modifiers.new("wn", "WEIGHTED_NORMAL")
        w.keep_sharp = True
        w.weight = 80
        return ob


CATALOG = {}


def coll(c, s, pitch=0.0):
    """Box collider in asset space: centre, size (Blender x, y, z). pitch tilts about local X, positive raises the back (-Y)."""
    d = dd.collider_box(c, s, R("X", -pitch).to_3x3() if pitch else Matrix.Identity(3), "solid")
    if pitch:
        d["pitch"] = pitch
    return d


def export(k, name, budget, colliders=(), extra=None, tags=("district",), category="building"):
    n = k.tris()
    print(f"[district] {name}: {n}/{budget} tris, {len(k.mats)} parts", dict(sorted(k.log.items(), key=lambda a: -a[1])))
    if n > budget:
        raise RuntimeError(f"{name}: {n} > {budget}")
    ob = k.object(name)
    dd.export_multi(ob, name, category, "district", colliders=list(colliders), tags=list(tags), extra=extra, preview=False,
                    keep_uvs=tuple(dd.MATERIALS))
    return n


def clear():
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)


# ---- load exported assets back from FBX, so every picture shows exactly what will be uploaded
def load(name):
    """[linked-ready mesh objects] for a manifest entry, in Blender studs around the asset origin."""
    import json
    import dd_look
    if name in CATALOG:
        return CATALOG[name]
    e = json.loads((dd.MANIFEST_DIR / f"{name}.json").read_text())
    out = []
    for p in e["parts"]:
        old = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=str(dd.ROOT / p["fbx"]), axis_forward="-Z", axis_up="Y")
        o = [q for q in bpy.data.objects if q not in old and q.type == "MESH"][0]
        me = o.data
        me.transform(o.matrix_world)
        xs = [[v.co[i] for v in me.vertices] for i in range(3)]
        c = [(min(a) + max(a)) / 2 for a in xs]
        want = p["center"]
        err = max(abs(c[0] - want[0]), abs(c[2] - want[1]), abs(-c[1] - want[2]))
        if err > .02:
            raise RuntimeError(f"{p['key']}: FBX centre {c} != manifest {want}")
        me.materials.clear()
        me.materials.append(dd_look.material(p["material"]))
        q = bpy.data.objects.new(p["key"], me)
        q["dd_look"] = True
        q["mat"] = p["material"]
        bpy.data.objects.remove(o)
        out.append(q)
    CATALOG[name] = out
    return out


def placed(name, x=0, y=0, z=0, yaw=0.0):
    m = T(x, y, z) @ R("Z", yaw)
    out = []
    for o in load(name):
        c = o.copy()
        c.matrix_world = m
        out.append(c)
    return out
