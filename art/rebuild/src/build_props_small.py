"""hero_balloon, hero_balloon_string, street_bench, crate_wood, planter_box.
tools/rebuild/blender.sh art/rebuild/src/build_props_small.py -- [asset ...]"""
import sys, pathlib, math
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from build_props_common import *


def knot(k, z, s=1.0, mat="plastic_white", seg=20):
    """Tied neck: pinched collar, one slanted wrap, and a rolled lip that hangs a little crooked."""
    k.push(T(0, 0, z) @ S(s))
    k.lathe([(.075, -.10), (.075, .10)], mat, seg)
    k.torus((0, 0, -.02), .088, .052, mat, seg, 8, R("X", 16) @ R("Y", 8))

    def wob(a, i, r, zz):
        f = i / 9
        return r * (1 + .16 * f * math.sin(3 * a + .6)), zz + .035 * f * math.sin(2 * a)
    lip = [(.232, -.255), (.262, -.262), (.278, -.245), (.268, -.222), (.215, -.20), (.15, -.155), (.095, -.10), (.075, -.05)]
    k.lathe(lip, mat, seg, R("X", 7), wob=lambda a, i, r, zz: (r * (1 + .10 * (1 - i / 8) * math.sin(3 * a + .6)), zz + .03 * (1 - i / 8) * math.sin(2 * a)))
    k.lathe([(0.03, -.13), (.12, -.17), (.2, -.215), (.232, -.255)][::-1], mat, seg, R("X", 7) , wob=lambda a, i, r, zz: (r * (1 + .10 * (1 - i / 3) * math.sin(3 * a + .6)), zz + .03 * (1 - i / 3) * math.sin(2 * a)))
    k.pop()


def hero_balloon():
    k = Kit(1)
    pr = balloon_profile()
    k.lathe(pr, "plastic_white", 48, smooth=80)
    knot(k, pr[0][1] - .05)
    export(k, "hero_balloon", 6000, extra={
        "origin": "body centre", "body_radius": 1.5, "string_attach": dd.b2r((0, 0, pr[0][1] - .15)),
        "recolor": {"plastic_white": "#FF3B4E"}, "runtime": "SmoothPlastic, Reflectance .12-.18, no SurfaceAppearance for the body",
        "string_asset": "hero_balloon_string (same origin, place at the same CFrame)"}, tags=["balloon"])
    look("hero_balloon", [(20, 4), (-60, -14), (150, 25)], tint={"plastic_white": "#FF3B4E"}, ground=None, res=(1000, 1000), fit=.92)


def hero_balloon_string():
    k = Kit(2)
    z0 = balloon_profile()[0][1] - .1
    pts = []
    for i in range(24):
        t = i / 23
        pts.append((.10 * math.sin(t * 5.2) * t ** .5, .07 * math.sin(t * 4 + 1) * t, z0 - 3.4 * t))
    x, y, z = pts[-1]
    for i in range(1, 61):       # curled ribbon end: widening coils
        a = i / 60 * math.tau * 3.4
        rr = .05 + .13 * min(1, i / 22)
        pts.append((x + rr * math.sin(a), y + rr * (1 - math.cos(a)), z - 1.35 * i / 60))
    k.tube(pts, [.022] * len(pts), "plastic_white", 5)
    k.torus((0, 0, z0 + .03), .10, .024, "plastic_white", 12, 5, R("X", 10))
    export(k, "hero_balloon_string", 1500, extra={"origin": "balloon body centre", "recolor": {"plastic_white": "#FFFFFF"}}, tags=["balloon"])
    look("hero_balloon_string", [(20, 4)], ground=None, res=(700, 1000))


def bolt(k, p, d, r=.06, h=.035, mat="metal_steel", seg=6):
    m = align(p, d)
    k.lathe([(r, 0), (r, h * .6), (r * .7, h), (0, h)], mat, seg, m, smooth=30)


def street_bench():
    k = Kit(3)
    W = 7.2
    # seat slats follow a shallow scoop, back slats lean with the frame. +Y is where the sitter faces.
    for y, z, a in ((.98, 1.93, 6), (.50, 1.90, 0), (.02, 1.90, 0), (-.46, 1.93, -5)):
        k.box((W, .42, .17), (0, y, z), "wood_warm", .045, rot=(a, 0, 0), dens=1.4, jitter=.008)
    for y, z in ((-1.02, 2.62), (-1.17, 3.17), (-1.32, 3.72)):
        k.box((W, .40, .16), (0, y, z), "wood_warm", .045, rot=(74 + 180, 0, 0), dens=1.4, jitter=.008)
    side = [(1.36, 0), (1.52, .10), (1.42, .24), (1.14, .34), (1.04, .66), (1.12, 1.42), (1.34, 1.70), (1.24, 1.84), (-.60, 1.81), (-.80, 2.0),
            (-1.31, 3.92), (-1.47, 3.92), (-1.16, 1.75), (-1.12, 1.2), (-1.26, .34), (-1.58, .24), (-1.66, .10), (-1.5, 0), (-1.0, 0), (-.74, 1.15),
            (-.45, 1.46), (.45, 1.46), (.72, 1.15), (.68, .5), (.84, 0)]
    for x in (-2.75, 0, 2.75):
        k.plate(side, .24, "metal_teal", T(x, 0, 0) @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), bevel=.045)
    for x in (-2.75, 2.75):       # arm rests
        k.tube(smoothpath([(x, -1.02, 2.72), (x, -.3, 2.86), (x, .75, 2.84), (x, 1.12, 2.62), (x, 1.10, 1.95)], 10), .085, "metal_teal", 6)
    for x in (-2.75, 0, 2.75):
        for y, z in ((.98, 2.01), (-.46, 2.02)):
            bolt(k, (x, y, z), (0, 0, 1), .07, .04)
        bolt(k, (x, -1.09, 3.20), (0, 1, .28), .07, .04)
    export(k, "street_bench", 1500, collision="None", colliders=[
        dd.collider_box((0, .25, 1.0), (W, 1.9, 2.02), surface="wood"), dd.collider_box((0, -1.2, 2.9), (W, .35, 2.0), surface="wood")],
        extra={"seat_height": 2.02, "faces": "+Y (Roblox look vector)", "seats": [dd.b2r((x, .3, 2.02)) for x in (-2.1, 0, 2.1)]}, tags=["seat"])
    look("street_bench", [(28, 16), (-52, 24), (160, 18)])


