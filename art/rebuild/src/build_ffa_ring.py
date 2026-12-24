"""Free For All ring: walled court zone, the lobby centrepiece.

    tools/rebuild/blender.sh art/rebuild/src/build_ffa_ring.py -- [--look-only] [--export-only] [--fast]

Exports reusable ring_* assets and writes art/rebuild/layout/ffa_ring.json (Roblox axes, relative to the ring centre).
Every wall asset faces the ring centre with +Y. The join sensor in src/server/FreeForAllPad.lua is
9.5 * 1.15 = 10.925 studs, so the painted yellow line and the stone kerb sit exactly on it.
"""
import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import dd  # noqa: E402
import dd_look  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SENSOR = 9.5 * 1.15
RW = 17.3            # wall circle, through the outer edge of the gate posts
GATE_Y = 16.5        # gate line
POST_X = 4.5         # post centre from the gate middle
BARRIER_L = 5.42
FLOOR_R = 18.6
TAU = 2 * math.pi


# ------------------------------------------------------------------ modelling kit
class Kit:
    def __init__(self, seed=1):
        self.obs = []
        self.rnd = random.Random(seed)

    def add(self, bm, mat, m=None, angle=38):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self.raw(bm, mat, m, angle)

    def raw(self, bm, mat, m=None, angle=38):
        me = bpy.data.meshes.new(mat)
        if m is not None:
            bm.transform(m)
        bm.to_mesh(me)
        bm.free()
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(angle))
        me.materials.append(dd.pbr(mat))
        o = bpy.data.objects.new(mat, me)
        bpy.context.scene.collection.objects.link(o)
        self.obs.append(o)
        return o

    def box(self, mat, size, loc=(0, 0, 0), rot=(0, 0, 0), bev=.08, seg=1, taper=None):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            if taper and v.co.z > 0:
                v.co.x *= taper[0]
                v.co.y *= taper[1]
        if bev:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bev, min(size) * .45), segments=seg, profile=.6, affect="EDGES")
        return self.add(bm, mat, T(loc, rot))

    def prism(self, mat, pts, depth, m=None, bev=.08, seg=1):
        """Polygon in local XY extruded along +Z by depth."""
        bm = bmesh.new()
        f = bm.faces.new([bm.verts.new((x, y, 0)) for x, y in pts])
        r = bmesh.ops.extrude_face_region(bm, geom=[f])
        for v in r["geom"]:
            if isinstance(v, bmesh.types.BMVert):
                v.co.z += depth
        if bev:
            es = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > math.radians(25)]
            bmesh.ops.bevel(bm, geom=es, offset=bev, segments=seg, profile=.6, affect="EDGES")
        bm.normal_update()
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        return self.add(bm, mat, m)

    def lathe(self, mat, prof, n=16, m=None, star=None, caps=True, angle=38):
        """prof: [(r, z)...] bottom to top. star(i) scales the radius per segment."""
        bm = bmesh.new()
        rings = []
        for r, z in prof:
            if r < 1e-4:
                rings.append([bm.verts.new((0, 0, z))])
            else:
                rings.append([bm.verts.new((r * (star(i) if star else 1) * math.cos(TAU * i / n), r * (star(i) if star else 1) * math.sin(TAU * i / n), z)) for i in range(n)])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n
                q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
                q = [v for k, v in enumerate(q) if v not in q[:k]]
                if len(q) > 2:
                    bm.faces.new(q)
        if caps:
            for r in (rings[0], rings[-1]):
                if len(r) > 2:
                    bm.faces.new(r)
        return self.add(bm, mat, m, angle)

    def tube(self, mat, pts, r, n=8, closed=False, caps=True, m=None):
        p = [Vector(q) for q in pts]
        bm = bmesh.new()
        rings, up = [], None
        for i, c in enumerate(p):
            a, b = p[i - 1] if (i or closed) else c, p[(i + 1) % len(p)] if (i < len(p) - 1 or closed) else c
            t = (b - a).normalized()
            if up is None:
                up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((0, 1, 0))
            up = (up - t * up.dot(t)).normalized()
            s = t.cross(up)
            k = 1.0
            if 0 < i < len(p) - 1 or closed:
                h = max(.5, math.cos(((c - a).angle(b - c, 0)) / 2))
                k = 1 / h ** .5
            rings.append([bm.verts.new(c + (up * math.cos(TAU * j / n) + s * math.sin(TAU * j / n)) * r * k) for j in range(n)])
        pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
        for a, b in pairs:
            for j in range(n):
                bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        if caps and not closed:
            bm.faces.new(rings[0])
            bm.faces.new(rings[-1])
        return self.add(bm, mat, m, 50)

    def bolt(self, loc, axis, r=.09, mat="metal_steel"):
        q = Vector(axis).to_track_quat("Z", "Y").to_matrix().to_4x4()
        return self.lathe(mat, [(r * 1.0, -.02), (r, .04), (r * .6, .075), (0, .08)], 6, Matrix.Translation(loc) @ q, caps=False)

    def flat(self, mat, pts, z, base=None, lip=.03):
        """Painted patch or inlaid slab: top at z, small sloped lip down to base."""
        base = z - .03 if base is None else base
        bm = bmesh.new()
        n = len(pts)
        area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
        if area < 0:
            pts = pts[::-1]
        c = inset(pts, lip)
        top = [bm.verts.new((x, y, z)) for x, y in c]
        low = [bm.verts.new((x, y, base)) for x, y in pts]
        f = bm.faces.new(top)
        for i in range(n):
            bm.faces.new((low[i], low[(i + 1) % n], top[(i + 1) % n], top[i]))
        f.normal_update()                                   # without a normal, concave shapes fill in
        bmesh.ops.triangulate(bm, faces=[f], ngon_method="EAR_CLIP")
        return self.raw(bm, mat, None, 20)

    def band(self, mat, r0, r1, z, a0=0, a1=TAU, n=64, base=None, lip=.03):
        """Flat annulus or annular sector with a lip."""
        full = abs(a1 - a0 - TAU) < 1e-6
        if not full:
            arc = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
            return self.flat(mat, [(r1 * math.cos(a), r1 * math.sin(a)) for a in arc] + [(r0 * math.cos(a), r0 * math.sin(a)) for a in arc[::-1]], z, base, lip)
        base = z - .03 if base is None else base
        bm = bmesh.new()
        R = [[bm.verts.new((r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), h)) for i in range(n)]
             for r, h in ((r0, base), (r0 + lip, z), (r1 - lip, z), (r1, base))]
        for a, b in zip(R, R[1:]):
            for i in range(n):
                bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
        return self.raw(bm, mat, None, 20)

    def done(self, name):
        o = dd.join(self.obs, name)
        w = o.modifiers.new("wn", "WEIGHTED_NORMAL")
        w.keep_sharp = True
        w.weight = 80
        return o


