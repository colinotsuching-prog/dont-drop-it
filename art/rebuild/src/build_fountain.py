"""Enchanted ability fountain: the place where players roll for abilities.

    tools/rebuild/blender.sh art/rebuild/src/build_fountain.py -- [--export] [front] [eye] [dusk] [water] [court] [far] [parts] [--fast]

Every asset except ability_charm (origin = medallion centre) and ability_lantern (origin = tether knot on the rim) uses the
fountain's ground centre as origin, so the game can place the whole set on one frame. Front = +Y."""
import json, math, random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector
import build_props_common as pc
from build_props_common import Kit, T, R, V, S, align, balloon_profile
import dd, dd_look

TAU = math.tau
WATER_Z, RIM_Z, R_IN, R_OUT = 2.22, 2.6, 3.86, 4.86
BR, BZ = 2.85, 9.1                      # balloon radius and the height of its widest point
GAL_TILT = Matrix.Rotation(math.radians(-52), 4, "X") @ Matrix.Rotation(math.radians(13), 4, "Y")
CHARMS = dict(low=dict(count=4, radius=4.95, height=5.65, deg_per_s=11), high=dict(count=3, radius=4.15, height=9.0, deg_per_s=-15))
LANTERNS = [dict(az=148, lean=20, h=1, tint="#FF8FD2"), dict(az=38, lean=26, h=1, tint="#FFC94A"), dict(az=262, lean=18, h=1, tint="#5CF0DC")]


def pol(a, r, z=0.0):
    return V((r * math.cos(a), r * math.sin(a), z))


def rad(d):
    return math.radians(d)


# ------------------------------------------------------------------ mesh helpers
def rev(k, prof, mat, seg, uvf, wob=None, M=None, smooth=60, inward=False):
    """Lathe with explicit UVs. uvf(turn 0..1, row fraction 0..1, x, y, z)."""
    vs, fs, us, ln = [], [], [], [0]
    for a, b in zip(prof, prof[1:]):
        ln.append(ln[-1] + math.hypot(a[0] - b[0], a[1] - b[1]))
    for i, (r, z) in enumerate(prof):
        for j in range(seg):
            a = TAU * j / seg
            rr, aa, zz = wob(r, a, z) if wob else (r, a, z)
            vs.append((rr * math.cos(aa), rr * math.sin(aa), zz))
    for i in range(len(prof) - 1):
        for j in range(seg):
            c = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            if prof[i + 1][0] < 1e-5:
                c = c[:3]
            if prof[i][0] < 1e-5:
                c = [c[0], c[2], c[3]]
            if inward:
                c = c[::-1]
            f = [p * seg + q % seg for p, q in c]
            fs.append(f)
            us.append([uvf(q / seg, ln[p] / ln[-1], *vs[v]) for (p, q), v in zip(c, f)])
    k.add(vs, fs, mat, M, uvs=us, smooth=smooth)


