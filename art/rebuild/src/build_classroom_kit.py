"""Mesh kit for the `classroom` agent: build_props_common.Kit plus a paper-goods atlas. Imported, not run by itself."""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from build_props_common import Kit, Matrix, R, S, T, V, X, Y, Z, align, smoothpath  # noqa: E402,F401
import dd  # noqa: E402

SW = {n: i for i, n in enumerate(["red", "teal", "yellow", "blue", "grape", "green", "orange", "white",
                                  "cream", "navy", "pink", "maroon", "pine", "black", "card", "gold"])}
P = "cls_paper"
for _n in SW:                       # swatch names work wherever a material name does (this process only)
    dd.MATERIALS.setdefault(_n, {"tile": 8, "uv": "custom"})
dd.MATERIALS[P]["tile"] = 8
LX, RX, FY, RY, CZ = -35.65, 35.7, 41.65, -41.65, 18.0      # inner faces of the collision walls, underside of the ceiling


def wallframe(right, normal, origin):
    m = Matrix((V(right), Z, V(normal))).transposed().to_4x4()
    m.translation = V(origin)
    return m


FRONT, REAR = wallframe((1, 0, 0), (0, -1, 0), (0, FY, 0)), wallframe((-1, 0, 0), (0, 1, 0), (0, RY, 0))
LEFT, RIGHT = wallframe((0, 1, 0), (1, 0, 0), (LX, 0, 0)), wallframe((0, -1, 0), (-1, 0, 0), (RX, 0, 0))


def cell(x, y, w, h, pad=3):
    return ((x + pad) / 1024, 1 - (y + h - pad) / 1024, (x + w - pad) / 1024, 1 - (y + pad) / 1024)