def T(loc=(0, 0, 0), rot=(0, 0, 0)):
    from mathutils import Euler
    return Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4()


def inset(pts, d):
    """Move a CCW polygon's vertices inward by d (mitred, clamped)."""
    out, n = [], len(pts)
    for i in range(n):
        a, b, c = Vector(pts[i - 1]), Vector(pts[i]), Vector(pts[(i + 1) % n])
        e, f = (b - a), (c - b)
        if e.length < 1e-6 or f.length < 1e-6:
            out.append(tuple(b))
            continue
        n1, n2 = Vector((-e.y, e.x)).normalized(), Vector((-f.y, f.x)).normalized()
        m = n1 + n2
        m = m / max(.35, m.dot(n1)) if m.length > 1e-5 else n1
        out.append((b.x + m.x * d, b.y + m.y * d))
    return out


def rounded(pts, r, k=5):
    out, n = [], len(pts)
    for i in range(n):
        a, b, c = Vector(pts[i - 1]), Vector(pts[i]), Vector(pts[(i + 1) % n])
        if (b - a).normalized().dot((c - b).normalized()) > .9:
            out.append(tuple(b))
            continue
        d = min(r, (a - b).length * .5, (c - b).length * .5)
        p, q = b + (a - b).normalized() * d, b + (c - b).normalized() * d
        for j in range(k + 1):
            t = j / k
            out.append(tuple(p * (1 - t) ** 2 + b * 2 * t * (1 - t) + q * t * t))
    return out


def balloon_outline(R, n=36):
    out = []
    for i in range(n):
        t = TAU * i / n
        x, y = math.sin(t), math.cos(t)
        out.append((R * x * (1 - .16 * y * y), R * 1.24 * y) if y < 0 else (R * x, R * 1.04 * y))
    return out[::-1]


def balloon_solid(k, mat, R, m, n=20):
    prof = [(0, -1.42), (.17, -1.42), (.07, -1.27), (.06, -1.2)]
    for i in range(1, 12):
        t = math.pi * i / 12
        y = -math.cos(t)
        prof.append((math.sin(t) * (1 - .16 * y * y if y < 0 else 1), y * (1.24 if y < 0 else 1.04)))
    prof.append((0, 1.04))
    k.lathe(mat, [(r * R, z * R) for r, z in prof], n, m, caps=False, angle=60)


def sq(p0, p1, w, wob=0, n=2, ph=0):
    """Thick 2D stroke polygon from p0 to p1 with optional wave."""
    a, b = Vector(p0), Vector(p1)
    d = (b - a).normalized()
    s = Vector((-d.y, d.x))
    c = [a.lerp(b, i / n) + s * wob * math.sin(ph + i / n * TAU * 1.25) * min(1, i / n * 3) for i in range(n + 1)]
    return [tuple(p - s * w / 2) for p in c] + [tuple(p + s * w / 2) for p in c[::-1]]