def arcblock(k, sect, a0, a1, mat, sub=2, bevel=.06, M=None, jit=0.0, dens=1.0, smooth=38, uvf=None):
    """Closed (r, z) section, counter clockwise, swept from a0 to a1 with rounded ends: one curved stone."""
    n = len(sect)
    cr, cz = sum(p[0] for p in sect) / n, sum(p[1] for p in sect) / n
    da = bevel / max(cr, .1)
    secs = [(a0, .5)] if False else []
    g = lambda s: [(p[0] + (cr - p[0]) * s[0], p[1] + (cz - p[1]) * s[1]) for p in sect]
    er = bevel / max(1e-3, max(p[0] for p in sect) - cr)
    ez = bevel / max(1e-3, max(p[1] for p in sect) - cz)
    secs = [(a0, g((er, ez)))] + [(a0 + da + (a1 - a0 - 2 * da) * i / sub, sect) for i in range(sub + 1)] + [(a1, g((er, ez)))]
    off = [(k.rng.uniform(-jit, jit), k.rng.uniform(-jit, jit)) for _ in sect]
    vs = [((r + o[0]) * math.cos(a), (r + o[0]) * math.sin(a), z + o[1]) for a, s in secs for (r, z), o in zip(s, off)]
    fs = []
    for i in range(len(secs) - 1):
        for j in range(n):
            q = (j + 1) % n
            fs.append([i * n + j, i * n + q, (i + 1) * n + q, (i + 1) * n + j][::-1])
    fs.append(list(range(n)))
    fs.append([(len(secs) - 1) * n + j for j in range(n)][::-1])
    # orient outwards
    c = sum((V(v) for v in vs), V((0, 0, 0))) / len(vs)
    f0 = fs[len(secs) // 2 * n]
    nn = (V(vs[f0[1]]) - V(vs[f0[0]])).cross(V(vs[f0[2]]) - V(vs[f0[0]]))
    if nn.dot(sum((V(vs[i]) for i in f0), V((0, 0, 0))) / len(f0) - c) < 0:
        fs = [f[::-1] for f in fs]
    if uvf:
        k.add(vs, fs, mat, M, uvs=[[uvf(V(vs[i])) for i in f] for f in fs], smooth=smooth)
    else:
        k.add(vs, fs, mat, M, smooth=smooth, dens=dens)


def bevsec(r0, r1, z0, z1, b):
    return [(r0 + b, z0), (r1 - b, z0), (r1, z0 + b), (r1, z1 - b), (r1 - b, z1), (r0 + b, z1), (r0, z1 - b), (r0, z0 + b)]


def ribbon(k, pts, widths, normals, mat, thick=.05, both=False):
    """Raised rounded strip lying on a surface (diamond section): neon swirl arms."""
    P = [V(p) for p in pts]
    n = len(P)
    vs, fs = [], []
    for i in range(n):
        t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        nn = V(normals[i])
        nn = (nn - t * nn.dot(t)).normalized()
        s = t.cross(nn)
        w = max(widths[i], .004)
        th = min(thick, w * .8)
        vs += [P[i] + s * w, P[i] + nn * th, P[i] - s * w] + ([P[i] - nn * th] if both else [])
    m = 4 if both else 3
    for i in range(n - 1):
        for j in range(4 if both else 2):
            q = (j + 1) % m
            fs.append([i * m + j, i * m + q, (i + 1) * m + q, (i + 1) * m + j])
    t0 = (P[1] - P[0]).normalized()
    c = fs[0]
    nn = (vs[c[1]] - vs[c[0]]).cross(vs[c[2]] - vs[c[0]])
    if nn.dot(V(normals[0])) < 0:
        fs = [f[::-1] for f in fs]
    k.add(vs, fs, mat, smooth=60)


def gem_star(k, R1, th, mat, M, n=4, inner=.34, both=True):
    """Faceted star: a low pyramid on each side, 16 triangles."""
    o = star2d(R1, n, inner)
    vs = [(x, y, 0) for x, y in o] + [(0, 0, th)] + ([(0, 0, -th)] if both else [])
    m = len(o)
    fs = [[i, (i + 1) % m, m] for i in range(m)] + ([[(i + 1) % m, i, m + 1] for i in range(m)] if both else [])
    k.add(vs, fs, mat, M, smooth=5)


def star2d(R1, n=5, inner=.5, a0=90):
    return [(R1 * (1 if i % 2 == 0 else inner) * math.cos(rad(a0) + math.pi * i / n), R1 * (1 if i % 2 == 0 else inner) * math.sin(rad(a0) + math.pi * i / n)) for i in range(2 * n)]


def moon2d(R1, n=9):
    out = [(R1 * math.cos(a), R1 * math.sin(a)) for a in (rad(52 + 256 * i / n) for i in range(n + 1))]
    r2, cx = R1 * .83, R1 * .52
    a1 = math.atan2(out[-1][1], out[-1][0] - cx)
    a0 = math.atan2(out[0][1], out[0][0] - cx)
    a1 = a1 + TAU if a1 < 0 else a1
    out += [(cx + r2 * math.cos(a1 + (a0 - a1) * i / 6), r2 * math.sin(a1 + (a0 - a1) * i / 6)) for i in range(1, 6)]
    return out


def crystal(k, base, d, h, r, spin=0.0, sides=6, v0=0.0):
    """Chunky point with narrow chamfer facets that catch light."""
    M = align(base, d) @ R("Z", spin)
    rg = k.rng
    a = []
    for i in range(sides):
        a += [TAU * (i + .10) / sides, TAU * (i + .90) / sides]
    n = len(a)
    sq = [rg.uniform(.86, 1.12) for _ in range(sides)]
    rr = [sq[i // 2] for i in range(n)]
    sh = h * rg.uniform(.66, .76)
    lvl = [(0, .80), (sh, 1.0)]
    vs = []
    for z, s in lvl:
        vs += [(r * s * rr[i] * math.cos(a[i]), r * s * rr[i] * math.sin(a[i]), z + (rg.uniform(-.05, .05) * h if z and i % 2 == 0 else (vs[-1][2] - z if z else 0))) for i in range(n)]
    tip = (rg.uniform(-.2, .2) * r, rg.uniform(-.2, .2) * r)
    vs += [(tip[0] + .10 * r * math.cos(t), tip[1] + .10 * r * math.sin(t), h) for t in a]
    fs, us = [], []
    vv = [v0, v0 + (1 - v0) * .66, .985]
    for l in range(2):
        for i in range(n):
            q = (i + 1) % n
            fs.append([l * n + i, l * n + q, (l + 1) * n + q, (l + 1) * n + i])
            u0, u1 = ((i // 2) / 12 + (.012 if i % 2 == 0 else .074), (i // 2) / 12 + (.072 if i % 2 == 0 else .083))
            us.append([(u0, vv[l]), (u1, vv[l]), (u1, vv[l + 1]), (u0, vv[l + 1])])
    fs.append([2 * n + i for i in range(n)])
    us.append([(.04, .99)] * n)
    k.add(vs, fs, "crystal", M, uvs=us, smooth=12)


def flower(k, p, up, s=1.0, turn=0.0):
    """Five fat petals painted by the crystal ramp (violet throat, pale rosy edge) around a glowing heart."""
    M = align(p, up) @ R("Z", turn) @ S(s)
    for i in range(5):
        a = TAU * i / 5
        side = V((-math.sin(a), math.cos(a), 0))
        c = V((math.cos(a), math.sin(a), 0))
        rows = [(.05, .05, .02), (.17, .13, .10), (.33, .175, .13), (.45, .09, .06)]
        vs, fs, us = [], [], []
        for q, (r, w, z) in enumerate(rows):
            for sgn in (-1, 0, 1):
                vs.append(c * r + side * w * sgn + V((0, 0, z + (.05 if sgn else 0))))
        for q in range(3):
            for j in range(2):
                b = q * 3 + j
                fs.append([b, b + 3, b + 4, b + 1])
                f = lambda r, j: (.02 + .03 * j, .34 + .62 * r / 3)
                us.append([f(q, j), f(q + 1, j), f(q + 1, j + 1), f(q, j + 1)])
        n = len(fs)
        fs += [f[::-1] for f in fs[:n]]
        us += [u[::-1] for u in us[:n]]
        vs2 = vs + [v - V((0, 0, .025)) for v in vs]
        fs = fs[:n] + [[i + 12 for i in f] for f in fs[n:]]
        k.add(vs2, fs, "crystal", M, uvs=us, smooth=70)
    k.ball((0, 0, .09), .105, "glow_gold", 7, 4, M=S(1, 1, .8)) if False else k.lathe([(.11, .02), (.09, .12), (0, .17)], "glow_gold", 6, M, smooth=80)


def leaf(k, p, d, L, w, curl=.35, side=None):
    d = V(d).normalized()
    pts = [V(p) + d * L * t + V((0, 0, L * (1.05 * t - (curl + .55) * t * t))) for t in (0, .3, .65, 1)]
    k.blade(pts, [w * .35, w, w * .8, 0], side=side, cup=.22, thick=.03, across=2, under=True)


# ------------------------------------------------------------------ static fountain
def court_burst(k, az, r, size, crystals, flowers, leaves=5):
    """Court paint lifted by crystals, glowing cracks, flowers."""
    rg = k.rng
    c = pol(rad(az), r)
    out = pol(rad(az), 1)
    side = V((-out.y, out.x, 0))
    n = 5
    for i in range(n):                                     # broken court slabs leaning away from the crystals
        a = rad(az) + rad(-105 + 210 * i / (n - 1)) + rg.uniform(-.15, .15)
        d = V((math.cos(a), math.sin(a), 0))
        s = size * rg.uniform(.60, .82)
        poly = [(s * x + rg.uniform(-.06, .06), s * y + rg.uniform(-.06, .06)) for x, y in ((-.55, -.42), (.5, -.5), (.72, .1), (.2, .55), (-.5, .45))]
        M = Matrix.Translation(c + d * size * .92 + V((0, 0, .16))) @ Matrix.Rotation(a, 4, "Z") @ R("Y", rg.uniform(15, 27)) @ R("Z", rg.uniform(-14, 14))
        k.plate(poly, .22, "court_teal" if i % 2 == 0 else "concrete", M, bevel=.05)
    for i in range(3):                                     # light leaking through the cracks
        a = rad(az) + rad(-62 + 62 * i) + rg.uniform(-.2, .2)
        p = c + pol(a, size * .55, .025)
        pts = [p]
        for q in range(4):
            a += rg.uniform(-.65, .65)
            p = p + pol(a, size * rg.uniform(.28, .42))
            pts.append(p)
        ribbon(k, pts, [.15, .12, .09, .055, .01], [(0, 0, 1)] * 5, "glow_violet", .02)
    for along, off, h, rr, lean, tw in crystals:
        b = c + side * along + out * off
        d = V((0, 0, 1)) + out * math.tan(rad(lean)) + side * (along * .42 + tw)
        crystal(k, b - d.normalized() * .12, d, h, rr, spin=rg.uniform(0, 60))
    for along, off, h, s in flowers:
        along, off, h, s = along * 1.12, off + .12, h * 1.15, s * 1.3
        b = c + side * along + out * off
        top = b + V((0, 0, h)) + out * .12 * h + side * along * .12
        k.tube(pc.smoothpath([b, b + V((0, 0, h * .55)) + side * .06, top], 4), .035, "leaf_broad", 4, caps=False)
        flower(k, top, V((0, 0, 1)) + out * .55 + side * along * .25, s, rg.uniform(0, 70))
    for i in range(leaves):
        a = rad(az) + rad(-120 + 240 * i / max(1, leaves - 1)) + rg.uniform(-.2, .2)
        leaf(k, c + pol(a, size * .42, .06), pol(a, 1), size * rg.uniform(.8, 1.1), .22 * size ** .5, .30)


def fountain():
    k = Kit(23)
    rg = k.rng
    # broken plinth: big worn slabs, two of them shoved up by the crystals
    n = 13
    edges = [TAU * i / n + rg.uniform(-.05, .05) for i in range(n)]
    for i in range(n):
        a0, a1 = edges[i], edges[(i + 1) % n] + (TAU if i == n - 1 else 0)
        m = math.degrees((a0 + a1) / 2) % 360
        lift = .0
        M = Matrix.Identity(4)
        ro = 5.32 + rg.uniform(-.10, .10)
        if 205 < m < 240 or 305 < m < 335:
            p = pol(rad(m), 5.0)
            ax = V((-math.sin(rad(m)), math.cos(rad(m)), 0))
            M = Matrix.Translation(p + V((0, 0, .06))) @ Matrix.Rotation(rad(9), 4, ax) @ Matrix.Translation(-p)
        arcblock(k, bevsec(3.4, ro, -.05, .44 + rg.uniform(-.03, .04), .08), a0 + .012, a1 - .012, "concrete", 2, .07, M, .02)
    # front steps with a mosaic tread
    for az, w, r1, h in ((90, 25, 6.18, .235),):
        for s in (-1, 0, 1):
            aa = rad(az + s * w * .68)
            hw = rad(w * .335)
            arcblock(k, bevsec(5.2, r1 + rg.uniform(-.06, .06), -.05, h + rg.uniform(-.02, .02), .06), aa - hw, aa + hw, "concrete", 2, .06, None, .015)
    # bowl: a bulging course of separate stones
    n = 11
    for i in range(n):
        a0 = TAU * (i + .5) / n + rg.uniform(-.03, .03)
        a1 = TAU * (i + 1.5) / n + rg.uniform(-.03, .03)
        b = rg.uniform(-.05, .05)
        sect = [(3.3, .34), (3.92 + b, .34), (4.02 + b, .50), (4.30 + b, .82), (4.50 + b, 1.18), (4.46 + b, 1.34), (4.34 + b, 1.40), (3.6, 1.40)]
        arcblock(k, sect, a0 + .014, a1 - .014, "concrete", 3, .07, None, .012)
    # mosaic band: V runs up the band, two brass bands frame it
    turns = 9
    rev(k, [(4.33, 1.36), (4.44, 1.52), (4.50, 1.78), (4.52, 2.10), (4.50, 2.16)], "mosaic", 44, lambda t, f, x, y, z: (t * turns, .02 + .96 * f))
    for z, r in ((1.40, 4.42), (2.13, 4.57)):
        k.torus((0, 0, z), r, .058, "metal_brass", 40, 5)
    # coping: crooked stones; brass lip inside; star and moon inlays
    n = 14
    for i in range(n):
        a0, a1 = TAU * (i + .5) / n + rg.uniform(-.025, .025), TAU * (i + 1.5) / n + rg.uniform(-.025, .025)
        dz, dr = rg.uniform(-.025, .03), rg.uniform(-.05, .06)
        sect = bevsec(R_IN + .10, R_OUT + dr, 2.14, 2.56 + dz, .085)
        am = (a0 + a1) / 2
        p = pol(am, 4.4)
        M = Matrix.Translation(p + V((0, 0, 2.3))) @ R("Z", rg.uniform(-1.2, 1.2)) @ Matrix.Rotation(rad(rg.uniform(-1.6, 1.6)), 4, p.normalized()) @ Matrix.Translation(-p - V((0, 0, 2.3)))
        arcblock(k, sect, a0 + .013, a1 - .013, "concrete", 2, .075, M, .012)
        P = Matrix.Translation(pol(am, 4.47, 2.575 + dz)) @ Matrix.Rotation(am - math.pi / 2, 4, "Z")
        if i % 2 == 0:
            k.plate(star2d(.27, 5, .52), .09, "metal_brass", P @ R("Z", rg.uniform(-9, 9)), bevel=.03, back=False)
            k.plate(star2d(.15, 5, .52), .07, "glow_gold", P @ T(0, 0, .035) @ R("Z", rg.uniform(-4, 4)), bevel=.015, back=False)
        else:
            k.plate(moon2d(.25), .09, "metal_brass", P @ T(-.05, 0, 0) @ R("Z", rg.uniform(-14, 14)), bevel=.025, back=False)
    rev(k, [(3.80, 1.9), (3.80, 2.50), (3.86, 2.62), (3.97, 2.655), (4.08, 2.62), (4.12, 2.52)], "metal_brass", 44, lambda t, f, x, y, z: (t * 2, f * .05))
    # crystals and flowers break through the court
    court_burst(k, 222, 5.45, 1.45, [(0, .15, 5.6, .68, 12, 0), (-.95, .12, 3.6, .48, 18, -.10), (.92, .2, 4.2, .52, 15, .12), (.2, 1.0, 2.2, .38, 34, 0), (-1.5, .5, 1.5, .28, 32, -.2), (1.55, .55, 1.8, .30, 30, .15)],
                [(1.25, .35, .9, .85), (-1.35, .1, .62, .72)], 6)
    court_burst(k, 318, 5.5, 1.2, [(0, .1, 4.0, .52, 15, 0), (.80, .16, 2.6, .38, 22, .16), (-.74, .25, 1.9, .32, 26, -.1)], [(-1.05, .25, .75, .8), (1.0, .4, .5, .66)], 5)
    court_burst(k, 160, 5.6, .95, [(0, 0, 2.3, .36, 18, 0), (-.55, .1, 1.35, .26, 28, -.18)], [(.62, .2, .85, .95), (-.72, .45, .5, .7), (.25, .55, .42, .62)], 6)
    court_burst(k, 22, 5.6, .9, [(0, 0, 2.0, .33, 20, 0), (.52, .12, 1.15, .24, 32, .15)], [(-.62, .15, .72, .85), (.60, .42, .42, .64)], 5)
    # a vine climbs over the rim, front left
    vine = [pol(rad(a), r, z) for a, r, z in ((131, 5.35, .45), (128, 4.72, .95), (124, 4.66, 1.6), (120, 4.98, 2.15), (116, 4.86, 2.66), (110, 4.55, 2.70), (104, 4.62, 2.68))]
    k.tube(pc.smoothpath(vine, 12), .045, "leaf_broad", 4)
    for i, p in enumerate(pc.smoothpath(vine, 9)[1:]):
        a = math.atan2(p.y, p.x)
        o = V((math.cos(a), math.sin(a), .15))
        s = V((-math.sin(a), math.cos(a), 0)) * (1 if i % 2 else -1)
        leaf(k, p, s * 1.0 + o * .7, .46, .15, .25)
    for (a, r, z), s in (((125, 4.74, 1.35), .62), ((115.5, 4.95, 2.62), .8), ((105, 4.60, 2.74), .62)):
        flower(k, pol(rad(a), r, z), pol(rad(a), 1, .9 if z > 2 else .35), s, a)
    for v in k.v:                                          # nothing hangs far below the court
        v.z = max(v.z, -.06)
    return k


# ------------------------------------------------------------------ water
def spout_r(z):
    """Radius of the starlight spout above the pool."""
    t = (z - WATER_Z) / 2.75
    return .16 + 1.45 * math.exp(-5.2 * t) + .16 * (1 - t) if t < 1 else .02


def water():
    k = Kit(5)
    prof = [(3.90, WATER_Z - .02), (3.3, WATER_Z), (2.7, WATER_Z + .015), (2.2, WATER_Z + .05)]
    zs = [.12, .30, .62, 1.05, 1.6, 2.2, 2.6]
    prof += [(spout_r(WATER_Z + z), WATER_Z + z) for z in zs] + [(0, WATER_Z + 2.86)]
    tw = lambda z: 1.35 * max(0, z - WATER_Z)

    def wob(r, a, z):
        h = max(0, z - WATER_Z - .02)
        return r * (1 + (.17 * math.cos(3 * (a - tw(z))) if h > .02 and r > .001 else 0)), a, z

    def uvf(t, f, x, y, z):
        r = math.hypot(x, y)
        a = math.atan2(y, x) + 1.15 * (3.9 - r) + tw(z)
        return (r + max(0, z - WATER_Z) * .55) * math.cos(a) / 6.4 + .31, (r + max(0, z - WATER_Z) * .55) * math.sin(a) / 6.4 + .52
    rev(k, prof, "starwater", 36, uvf, wob)
    # swirl arms: from the rim inwards, then up around the spout
    for i in range(6):
        big = i % 2 == 0
        mat = ("glow_teal", "glow_gold", "glow_violet", "glow_teal", "glow_teal", "glow_violet")[i]
        pts, wd, nr = [], [], []
        n = 29 if big else 9
        for q in range(n):
            t = q / (n - 1)
            a = TAU * i / 6 + 2.6 * (t if big else t * .42) * (1 if big else 1)
            if big and t > .42:
                s = (t - .42) / .58
                z = WATER_Z + .12 + 2.95 * s
                r = spout_r(z) * 1.12 + .10
                a = TAU * i / 6 + 2.6 * .42 + 5.4 * s
                pts.append(pol(a, r, z))
                nr.append(pol(a, 1, .3))
                wd.append(.15 * max(0, 1 - s) ** .7 + .012)
            else:
                s = t / .42 if big else t
                r = 3.62 - (1.85 if big else 1.25) * s
                pts.append(pol(a, r, WATER_Z + .02 + (.10 * s ** 3 if big else 0)))
                nr.append((0, 0, 1))
                wd.append((.05 + .15 * math.sin(math.pi * min(1, s * .62 + .02))) if big else .13 * math.sin(math.pi * (.06 + .92 * s)))
        ribbon(k, pts, wd, nr, mat, .05)
    # droplets that forgot which way is down
    rg = k.rng
    for i in range(9):
        t = (i + .5) / 9
        a = i * 2.4
        z = WATER_Z + .45 + 2.7 * t
        k.ball(pol(a, spout_r(z) + .42 + rg.uniform(0, .5), z), rg.uniform(.05, .115), ("glow_teal", "glow_violet", "glow_gold")[i % 3], 6, 3)
    for i in range(7):                                     # reflections of stars riding the swirl
        a, r = i * 2.4 + .4, rg.uniform(2.1, 3.4)
        gem_star(k, rg.uniform(.13, .24), .04, "glow_gold", T(*pol(a, r, WATER_Z + .035)) @ R("Z", rg.uniform(0, 90)), both=False)
    return k


# ------------------------------------------------------------------ balloon and galaxy
def balloon():
    k = Kit(3)
    pr = balloon_profile(BR, BR * 1.05, 1.16, .16, 7, 10)
    lo, hi = pr[0][1], pr[-1][1]
    M = T(0, 0, BZ) @ R("Y", 3) @ R("X", -2.5)
    rev(k, pr, "balloon_dream", 28, lambda t, f, x, y, z: (t, .01 + .98 * (z - lo) / (hi - lo)), M=M, smooth=80)
    # the night inside: same shape, faces the centre, so only its far wall is ever seen
    rev(k, [(r * .985, z * .985) for r, z in pr], "starwater", 28, lambda t, f, x, y, z: (t * 2 + .1, .15 + 1.15 * (z - lo) / (hi - lo)), M=M, smooth=80, inward=True)
    kn = M @ V((0, 0, lo))
    k.lathe([(.10, -.42), (.36, -.50), (.40, -.40), (.21, -.20), (.17, -.02), (.24, .06), (.20, .16)], "metal_brass", 10, M @ T(0, 0, lo), smooth=50, dens=.3)
    # ribbon: loops once around the spout and dips into the pool
    p = [kn + V((0, 0, -.35))]
    n = 9
    for i in range(1, n):
        t = i / (n - 1)
        a = .5 + 4.3 * t
        p.append(pol(a, .55 + 1.35 * t, kn.z - .35 - (kn.z - .35 - 1.75) * t ** .92))
    pts = pc.smoothpath(p, 24)
    vs, fs = [], []
    for i, q in enumerate(pts):
        t = (pts[min(i + 1, 23)] - pts[max(i - 1, 0)]).normalized()
        o = V((q.x, q.y, 0)).normalized() if i else V((1, 0, 0))
        up = o.cross(t).normalized()
        up = Matrix.Rotation(math.sin(i * .6) * .6 * (1 - i / 23), 3, t) @ up
        nn = t.cross(up)
        w = (.10 + .02 * math.sin(i * 1.3)) * (1 - .8 * (i / 23) ** 5)
        vs += [q + up * w + nn * .02, q - up * w + nn * .02, q - up * w - nn * .02, q + up * w - nn * .02]
        if i:
            b = (i - 1) * 4
            fs += [[b, b + 4, b + 5, b + 1], [b + 1, b + 5, b + 6, b + 2], [b + 2, b + 6, b + 7, b + 3], [b + 3, b + 7, b + 4, b]]
    k.add(vs, fs, "glow_gold", smooth=50)
    return k


def galaxy():
    k = Kit(11)
    k.push(T(0, 0, BZ + .1) @ GAL_TILT)
    k.lathe([(0, -.30), (.34, -.22), (.52, 0), (.34, .22), (0, .30)], "glow_gold", 12, smooth=80)
    for i in range(4):
        big = i % 2 == 0
        mat = "glow_teal" if big else "glow_violet"
        pts, wd = [], []
        n = 14
        for q in range(n):
            t = q / (n - 1)
            a = TAU * i / 4 + 4.1 * t ** .8
            r = .46 + (1.78 if big else 1.42) * t
            pts.append(pol(a, r, .12 * math.sin(a * 2) * t))
            wd.append((.23 if big else .19) * math.sin(math.pi * (.14 + .84 * t)) ** .8)
        ribbon(k, pts, wd, [(0, 0, 1)] * n, mat, .10, both=True)
        for t in (.5, .82):                          # star clouds along the arm
            a = TAU * i / 4 + 4.1 * t ** .8 + .10
            r = .46 + (1.78 if big else 1.42) * t
            k.ball(pol(a, r + .13, .04), .13 * (1.25 - .55 * t), mat, 6, 4)
    rg = k.rng
    for i in range(11):
        a, r = i * 2.4, .85 + 1.25 * (i / 10) ** .8
        z = rg.uniform(-.55, .55)
        gem_star(k, rg.uniform(.15, .27), .06, "glow_gold", T(*pol(a, r, z)) @ R("Z", rg.uniform(0, 90)))
    k.pop()
    return k


# ------------------------------------------------------------------ hovering stones, charm, lantern
def shards():
    k = Kit(31)
    rg = k.rng
    # five small mosaic steps climb around the spout
    for i in range(5):
        a = rad(48 + 62 * i)
        z = 3.35 + .40 * i
        r = 3.02 - .06 * i
        hw = .24 - .012 * i
        M = Matrix.Translation(pol(a, r, z)) @ Matrix.Rotation(rad(rg.uniform(-7, 7)), 4, "X") @ Matrix.Rotation(rad(rg.uniform(-7, 7)), 4, "Y") @ Matrix.Translation(-pol(a, r, z))
        arcblock(k, bevsec(r - .52, r + .52, z - .20, z, .06), a - hw, a + hw, "mosaic", 1, .06, M, .02,
                 uvf=lambda p, r=r, z=z, a=a, i=i: ((math.remainder(math.atan2(p.y, p.x) - a, TAU) + i * .7) * r / 2.6, .34 + (math.hypot(p.x, p.y) - r) * .52 + (z - p.z) * .7))
        k.box((.95, 1.05, .46), (0, 0, 0), "concrete", bevel=.10, jitter=.07, taper=(.55, .55), rot=M @ T(*pol(a, r, z - .38)) @ Matrix.Rotation(a, 4, "Z") @ R("X", 180))
    # broken chips, some still carrying a crystal
    for i, (az, r, z, s) in enumerate(((18, 3.55, 4.55, .34), (104, 3.6, 3.15, .27), (165, 3.5, 5.0, .36), (232, 3.65, 3.35, .40), (300, 3.35, 3.05, .30), (338, 3.6, 5.1, .22), (205, 2.0, 12.35, .30), (320, 1.75, 12.75, .22), (80, 1.9, 12.6, .24))):
        M = Matrix.Translation(pol(rad(az), r, z)) @ R("Z", rg.uniform(0, 360)) @ R("X", rg.uniform(-30, 30)) @ R("Y", rg.uniform(-30, 30))
        k.push(M)
        k.box((s * 1.7, s * 1.25, s), (0, 0, 0), "concrete", bevel=s * .22, jitter=s * .16, taper=(.72, .8))
        k.pop()
        if i in (0, 3, 6):
            q = pol(rad(az), r, z + s * .35)
            crystal(k, q, V((0, 0, 1)) + pol(rad(az), .4), s * 2.1, s * .36, sides=5, v0=.3)
            crystal(k, q + pol(rad(az + 90), s * .3), V((0, 0, 1)) + pol(rad(az + 70), .8), s * 1.3, s * .25, sides=5, v0=.3)
    return k


def charm():
    """Medallion, face normal +-Y. Brass star rim, glowing ring, a dish of night sky: blank on both sides."""
    k = Kit(2)
    k.push(R("X", 90))
    n = 32                                                  # eight-pointed star rim, one fat point up
    sec = [(1.0, 0), (.90, .10), (.79, .07), (.76, 0), (.79, -.07), (.90, -.10)]
    vs, fs = [], []
    for i in range(n):
        a = TAU * i / n
        p = (1, .42, .06, .42)[i % 4]
        for s, z in sec:
            r = .66 * s + (.09 * p * (1.25 if i % 8 == 0 else .7) if s > .85 else 0)
            vs.append((r * math.cos(a), r * math.sin(a), z))
    m = len(sec)
    for i in range(n):
        for j in range(m):
            q, w = (i + 1) % n, (j + 1) % m
            fs.append([i * m + j, q * m + j, q * m + w, i * m + w])
    k.add(vs, fs, "metal_yellow", smooth=50, dens=.3)
    for s in (0, 180):
        k.lathe([(.525, .02), (.47, .075), (.43, .03)], "glow_violet", 18, R("X", s), smooth=80)
        k.push(R("X", s))
        rev(k, [(.44, .035), (.25, .062), (0, .07)], "starwater", 14, lambda t, f, x, y, z: (x / 2.6 + .37, y / 2.6 + .23), smooth=80)
        k.pop()
    k.pop()
    return k


def lantern():
    """Origin = knot on the rim. The string leans outwards along +Y; the runtime tints the glowing skin."""
    k = Kit(9)
    k.torus((0, 0, .02), .09, .035, "metal_brass", 8, 4)
    pts = pc.smoothpath([(0, 0, .03), (.10, .30, .9), (-.05, .85, 1.8), (0, 1.15, 2.55)], 8)
    k.tube(pts, .022, "metal_brass", 3)
    M = T(0, 1.15, 3.40) @ R("X", -8)
    pr = balloon_profile(.56, .60, 1.16, .07, 4, 6)
    rev(k, pr, "glow_gold", 12, lambda t, f, x, y, z: (t, f), M=M, smooth=80)
    lo = pr[0][1]
    k.lathe([(.0, -.12), (.15, -.12), (.17, -.04), (.10, .04), (.085, .10)], "metal_brass", 8, M @ T(0, 0, lo), smooth=50)
    k.lathe([(.17, .56), (.15, .63), (.05, .68), (.05, .74), (0, .77)], "metal_brass", 8, M, smooth=50)
    for i in range(6):
        a = TAU * i / 6
        rib = [M @ pol(a, r * 1.025 + .005, z * 1.015) for r, z in pr[1:-1:2]]
        k.tube(rib, .022, "metal_brass", 3, caps=False)
    return k


# ------------------------------------------------------------------ game data
def col_cyl(r, z0, z1):
    return dd.collider_cylinder((0, 0, z0), (0, 0, z1), r, "concrete")


FRONT = "Front is +Y (Roblox -Z of the placement frame)."
STYLE = {   # what the runtime does to each part that is not a plain textured mesh
    "glow_violet": {"material": "Neon", "color": "#B25CFF", "no_surface_appearance": True, "cast_shadow": False},
    "glow_teal": {"material": "Neon", "color": "#2FE6D0", "no_surface_appearance": True, "cast_shadow": False},
    "glow_gold": {"material": "Neon", "color": "#FFC94A", "no_surface_appearance": True, "cast_shadow": False},
    "balloon_dream": {"alpha_mode": "Transparency", "cast_shadow": False, "double_sided": False},
    "starwater": {"cast_shadow": False, "double_sided": False, "note": "keep the texture; inside the balloon this mesh faces inwards on purpose"},
}


def lights():
    return [
        {"name": "water", "pos": dd.b2r((0, 1.2, 3.5)), "color": "#7F6BFF", "range": 15, "brightness": 2.6},
        {"name": "galaxy", "pos": dd.b2r((0, 0, BZ - .4)), "color": "#C77CFF", "range": 17, "brightness": 2.2},
        {"name": "front", "pos": dd.b2r((0, 5.6, 3.6)), "color": "#43E6D4", "range": 9, "brightness": 1.1},
    ]


ASSETS = {
    "ability_fountain": (fountain, 12000), "ability_fountain_water": (water, 1900), "ability_fountain_balloon": (balloon, 2200),
    "ability_fountain_galaxy": (galaxy, 1100), "ability_fountain_shards": (shards, 1400), "ability_charm": (charm, 620), "ability_lantern": (lantern, 600)}


def extras(name, k):
    st = {m: STYLE[m] for m in k.mats if m in STYLE}
    e = {"placement": FRONT, "part_style": st, "emissive_parts": [m for m in k.mats if m.startswith("glow_")], "transparent_parts": [m for m in k.mats if m == "balloon_dream"]}
    up = [0, 1, 0]
    if name == "ability_fountain":
        e.update({"lights": lights(), "prompt": {"pos": dd.b2r((0, 4.95, 3.0)), "distance": 10},
                  "reveal": {"pos": dd.b2r((0, 0, 14.6)), "rise_from": dd.b2r((0, 0, 4.9)), "size": 3.2, "face": "billboard towards the player",
                             "note": "the new ability climbs out of the water in front of the balloon, grows, and hangs above it"},
                  "reveal_front": {"pos": dd.b2r((0, 3.6, 6.9)), "size": 2.6, "note": "use this when the player stands at the rim (camera cannot see the top)"},
                  "charms": {n: {**v, "face": "turn each medallion's -Z towards the player"} for n, v in CHARMS.items()},
                  "lanterns": [{"pos": dd.b2r(pol(rad(l["az"]), 4.78, 2.58)), "yaw": round(l["az"] - 90, 2), "scale": l["h"], "tint": l["tint"], "sway_deg": 4} for l in LANTERNS],
                  "pieces": [n for n in ASSETS if n != name], "water_z": WATER_Z, "rim_z": RIM_Z})
    elif name.endswith("water"):
        e["spin"] = {"pivot": [0, 0, 0], "axis": up, "deg_per_s": -26, "note": "arms wind inwards and up, so this direction reads as climbing water"}
    elif name.endswith("balloon"):
        e["bob"] = {"height": .22, "period_s": 5.2, "sway_deg": 1.6, "pivot": dd.b2r((0, 0, 5.6))}
    elif name.endswith("galaxy"):
        e["spin"] = {"pivot": dd.b2r((0, 0, BZ + .1)), "axis": dd.b2r(GAL_TILT.to_3x3() @ V((0, 0, 1))), "deg_per_s": -20, "bob_with": "ability_fountain_balloon"}
    elif name.endswith("shards"):
        e["spin"] = {"pivot": [0, 0, 0], "axis": up, "deg_per_s": 4, "bob": .13, "period_s": 6.5}
    elif name == "ability_charm":
        e.update({"icon": {"size": 1.02, "offset": .13, "faces": "both sides are blank and identical"}, "clear_radius": .55})
    elif name == "ability_lantern":
        e["sway"] = {"pivot": [0, 0, 0], "deg": 4, "period_s": 4.6}
    return e


def colliders():
    return [col_cyl(5.25, 0, .44), col_cyl(4.86, .4, 2.6), dd.collider_box((0, 5.6, .115), (4.6, 1.2, .23), surface="concrete")]


def placements():
    """(asset, x, y, z, yaw in Blender degrees, scale, tint) of the set at rest, fountain at the origin."""
    out = [(n, 0, 0, 0, 0, 1, None) for n in list(ASSETS)[:5]]
    for ring, off in (("low", 38), ("high", 90)):
        c = CHARMS[ring]
        for i in range(c["count"]):
            a = off + 360 * i / c["count"]
            p = pol(rad(a), c["radius"], c["height"])
            out.append(("ability_charm", p.x, p.y, p.z, 0, 1, None))
    for l in LANTERNS:
        p = pol(rad(l["az"]), 4.78, 2.58)
        out.append(("ability_lantern", p.x, p.y, p.z, l["az"] - 90, l["h"], l["tint"]))
    return out


# ------------------------------------------------------------------ preview
dd_look.GLOW.update({"glow_violet": 1.15, "glow_teal": 1.0, "glow_gold": 1.15})


def tune():
    """Match the runtime: skin blended, the night only from inside."""
    def bsdf(m):
        return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    m = dd_look.material("balloon_dream")
    m.surface_render_method = "BLENDED"
    m.use_backface_culling = True
    bsdf(m).inputs["Coat Weight"].default_value = .6
    m = dd_look.material("starwater")
    m.use_backface_culling = True
    b = bsdf(m)


def tinted(o, tint):
    o = o.copy()
    o.data = o.data.copy()
    for i, m in enumerate(o.data.materials):
        if m.name.startswith("look_glow_gold"):
            n = m.copy()
            b = next(q for q in n.node_tree.nodes if q.type == "BSDF_PRINCIPLED")
            for s in ("Base Color", "Emission Color"):
                for l in list(b.inputs[s].links):
                    n.node_tree.links.remove(l)
                b.inputs[s].default_value = (*dd_look._lin(tint), 1)
            o.data.materials[i] = n
    return o


def assemble(M0=Matrix.Identity(4), parts=None):
    """Placed look copies built straight from the kits (no FBX round trip)."""
    base = {}
    for n, (f, cap) in ASSETS.items():
        k = f()
        print(f"[fountain] {n}: {k.tris()} tris, {len(k.mats)} materials {k.mats}")
        ob = k.object("src_" + n)
        base[n] = dd_look.prepare(ob, keep_uvs=tuple(dd.MATERIALS))
        ob.hide_render = True
        bpy.data.objects.remove(ob)
    tune()
    out = []
    for n, x, y, z, yaw, s, tint in placements():
        o = tinted(base[n], tint) if tint else base[n].copy()
        o.matrix_world = M0 @ T(x, y, z) @ R("Z", yaw) @ S(s)
        o["asset"] = n
        if any(m.name.startswith("look_balloon_dream") for m in o.data.materials):
            o.visible_shadow = False
        out.append(o)
    return out


def glow(M0=Matrix.Identity(4), f=1.0):
    P = [((0, 1.2, 3.6), "#7F6BFF", 230 * f, .8), ((0, 0, BZ - .4), "#C77CFF", 260 * f, .5), ((0, 5.8, 3.4), "#43E6D4", 70 * f, .5)]
    for l in LANTERNS:
        P.append((tuple(pol(rad(l["az"]), 5.95, 5.7)), l["tint"], 55 * f, .5))
    return [(tuple(M0 @ V(p)), c, w, r) for p, c, w, r in P]


SHOTS = {
    "base": ((7.5, 15, 5.5), (2.5, 3.5, 1.2), 42, "sun", (1500, 1000)),   # name: (cam_from, cam_to, lens, mood, res)
    "front": ((9.5, 17.5, 9), (0, 0, 6.2), 40, "sun", (1100, 1200)),
    "eye": ((1.6, 14, 5.0), (0, 0, 6.3), 21, "sun", (1600, 1000)),
    "dusk": ((-7, 15.5, 5.2), (0, 0, 6.6), 23, "dusk", (1600, 1100)),
    "water": ((2.8, 8.2, 7.6), (0, 0, 4.9), 27, "sun", (1500, 1100)),
    "back": ((-9, -16, 8), (0, 0, 5.6), 38, "sun", (1100, 1100)),
}


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    dd.reset()
    fast = "--fast" in a
    if "--export" in a:
        for n, (f, cap) in ASSETS.items():
            k = f()
            pc.export(k, n, cap, colliders=colliders() if n == "ability_fountain" else None, extra=extras(n, k), tags=["station", "ability_fountain"])
        dd.reset()
    shots = [s for s in a if s in SHOTS]
    if shots:
        obs = assemble()
        dd_look._world = (lambda w: lambda sc, mood: (w(sc, mood), next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND").inputs["Strength"].__setattr__("default_value", .5 if mood == "sun" else .42)))(dd_look._world)
        for s in shots:
            c, t, lens, mood, res = SHOTS[s]
            if fast:
                res = tuple(int(v * .6) for v in res)
            dd_look.render(obs, f"ability_fountain_{s}", cam_from=c, cam_to=t, lens=lens, mood=mood, res=res, ground="court_teal", lights=glow(f=1 if mood == "sun" else 1.5),
                           keep_uvs=tuple(dd.MATERIALS), sun_from=(-.62, .50, .52), exposure=.25, samples=24 if fast else 64)


if __name__ == "__main__":
    main()
