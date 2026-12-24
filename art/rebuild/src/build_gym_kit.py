"""Mesh kit for the Gym: build_props_common.Kit plus the gym_art atlas, wall and floor polygons. Imported, not run by itself."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from mathutils.geometry import tessellate_polygon  # noqa: E402
from build_props_common import Kit, Matrix, R, S, T, V, X, Y, Z, align, smoothpath  # noqa: E402,F401
import dd  # noqa: E402

SW = {n: i for i, n in enumerate(["navy", "cream", "mint", "gold", "teal", "deep", "honey", "brown",
                                  "white", "black", "steel", "sky", "grape", "green", "red", "sand"])}
P = "gym_art"
for _n in SW:
    dd.MATERIALS.setdefault(_n, {"tile": 8, "uv": "custom"})
dd.MATERIALS[P]["tile"] = 8
dd.MATERIALS["gym_emblem"]["tile"] = 8
# inner faces of the collision walls, floor top, underside of the ceiling (authoring studs)
WX, WY, FZ, CZ = 55.7, 49.7, -.01, 35.0


def wallframe(right, normal, origin):
    m = Matrix((V(right), Z, V(normal))).transposed().to_4x4()
    m.translation = V(origin)
    return m


NORTH, SOUTH = wallframe((1, 0, 0), (0, -1, 0), (0, WY, 0)), wallframe((-1, 0, 0), (0, 1, 0), (0, -WY, 0))
EAST, WEST = wallframe((0, -1, 0), (-1, 0, 0), (WX, 0, 0)), wallframe((0, 1, 0), (1, 0, 0), (-WX, 0, 0))


def cell(x, y, w, h, pad=3):
    return ((x + pad) / 1024, 1 - (y + h - pad) / 1024, (x + w - pad) / 1024, 1 - (y + pad) / 1024)


def pennant(i):
    return cell(i * 256, 256, 256, 384, 4)


def guard(i):
    return cell(0, 640 + 176 * i, 512, 176, 3)


BADGE, STAR = cell(512, 640, 192, 192, 2), cell(704, 640, 192, 192, 2)


def poster(i):
    return cell(512 + 128 * i, 832, 128, 192, 2)


def arch(w, z0, z1, rise, n=10):
    """Opening outline, counter-clockwise from the lower left: straight sides, segmental head."""
    pts = [(-w / 2, z0), (w / 2, z0), (w / 2, z1)]
    if rise:
        r = (w * w / 4 + rise * rise) / (2 * rise)
        a = math.asin(min(1, w / 2 / r))
        if rise > w / 2:
            a = math.pi - a
        pts += [(r * math.sin(a * (1 - 2 * i / n)), z1 + rise - r + r * math.cos(a * (1 - 2 * i / n))) for i in range(1, n)]
    return pts + [(-w / 2, z1)]


def circle(r, cx=0, cy=0, n=32, a0=0, a1=360):
    m = n if a1 - a0 >= 360 else n + 1
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(m)]


class GKit(Kit):
    ink = "white"

    def add(self, verts, faces, mat, M=None, uvs=None, raw=False, **kw):
        """gym_art without raw=True lands inside one swatch, so any shape can take any of the 16 colours."""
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
        """12 triangle box. skip letters leave out faces (x is -X, X is +X, and so on)."""
        h = [s / 2 for s in size]
        vs = [(loc[0] + x * h[0], loc[1] + y * h[1], loc[2] + z * h[2]) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
        fs = {"z": (0, 2, 3, 1), "Z": (4, 5, 7, 6), "y": (0, 1, 5, 4), "Y": (3, 2, 6, 7), "x": (2, 0, 4, 6), "X": (1, 3, 7, 5)}
        self.add(vs, [f for k, f in fs.items() if k not in skip], mat, M, grain=grain, dens=dens, uvo=uvo, smooth=20)

    def beam(self, p0, p1, w, h, mat, up=(0, 0, 1), bevel=.08, over=0, flat=False):
        """Square timber from p0 to p1. w across, h along `up`."""
        a, b = V(p0), V(p1)
        d = (b - a).normalized()
        L = (b - a).length + 2 * over
        self.push(align((a + b) / 2, d, up))               # local x = up x d, y = towards up, z = along
        if flat:
            self.flat(mat, (w, h, L), (0, 0, 0), grain=2)
        else:
            self.box((w, h, L), (0, 0, 0), mat, bevel=bevel, grain=2)
        self.pop()

    def poly(self, mat, outer, holes=(), z=0, up=1, M=None, grain=1, uvo=(0, 0), uvf=None, dens=1.0):
        """Flat polygon with holes in the local XY plane. up=-1 turns it over."""
        loops = [[V((p[0], p[1], 0)) for p in l] for l in (outer, *holes)]
        vs = [(p.x, p.y, z) for l in loops for p in l]
        fs = []
        for t in tessellate_polygon(loops):
            a, b, c = (V(vs[i]) for i in t)
            n = (b - a).cross(c - a).z
            if abs(n) > 1e-7:
                fs.append(tuple(t) if n * up > 0 else tuple(t)[::-1])
        uvs = [[uvf(*vs[i][:2]) for i in f] for f in fs] if uvf else None
        self.add(vs, fs, mat, M, uvs=uvs, raw=bool(uvf), grain=grain, uvo=uvo, dens=dens, smooth=20)

    def reveal(self, mat, loop, z0, z1, out=False, close=True, M=None, grain=2):
        """Sides of an opening (faces look into the hole) or, with out=True, of a plate. loop is counter-clockwise."""
        n = len(loop)
        vs = [(x, y, z) for z in (z0, z1) for x, y in loop]
        fs = []
        for i in range(n if close else n - 1):
            j = (i + 1) % n
            f = (i, j, n + j, n + i)                       # faces outwards for a counter-clockwise loop with z1 > z0
            fs.append(f if out == (z1 > z0) else f[::-1])
        self.add(vs, fs, mat, M, grain=grain, smooth=50)

    def rim(self, mat, inner, w, z0, z1, close=True, M=None):
        """Raised band following a loop outside it: front, outer and inner sides."""
        c = V((sum(p[0] for p in inner) / len(inner), sum(p[1] for p in inner) / len(inner)))
        n = len(inner)
        o = []
        for i in range(n):
            a, p, b = V(inner[i - 1]), V(inner[i]), V(inner[(i + 1) % n])
            if not close and i == 0:
                a = p - (b - p)
            if not close and i == n - 1:
                b = p + (p - a)
            e0, e1 = (p - a).normalized(), (b - p).normalized()
            m = V((e0.y + e1.y, -e0.x - e1.x)).normalized()
            if m.dot(p - c) < 0:
                m = -m
            o.append(p + m * w / max(.5, abs(m.dot(V((e0.y, -e0.x))))))
        vs = [(*p, z) for z in (z0, z1) for l in (inner, o) for p in l]
        fs = []
        for i in range(n if close else n - 1):
            j = (i + 1) % n
            I, O = 2 * n, 3 * n
            fs += [(I + i, O + i, O + j, I + j), (O + i, n + i, n + j, O + j), (i, I + i, I + j, j)]
        ref = (V(vs[fs[0][1]]) - V(vs[fs[0][0]])).cross(V(vs[fs[0][2]]) - V(vs[fs[0][0]]))
        if (ref.z > 0) != (z1 > z0):
            fs = [f[::-1] for f in fs]
        self.add(vs, fs, mat, M, grain=1, smooth=35)

    def stripe(self, mat, pts, w, z, close=False, uvo=(0, 0)):
        """Flat painted line of width w along pts, facing up."""
        n = len(pts)
        vs = []
        for i in range(n):
            a, p, b = V(pts[i - 1]), V(pts[i]), V(pts[(i + 1) % n])
            if not close and i == 0:
                a = p - (b - p)
            if not close and i == n - 1:
                b = p + (p - a)
            e0, e1 = (p - a).normalized(), (b - p).normalized()
            m = V((-(e0.y + e1.y), e0.x + e1.x)).normalized()
            q = m * w / 2 / max(.5, m.dot(V((-e0.y, e0.x))))
            vs += [(*(p + q), z), (*(p - q), z)]
        fs = [(2 * i + 1, 2 * ((i + 1) % n) + 1, 2 * ((i + 1) % n), 2 * i) for i in range(n if close else n - 1)]
        self.add(vs, fs, mat, uvo=uvo, smooth=20)

    def card(self, uv, w, h, M=None, x=0, y=0, z=.05, rot=0, mat=P, shape=None):
        """Printed piece in the local XY plane, facing +Z. shape = outline in -.5...5, else a rectangle."""
        u0, v0, u1, v1 = uv
        a = math.radians(rot)
        o = shape or [(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)]
        vs = [(x + p * w * math.cos(a) - q * h * math.sin(a), y + p * w * math.sin(a) + q * h * math.cos(a), z) for p, q in o]
        us = [(u0 + (u1 - u0) * (p + .5), v0 + (v1 - v0) * (q + .5)) for p, q in o]
        f = list(range(len(o)))
        self.add(vs, [f], mat, M, uvs=[us], raw=True, smooth=20)

    def dot(self, mat, x, y, z, r, n=8, M=None, uv=None):
        o = [(.5 * math.cos(math.tau * i / n), .5 * math.sin(math.tau * i / n)) for i in range(n)]
        if uv:
            self.card(uv, 2 * r, 2 * r, M, x, y, z, shape=o)
        else:
            self.add([(x + 2 * r * p, y + 2 * r * q, z) for p, q in o], [list(range(n))], mat, M, smooth=20)

    def bball(self, c, r, a="cream", b=None, tilt=0):
        """Play ball: colour a with a belt of colour b."""
        m = T(*c) @ R("Z", self.rng.uniform(0, 360)) @ R("X", tilt)
        n = 6
        prof = [(math.sin(math.pi * i / n) * r if 0 < i < n else 0, -math.cos(math.pi * i / n) * r) for i in range(n + 1)]
        if not b:
            self.lathe(prof, a, 10, m, smooth=80)
            return
        self.lathe(prof[:3], a, 10, m, smooth=80)
        self.lathe(prof[2:5], b, 10, m, smooth=80)
        self.lathe(prof[4:], a, 10, m, smooth=80)


def export(k, name, extra=None):
    big = {}
    for f, m in zip(k.f, k.m):
        big[k.mats[m]] = big.get(k.mats[m], 0) + len(f) - 2
    if max(big.values()) > 10000:
        raise RuntimeError(f"{name}: a part is over 10k {big}")
    ob = k.object(name)
    dd.export_multi(ob, name, "room", "gym", tags=["gym"], extra=extra, preview=False, keep_uvs=tuple(dd.MATERIALS))
    bpy.data.objects.remove(ob) if ob.name in bpy.data.objects else None
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)