# ------------------------------------------------------------------ assets
def ring_floor():
    k = Kit(3)
    # paving under everything, sloped at the rim so feet never catch
    k.lathe("paver_stone", [(FLOOR_R + .5, -.25), (FLOOR_R + .35, -.02), (FLOOR_R, .05), (0, .05)], 72, caps=False, angle=20)
    # four sand quarters framed by painted kerbs, one colour per side of the ring
    aisle = 4.15
    for q in range(4):
        col = "court_red" if q % 2 else "court_blue"
        a = q * math.pi / 2
        r0, r1 = SENSOR + 1.25, 15.55
        t0, t1 = math.asin(aisle / r0), math.asin(aisle / r1)
        inner = [(r0 * math.cos(t), r0 * math.sin(t)) for t in [t0 + (math.pi / 2 - 2 * t0) * i / 10 for i in range(11)]]
        outer = [(r1 * math.cos(t), r1 * math.sin(t)) for t in [t1 + (math.pi / 2 - 2 * t1) * i / 14 for i in range(15)]]
        shape = [tuple(Matrix.Rotation(a, 2) @ Vector(p)) for p in rounded(outer + inner[::-1], .9)]
        k.flat(col, shape, .095, .04, .06)
        k.flat("sand_court", inset(shape, .5), .12, .08, .04)
    # stone kerb ring just outside the join line: chunky separate stones
    n = 28
    for i in range(n):
        a0, a1 = TAU * (i + .035) / n, TAU * (i + .965) / n
        z = .125 + k.rnd.uniform(-.012, .012)
        k.band("concrete", SENSOR + .06, SENSOR + .92, z, a0, a1, 3, .04, .07)
    k.band("soil", SENSOR - .05, SENSOR + 1.05, .075, n=56, base=.04)
    # court
    k.lathe("court_teal", [(SENSOR + .02, .03), (SENSOR - .02, .06), (0, .06)], 72, caps=False, angle=20)
    # join line: yellow, broken by the gate chevrons
    for q in range(4):
        a = math.pi / 2 * q
        g = 2.3 / SENSOR
        k.band("court_yellow", SENSOR - .85, SENSOR - .25, .083, a + g, a + math.pi / 2 - g, 18)
        for j, w in enumerate((1.9, 1.5, 1.1)):
            y = SENSOR - .35 - j * 1.05
            v = [(-w, y), (0, y - .95), (w, y), (w, y - .5), (0, y - 1.45), (-w, y - .5)]
            k.flat("paint_line", [tuple(Matrix.Rotation(a, 2) @ Vector(p)) for p in v], .083)
        # small dashes round the middle ring
        for j in range(1, 6):
            b = a + math.pi / 2 * j / 6
            k.band("paint_line", 7.55, 8.30, .083, b - .035, b + .035, 1)
    # centre medallion with the balloon
    k.band("paint_line", 6.55, 6.95, .09, n=64, base=.05)
    k.lathe("court_yellow", [(6.6, .055), (6.56, .083), (0, .083)], 64, caps=False, angle=20)
    for i in range(24):                                     # sun ticks inside the ring
        a = TAU * (i + .5) / 24
        k.band("paint_line", 5.75, 6.22, .106, a - .045, a + .045, 1)
    C = Vector((0, 1.25))

    def sh(p):
        return [(x + C.x, y + C.y) for x, y in p]
    R = 3.15
    st = sq((0, -R * 1.36), (.35, -6.75), .30, .34, 14)
    k.flat("rubber_black", sh(sq((0, -R * 1.36), (.35, -6.8), .62, .34, 14)), .106, .07)
    k.flat("paint_line", sh(st), .128, .10)
    knot = [(-.18, -R * 1.18), (-.55, -R * 1.45), (-.05, -R * 1.38), (.55, -R * 1.45), (.18, -R * 1.18)]
    k.flat("rubber_black", sh([(-.45, -R * 1.12), (-.92, -R * 1.53), (0, -R * 1.47), (.92, -R * 1.53), (.45, -R * 1.12)]), .106, .07)
    k.flat("court_red", sh(knot), .128, .10)
    k.flat("rubber_black", sh(balloon_outline(R + .24, 48)), .106, .07)
    k.flat("court_red", sh(balloon_outline(R, 48)), .128, .10)
    # painted shine
    hl = [(math.cos(t) * R * .70, math.sin(t) * R * .72) for t in [math.pi * (.60 + .34 * i / 12) for i in range(13)]]
    w = [.30 * math.sin(math.pi * (i + 1.2) / 14.4) ** .5 for i in range(13)]
    dirs = [Vector(p).normalized() for p in hl]
    k.flat("paint_line", sh([(p[0] + d.x * h, p[1] + d.y * h) for p, d, h in zip(hl, dirs, w)] + [(p[0] - d.x * h, p[1] - d.y * h) for p, d, h in list(zip(hl, dirs, w))[::-1]]), .150, .13)
    k.flat("paint_line", sh([(-R * .60 + .22 * math.cos(TAU * i / 14), -R * .24 + .22 * math.sin(TAU * i / 14)) for i in range(14)]), .150, .13)
    return k.done("ring_floor")


