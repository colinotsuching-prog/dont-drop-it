"""plant_monstera, plant_snake, plant_palm.  tools/rebuild/blender.sh art/rebuild/src/build_props_plants.py -- [asset ...]"""
import sys, pathlib, math
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from build_props_common import *


def pot(k, r, h, body="terracotta", rim=None, foot=.72, seg=20, chips=(), band=None, belly=0):
    """Thick thrown pot: saucer, tapered wall, heavy rolled rim with broken chips, inner wall and mounded soil.
    Returns the soil height."""
    rim = rim or body
    rb = r * foot
    s0 = .10
    k.lathe([(0, .02), (rb + .10, .02), (rb + .34, .16), (rb + .36, .24), (rb + .28, .25), (rb + .16, .13), (0, .13)], rim, seg, tag="pot")

    def rad(t):
        return rb + (r - rb) * t + belly * math.sin(math.pi * t)
    zr = h * .80
    wall = [(rad(t), s0 + (zr - s0) * t) for t in (0, .5, 1.0)]
    if belly:
        wall = [(rad(t), s0 + (zr - s0) * t) for t in (0, .25, .5, .75, 1.0)]
    k.lathe([(0, s0)] + wall, body, seg, tag="pot")
    if band:
        for z0, z1 in band[1]:
            n = 1
            k.lathe([(rad(t) + .012, s0 + (zr - s0) * t) for t in (z0, z1)], band[0], seg, tag="pot")

    def chip(a, i, rr, z):
        for ca, wd, dp in chips:
            d = abs((a - math.radians(ca) + math.pi) % math.tau - math.pi)
            if d < math.radians(wd):
                f = 1 - (d / math.radians(wd)) ** 2
                if i in (3, 4):
                    z -= dp * f * (1 if i == 4 else 1.15)
                    rr -= dp * f * .35 * (1 if i == 3 else -.2)
        return rr, z
    R1 = r + .13
    k.lathe([(rad(1.0), zr), (R1 - .04, zr - .02), (R1, zr + .06), (R1 + .02, h - .05), (R1 - .03, h), (r - .06, h), (r - .10, h - .06), (r - .12, h - .42)],
            rim, seg, wob=chip, tag="pot")
    zs = h - .30
    k.lathe([(r - .10, zs), (r * .55, zs + .07), (r * .2, zs + .13), (0, zs + .12)], "soil", 12, smooth=80,
            wob=lambda a, i, rr, z: (rr, z + .045 * math.sin(a * 3 + i * 2)), tag="pot")
    for i in range(5):       # a few lumps of bark mulch
        a, rr = i * 2.4 + .4, r * (.45 + .08 * i)
        rr = min(rr, r * .72)
        k.box((.24, .15, .12), (rr * math.cos(a), rr * math.sin(a), zs + .10), "bark", .04, rot=(12 * i, 9, 50 * i), tag="pot") if i < 4 else None
    return zs + .08