def crate_wood():
    k = Kit(4)
    s, h = 1.5, 1.5
    k.box((2.7, 2.7, 2.7), (0, 0, 1.5), "wood_dark", .02)
    for q in range(4):
        k.push(R("Z", 90 * q))
        for i, z in enumerate((.56, 1.5, 2.44)):
            k.box((2.6, .12, .80), (0, 1.36, z), "wood_crate", .035, jitter=.012, dens=1.2)
        for z in (.22, 2.78):
            k.box((2.52, .16, .40), (0, 1.46, z), "wood_crate", .045, jitter=.01, dens=1.2)
        k.box((.40, .40, 3.0), (1.36, 1.36, 1.5), "wood_crate", .06, dens=1.2)
        if q % 2 == 0:
            k.box((3.0, .14, .36), (0, 1.46, 1.5), "wood_crate", .04, rot=(0, 40, 0), dens=1.2)
        k.pop()
    for i in range(3):
        k.box((2.9, .87, .12), (0, (i - 1) * .955, 2.98), "wood_crate", .05, jitter=.012, dens=1.2)
    for q in range(4):       # corner nails
        k.push(R("Z", 90 * q))
        for x in (-1.05, 1.05):
            for z in (.22, 2.78):
                a = [(x + .055 * math.cos(math.tau * i / 6), 1.545, z - .055 * math.sin(math.tau * i / 6)) for i in range(6)]
                k.add(a, [[5, 4, 3, 2, 1, 0]] if False else [[0, 1, 2, 3, 4, 5]], "metal_steel")
        k.pop()
    export(k, "crate_wood", 1500, colliders=[dd.collider_box((0, 0, 1.52), (3.1, 3.1, 3.04), surface="wood")], extra={"stack_height": 3.04})
    look("crate_wood", [(30, 22), (-55, 30), (140, 12)])


def planter_box():
    k = Kit(5)
    W, D, H = 5.2, 2.0, 1.75
    for sy in (1, -1):
        for i, z in enumerate((.50, .98, 1.46)):
            k.box((W - .3, .14, .45), (0, sy * (D / 2 - .1), z), "wood_warm", .04, jitter=.008, dens=1.4)
    for sx in (1, -1):
        k.box((.14, D - .3, 1.42), (sx * (W / 2 - .1), 0, .98), "wood_warm", .04, grain=1, dens=1.4)
        for sy in (1, -1):
            k.box((.30, .30, H + .06), (sx * (W / 2 - .12), sy * (D / 2 - .12), (H + .06) / 2), "metal_navy", .05)
    for sy in (1, -1):
        k.box((W + .1, .26, .14), (0, sy * (D / 2 - .08), H), "wood_dark", .04)
    for sx in (1, -1):
        k.box((.26, D - .34, .14), (sx * (W / 2 - .08), 0, H), "wood_dark", .04)
    # mounded soil
    nx, ny = 8, 3
    vs = [((i / nx - .5) * (W - .4), (j / ny - .5) * (D - .36), H - .16 + (.16 * math.sin(math.pi * j / ny) * (1 + .5 * math.sin(i * 2.3)) if 0 < j < ny else 0)) for i in range(nx + 1) for j in range(ny + 1)]
    k.add(vs, [[i * (ny + 1) + j, (i + 1) * (ny + 1) + j, (i + 1) * (ny + 1) + j + 1, i * (ny + 1) + j + 1] for i in range(nx) for j in range(ny)], "soil", smooth=80)
    r = k.rng
    for ci, (cx, cy, hh, n) in enumerate(((-1.68, .05, 1.35, 9), (.02, -.08, 1.95, 10), (1.72, .05, 1.25, 9))):
        for i in range(n):            # rosette: upright young leaves inside, wide arching ones outside
            f = i / (n - 1)
            a = 2.39996 * i + ci
            d = V((math.cos(a), math.sin(a) * .82, 0))
            out = (.22 + .85 * f) * (.8 + .25 * hh)
            h = hh * (1.12 - .42 * f) * r.uniform(.92, 1.08)
            b = V((cx, cy, H - .1)) + d * .08
            pts = smoothpath([b, b + d * out * .22 + Z * h * .55, b + d * out * .72 + Z * h * .98, b + d * out * 1.3 + Z * h * (.95 - .45 * f)], 6)
            w = .33 + .12 * f
            k.blade(pts, [.06, w * .55, w * .96, w, w * .66, 0], side=d.cross(Z), cup=.26, thick=.05, across=2, under=f > .55, tag="leaf")
    export(k, "planter_box", 1500, colliders=[dd.collider_box((0, 0, .9), (W, D, 1.82), surface="wood")], extra={"double_sided": False})
    look("planter_box", [(25, 16), (-50, 28), (160, 40)])


ALL = dict(hero_balloon=hero_balloon, hero_balloon_string=hero_balloon_string, street_bench=street_bench, crate_wood=crate_wood, planter_box=planter_box)
for a in ((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else 0) or ALL):
    dd.reset()
    ALL[a]()