def ring_barrier(color):
    """Chunky road barrier with a chain-link panel. Solid part 3.55 studs, fence to 7.9."""
    k = Kit(7 if color == "red" else 11)
    L, main = BARRIER_L, f"metal_{color}"
    X = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))      # prism XY -> world YZ, depth -> X
    # concrete foot with two fork slots
    for x, w in ((-L / 2 + .72, 1.36), (0, 1.5), (L / 2 - .72, 1.36)):
        k.box("concrete", (w, 2.0, .62), (x, 0, .31), bev=.1)
    foot = [(-1.0, .40), (1.0, .40), (1.0, .78), (.70, 1.02), (-.70, 1.02), (-1.0, .78)]
    k.prism("concrete", foot, L - .04, Matrix.Translation((-L / 2 + .02, 0, 0)) @ X, .07)
    # painted shell: two sloped sides around a waist, thick rolled top
    shell = [(-.66, .98), (.66, .98), (.50, 1.55), (.42, 2.92), (.56, 3.02), (.56, 3.40), (.42, 3.54), (-.42, 3.54), (-.56, 3.40), (-.56, 3.02), (-.42, 2.92), (-.50, 1.55)]
    k.prism(main, shell, L - .16, Matrix.Translation((-L / 2 + .08, 0, 0)) @ X, .055)
    tilt = math.atan2(.08, 1.37)
    for s in (1, -1):
        rx = s * tilt
        # raised end ribs and a bolted hazard board between them
        for x in (-L / 2 + .36, L / 2 - .36):
            k.box(main, (.50, .34, 1.72), (x, s * .47, 2.10), (rx, 0, 0), .09)
        k.box("metal_navy", (3.86, .16, 1.24), (0, s * .485, 2.22), (rx, 0, 0), .07)
        k.box("hazard", (3.62, .14, 1.00), (0, s * .54, 2.22), (rx, 0, 0), .05)
        for x in (-1.66, 1.66):
            for z in (1.86, 2.58):
                k.bolt((x, s * (.61 - (z - 2.22) * .058), z), (0, s, .05), .085)
        # balloon badge in the middle of the board
        M = Matrix.Translation((0, s * .60, 2.26)) @ Matrix.Rotation(rx, 4, "X") @ (Matrix.Rotation(math.pi / 2, 4, "X") if s < 0 else Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X"))
        k.prism("plastic_white", [(.60 * math.cos(TAU * i / 20), .60 * math.sin(TAU * i / 20)) for i in range(20)], .07, M, .03)
        k.prism(main, [(x, y + .07) for x, y in balloon_outline(.33, 16)], .06, M @ Matrix.Translation((0, 0, .055)), .025)
        k.prism(main, [(-.12, -.46), (.12, -.46), (.03, -.30), (-.03, -.30)], .05, M @ Matrix.Translation((0, 0, .055)), 0)
        k.prism("plastic_white", [(-.20 + .05 * math.cos(TAU * i / 8), .20 + .10 * math.sin(TAU * i / 8)) for i in range(8)], .03, M @ Matrix.Translation((0, 0, .10)), 0)
    # chain-link panel in a bent pipe frame held by clamps
    hx, z0, z1, r = L / 2 - .42, 3.30, 7.80, .115
    c = .85
    path = [(-hx, 0, z0)] + [(-hx + c - c * math.cos(t), 0, z1 - c + c * math.sin(t)) for t in [math.pi / 2 * i / 5 for i in range(6)]] \
        + [(hx - c + c * math.sin(t), 0, z1 - c + c * math.cos(t)) for t in [math.pi / 2 * i / 5 for i in range(6)]] + [(hx, 0, z0)]
    k.tube("metal_steel", path, r, 8)
    k.tube("metal_steel", [(-hx, 0, 3.98), (hx, 0, 3.98)], .085, 8, caps=False)
    for x in (-hx, hx):
        k.box("metal_navy", (.46, .62, .50), (x, 0, 3.66), bev=.08)
        k.box("metal_yellow", (.34, .34, .22), (x, 0, 4.0), bev=.05)
        k.bolt((x, .31, 3.66), (0, 1, 0), .08)
        k.bolt((x, -.31, 3.66), (0, -1, 0), .08)
    pan = [(-hx, 4.0)] + [(p[0], p[2]) for p in path[1:-1]] + [(hx, 4.0)]
    for y, flip in ((.02, True), (-.02, False)):
        bm = bmesh.new()
        f = bm.faces.new([bm.verts.new((x, y, z)) for x, z in (pan[::-1] if not flip else pan)])
        f.normal_update()
        if (f.normal.y > 0) != (y > 0):
            f.normal_flip()
        bmesh.ops.triangulate(bm, faces=[f])
        k.raw(bm, "chainlink")
    # tie wires along the frame
    for x in (-1.2, 0, 1.2):
        k.box("metal_steel", (.10, .30, .30), (x, 0, z1), bev=.03)
    return k.done(f"ring_barrier_{color}")


def ring_gate():
    """Open gate: 7.5 studs clear, two posts with balloon finials (red left, blue right as you walk in), flat threshold."""
    k = Kit(5)
    for s, col in ((-1, "blue"), (1, "red")):
        x = s * POST_X
        k.box("concrete", (1.66, 1.9, 1.1), (x, 0, .55), bev=.13, taper=(.92, .92))
        k.box("metal_navy", (1.06, 1.16, 5.3), (x, 0, 3.65), bev=.12, taper=(.88, .88))
        for z in (1.52, 5.66):
            k.box(f"metal_{col}", (1.34, 1.44, .42), (x, 0, z), bev=.1)
        k.box("hazard", (1.17, 1.27, 1.30), (x, 0, 2.55), bev=.07, taper=(.975, .975))
        # lamp panels facing in and out
        for d in (1, -1):
            k.box("metal_steel", (.70, .16, 1.62), (x, d * .54, 4.38), bev=.06)
            for z in (3.92, 4.38, 4.84):
                k.lathe("bulb_warm", [(.19, 0), (.17, .10), (.09, .16), (0, .18)], 8, Matrix.Translation((x, d * .61, z)) @ Matrix.Rotation(-d * math.pi / 2, 4, "X"), caps=False, angle=70)
        k.box("metal_yellow", (1.22, 1.30, .26), (x, 0, 6.38), bev=.09)
        k.lathe("metal_brass", [(.36, 6.5), (.30, 6.66), (.14, 6.74), (.12, 6.92)], 12, Matrix.Translation((x, 0, 0)), caps=False)
        balloon_solid(k, f"metal_{col}", .82, Matrix.Translation((x, 0, 8.0)))
        # wall-side bracket that catches the first barrier's fence
        k.box("metal_steel", (.30, .5, .24), (x + s * .62, 0, 4.9), bev=.06)
        k.box("metal_steel", (.30, .5, .24), (x + s * .62, 0, 3.3), bev=.06)
    # threshold: bevelled steel plate with hazard ends and painted diamonds
    hw = POST_X - .85
    k.flat("metal_navy", rounded([(-hw, -1.05), (hw, -1.05), (hw, 1.05), (-hw, 1.05)], .25, 3), .108, .0, .12)
    for s in (-1, 1):
        k.flat("hazard", [(s * hw - s * .22, -.8), (s * hw - s * 1.25, -.8), (s * hw - s * 1.25, .8), (s * hw - s * .22, .8)], .132, .09)
    for x, c, h in ((-1.35, "court_red", .5), (0, "paint_line", .72), (1.35, "court_blue", .5)):   # reads the same both ways
        k.flat(c, [(x, -h), (x + h * .9, 0), (x, h), (x - h * .9, 0)], .132, .09)
    return k.done("ring_gate")


def ring_floodlight():
    """Leaning bulb-bank tower. Stands outside the wall, leans over it toward +Y."""
    k = Kit(9)
    lean = math.radians(-13)
    B = Matrix.Translation((0, 0, .9)) @ Matrix.Rotation(lean, 4, "X")
    k.box("concrete", (4.3, 2.7, .95), (0, -.1, .475), bev=.16, taper=(.93, .9))
    k.box("metal_navy", (3.7, 1.7, .30), (0, 0, 1.05), bev=.08)
    for sx in (-1, 1):
        x = sx * 1.42

        def P(o):
            return o.data.transform(B)
        P(k.box("hazard", (.62, .82, 3.0), (x, 0, 1.75), bev=.08))
        P(k.box("metal_yellow", (.50, .66, 6.2), (x, 0, 5.6), bev=.08))
        P(k.box("metal_navy", (.78, .98, .5), (x, 0, 3.35), bev=.09))
        P(k.box("metal_navy", (.86, 1.0, .7), (x, -.02, .45), bev=.1))
        for z in (.45, 3.35):
            for dx in (-.2, .2):
                P(k.bolt((x + dx, .5, z), (0, 1, 0), .09))
        # back stay
        a, b = B @ Vector((x, -.3, 5.2)), Vector((x * 1.12, -1.15, .95))
        k.tube("metal_steel", [a, b], .15, 8)
    P(k.box("metal_steel", (2.4, .34, .34), (0, 0, 3.35), bev=.07))
    P(k.box("metal_steel", (2.4, .34, .34), (0, 0, 5.5), bev=.07))
    P(k.tube("metal_steel", [(-1.2, -.05, 3.5), (1.2, -.05, 5.35)], .12, 6))
    P(k.tube("metal_steel", [(1.2, .05, 3.5), (-1.2, .05, 5.35)], .12, 6))
    # lamp head
    H = B @ Matrix.Translation((0, .15, 8.75)) @ Matrix.Rotation(math.radians(-16), 4, "X")

    def Q(o):
        return o.data.transform(H)
    Q(k.box("metal_navy", (4.7, .95, 4.1), (0, -.1, 0), bev=.2, seg=2))
    for z in (-1.98, 1.98):
        Q(k.box("metal_yellow", (4.95, 1.2, .42), (0, 0, z), bev=.1))
    for x in (-2.36, 2.36):
        Q(k.box("metal_yellow", (.42, 1.2, 4.2), (x, 0, 0), bev=.1))
    for sx in (-1, 1):
        for sz in (-1, 1):
            Q(k.box("metal_red" if sx < 0 else "metal_blue", (.66, 1.32, .66), (sx * 2.3, 0, sz * 1.92), bev=.12))
    for i in range(3):
        for j in range(3):
            c = Matrix.Translation((-1.38 + 1.38 * i, .36, -1.2 + 1.2 * j)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
            Q(k.lathe("metal_steel", [(.40, 0), (.58, .46), (.58, .56), (.50, .56), (.34, .12), (0, .10)], 12, c, caps=False))
            Q(k.lathe("bulb_warm", [(.18, .08), (.33, .26), (.35, .42), (.26, .60), (.12, .69), (0, .70)], 10, c, caps=False, angle=75))
    # visor, cooling fins and feed cable
    Q(k.box("metal_navy", (4.9, 1.5, .18), (0, .55, 2.32), (math.radians(10), 0, 0), .06))
    for x in (-1.75, -1.4, 1.4, 1.75):
        Q(k.box("metal_steel", (.18, .4, 2.6), (x, -.7, 0), bev=.05))
    # balloon roundel on the back: this is the side the rest of the lobby sees
    D = Matrix.Translation((0, -.56, .05)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    Q(k.prism("metal_yellow", [(1.22 * math.cos(TAU * i / 28), 1.22 * math.sin(TAU * i / 28)) for i in range(28)], .16, D, .06))
    Q(k.prism("plastic_white", [(1.02 * math.cos(TAU * i / 28), 1.02 * math.sin(TAU * i / 28)) for i in range(28)], .22, D, .04))
    Q(k.prism("metal_red", [(x, y + .12) for x, y in balloon_outline(.58, 24)], .30, D, .06))
    Q(k.prism("metal_red", [(-.20, -.80), (.20, -.80), (.05, -.54), (-.05, -.54)], .28, D, 0))
    Q(k.prism("plastic_white", [(-.27 + .08 * math.cos(TAU * i / 10), .38 + .16 * math.sin(TAU * i / 10)) for i in range(10)], .325, D, 0))
    top = H @ Vector((1.55, -.7, -1.5))
    k.tube("rubber_black", [top, top + Vector((.25, -.6, -.7)), B @ Vector((1.75, -.8, 4.4)), B @ Vector((1.0, -.75, 2.0)), Vector((.55, -1.3, 1.1)), Vector((.6, -1.75, .55)), Vector((.7, -2.3, .14)), Vector((1.5, -2.9, .12))], .13, 7)
    # power box with a big lever
    k.box("metal_red", (1.0, .6, 1.3), (-.55, -1.05, 1.75), bev=.1)
    k.box("metal_yellow", (.62, .1, .5), (-.55, -1.38, 1.95), bev=.04)
    k.tube("metal_steel", [(-.55, -1.42, 1.45), (-.55, -1.68, 1.62)], .07, 6)
    return k.done("ring_floodlight")


MAST_H = 21.0          # top of the pole; the lamp head reaches about 26
MAST_TILT = 27         # degrees the lamp face looks down, aimed at the ring centre from its corner


def ring_mast():
    """Stadium mast, 26 studs tall. Front (+Y) faces the ring. Three materials: concrete, painted steel, lamps."""
    k = Kit(9)
    k.box("concrete", (4.2, 4.2, 1.5), (0, 0, .75), bev=.22, taper=(.86, .86))
    k.box("metal_navy", (2.7, 2.7, .4), (0, 0, 1.65), bev=.1)
    k.lathe("metal_yellow", [(1.12, 1.8), (1.04, 4.6)], 10)
    k.lathe("metal_navy", [(1.2, 4.5), (1.2, 5.0)], 10)
    k.lathe("metal_navy", [(.92, 5.0), (.5, MAST_H)], 10, caps=False)
    for z, r in ((10.4, .92), (15.7, .78)):
        k.lathe("metal_yellow", [(r, z), (r, z + .42)], 10)
    # yoke: a cross arm with two cheeks that hold the head
    k.box("metal_navy", (1.5, 1.5, 1.1), (0, 0, MAST_H), bev=.16)
    k.box("metal_yellow", (7.6, .8, .8), (0, .1, MAST_H + .3), bev=.12)
    for s in (-1, 1):
        k.box("metal_yellow", (.55, 1.1, 3.1), (s * 3.2, .35, MAST_H + 1.6), bev=.12)
    H = Matrix.Translation((0, .75, MAST_H + 2.75)) @ Matrix.Rotation(math.radians(-MAST_TILT), 4, "X")

    def Q(o):
        o.data.transform(H)
    W, D, T_ = 10.2, 1.15, 5.6
    Q(k.box("metal_navy", (W, D, T_), (0, 0, 0), bev=.24))
    for z in (-1, 1):
        Q(k.box("metal_yellow", (W + .5, D + .35, .5), (0, 0, z * T_ / 2), bev=.12))
    for x in (-1, 1):
        Q(k.box("metal_yellow", (.5, D + .35, T_ + .5), (x * W / 2, 0, 0), bev=.12))
    for i in range(4):                                       # 4 x 2 big lamps, readable from the spawn
        for j in range(2):
            c = Matrix.Translation(((i - 1.5) * 2.38, D / 2 - .02, (j - .5) * 2.44)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
            Q(k.lathe("plastic_white", [(.98, 0), (1.12, .34), (1.0, .36), (.86, .16)], 14, c, caps=False))
            Q(k.lathe("bulb_warm", [(.88, .14), (.80, .36), (.46, .52), (0, .58)], 14, c, caps=False, angle=75))
    Q(k.box("metal_navy", (W + .3, 1.5, .24), (0, .9, T_ / 2 + .2), (math.radians(8), 0, 0), .08))
    # balloon badge on the back, the side the houses see
    B = Matrix.Translation((0, -D / 2 + .02, 0)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    Q(k.prism("metal_yellow", [(1.9 * math.cos(TAU * i / 24), 1.9 * math.sin(TAU * i / 24)) for i in range(24)], .16, B, .06))
    Q(k.prism("plastic_white", [(1.6 * math.cos(TAU * i / 24), 1.6 * math.sin(TAU * i / 24)) for i in range(24)], .24, B, .04))
    Q(k.prism("metal_red", [(x, y + .15) for x, y in balloon_outline(.92, 20)], .34, B, .06))
    return k.done("ring_mast")


# ring_floodlight, ring_crate_stack, ring_tyres, ring_cone and ring_cable are retired: no longer built, placed or packed.
def crate(k, s, m):
    """Framed plank crate, side s, base at z=0 of m."""
    t = .30
    h = s / 2

    def P(o):
        o.data.transform(m)
    P(k.box("wood_crate", (s - .28, s - .28, s - .2), (0, 0, h), bev=0))
    for x in (-1, 1):
        for y in (-1, 1):
            P(k.box("wood_warm", (t * 1.35, t * 1.35, s), (x * (h - t * .6), y * (h - t * .6), h), bev=.06))
    for z in (t * .6, s - t * .6):
        for d in (-1, 1):
            P(k.box("wood_warm", (s - .75, t, t * 1.3), (0, d * (h - t * .42), z), bev=.05))
            P(k.box("wood_warm", (t, s - .75, t * 1.3), (d * (h - t * .42), 0, z), bev=.05))
    L = (s - .8) * 1.30
    for d in (-1, 1):
        P(k.box("wood_warm", (.40, .17, L), (0, d * (h - .12), h), (0, d * math.radians(45), 0), .04))
        P(k.box("wood_warm", (.17, .40, L), (d * (h - .12), 0, h), (d * math.radians(45), 0, 0), .04))
    # steel corner caps, only on the top where they are seen
    for x in (-1, 1):
        for y in (-1, 1):
            P(k.box("metal_steel", (.52, .52, .34), (x * (h - .2), y * (h - .2), s - .13), bev=.06))


def ring_crate_stack():
    k = Kit(2)
    R = Matrix.Rotation
    crate(k, 2.7, Matrix.Translation((-1.42, .05, 0)) @ R(.06, 4, "Z"))
    crate(k, 2.5, Matrix.Translation((1.40, -.08, 0)) @ R(-.12, 4, "Z"))
    crate(k, 2.2, Matrix.Translation((-.35, 0, 2.7)) @ R(.38, 4, "Z"))
    return k.done("ring_crate_stack")


def tyre(k, R, w, m, band=None):
    h = w / 2
    prof = [(R * .56, -h * .62), (R * .64, -h * .95), (R * .82, -h), (R * 1.0, -h * .62), (R * 1.0, h * .62), (R * .82, h), (R * .64, h * .95), (R * .56, h * .62)]
    n = 48
    bm = bmesh.new()
    # real tread lugs: two segments up, two down, only on the outer band
    rad = lambda i, q: q * (.935 if (i % 4 > 1 and q > R * .9) else 1)
    rings = [[bm.verts.new((rad(i, q) * math.cos(TAU * i / n), rad(i, q) * math.sin(TAU * i / n), z)) for i in range(n)] for q, z in prof]
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    for i in range(n):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % n], rings[0][(i + 1) % n], rings[0][i]))
    k.add(bm, "rubber_black", m, 17)
    if band:
        for s in (-1, 1):
            k.lathe(band, [(R * .66, s * (h * .96)), (R * .68, s * (h + .035)), (R * .80, s * (h + .05)), (R * .82, s * (h * .98))], 32, m, caps=False)


def ring_tyres():
    k = Kit(4)
    Tr, R = Matrix.Translation, Matrix.Rotation
    tyre(k, 1.45, .86, Tr((0, 0, .44)))
    tyre(k, 1.42, .84, Tr((.14, -.10, 1.30)) @ R(.3, 4, "Z"), "paint_line")
    tyre(k, 1.38, .82, Tr((-.10, .08, 2.14)) @ R(.05, 4, "X"), None)
    tyre(k, 1.40, .84, Tr((2.02, .1, 1.34)) @ R(math.radians(-72), 4, "Y"), "court_yellow")
    return k.done("ring_tyres")


def ring_cone():
    k = Kit(6)
    k.prism("rubber_black", rounded([(-.95, -.95), (.95, -.95), (.95, .95), (-.95, .95)], .35, 3), .22, Matrix.Identity(4), .06)
    r = lambda z: .66 - .50 * (z - .2) / 2.35
    seg = 16
    k.lathe("metal_red", [(.80, .20), (.74, .32), (r(.42), .42), (r(1.02), 1.02)], seg, caps=False)
    k.lathe("plastic_white", [(r(1.02) + .02, 1.02), (r(1.52) + .02, 1.52)], seg, caps=False)
    k.lathe("metal_red", [(r(1.52), 1.52), (r(1.86), 1.86)], seg, caps=False)
    k.lathe("plastic_white", [(r(1.86) + .02, 1.86), (r(2.14) + .02, 2.14)], seg, caps=False)
    k.lathe("metal_red", [(r(2.14), 2.14), (r(2.5), 2.5), (.10, 2.6), (.06, 2.5), (0, 2.48)], seg, caps=False)
    return k.done("ring_cone")


def leaf(k, L, W, m, curl=1.0, n=7):
    """Broad blade, custom 0-1 UV (midrib along V), folded along the midrib, both sides."""
    for side in (0, 1):
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new("UVMap")
        rows = []
        for i in range(n + 1):
            t = i / n
            w = W * (math.sin(math.pi * min(1, t * .92 + .08)) ** .75) * (1 - .15 * t) * .5 + .02
            a = 1.18 - curl * 1.75 * t
            y = L * (math.sin(1.18) - math.sin(a)) / (curl * 1.75) if False else None
            rows.append((t, w, a))
        y = z = 0
        pts = []
        for i, (t, w, a) in enumerate(rows):
            if i:
                y += math.cos(a) * L / n
                z += math.sin(a) * L / n
            o = -.012 if side else 0
            pts.append([(bm.verts.new((sx * w, y + o * 0, z + abs(sx) * w * .42 + o)), .5 + sx * .5 * min(1, w / (W * .5)), t) for sx in (-1, 0, 1)])
        for p, q in zip(pts, pts[1:]):
            for j in (0, 1):
                quad = [p[j], p[j + 1], q[j + 1], q[j]]
                if side:
                    quad = quad[::-1]
                f = bm.faces.new([v[0] for v in quad])
                for lp, v in zip(f.loops, quad):
                    lp[uv].uv = (v[1], v[2])
        k.raw(bm, "leaf_broad", m, 80)


def ring_plant():
    k = Kit(8)
    n1, n2 = 8, 6
    for i in range(n1):
        a = TAU * i / n1 + k.rnd.uniform(-.2, .2)
        leaf(k, k.rnd.uniform(2.3, 2.9), .86, Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, .12, .05)), k.rnd.uniform(.95, 1.2))
    for i in range(n2):
        a = TAU * (i + .5) / n2 + k.rnd.uniform(-.2, .2)
        leaf(k, k.rnd.uniform(1.9, 2.4), .72, Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, .06, .12)), k.rnd.uniform(.45, .65))
    for i in range(3):
        a = TAU * i / 3 + .4
        k.lathe("concrete", [(.42, 0), (.36, .22), (.16, .34), (0, .36)], 7, Matrix.Translation((.62 * math.cos(a), .62 * math.sin(a), -.03)) @ Matrix.Scale(k.rnd.uniform(.7, 1.1), 4), caps=False)
    k.lathe("soil", [(.85, 0), (.55, .13), (0, .18)], 12, caps=False, angle=60)
    return k.done("ring_plant")