def monstera_leaf(k, base, tip_dir, up, L, bend=.45, N=5, roll=0):
    """Heart outline cut by slits that run towards the midrib. Built flat, then bent along the rib and cupped."""
    y = V(tip_dir).normalized()
    n = (V(up) - y * V(up).dot(y)).normalized()
    n = Matrix.Rotation(math.radians(roll), 3, y) @ n
    x = y.cross(n)

    def place(p, off=0.0):
        px, py = p[0] * L, p[1] * L
        a = bend * max(py, -.15 * L) / L          # circular bend towards the ground
        th = 2 * a
        s = py / L
        c = V(base) + y * (L * (math.sin(th * s) / (th if abs(th) > 1e-4 else 1) if abs(th * s) > 1e-4 else s)) - n * (L * (1 - math.cos(th * s)) / (th if abs(th) > 1e-4 else 1))
        lift = .16 * abs(px) - .34 * px * px / L     # valley at the rib, drooping edge
        return c + x * px + n * (lift + off)
    # rays: position on the rib, angle from the rib, length (leaf length = 1)
    rays = [(0, 158, .30), (.04, 112, .47), (.16, 82, .50), (.34, 62, .47), (.54, 45, .40), (.76, 27, .29), (.98, 3, .10)]
    vs, fs, us = [], [], []

    def uv(p):
        return (.5 + p[0] / 1.10, min(max((p[1] + .30) / 1.38, .01), .99))
    for face in (1, -1):
        for sd in (1, -1):
            for i in range(len(rays) - 1):
                (m0, a0, l0), (m1, a1, l1) = rays[i], rays[i + 1]

                def pt(m, a, l):
                    a = math.radians(a)
                    return (sd * math.sin(a) * l, m + math.cos(a) * l)
                g = 0 if i == 0 else 4.2
                g1 = 0 if i == len(rays) - 2 else 4.2
                am, lm, mm = (a0 + a1) / 2, (l0 + l1) / 2 * 1.10, (m0 + m1) / 2
                web = .44
                P = [(0, m0), (0, m1), pt(m1, a1, l1 * web), pt(m0, a0, l0 * web),
                     pt(m0, a0 - g, l0 * .84), pt(m0, a0 - g * 1.7, l0 * 1.0), pt(mm, am, lm), pt(m1, a1 + g1 * 1.7, l1 * 1.0), pt(m1, a1 + g1, l1 * .84),
                     pt(mm, am, lm * .62)]
                o = len(vs)
                for q in P:
                    e = abs(q[0]) > .02
                    vs.append(place(q, 0 if face > 0 else (-.008 if e else -.05)))
                for f in ([0, 1, 2, 9, 3], [3, 9, 6, 5, 4], [9, 2, 8, 7, 6]):
                    ff = f if (sd * face) < 0 else f[::-1]
                    # x to the right with y up: counter-clockwise seen from +n
                    fs.append([o + t for t in ff])
                    us.append([uv(P[t]) for t in ff])
    k.add(vs, fs, "leaf_broad", uvs=us, smooth=80, tag="leaf")


def plant_monstera():
    k = Kit(11)
    zs = pot(k, 1.22, 2.0, "terracotta", chips=((62, 16, .13), (205, 11, .09)), band=("stucco_cream", ((.0, .46),)))
    r = k.rng
    #        azimuth, reach, height, leaf length, tip pitch
    L = [(12, .35, 3.9, 1.75, -4), (95, 1.05, 3.25, 1.9, -18), (150, 1.35, 2.35, 1.75, -26), (215, 1.05, 3.05, 1.85, -16),
         (268, 1.45, 2.05, 1.7, -30), (325, 1.20, 2.75, 1.9, -22), (48, 1.55, 1.85, 1.8, -30),
         (180, .55, 3.55, 1.65, -8), (300, .75, 3.35, 1.7, -10)]
    for i, (az, out, h, ln, pitch) in enumerate(L):
        a = math.radians(az)
        d = V((math.cos(a), math.sin(a), 0))
        b = V((d.x * .22, d.y * .22, zs - .05))
        e = d * out + Z * (zs + h)
        pts = smoothpath([b, b + d * out * .18 + Z * h * .55, e - d * .22 + Z * .05, e], 7)
        k.tube(pts, [.10, .085, .075, .07, .062, .055, .045], "leaf_broad", 5, dens=.35, caps=False, tag="stem")
        p = math.radians(pitch)
        monstera_leaf(k, e, d * math.cos(p) + Z * math.sin(p), Z * math.cos(p) + d * (.55 if i else .75), ln, bend=.42 + .08 * (i % 3), roll=r.uniform(-14, 14))
    # one new leaf still rolled up
    k.blade(smoothpath([(0, -.1, zs), (.04, -.2, zs + 1.3), (.12, -.32, zs + 2.5), (.3, -.5, zs + 3.1)], 6), [.05, .06, .08, .15, .11, 0], side=X, cup=.8, thick=.05, across=2, tag="leaf")
    export(k, "plant_monstera", 4000, colliders=[dd.collider_cylinder((0, 0, 0), (0, 0, 2.0), 1.4, surface="pot")], extra={"height": 5.85})
    look("plant_monstera", [(25, 10), (-70, 22), (170, 38)])


