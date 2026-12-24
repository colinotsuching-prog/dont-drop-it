"""Street kit for the court district: mural walls, fence, hoop, lamps, poles, stall, parkour pieces, canopy.
tools/rebuild/blender.sh art/rebuild/src/build_district_props.py -- [names...] [--fast]
Origin = ground centre-front, front faces +Y (stairs and ramp climb towards -Y)."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_district_kit import coll, export, clear, load, balloon2d, Kit, T, R, V, TAU  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
UP = R("X", 90) @ R("Y", 180)          # drawing plane -> upright, depth towards +Y


def emblem(k, m, r, disc="plastic_white", ring="metal_navy", body="metal_red"):
    """Round balloon badge on a drawing-plane matrix."""
    n = 20
    if ring:
        k.prism(ring, [(r * 1.18 * math.cos(TAU * i / n), r * 1.18 * math.sin(TAU * i / n)) for i in range(n)], .1, m)
    if disc:
        k.prism(disc, [(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n)) for i in range(n)], .16, m)
    k.prism(body, [(x, y + r * .14) for x, y in balloon2d(r * .54, 18)], .24, m, bev=.05)
    k.prism(body, [(-r * .17, -r * .74), (r * .17, -r * .74), (r * .05, -r * .48), (-r * .05, -r * .48)], .22, m)
    k.prism("plastic_white" if disc else "paint_line", [(-r * .24 + r * .07 * math.cos(TAU * i / 8), r * .34 + r * .15 * math.sin(TAU * i / 8)) for i in range(8)], .27, m)


def wall_mural(n):
    def go():
        k = Kit(100 + n)
        D = 1.7
        z0, z1, x = .85, 8.15, 7.35
        k.quad(f"mural_{n}", [(x, -.18, z0), (-x, -.18, z0), (-x, -.18, z1), (x, -.18, z1)], [(0, 0), (1, 0), (1, 1), (0, 1)])
        k.add([(x, 0, z0), (-x, 0, z0), (-x, 0, z1), (x, 0, z1), (x, -.18, z0), (-x, -.18, z0), (-x, -.18, z1), (x, -.18, z1)],
              [(2, 3, 7, 6), (0, 3, 7, 4), (1, 2, 6, 5), (0, 1, 5, 4)], "concrete")
        # solid back with buttresses, end piers, footing in rough blocks
        k.quad("concrete", [(-8, -D, 0), (8, -D, 0), (8, -D, 8.3), (-8, -D, 8.3)])
        for s in (-1, 1):
            k.box("concrete", (.68, D + .12, 8.3), (s * 7.66, -D / 2 + .06, 4.15), skip="zZ", off=(0, 0))
            k.box("concrete", (.9, 1.1, 6.6), (s * 4, -D - .4, 3.3), taper=(1, .3), skip="zY", off=(0, 0))
        xs = [-8, -4.2, .3, 4.4, 8]
        for a, b in zip(xs, xs[1:]):
            k.box("concrete", (b - a - .06, .62, .95 + k.rnd.uniform(-.1, .12)), ((a + b) / 2, .06, .44), bev=.09, skip="z", off=(a, 0))
        xs = [-8, -5.1, -1.6, 1.9, 4.7, 8]
        for i, (a, b) in enumerate(zip(xs, xs[1:])):
            k.box("concrete", (b - a - .07, D + .7 + k.rnd.uniform(-.08, .08), .78), ((a + b) / 2, -D / 2, 8.61 + k.rnd.uniform(-.04, 0)), (0, 0, k.rnd.uniform(-.7, .7)), bev=.13, off=(a, 0))
        # iron tie plates where the wall was repaired
        for px, pz in ((-7.66, 6.4), (7.66, 2.2)):
            k.lathe("metal_navy", [(.38, 0), (.34, .12), (.1, .16), (0, .2)], 8, T(px, .12, pz) @ R("X", -90), (0, 0))
        return k, f"wall_mural_{n}", 600, [coll((0, -D / 2, 4.5), (16, D, 9))], {"repeat": 16}
    return go


def fence_mesh(k, w, z0, z1, x=0, y=0):
    p = [(x + w / 2, y, z0), (x - w / 2, y, z0), (x - w / 2, y, z1), (x + w / 2, y, z1)]
    k.quad("chainlink", p)
    k.quad("chainlink", [(a, b - .02, c) for a, b, c in p][::-1])


def fence_post(k, x, h, r=.2):
    k.lathe("metal_teal", [(r, .1), (r, h)], 8, T(x, 0, 0), (0, 0))
    k.lathe("metal_yellow", [(r * 1.45, h - .06), (r * 1.45, h + .16), (r * .7, h + .36), (0, h + .38)], 8, T(x, 0, 0), (1, 0))
    k.box("concrete", (1.0, 1.0, .34), (x, 0, .15), skip="z", taper=(.86, .86))


def court_fence():
    k = Kit(5)
    for s in (-1, 1):
        fence_post(k, s * 5.7, 10.9)
        for z in (2.2, 6.0, 9.6):
            k.box("metal_navy", (.52, .52, .3), (s * 5.7, 0, z))
    for z, r in ((10.45, .15), (6.0, .11), (.75, .15)):
        k.cyl("metal_teal", (-5.7, 0, z), (5.7, 0, z), r, 6, caps=(0, 0))
    k.box("metal_teal", (11.3, .3, .5), (0, 0, .75), skip="xX")
    fence_mesh(k, 11.2, .8, 10.4)
    # faded pennant tied to the middle rail
    k.prism("fabric_navy", [(-1.25, 0), (1.25, 0), (1.2, -3.1), (0, -2.55), (-1.2, -3.1)], .06, T(2.4, .1, 9.4) @ UP, back=True)
    emblem(k, T(2.4, .12, 8.1) @ UP, .74, None, None)
    for s in (-1, 1):
        k.box("metal_steel", (.12, .34, .3), (2.4 + s * 1.1, .02, 9.45))
    return k, "court_fence", 500, [coll((0, 0, 5.5), (12, .5, 11))], {"repeat": 12, "cutout_parts": ["chainlink"]}


def court_fence_gate():
    k = Kit(6)
    for s in (-1, 1):
        fence_post(k, s * 5.7, 10.9)
        k.cyl("metal_teal", (s * 3.1, 0, .1), (s * 3.1, 0, 10.4), .17, 6, caps=(0, 0))
        fence_mesh(k, 2.6, .8, 10.4, s * 4.4)
        k.box("metal_teal", (2.6, .3, .5), (s * 4.4, 0, .75), skip="xX")
        # leaf swung open towards the viewer
        k.push(T(s * 2.95, .1, 0) @ R("Z", 78 if s > 0 else 104))
        k.push(R("Z", 0))
        d = 1
        for x in (.12, 2.7):
            k.cyl("metal_yellow", (d * x, 0, .5), (d * x, 0, 7.6), .13, 6)
        for z in (.55, 4.0, 7.55):
            k.cyl("metal_yellow", (d * .1, 0, z), (d * 2.72, 0, z), .12, 5, caps=(0, 0))
        fence_mesh(k, 2.6, .55, 7.5, d * 1.41)
        k.pop()
        k.pop()
    k.cyl("metal_teal", (-5.7, 0, 10.45), (5.7, 0, 10.45), .16, 6, caps=(0, 0))
    k.cyl("metal_teal", (-3.1, 0, 8.0), (3.1, 0, 8.0), .15, 6, caps=(0, 0))
    k.prism("metal_navy", [(-2.6, -.1), (2.6, -.1), (2.6, 1.7), (1.6, 1.95), (-1.6, 1.95), (-2.6, 1.7)], .2, T(0, .02, 8.3) @ UP, back=True)
    k.prism("hazard", [(-2.35, .1), (2.35, .1), (2.35, .5), (-2.35, .5)], .28, T(0, .02, 8.3) @ UP)
    k.prism("metal_red", balloon2d(.55, 14), .34, T(0, .02, 9.55) @ UP)
    return k, "court_fence_gate", 500, [coll((s * 4.4, 0, 5.5), (3.0, .5, 11)) for s in (-1, 1)], {"clear_width": 5.7, "clear_height": 7.8, "cutout_parts": ["chainlink"]}


def hoop():
    """Worn hoop on a padded blue base. Post stands at the back, the rim hangs over +Y."""
    k = Kit(8)
    k.box("metal_navy", (4.4, 5.0, .5), (0, -2.6, .25), bev=.1, skip="z")
    for s in (-1, 1):
        k.lathe("rubber_black", [(.42, -.2), (.5, -.12), (.5, .12), (.42, .2)], 10, T(s * 2.2, -.7, .48) @ R("Y", 90))
    # padded wedge: thick blue mats with seams, wrapped by tape
    out = [(-4.9, .5), (-.5, .5), (-1.0, 2.6), (-2.1, 6.2), (-3.7, 6.2), (-4.9, 2.6)]
    m = dd.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    k.prism("metal_blue", out, 3.1, T(-1.55, 0, 0) @ m, back=True, bev=.18)
    k.box("metal_blue", (2.7, .4, 1.9), (0, -.62, 1.55), (13, 0, 0), bev=.14)
    k.box("metal_blue", (2.7, .4, 3.3), (0, -1.52, 4.3), (17, 0, 0), bev=.14)
    emblem(k, T(0, -1.32, 4.45) @ R("X", 17) @ UP, .82, ring="metal_yellow")
    k.box("hazard", (3.3, .34, .5), (0, -.36, .72), skip="y")
    # gooseneck
    k.tube("metal_steel", [(0, -2.9, 6.0), (0, -2.8, 8.6), (0, -2.1, 10.2), (0, -.7, 11.2), (0, .5, 11.4)], .42, 8)
    k.tube("metal_steel", [(0, -2.8, 7.8), (0, -.6, 9.6), (0, .45, 9.9)], .2, 6)
    k.box("metal_navy", (1.5, 1.1, .8), (0, -2.86, 6.2), bev=.12)
    # backboard: white panel in a red frame, battered
    y = .7
    bb = [(-3.5, 0), (3.5, 0), (3.5, 3.2), (2.6, 4.7), (-2.6, 4.7), (-3.5, 3.2)]
    k.prism("plastic_white", bb, .28, T(.0, y, 9.0) @ UP, back=True)
    for a, b in zip(bb, bb[1:] + bb[:1]):
        A, B = V((-a[0], y + .16, 9 + a[1])), V((-b[0], y + .16, 9 + b[1]))
        d = B - A
        k.box("metal_red", (d.length + .3, .5, .36), (A + B) / 2, (0, -math.degrees(math.atan2(d.z, d.x)), 0), bev=.07)
    e = T(0, y + .22, 11.25) @ UP
    k.prism("metal_red", [(p[0], p[1] + .28) for p in balloon2d(1.08, 22)], .16, e, bev=.05)
    k.prism("metal_red", [(-.34, -1.42), (.34, -1.42), (.1, -1.0), (-.1, -1.0)], .14, e)
    k.prism("plastic_white", [(-.46 + .13 * math.cos(TAU * i / 8), .62 + .28 * math.sin(TAU * i / 8)) for i in range(8)], .2, e)
    k.box("metal_navy", (2.7, .12, .2), (0, y + .32, 11.0 - 1.55 + .0))
    # rim and net
    rc, rz, rr = y + 1.85, 9.55, 1.22
    pts = [(rr * math.cos(TAU * i / 16), rc + rr * math.sin(TAU * i / 16), rz) for i in range(17)]
    k.tube("metal_red", pts, .13, 6, False)
    k.box("metal_red", (.9, .75, .5), (0, y + .5, rz - .08), bev=.08)
    n = 10
    for i in range(n):
        a0 = TAU * i / n
        for s in (-1, 1):
            q = [(r * math.cos(a0 + s * t), rc + r * math.sin(a0 + s * t), rz - d) for r, t, d in ((1.2, 0, 0), (.95, .32, .75), (.72, .64, 1.5), (.68, .8, 2.0))]
            k.tube("plastic_white", q, .045, 3, False)
    # a balloon somebody tied on, plus tape
    k.balloon("metal_yellow", (2.3, -1.4, 7.6), .85, (1.5, -.9, 3.0))
    return k, "hoop", 2500, [coll((0, -2.6, 3.2), (3.4, 4.8, 6.4)), coll((0, y + .1, 11.3), (7.2, .6, 4.8))], {"rim": dd.b2r((0, rc, rz)), "rim_radius": rr}


def lamp_head(k, c, r=.8):
    k.lathe("metal_navy", [(r * 1.05, 0), (r * .95, .25), (r * .42, .8), (r * .3, 1.15), (0, 1.2)], 12, T(*c), (0, 0))
    k.lathe("metal_navy", [(r * .9, .22), (r * 1.05, 0)][::-1], 12, T(*c), (0, 0))
    k.lathe("bulb_warm", [(0, -.42), (r * .42, -.3), (r * .58, .05), (r * .5, .3)], 10, T(*c), (0, 0))


def street_lamp():
    k = Kit(9)
    k.lathe("concrete", [(1.05, 0), (1.0, .5), (.72, .72)], 8, None, (0, 1))
    k.lathe("metal_teal", [(.55, .7), (.5, 1.7), (.32, 2.0), (.27, 7.0), (.2, 13.4)], 10, None, (0, 0))
    for z in (2.0, 7.0, 12.4):
        k.lathe("metal_yellow", [(.4, z - .16), (.43, z), (.4, z + .16)], 10, None, (1, 1))
    k.tube("metal_teal", [(0, 0, 13.0), (0, .3, 14.2), (0, 1.3, 14.9), (0, 2.6, 14.9), (0, 3.2, 14.4)], .17, 7)
    k.tube("metal_teal", [(0, .1, 12.4), (0, .9, 13.2), (0, 1.2, 14.6)], .09, 5)
    lamp_head(k, (0, 3.2, 13.35), 1.0)
    # second, lower globe on the back for silhouette
    k.tube("metal_teal", [(0, 0, 9.4), (0, -.9, 9.9), (0, -1.5, 9.5)], .13, 6)
    lamp_head(k, (0, -1.5, 8.75), .7)
    k.box("metal_navy", (.62, .5, 1.0), (0, .4, 4.2), bev=.07)
    emblem(k, T(0, .62, 4.25) @ UP, .22, "plastic_white", None)
    # bill posters wrapped on the pole
    k.lathe("stucco_yellow", [(.325, 5.0), (.315, 6.3)], 10, None, (0, 0))
    k.lathe("fabric_red", [(.335, 5.3), (.325, 5.9)], 10, None, (0, 0))
    return k, "street_lamp", 2000, [coll((0, 0, 7), (1.2, 1.2, 14))], {"lights": [{"pos": dd.b2r((0, 3.2, 12.7)), "color": "#FFB964", "range": 26, "brightness": 2.2}, {"pos": dd.b2r((0, -1.5, 8.2)), "color": "#FFB964", "range": 14, "brightness": 1.2}], "festoon_hook": dd.b2r((0, 0, 14))}


ATT = [(-2.5, 21.3), (0, 21.3), (2.5, 21.3)]       # y, z of the insulators; wires run along X


def power_pole():
    k = Kit(10)
    k.lathe("wood_dark", [(.62, 0), (.5, 8), (.42, 24)], 9, R("Y", 1.2), (0, 1))
    k.lathe("concrete", [(1.2, 0), (1.1, .5), (.7, .75)], 8, None, (0, 1))
    for z, L in ((20.6, 6.4), (18.0, 4.6)):
        k.box("wood_dark", (.5, L, .55), (.45, 0, z), (k.rnd.uniform(-2, 2), 0, 0), bev=.07)
        for s in (-1, 1):
            k.tube("metal_steel", [(.45, s * L * .33, z - .2), (.45, s * .3, z - 1.7)], .09, 4)
    for y, z in ATT:
        k.lathe("terracotta", [(.16, -.55), (.3, -.4), (.18, -.25), (.3, -.1), (.12, .1), (0, .12)], 8, T(.45, y, z), (0, 0))
    # transformer can
    k.lathe("metal_steel", [(.9, 0), (.95, .15), (.95, 2.5), (.8, 2.75), (0, 2.85)], 12, T(1.55, 0, 14.0), (1, 0))
    for a in range(0, 360, 45):
        k.push(T(1.55, 0, 15.2) @ R("Z", a))
        k.box("metal_steel", (.1, .3, 1.7), (.98, 0, 0), skip="xzZ")
        k.pop()
    for s in (-1, 1):
        k.lathe("terracotta", [(.16, 0), (.26, .15), (.14, .3), (.24, .45), (0, .6)], 7, T(1.55, s * .4, 16.75), (0, 0))
        k.tube("rubber_black", [(1.55, s * .4, 17.3), (1.2, s * 1.0, 18.8), (.45, s * 2.4, 21.2)], .06, 4, False)
    k.box("metal_navy", (.6, 1.5, .4), (.9, 0, 14.6))
    k.box("metal_navy", (.6, 1.5, .4), (.9, 0, 16.2))
    # meter box, conduit, climbing pegs, posters
    k.box("metal_steel", (.7, 1.1, 1.6), (.7, 0, 5.4), bev=.08)
    k.box("hazard", (.1, .8, .5), (1.08, 0, 5.2))
    k.tube("metal_steel", [(.55, .1, 6.2), (.5, .1, 13.8)], .1, 5)
    for i in range(8):
        k.cyl("metal_steel", (-.2, (-1) ** i * .3, 7 + i * 1.3), (-.2, (-1) ** i * 1.0, 7.05 + i * 1.3), .07, 4)
    k.lathe("plastic_white", [(.60, 2.6), (.585, 4.0)], 9, R("Y", 1.2), (0, 0))
    k.lathe("fabric_red", [(.61, 3.0), (.60, 3.5)], 9, R("Y", 1.2), (0, 0))
    return k, "power_pole", 2000, [coll((0, 0, 12), (1.4, 1.4, 24))], {"wires": "wires run along the asset X axis", "attach": [dd.b2r((.45, y, z)) for y, z in ATT]}


def power_cables():
    """Three wires plus a messy bundle between two poles 32 studs apart along X. Origin on the ground, mid span."""
    k = Kit(12)
    for (y, z), sag in zip(ATT, (2.6, 3.4, 2.9)):
        k.tube("rubber_black", [(-16 + 32 * i / 12 + .45, y, z - 4 * sag * (i / 12) * (1 - i / 12)) for i in range(13)], .085, 4, False)
    for j, sag in ((0, 4.2), (1, 5.0)):
        k.tube("rubber_black", [(-16 + 32 * i / 12 + .45, .3 * j + .15 * math.sin(i * 1.7 + j), 18 - 4 * sag * (i / 12) * (1 - i / 12)) for i in range(13)], .12, 4, False)
    # trainers over the wire: classic street story bit
    x = 5.2
    zz = 18 - 4 * 5.0 * ((x + 15.55) / 32) * (1 - (x + 15.55) / 32)
    for s in (-1, 1):
        k.tube("plastic_white", [(x, .3, zz), (x + s * .3, .3 + s * .1, zz - 1.4)], .04, 3, False)
        k.box("metal_red", (.95, .4, .36), (x + s * .3 + .15, .3 + s * .1, zz - 1.65), (0, 22 * s, 20), bev=.1)
        k.box("plastic_white", (1.0, .44, .14), (x + s * .3 + .13, .3 + s * .1, zz - 1.86), (0, 22 * s, 20))
    return k, "power_cables", 2000, [], {"span": 32, "ends": [dd.b2r((-15.55, 0, 21.3)), dd.b2r((16.45, 0, 21.3))]}


def festoon_lights():
    """String of warm bulbs and small pennants, 24 studs between hooks at height 14."""
    k = Kit(13)
    f = lambda t: V((-12 + 24 * t, .12 * math.sin(t * 9), 14 - 4 * 2.3 * t * (1 - t)))
    n = 16
    k.tube("rubber_black", [f(i / n) for i in range(n + 1)], .075, 4, False)
    for i in range(1, 12):
        p = f(i / 12)
        k.lathe("rubber_black", [(.13, -.38), (.13, 0)], 6, T(*p), (0, 1))
        k.ball("bulb_warm", p - V((0, 0, .66)), .34, 8, 5)
    mats = ("metal_red", "metal_yellow", "metal_teal", "metal_blue")
    for i in range(12):
        a, b = f((i + .22) / 12), f((i + .78) / 12)
        m = (a + b) / 2 - V((0, .12 * (-1) ** i, 1.15))
        k.quad(mats[i % 4], [a, b, m], two=True)
    return k, "festoon_lights", 2000, [], {"span": 24, "ends": [dd.b2r(f(0)), dd.b2r(f(1))], "lights": [{"pos": dd.b2r(f(t) - V((0, 0, 1))), "color": "#FFB964", "range": 12, "brightness": 1} for t in (.25, .75)]}


def market_stall():
    """Balloon stall: wooden counter 3.3 high, striped awning, helium bottle, balloons for sale."""
    k = Kit(14)
    W, D = 10, 6
    for x in (-4.6, 4.6):
        for y, h in ((-.5, 8.6), (-5.6, 9.8)):
            k.box("wood_dark", (.45, .45, h), (x, y, h / 2), (0, k.rnd.uniform(-1, 1), 0), skip="z")
    # counter: planked front, thick top at 3.3
    for i in range(6):
        k.box("wood_warm", (1.62, .3, 2.9), (-4.15 + i * 1.66, -.35 + k.rnd.uniform(-.03, .03), 1.47), (0, 0, k.rnd.uniform(-.8, .8)), skip="zZ")
    k.box("wood_dark", (10.4, 2.2, .36), (0, -1.05, 3.12), bev=.09)
    for s in (-1, 1):
        k.box("wood_warm", (.3, 1.8, 2.9), (s * 4.9, -1.2, 1.47), skip="zZ")
    k.box("metal_teal", (9.9, .16, .5), (0, -.14, .4), skip="y")
    emblem(k, T(0, -.2, 1.7) @ UP, .9, ring="metal_yellow")
    # awning with a lean and hanging lip
    k.stripes(11.6, 7.4, T(0, -6.2, 10.5) @ R("X", -13), n=10, lip=1.0)
    k.box("wood_dark", (10.6, .35, .4), (0, -.5, 8.55))
    k.box("wood_dark", (10.6, .35, .4), (0, -5.6, 9.65))
    # back wall shelves with folded balloons in jars
    k.box("stucco_teal", (9.4, .3, 6.4), (0, -5.55, 3.2), skip="zy", off=(0, 0))
    for z in (3.7, 5.6):
        k.box("wood_warm", (8.6, 1.2, .24), (0, -4.9, z))
        for i, m in enumerate(("metal_red", "metal_yellow", "metal_blue", "plastic_white")):
            x = -3.2 + i * 2.0 + (.4 if z > 5 else 0)
            k.lathe(m, [(.45, 0), (.48, .85), (.32, 1.0), (.32, 1.2)], 6, T(x, -4.8, z + .12), (0, 1))
    # helium bottle on the counter end, cash tin, open crate of balloons
    k.lathe("metal_yellow", [(.66, 0), (.66, 3.0), (.45, 3.5), (.2, 3.7), (.2, 4.0)], 9, T(5.55, -2.6, 0), (0, 0))
    k.lathe("metal_navy", [(.68, 1.6), (.68, 2.2)], 10, T(5.55, -2.6, 0), (0, 0))
    k.lathe("metal_red", [(.32, 3.85), (.36, 3.95), (.32, 4.08)], 8, T(5.55, -2.6, 0), (1, 1))
    k.box("metal_red", (1.5, 1.0, .7), (-3.6, -1.1, 3.65), (0, 0, 12), bev=.08)
    k.box("wood_crate", (2.2, 1.5, .8), (2.7, -1.1, 3.7), (0, 0, -6), skip="z")
    for i, m in enumerate(("metal_red", "metal_teal", "metal_yellow", "metal_blue", "metal_red")):
        k.ball(m, (1.95 + (i % 3) * .72, -1.35 + (i // 3) * .5, 4.2), .42, 6, 4)
    # balloon bunch tied to the front corner
    tie = (-4.8, -.3, 4.2)
    for m, c, r in (("metal_red", (-5.4, .5, 10.0), 1.15), ("metal_yellow", (-6.9, .1, 8.7), .95), ("metal_teal", (-6.1, 1.5, 8.1), .9), ("metal_blue", (-7.3, .9, 10.7), .95)):
        k.balloon(m, c, r, tie, 9, 5)
    k.box("wood_crate", (2.0, 1.8, 1.7), (-6.3, -1.8, .85), (0, 0, 14), bev=.07, skip="z")
    for i in range(5):
        k.ball("bulb_warm", (-4 + i * 2, -.2, 8.0 - .35 * math.sin(math.pi * i / 4)), .24, 6, 4)
    return k, "market_stall", 2000, [coll((0, -1.05, 1.65), (10.4, 2.2, 3.3)), coll((0, -5.4, 3.3), (9.6, 1.4, 6.6)), coll((5.55, -2.6, 2), (1.3, 1.3, 4)), coll((-6.3, -1.8, .85), (2.2, 2.0, 1.7))], \
        {"counter": 3.3, "lights": [{"pos": dd.b2r((0, -2.4, 7.4)), "color": "#FFB964", "range": 14, "brightness": 1.4}]}


def stairs_wide():
    """12 wide, rise 6 over 8 studs (8 steps of .75). Climbs towards -Y."""
    k = Kit(15)
    n, tr, ri = 8, 1.0, .75
    for i in range(n):
        z = (i + 1) * ri
        k.box("concrete", (10.6, tr + .12, .3), (0, -(i + .5) * tr + .06, z - .15), bev=.06, skip="y", off=(0, i * 1.7))
        k.quad("concrete", [(5.3, -i * tr, z - ri), (-5.3, -i * tr, z - ri), (-5.3, -i * tr, z - .25), (5.3, -i * tr, z - .25)])
        c = ("court_teal", "court_yellow", "court_red", "court_blue")[i % 4]
        k.quad(c, [(5.2, -i * tr + .13, z - .25), (-5.2, -i * tr + .13, z - .25), (-5.2, -i * tr + .13, z - .05), (5.2, -i * tr + .13, z - .05)])     # painted nosings
        k.quad(c, [(5.2, -i * tr + .012, z - ri + .02), (-5.2, -i * tr + .012, z - ri + .02), (-5.2, -i * tr + .012, z - .3), (5.2, -i * tr + .012, z - .3)])
    m = dd.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for s in (-1, 1):
        k.prism("brick_painted", [(.55, 0), (.55, 1.25), (-8.0, 7.65), (-8.0, 0)], .8, T(s * 5.7 - .4, 0, 0) @ m, back=True, off=(0, 0))
        a = math.degrees(math.atan2(6.4, 8.55))
        k.box("concrete", (1.15, 10.7, .4), (s * 5.7, -3.72, 4.62), (-a, 0, 0), bev=.1, off=(0, 0))
        k.box("concrete", (1.5, 1.4, 2.2), (s * 5.7, .55, 1.1), bev=.13, skip="z", off=(0, 0))
        k.ball("metal_red", (s * 5.7, .55, 2.95), .8, 10, 6)
        k.lathe("metal_navy", [(.4, 2.15), (.3, 2.4)], 8, T(s * 5.7, .55, 0), (0, 0))
    k.rail("metal_teal", [(0, -.2, .75), (0, -7.6, 6.0)], 2.6, 3.4, bars=False)
    return k, "stairs_wide", 2000, [coll((0, -(i + .5), (i + 1) * .375), (10.6, 1.0, (i + 1) * .75)) for i in range(8)] + [coll((s * 5.7, .55, 1.6), (1.5, 1.4, 3.2)) for s in (-1, 1)] + [coll((s * 5.7, -4, 3.6), (1.1, 8, 7.2)) for s in (-1, 1)], \
        {"rise": 6, "run": 8, "note": "centre handrail has no collider; step colliders are .75 high"}


def roof_ramp():
    """Plank ramp on a scaffold frame: 8 wide, rise 6 over 12, climbs towards -Y."""
    k = Kit(16)
    a = math.degrees(math.atan2(6, 12))
    L = math.hypot(6, 12)
    k.push(T(0, 0, 0) @ R("X", -a))
    for i in range(6):
        k.box("wood_warm", (1.28, L - k.rnd.uniform(0, .5), .26), (-3.3 + i * 1.32, -L / 2, -.13), (0, 0, k.rnd.uniform(-.5, .5)))
    for i in range(1, 9):
        k.box("wood_dark", (7.4, .26, .14), (0, -i * L / 9, .06))
    k.box("metal_yellow", (8.1, .3, .4), (0, -L + .1, -.12), bev=.06)
    for s in (-1, 1):
        k.box("metal_navy", (.3, L, .45), (s * 3.75, -L / 2, -.42))
    k.pop()
    k.box("metal_steel", (8.0, .9, .1), (0, .1, .05), skip="z")
    for s in (-1, 1):
        for y in (-5.4, -11.5):
            z = -y / 2 - .5
            k.cyl("metal_steel", (s * 3.75, y, 0), (s * 3.75, y, z), .17, 7)
            k.box("rubber_black", (.8, .8, .16), (s * 3.75, y, .08), skip="z")
        k.tube("metal_steel", [(s * 3.75, -5.4, 2.0), (s * 3.75, -11.5, .5)], .11, 5)
        k.tube("metal_steel", [(s * 3.75, -5.4, .5), (s * 3.75, -11.5, 4.8)], .11, 5)
    k.tube("metal_steel", [(-3.75, -11.5, .5), (3.75, -11.5, 4.8)], .11, 5)
    k.tube("metal_steel", [(3.75, -11.5, .5), (-3.75, -11.5, 4.8)], .11, 5)
    k.box("hazard", (7.8, .2, .8), (0, -11.75, 5.0), skip="")
    c = (R("X", -a) @ V((0, -L / 2, -.2)))
    return k, "roof_ramp", 2000, [coll(tuple(c), (8, L, .4), a)], {"rise": 6, "run": 12, "slope_deg": round(a, 1)}


def vault_rail():
    """Low padded rail for vaulting. Top at 3.0."""
    k = Kit(17)
    for s in (-1, 1):
        k.box("concrete", (1.5, 2.0, .5), (s * 3.5, 0, .25), bev=.1, skip="z", taper=(.9, .85))
        k.box("metal_navy", (.55, .8, 2.5), (s * 3.5, 0, 1.5), bev=.08, skip="z")
        k.box("metal_yellow", (.8, 1.05, .4), (s * 3.5, 0, 1.0), bev=.08)
        k.lathe("metal_steel", [(.12, 0), (.1, .1), (0, .12)], 6, T(s * 3.5, .52, 1.0) @ R("X", -90), (0, 0))
    # fat pad, taped at the ends
    prof = lambda r: [(r * .8 * math.cos(TAU * (i + .5) / 10), r * math.sin(TAU * (i + .5) / 10)) for i in range(10)]
    m = T(-4.4, 0, 2.5) @ dd.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    k.prism("metal_red", prof(.5), 8.8, m, back=True, bev=.12)
    for x in (.5, 2.6, 5.6, 7.7):
        k.prism("plastic_white" if x in (2.6, 5.6) else "hazard", prof(.53), .6, m @ T(0, 0, x), back=True)
    k.box("metal_teal", (6.6, .22, .3), (0, 0, 1.35), bev=.05)
    emblem(k, T(0, .1, 1.45) @ UP, .42, ring="metal_yellow")
    emblem(k, T(0, -.1, 1.45) @ R("Z", 180) @ UP, .42, ring="metal_yellow")
    return k, "vault_rail", 2000, [coll((0, 0, 1.5), (8.8, 1.0, 3.0))], {"top": 3.0, "tag": "DDTraversal"}


def obstacle_ac_box():
    """Rooftop AC unit to vault or stand on. 5.4 x 3.6, top at 3.2."""
    k = Kit(18)
    for s in (-1, 1):
        k.box("wood_dark", (.5, 3.7, .4), (s * 1.9, 0, .2), skip="z")
    k.box("plastic_white", (5.4, 3.5, 2.55), (0, 0, 1.68), bev=.16)
    k.box("metal_teal", (5.6, 3.7, .3), (0, 0, 3.05), bev=.1)
    for f in (0, 180):
        k.push(R("Z", f) @ T(0, 1.75, 0))
        k.box("metal_navy", (2.6, .12, 2.1), (-1.15, .0, 1.65), bev=.05)
        c = T(-1.15, .02, 1.65) @ R("X", -90)
        k.lathe("metal_steel", [(1.0, 0), (1.0, .24), (.84, .24), (.84, .06)], 16, c, (0, 0))
        k.lathe("rubber_black", [(.86, .05), (0, .07)], 16, c, (0, 0))
        for i in range(5):                              # fan blades
            k.push(c @ R("Z", 72 * i))
            k.box("metal_steel", (.62, .36, .05), (.46, 0, .12), (24, 0, 0), skip="z")
            k.pop()
        k.lathe("metal_yellow", [(.2, .1), (.17, .22), (0, .25)], 8, c, (0, 0))
        for i in range(5):                              # intake louvres
            k.box("metal_steel", (1.7, .22, .2), (1.45, .05, .95 + i * .38), (-28, 0, 0), skip="yxX")
        k.box("hazard", (5.0, .08, .3), (0, .02, .58), skip="yxX")
        k.pop()
    k.tube("metal_steel", [(2.65, .6, 1.0), (3.1, .6, 1.0), (3.15, .6, .3), (3.15, .6, .02)], .15, 6)
    k.tube("rubber_black", [(2.65, -.5, 1.4), (3.2, -.6, 1.2), (3.3, -.7, .1), (3.8, -1.4, .1)], .12, 6)
    k.box("metal_red", (.12, .9, 1.1), (2.72, -.9, 2.0), bev=.04)
    return k, "obstacle_ac_box", 2000, [coll((0, 0, 1.6), (5.5, 3.6, 3.2))], {"top": 3.2, "tag": "DDTraversal"}


def canopy_small():
    """Tin and canvas shelter for the ability bench: 15 wide, 9 deep, bench sits at (0, -4.6)."""
    k = Kit(19)
    for x in (-7, 7):
        for y, h in ((0, 10.6), (-8.4, 11.8)):
            k.box("concrete", (1.2, 1.2, .5), (x, y, .25), skip="z", taper=(.85, .85))
            k.box("metal_teal", (.46, .46, h), (x, y, h / 2), skip="z", bev=.06)
        k.box("metal_teal", (.36, 8.6, .4), (x, -4.2, 10.9), (-8, 0, 0))
        for y, s in ((-.6, 1), (-7.8, -1)):
            k.box("metal_yellow", (.3, .3, 2.6), (x, y - s * .55, 9.5 + (.3 if s < 0 else 0)), (s * 42, 0, 0))
    k.box("wood_dark", (14.6, .4, .55), (0, 0, 10.4))
    k.box("wood_dark", (14.6, .4, .55), (0, -8.4, 11.6))
    k.corrugated(16.2, 10.6, T(0, -9.4, 12.35) @ R("X", -8.2))
    k.stripes(15.2, .1, T(0, 1.0, 10.7), ("stucco_teal", "plastic_white"), 11, 1.5)
    # painted sign board with the balloon, hung from the front beam
    k.prism("metal_navy", [(-2.6, -1.0), (2.6, -1.0), (2.6, 1.0), (1.9, 1.35), (-1.9, 1.35), (-2.6, 1.0)], .24, T(0, 1.25, 11.2) @ UP, back=True)
    emblem(k, T(0, 1.45, 11.35) @ UP, .85, ring="metal_yellow")
    for x in (-1.75, 1.75):
        k.ball("bulb_warm", (x, 1.55, 11.25), .3, 8, 4)
    for i in range(6):
        k.ball("bulb_warm", (-5.6 + i * 2.24, .1, 9.6 - .5 * math.sin(math.pi * i / 5)), .27, 7, 4)
    k.tube("rubber_black", [(-7 + 14 * i / 8, .1, 10.2 - .5 * math.sin(math.pi * i / 8)) for i in range(9)], .05, 3, False)
    return k, "canopy_small", 2000, [coll((x, y, 5.3), (.7, .7, 10.6)) for x in (-7, 7) for y in (0, -8.4)] + [coll((0, -4.2, 11.6), (15.4, 9.8, .6))], \
        {"lights": [{"pos": dd.b2r((0, -2.5, 9.2)), "color": "#FFB964", "range": 16, "brightness": 1.8}]}


ALL = {**{f"wall_mural_{i}": wall_mural(i) for i in (1, 2, 3, 4)}, **{f.__name__: f for f in (court_fence, court_fence_gate, hoop, street_lamp, power_pole, power_cables, festoon_lights,
       market_stall, stairs_wide, roof_ramp, vault_rail, obstacle_ac_box, canopy_small)}}
VIEW = {"power_cables": (0, 40, 14), "festoon_lights": (4, 26, 11), "stairs_wide": (11, 15, 9), "roof_ramp": (15, 12, 9)}

if __name__ == "__main__":
    dd.reset()
    S = 16 if "--fast" in ARGS else 40
    for name in [a for a in ARGS if a in ALL] or list(ALL):
        k, nm, budget, cols, extra = ALL[name]()
        export(k, nm, budget, cols, {"emissive_parts": ["bulb_warm"], **extra} if "bulb_warm" in k.mats else extra, ("district", "street"))
        clear()
        dd_look.render(load(nm), nm, cam_from=VIEW.get(nm), res=900, ground="paver_stone", samples=S)