def ring_cable():
    """Cable run hugging the wall: loops on the ground with a plug box."""
    k = Kit(12)
    p = []
    for i in range(27):
        t = i / 26
        p.append((-4.2 + 8.0 * t, .55 * math.sin(t * 9) * (1 - .3 * t), .12))
    k.tube("rubber_black", p, .12, 7)
    k.tube("metal_yellow", [(x + .25, y * -.7 + .15, .11 + .2 * max(0, 1 - abs(y * 1.7 + .15 - 0) * 5)) for x, y, z in p[4:]], .10, 6)
    c = [(1.6 + (1.05 + .02 * i) * math.cos(i * TAU / 18), -1.55 + (1.05 + .02 * i) * math.sin(i * TAU / 18), .13 + .0085 * i) for i in range(18 * 2 + 1)]
    k.tube("rubber_black", c, .12, 6)
    k.box("metal_navy", (1.3, .8, .7), (4.35, 0, .36), bev=.1)
    k.box("metal_yellow", (1.38, .5, .16), (4.35, 0, .74), bev=.05)
    for x in (4.08, 4.62):
        k.lathe("metal_steel", [(.17, 0), (.17, .10), (.11, .12), (0, .10)], 10, Matrix.Translation((x, .39, .36)) @ Matrix.Rotation(-math.pi / 2, 4, "X"), caps=False)
    return k.done("ring_cable")