def plant_snake():
    k = Kit(12)
    zs = pot(k, 1.02, 1.85, "stucco_teal", "terracotta", foot=.80, chips=((38, 15, .11),), belly=.10)
    r = k.rng
    n = 19
    for i in range(n):
        f = i / (n - 1)
        a = 2.39996 * i + .5
        d = V((math.cos(a), math.sin(a), 0))
        h = (3.7 - 1.75 * f) * r.uniform(.9, 1.08)
        rr = .10 + .55 * f ** .8
        b = d * rr + Z * (zs - .08)
        lean = .10 + .55 * f
        s = d.cross(Z) * math.cos(i * 1.3) * .8 + d * math.sin(i * 1.3) * .6
        side2 = V((-d.y, d.x, 0)) * r.uniform(-.25, .25)
        pts = smoothpath([b, b + d * lean * .15 + Z * h * .33 + side2 * .5, b + d * lean * .55 + Z * h * .70 - side2 * .3, b + d * lean * 1.15 + Z * h + side2], 7)
        w = .27 + .05 * r.random()
        k.blade(pts, [w * .62, w * .86, w, w * .98, w * .80, w * .42, 0], side=s, cup=.42, thick=.075, across=4 if f < .55 else 3, rim=True, twist=r.uniform(-55, 55), wave=.05, tag="leaf")
    export(k, "plant_snake", 4000, colliders=[dd.collider_cylinder((0, 0, 0), (0, 0, 1.85), 1.2, surface="pot")], extra={"height": 5.2})
    look("plant_snake", [(25, 10), (-70, 24), (170, 35)])


def plant_palm():
    k = Kit(13)
    zs = pot(k, 1.4, 2.15, "terracotta", foot=.70, chips=((75, 13, .12), (300, 10, .08)), band=("stucco_cream", ((.34, .44), (.56, .66))))
    r = k.rng
    crowns = []
    # three clumped canes with leaf-scar rings
    for bx, by, h, lx, ly, rad in ((.0, .10, 4.0, .25, -.15, .20), (-.42, -.18, 2.7, -.55, -.2, .165), (.42, -.22, 1.8, .55, .15, .15)):
        pts = smoothpath([(bx, by, zs - .1), (bx + lx * .2, by + ly * .2, zs + h * .4), (bx + lx, by + ly, zs + h)], 9 if h > 3 else 7)
        rr = [rad * (1.25 - .45 * i / (len(pts) - 1)) * (1.14 if i % 2 == 0 else .94) for i in range(len(pts))]
        k.tube(pts, rr, "bark", 7, tag="cane")
        crowns.append((pts[-1], h))
    fronds = []
    for ci, (c, h) in enumerate(crowns):
        nf = (7, 4, 3)[ci]
        for i in range(nf):
            fronds.append((c, math.radians(360 * i / nf + 37 * ci + r.uniform(-10, 10)), (2.7, 2.1, 1.75)[ci] * r.uniform(.92, 1.08), .85 if i % 2 else 1.25, ci))
    for c, a, ln, rise, ci in fronds:
        d = V((math.cos(a), math.sin(a), 0))
        s = d.cross(Z)
        pts = smoothpath([c - Z * .15, c + d * ln * .22 + Z * rise * .75, c + d * ln * .62 + Z * rise * .98, c + d * ln * 1.02 + Z * rise * .42], 6)
        k.tube(pts, [.075, .055, .045, .035, .025, .012], "leaf_broad", 3, dens=.35, caps=False, tag="stem")
        fine = smoothpath(pts, 24)
        m = (8, 6, 6)[ci]
        for j in range(m):
            t = .26 + .70 * j / (m - 1)
            p = fine[min(int(t * 23), 22)]
            tn = (fine[min(int(t * 23), 22) + 1] - p).normalized()
            L = ln * (.36 + .30 * math.sin(math.pi * min(1, t * 1.02))) * r.uniform(.92, 1.08)
            for sd in (1, -1):
                dd_ = (s * sd * (1.05 - .75 * t) + tn * (.55 + .75 * t) + Z * .28).normalized()
                q = [p, p + dd_ * L * .5 - Z * L * .03, p + dd_ * L - Z * L * (.30 + .12 * r.random())]
                w = L * .125
                k.blade(q, [w * .45, w, 0], side=dd_.cross(Z), cup=.45, thick=.012, across=2, tag="leaf")
        # end leaflet
    export(k, "plant_palm", 4000, colliders=[dd.collider_cylinder((0, 0, 0), (0, 0, 2.15), 1.6, surface="pot"), dd.collider_cylinder((0, 0, 2.1), (.2, 0, 6), .4, surface="bark")], extra={"height": 7.55})
    look("plant_palm", [(25, 8), (-70, 20), (170, 38)])


ALL = dict(plant_monstera=plant_monstera, plant_snake=plant_snake, plant_palm=plant_palm)
for a in ((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else 0) or ALL):
    dd.reset()
    ALL[a]()