def drawing(i):
    return cell(i % 4 * 256, 512 + i // 4 * 256, 256, 256)


def poster(i):
    return cell(i % 3 * 1024 / 3, i // 3 * 512, 1024 / 3, 512, 1)


CLOCK, GLOBE = cell(256, 768, 256, 256), cell(512, 768, 512, 256, 1)


def panel(i):
    return cell(i % 2 * 512, i // 2 * 512, 512, 512, 2)


class CKit(Kit):
    ink = "white"

    def add(self, verts, faces, mat, M=None, uvs=None, raw=False, **kw):
        """cls_paper without raw=True lands inside one swatch, so any shape can take any of the 16 colours."""
        if mat in SW:
            self.ink, mat = mat, P
        if mat == P and not raw:
            i = SW[self.ink]
            L = [V(a) for a in verts]
            a = [p.x + .37 * p.z for p in L]
            b = [p.y * .6 + p.z for p in L]
            a0, b0 = min(a), min(b)
            ka, kb = max(a) - a0, max(b) - b0
            s = 112 / max(ka, kb, 1.6)
            ox, oy = i % 8 * 128 + 8, i // 8 * 128 + 8
            q = [((ox + (u - a0) * s) / 1024, 1 - (oy + (v - b0) * s) / 1024) for u, v in zip(a, b)]
            uvs = [[q[k] for k in f] for f in faces]
        super().add(verts, faces, mat, M, uvs=uvs, **kw)

    def _triplanar(self, L, faces, mat, grain, dens, uvo=None):
        return super()._triplanar(L, faces, mat, grain, dens, uvo)

    def pick(self, *names):
        return self.rng.choice(names)

    def card(self, mat, uv, w, h, x=0, y=0, z=.05, rot=0, curl=.0, back=False, n=1):
        """Printed sheet in the local XY plane, facing +Z. curl lifts the lower corners."""
        u0, v0, u1, v1 = uv
        a = math.radians(rot)
        vs, us = [], []
        rows = 2 if curl else 1
        for j in range(rows + 1):
            for i in range(n + 1):
                fx, fy = i / n, j / rows
                px, py = (fx - .5) * w, (fy - .5) * h
                lift = curl * (1 - fy) ** 2 * (.4 + abs(fx - .5) * 1.4)
                vs.append((x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a), z + lift))
                us.append((u0 + (u1 - u0) * fx, v0 + (v1 - v0) * fy))
        fs = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(rows) for i in range(n)]
        if back:
            fs += [f[::-1] for f in fs]
        self.add(vs, fs, mat, uvs=[[us[k] for k in f] for f in fs], raw=True, smooth=80)

    def slab(self, mat, x0, x1, y0, y1, z0, z1, bevel=.06, **kw):
        self.box((x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), mat, bevel=bevel, **kw)

    def flat(self, mat, size, loc, skip="", M=None, grain=None, dens=1.0, uvo=None):
        """12 triangle box for things nobody sees up close. skip letters as in build_district_kit."""
        h = [s / 2 for s in size]
        vs = [(loc[0] + x * h[0], loc[1] + y * h[1], loc[2] + z * h[2]) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
        fs = {"z": (0, 2, 3, 1), "Z": (4, 5, 7, 6), "y": (0, 1, 5, 4), "Y": (3, 2, 6, 7), "x": (2, 0, 4, 6), "X": (1, 3, 7, 5)}
        self.add(vs, [f for k, f in fs.items() if k not in skip], mat, M, grain=grain, dens=dens, uvo=uvo, smooth=20)

    def book(self, i, w, h, d, x, y, z, lean=0):
        """Standing book, spine towards +Y at y. Origin = bottom centre of the spine."""
        i %= 16
        u0, u1 = (i * 64 + 2) / 1024, (i * 64 + 62) / 1024
        a, b = w / 2, .05
        vs = [(-a, 0, 0), (a, 0, 0), (a, 0, h), (-a, 0, h), (-a, -d, 0), (a, -d, 0), (a, -d, h), (-a, -d, h), (0, b, 0), (0, b, h)]
        c = (u0 + .012, .74), (u0 + .014, .74), (u0 + .014, .73), (u0 + .012, .73)
        cc = [(c[0][0], .56), (c[1][0], .56), (c[1][0], .57), (c[0][0], .57)]
        um = (u0 + u1) / 2
        fs = [(1, 8, 9, 2), (8, 0, 3, 9), (3, 0, 4, 7), (1, 2, 6, 5)]
        us = [[(u0, .502), (um, .502), (um, .748), (u0, .748)], [(um, .502), (u1, .502), (u1, .748), (um, .748)], cc, cc]
        page = [(968 / 1024, 1 - 60 / 1024), (980 / 1024, 1 - 60 / 1024), (980 / 1024, 1 - 72 / 1024), (968 / 1024, 1 - 72 / 1024)]
        fs.append((3, 7, 6, 2))
        us.append(page)
        m = T(x, y, z) @ R("Y", lean)
        self.add(vs, fs, P, m, uvs=us, raw=True, smooth=45)

    def books(self, x0, x1, y, z, hmax, depth, gapless=False):
        """Fill a shelf with books from x0 to x1; small groups lean or lie flat."""
        r = self.rng
        x = x0 + .04
        while x < x1 - .28:
            k = r.random()
            if k < .10 and x1 - x > 1.6 and not gapless:                       # flat pile
                n = r.randint(2, 4)
                zz = z
                for _ in range(n):
                    t = r.uniform(.2, .32)
                    if zz + t > z + hmax:
                        break
                    self.ink = r.choice(list(SW)[:7] + ["maroon", "pine", "navy"])
                    self.flat(P, (r.uniform(1.15, 1.4), depth * .8, t - .015), (x + .75, y - depth * .42, zz + t / 2))
                    zz += t
                x += 1.55
                continue
            for _ in range(r.randint(2, 6)):
                w = r.uniform(.24, .46)
                if x + w > x1:
                    return
                self.book(r.randrange(16), w - .012, hmax * r.uniform(.70, .97), depth * r.uniform(.75, .9), x + w / 2, y - r.uniform(0, .07), z)
                x += w
            if k > .72 and x < x1 - .8:
                w = r.uniform(.28, .36)
                self.book(r.randrange(16), w, hmax * .8, depth * .8, x + w / 2 + .02, y, z, lean=-9)
                x += w + .16

    def curtain(self, x, y0, y1, w, side, n=12, mat="fabric_mustard"):
        """Tied-back drape in wall-local axes (x right, y up, z out). side: -1 hangs left of x, 1 right."""
        lv = [(1.0, 0), (.80, .10), (.60, .20), (.44, .10), (.42, .0), (.50, .02), (.56, .05)]
        ys = [y1, y0 + (y1 - y0) * .72, y0 + (y1 - y0) * .48, y0 + (y1 - y0) * .36, y0 + (y1 - y0) * .32, y0 + (y1 - y0) * .20, y0]
        vs, fs, us = [], [], []
        for j, ((k, sh), yy) in enumerate(zip(lv, ys)):
            for i in range(n + 1):
                f = i / n
                vs.append((x + side * (f * w * k + sh * 0), yy - .35 * (1 - f) * (j == 1) - .5 * f * (j in (2, 3)), .27 + .14 * math.cos(i * math.pi) * (1.1 - .4 * k) + (.07 if 0 < j < 4 else 0)))
                us.append((i / n * w / 3, yy / 6))
        for j in range(len(ys) - 1):
            for i in range(n):
                q = (j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i)
                fs.append(q[::-1] if side > 0 else q)
        self.add(vs, fs, mat, uvs=[[us[k] for k in f] for f in fs], smooth=80)
        yt = ys[4]
        self.torus((x + side * w * .21, yt - .1, .30), w * .25, .10, "gold", 12, 5, M=S(1, 1, .24) @ R("X", 90))


def objects(k, name):
    return k.object(name)


def export(k, name, extra=None, tags=("classroom",)):
    n = k.tris()
    big = {}
    for f, m in zip(k.f, k.m):
        big[k.mats[m]] = big.get(k.mats[m], 0) + len(f) - 2
    if max(big.values()) > 10000:
        raise RuntimeError(f"{name}: a part is over 10k {big}")
    ob = k.object(name)
    dd.export_multi(ob, name, "room", "classroom", tags=list(tags), extra=extra, preview=False, keep_uvs=tuple(dd.MATERIALS))
    bpy.data.objects.remove(ob) if ob.name in bpy.data.objects else None
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o)
    return n