# ------------------------------------------------------------------ layout
def layout():
    """[(asset, x, y, z, yaw)] in Blender axes. yaw is about +Z and equals Roblox yaw about +Y."""
    P = [("ring_floor", 0, 0, 0, 0)]
    for q in range(4):
        a = q * math.pi / 2                                   # gate direction, 0 = +Y (north)
        P.append(("ring_gate", -GATE_Y * math.sin(a), GATE_Y * math.cos(a), 0, a + (0 if q % 2 else math.pi)))   # flipped so post colours match the walls
    t0 = math.atan2(POST_X + .75, GATE_Y)
    step = (math.pi / 2 - 2 * t0) / 3
    rc = RW * math.cos(step / 2)
    for q in range(4):
        col = "ring_barrier_red" if q % 2 else "ring_barrier_blue"
        for i in range(3):
            a = q * math.pi / 2 + t0 + step * (i + .5)        # clockwise bearing from +Y
            P.append((col, rc * math.sin(a), rc * math.cos(a), 0, math.pi - a))

    def out(asset, bearing, r, yaw=0):
        b = math.radians(bearing)
        P.append((asset, r * math.sin(b), r * math.cos(b), 0, math.pi - b + yaw))
    out("ring_plant", 42, 20.6, 1.3)                          # one cluster a side, both away from the spawn
    out("ring_plant", -42, 20.6, 2.6)
    for x, y in MASTS:
        P.append(("ring_mast", x, y, 0, math.atan2(x, -y)))    # +Y of the mast looks at the ring centre
    return P


# two masts in the far plaza corners, 41 studs from the centre, behind the ring as seen from the spawn. A front pair was tried:
# the low sun threw its lamp heads as big dark patches right in front of the spawn.
MASTS = [(36.5, 18.5), (-36.5, 18.5)]

COLL = {   # local boxes: centre, size (Blender axes)
    "ring_barrier_red": [((0, 0, 1.78), (5.5, 1.5, 3.56)), ((0, 0, 5.7), (5.5, .4, 4.3))],
    "ring_barrier_blue": [((0, 0, 1.78), (5.5, 1.5, 3.56)), ((0, 0, 5.7), (5.5, .4, 4.3))],
    "ring_gate": [((-POST_X, 0, 3.3), (1.6, 1.8, 6.6)), ((POST_X, 0, 3.3), (1.6, 1.8, 6.6))],
    "ring_floodlight": [((0, -.1, .6), (4.3, 2.7, 1.2)), ((-1.42, .95, 4.6), (.9, 2.4, 7.0)), ((1.42, .95, 4.6), (.9, 2.4, 7.0))],
    "ring_mast": [((0, 0, .95), (4.2, 4.2, 1.9)), ((0, 0, 11.5), (2.0, 2.0, 19.2)), ((0, .6, 23.7), (10.4, 3.4, 5.6))],
    "ring_crate_stack": [((0, 0, 1.3), (5.5, 2.8, 2.6)), ((-.35, 0, 3.8), (2.6, 2.6, 2.2))],
    "ring_tyres": [((0, 0, 1.28), (2.7, 2.7, 2.56)), ((2.1, .1, 1.3), (1.5, 2.7, 2.6))],
    "ring_cone": [((0, 0, 1.2), (1.1, 1.1, 2.4))],
}


def write_layout(P, stats):
    r2 = lambda v: [round(c, 3) for c in dd.b2r(v)]
    places, cols, lights = [], [], []
    for i, (a, x, y, z, yaw) in enumerate(P):
        yaw = (yaw + math.pi) % TAU - math.pi
        places.append({"asset": a, "pos": r2((x, y, z)), "yaw": round(math.degrees(yaw), 2)})
        M = T((x, y, z), (0, 0, yaw))
        for c, s in COLL.get(a, []):
            cols.append({"asset": a, "index": i, "shape": "Block", "pos": r2(M @ Vector(c)), "yaw": round(math.degrees(yaw), 2),
                         "size": [s[0], s[2], s[1]], "kind": "fence" if c[2] > 5 and "barrier" in a else "solid"})
        if a == "ring_mast":
            p = M @ Vector((0, 2.4, MAST_H + 2.2))
            aim = (Vector((0, 0, 0)) - p).normalized()
            lights.append({"type": "SpotLight", "index": i, "pos": r2(p), "dir": r2(aim), "color": "#FFC27A", "range": 60, "angle": 70, "brightness": 9, "shadows": False})
    cols.append({"asset": "ring_floor", "index": 0, "shape": "Cylinder", "pos": [0, -.44, 0], "yaw": 0, "axis": "Y", "height": 1.12, "radius": FLOOR_R, "size": [FLOOR_R * 2, 1.12, FLOOR_R * 2],
                 "kind": "floor", "note": "Y-up size; StreetCourt turns it onto the X axis. Top is y = 0.12."})
    out = {
        "_doc": "FFA ring, Roblox axes, studs, relative to the ring centre at ground level. pos = asset origin (use each manifest's part centers); yaw = degrees for CFrame.Angles(0, rad(yaw), 0). "
                "Emblem is upright when seen looking toward -Z. Wall assets face the centre with their LookVector.",
        "sensorRadius": round(SENSOR, 3), "walkRadius": 16.0, "floorRadius": FLOOR_R, "outerRadius": 24.5, "floorTop": .12, "gateClearWidth": 7.34,
        "gates": [{"name": n, "pos": r2((-GATE_Y * math.sin(a), GATE_Y * math.cos(a), 0))} for n, a in (("N", 0), ("W", math.pi / 2), ("S", math.pi), ("E", -math.pi / 2))],
        "tris": stats, "placements": places, "colliders": cols, "lights": lights,
    }
    p = dd.ROOT / "art" / "rebuild" / "layout" / "ffa_ring.json"
    p.parent.mkdir(exist_ok=True)
    p.write_text(json.dumps(out, indent=1))
    print("[ring] layout", p, len(places), "placements", len(cols), "colliders")


# ------------------------------------------------------------------ main
def main():
    dd.reset()
    dd.render_preview = lambda *a, **k: None                   # the textured look render replaces the clay one
    builders = [ring_floor, lambda: ring_barrier("red"), lambda: ring_barrier("blue"), ring_gate, ring_mast, ring_plant]
    protos, stats, P = {}, {}, layout()
    count = {}
    for p in P:
        count[p[0]] = count.get(p[0], 0) + 1
    for b in builders:
        o = b()
        name = o.name
        stats[name] = dd.tris(o)
        bpy.context.view_layer.update()
        protos[name] = dd_look.prepare(o)
        if "--look-only" not in ARGS:
            loc = [dd.collider_box(c, s, surface="solid") for c, s in COLL.get(name, [])]
            dd.export_multi(o, name, "prop" if name != "ring_floor" else "feature", "ffa_ring", colliders=loc, tags=["ffa_ring"])
        for x in list(bpy.context.scene.objects):
            bpy.data.objects.remove(x)
    total = sum(stats[a] * n for a, n in count.items())
    print("[ring] tris", stats, "placed total", total)
    write_layout(P, {**stats, "placed_total": total})

    if "--export-only" in ARGS:
        return

    def assembled():
        for i, (a, x, y, z, yaw) in enumerate(P):
            o = protos[a].copy()
            o.matrix_world = T((x, y, z), (0, 0, yaw))
            yield o
    obs = list(assembled())
    glow = []
    for a, x, y, z, yaw in P:
        if a == "ring_mast":
            glow.append((T((x, y, z), (0, 0, yaw)) @ Vector((0, 3, 23)), "#FFB964", 1500, .8))
        if a == "ring_gate":
            for s in (-1, 1):
                glow.append((T((x, y, z), (0, 0, yaw)) @ Vector((s * POST_X, 1.3, 4.4)), "#FFB964", 90, .3))
    S = 24 if "--fast" in ARGS else 64
    wide = (1600, 900)
    dd_look.render(obs, "ffa_ring_above", cam_from=(3, -44, 32), cam_to=(0, 0, 0), lens=36, res=wide, lights=glow, samples=S)
    dd_look.render(obs, "ffa_ring_eye_outside", cam_from=(5, -36, 8.5), cam_to=(-.5, 0, 3.4), lens=30, res=wide, lights=glow, samples=S)
    dd_look.render(obs, "ffa_ring_eye_inside", cam_from=(-6.5, -13.5, 5.6), cam_to=(3.5, 8, 3.2), lens=22, res=wide, lights=glow, samples=S)
    dd_look.render(obs, "ffa_ring_dusk", cam_from=(0, -30, 19), cam_to=(0, 1, .5), lens=30, res=wide, lights=[(p, c, w * 2.4, r) for p, c, w, r in glow], mood="dusk", samples=S)
    if "--fast" not in ARGS:
        for n, o in protos.items():
            if n != "ring_floor":
                dd_look.render([o], n, res=900, ground="paver_stone")


main()
