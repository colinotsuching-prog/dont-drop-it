"""Supermarket assets. tools/rebuild/blender.sh art/rebuild/src/build_market.py [-- name name ...]
Room pieces are modelled in room space (Blender: +Y = produce wall, -X = shop window with the door, floor top z = 0).
Stands are modelled round their own collision box; see tools/rebuild/check_room_market.py."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_market_kit import *  # noqa: E402,F403
from build_market_kit import AW, FR, GD, SG, MKit, REAR, FRONT, LEFT, RIGHT, LX, RX, FY, RY, CZ, R, S, T, V, cell, dd, export, skin, smoothpath, tag, wallframe  # noqa: E402

A = {}


def asset(seed=1):
    def deco(fn):
        def go():
            k = MKit(seed)
            fn(k)
            return export(k, fn.__name__)
        A[fn.__name__] = go
        return fn
    return deco


GREEN, HONEY, DARK, CREAM = "wood_paint_green", "wood_warm", "wood_dark", "wood_paint_cream"
UP = R("X", 90)
WIN_L = (-34.75, -20.85, 6.95, 20.85)               # window centres on the door wall, along +Y
DOOR = -6.95
WIN_F = (-36.4, -21.85, -7.3, 7.3, 21.85)           # along local x of the front wall, i.e. -X
HW, SILL, SPRING, RISE = 5.45, 3.3, 14.2, 3.3
LINTEL = 9.4


# =================================================================== shell
@asset(3)
def mkt_floor_main(k):
    k.flat("mkt_floor", (87.9, 83.9, .35), (0, 0, -.175), skip="xXyYz")
    for x0, x1, y0, y1, g in ((LX, RX, 40.75, 41.7, 0), (LX, RX, -41.7, -40.75, 0), (LX, LX + .95, -40.7, 40.7, 1), (RX - .95, RX, -40.7, 40.7, 1)):
        n = 7
        for i in range(n):
            a, b = i / n, (i + 1) / n
            s = (x1 - x0) * (b - a) - .03 if g == 0 else x1 - x0, (y1 - y0) * (b - a) - .03 if g else y1 - y0
            c = (x0 + (x1 - x0) * (a + b) / 2 if g == 0 else (x0 + x1) / 2, y0 + (y1 - y0) * (a + b) / 2 if g else (y0 + y1) / 2)
            k.box((s[0], s[1], .10), (*c, -.005), GREEN, bevel=.03, grain=g)
    k.box((4.6, 8.6, .16), (-40.0, DOOR, 0), "mkt_wicker", bevel=.06)                       # coir door mat


def arch(hw=HW, spring=SPRING, rise=RISE, n=10):
    return [(hw * math.cos(math.pi * (1 - i / n)), spring + rise * math.sin(math.pi * (1 - i / n)) ** .86) for i in range(n + 1)]


def wall(k, x0, x1, tile_h, H=22.0):
    """Solid stretch: glazed tiles below, plaster above."""
    k.add([(x0, 0, 0), (x1, 0, 0), (x1, tile_h, 0), (x0, tile_h, 0)], [(0, 1, 2, 3)], "mkt_tile", uvo=(0, 0), smooth=20)
    k.add([(x0, tile_h, 0), (x1, tile_h, 0), (x1, H, 0), (x0, H, 0)], [(0, 1, 2, 3)], "mkt_plaster", uvo=(0, 0), smooth=20)


def opening(k, x0, x1, b, hw, sill, spring, rise, tile_h=None, D=.95, H=22.0, reveal="mkt_plaster", face=None):
    """Wall bay x0..x1 with an arched hole at b."""
    ar = arch(hw, spring, rise)
    f = lambda pts, m: k.add([(p[0], p[1], 0) for p in pts], [tuple(range(len(pts)))], m, uvo=(0, 0), smooth=20)
    th = sill if tile_h is None else tile_h
    low, up = face or "mkt_tile", face or "mkt_plaster"
    if sill > 0:
        f([(x0, 0), (x1, 0), (x1, min(sill, th)), (x0, min(sill, th))], low)
    for a, c in ((x0, b - hw), (b + hw, x1)):
        if th > sill:
            f([(a, sill), (c, sill), (c, th), (a, th)], low)
        f([(a, th), (c, th), (c, spring), (a, spring)], up)
    n = len(ar) - 1
    for i in range(n):
        p, q = ar[i], ar[i + 1]
        xa, xb = x0 if i == 0 else b + p[0], x1 if i == n - 1 else b + q[0]
        f([(b + p[0], p[1]), (b + q[0], q[1]), (xb, H), (xa, H)], up)
    f([(x0, spring), (b - hw, spring), (x0, H)], up)
    f([(b + hw, spring), (x1, spring), (x1, H)], up)
    loop = [(b - hw, sill)] + [(b + p[0], p[1]) for p in ar] + [(b + hw, sill)] + ([(b - hw, sill)] if sill > 0 else [])
    vs = [(x, y, z) for x, y in loop for z in (0, -D)]
    fs = []
    c = V((b, (sill + spring) / 2 + 1, -D / 2))
    for i in range(len(loop) - 1):
        q = (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)
        p = [V(vs[j]) for j in q]
        fs.append(q if (p[1] - p[0]).cross(p[2] - p[0]).dot(c - p[0]) > 0 else q[::-1])
    k.add(vs, fs, reveal, smooth=50)


def boards(k, x0, x1, y, h, d, mat, z=0, n=None, bevel=.05, sag=.02):
    n = n or max(1, round((x1 - x0) / 9))
    w = (x1 - x0) / n
    for i in range(n):
        k.box((w - .02, h, d), (x0 + w * (i + .5), y + k.rng.uniform(-sag, sag), z), mat, bevel=bevel, grain=0, rot=(0, 0, k.rng.uniform(-.18, .18)))


def skirting(k, x0, x1):
    boards(k, x0, x1, .45, .9, .24, DARK, .02, sag=0)


def cap(k, x0, x1, y):
    """Yellow rail over the tiles."""
    boards(k, x0, x1, y, .5, .40, "metal_yellow", .05, bevel=.09)


def posts(k, xs, top=CZ):
    for x in xs:
        k.box((1.3, top, .44), (x + k.rng.uniform(-.06, .06), top / 2, .10), GREEN, bevel=.10, grain=1, jitter=.03)
        k.box((1.8, 1.0, .58), (x, .5, .10), DARK, bevel=.09, grain=0)
        k.box((1.8, .6, .62), (x, top - 2.4, .12), GREEN, bevel=.1, grain=0)


def crown(k, half):
    boards(k, -half, half, CZ - .4, .9, .6, GREEN, .1, bevel=.09)


OX = -33.2                                            # bakery oven on the produce wall


@asset(5)
def mkt_wall_rear(k):
    k.push(REAR)
    wall(k, -43.9, OX - 4.6, LINTEL)
    wall(k, OX + 4.6, 43.9, LINTEL)
    k.push(T(0, 0, .12))                             # chimney breast in white brick
    opening(k, OX - 4.6, OX + 4.6, OX, 3.0, 3.7, 6.4, 1.7, D=2.4, reveal="brick_painted", face="brick_painted")
    for s in (-1, 1):
        k.flat("brick_painted", (.05, 22, .5), (OX + s * 4.58, 11, -.2), skip=("X" if s < 0 else "x") + "yYzZ")
    k.pop()
    skirting(k, -43.6, 43.6)
    cap(k, -43.6, OX - 4.6, LINTEL)
    cap(k, OX + 4.6, 43.6, LINTEL)
    crown(k, 43.6)
    posts(k, (-43.0, -23.9))
    k.push(T(0, 0, .06))
    # oven: brick arch ring, warm mouth, loaves on the stone
    ar = arch(3.35, 6.4, 1.95, 9)
    pts = [(-3.35, 4.0), (-3.35, 5.2)] + ar + [(3.35, 5.2), (3.35, 4.0)]
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        d = V((q[0] - p[0], q[1] - p[1], 0))
        for j in range(2 if d.length > .9 else 1):
            m = 2 if d.length > .9 else 1
            f = (j + .5) / m
            k.box((d.length / m - .06, .95, .42), (OX + p[0] + d.x * f, p[1] + d.y * f, .12), "brick_painted", bevel=.08, rot=(0, 0, math.degrees(math.atan2(d.y, d.x)) + k.rng.uniform(-2, 2)))
    k.box((9.5, .95, .34), (OX, .47, .10), DARK, bevel=.06, grain=0)
    k.box((8.0, .5, .60), (OX, 3.55, .12), "stucco_cream", bevel=.12)
    k.flat("black", (6.4, 5.2, .05), (OX, 5.8, -2.25), skip="xXyYz")
    k.flat("glow_gold", (5.6, .7, .05), (OX, 4.1, -2.15), skip="xXyYz")
    for i in range(5):                               # flames behind the loaves
        x, h = OX - 1.8 + .9 * i, (1.0, 1.7, 2.3, 1.5, 1.1)[i]
        b = .16 if i % 2 else -.14
        k.add([(x - .34, 4.3, -2.05), (x + .34, 4.3, -2.05), (x + .44, 4.3 + h * .35, -2.05), (x + .16, 4.3 + h * .68, -2.05), (x + b, 4.3 + h, -2.05), (x - .20, 4.3 + h * .62, -2.05), (x - .42, 4.3 + h * .3, -2.05)], [tuple(range(7))], "glow_gold", smooth=20)
    for i, x in enumerate((-1.75, 0, 1.75)):
        k.pod("loaf", [(OX + x - .75, 4.0, -.7), (OX + x - .45, 4.02, -.7), (OX + x, 4.04, -.7), (OX + x + .45, 4.02, -.7), (OX + x + .75, 4.0, -.7)], [.25, .48, .54, .48, .25], 9)
    k.pop()
    k.pop()


def stockdoor(k, x):
    """Swing doors to the store room, painted, with round windows."""
    k.push(T(x, 0, 0) @ R("Z", .5))
    dw, dh = 7.6, 10.8
    for s in (-1, 1):
        k.slab(CREAM, min(0, s * dw / 2) + .04, max(0, s * dw / 2) - .04, .1, dh, -.05, .14, .06, grain=1)
        k.box((.85, dh + .5, .46), (s * (dw / 2 + .32), dh / 2, .1), GREEN, bevel=.10, grain=1)
        k.box((3.2, 1.7, .06), (s * dw / 4, 1.1, .17), "metal_brass", bevel=.02)
        k.torus((s * dw / 4, 7.7, .18), .98, .15, "metal_yellow", 16, 6)
        k.cyl((s * dw / 4, 7.7, .10), (s * dw / 4, 7.7, .17), .98, "window_warm", seg=16, bevel=0, caps=(0, 1))
        k.box((.24, 1.8, .2), (s * .5, 4.9, .25), "metal_brass", bevel=.07)
    k.box((dw + 2.4, .95, .58), (0, dh + .55, .14), GREEN, bevel=.12, grain=0)
    k.pop()


@asset(6)
def mkt_wall_right(k):
    k.push(RIGHT)                                    # local x = -room y
    wall(k, -41.9, 41.9, LINTEL)
    skirting(k, -41.7, 41.7)
    cap(k, -41.7, 18.8, LINTEL)
    cap(k, 28.8, 41.7, LINTEL)
    crown(k, 41.7)
    posts(k, (-41.0, -31.5, 17.6, 41.0))
    stockdoor(k, 23.8)
    k.pop()


@asset(7)
def mkt_wall_left(k):
    k.push(LEFT)
    x = -41.9
    for b in sorted(WIN_L + (DOOR,)):
        x1 = b + 6.95
        if b == DOOR:
            opening(k, x, x1, b, 4.7, 0, 11.6, 2.9, tile_h=SILL)
        else:
            opening(k, x, x1, b, HW, SILL, SPRING, RISE)
        x = x1
    wall(k, x, 41.9, LINTEL)
    skirting(k, -41.7, DOOR - 4.9)
    skirting(k, DOOR + 4.9, 41.7)
    crown(k, 41.7)
    cap(k, 28.6, 41.0, LINTEL)
    posts(k, (-41.0, -27.8, -13.9, 0, 13.9, 27.8, 41.0))
    k.pop()


@asset(8)
def mkt_wall_front(k):
    k.push(FRONT)                                    # local x = -room x
    x = -43.9
    for b in WIN_F:
        x1 = b + 7.28
        opening(k, x, x1, b, HW, SILL, SPRING, RISE)
        x = x1
    wall(k, x, 43.9, LINTEL)
    skirting(k, -43.6, 43.6)
    crown(k, 43.6)
    cap(k, 29.8, 42.4, LINTEL)
    posts(k, (-43.0, -29.1, -14.6, 0, 14.6, 29.1, 43.0))
    k.pop()


def window(k, b, z=-.13):
    m = GREEN
    k.push(T(b, 0, z) @ R("Z", k.rng.uniform(-.4, .4)))
    ar = arch(HW - .2, SPRING, RISE - .2)
    for s in (-1, 1):
        k.box((.6, SPRING - SILL + .3, .66), (s * (HW - .22), (SPRING + SILL) / 2, 0), m, bevel=.10, grain=1)
    for p, q in zip(ar, ar[1:]):
        d = V((q[0] - p[0], q[1] - p[1], 0))
        k.box((d.length + .12, .56, .66), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0), m, bevel=.09, grain=0, rot=(0, 0, math.degrees(math.atan2(d.y, d.x))))
    k.box((HW * 2, .6, .74), (0, SILL + .28, 0), m, bevel=.10, grain=0)
    k.box((HW * 2, .56, .62), (0, 12.9, 0), m, bevel=.10, grain=0)
    k.box((HW * 2, .28, .36), (0, 8.2, 0), m, bevel=.07, grain=0)
    for x in (-HW / 3, HW / 3):
        t = SPRING + RISE * math.sqrt(1 - (x / HW) ** 2) - .3
        k.box((.36, t - SILL, .44), (x, (t + SILL) / 2, 0), m, bevel=.08, grain=1)
    k.pop()
    k.box((HW * 2 + 1.6, .5, 1.2), (b, SILL - .16, -.18), HONEY, bevel=.1, grain=0, rot=(0, 0, k.rng.uniform(-.3, .3)))
    loop = [(-HW, SILL)] + arch() + [(HW, SILL)]
    k.add([(b + x, y, z - .01) for x, y in loop], [tuple(range(len(loop)))], "glass_window", smooth=20)


@asset(9)
def mkt_windows_left(k):
    k.push(LEFT)
    for b in WIN_L:
        window(k, b)
    # double door with a fanlight
    z, hw, sp, ri = -.13, 4.7, 11.6, 2.9
    k.push(T(DOOR, 0, z))
    ar = arch(hw - .2, sp, ri - .2)
    for p, q in zip(ar, ar[1:]):
        d = V((q[0] - p[0], q[1] - p[1], 0))
        k.box((d.length + .12, .56, .7), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0), GREEN, bevel=.09, grain=0, rot=(0, 0, math.degrees(math.atan2(d.y, d.x))))
    k.box((hw * 2, .8, .8), (0, 10.7, 0), GREEN, bevel=.10, grain=0)
    k.box((.4, 3.1, .5), (0, 12.6, 0), GREEN, bevel=.08, grain=1)
    for s in (-1, 1):
        k.box((.6, sp + .2, .7), (s * (hw - .24), sp / 2, 0), GREEN, bevel=.10, grain=1)
        k.push(T(s * 2.2, 0, .02))
        for x in (-1.72, 1.72):
            k.box((.72, 10.2, .46), (x, 5.15, 0), HONEY, bevel=.09, grain=1)
        for y, h in ((.95, 1.7), (4.3, .55), (9.95, .65)):
            k.box((2.9, h, .44), (0, y, 0), HONEY, bevel=.09, grain=0)
        k.box((2.5, .9, .06), (0, .85, .23), "metal_brass", bevel=.02)
        k.cyl((-s * 1.7, 4.6, .48), (-s * 1.7, 6.8, .48), .12, "metal_brass", seg=8)
        for y in (4.8, 6.6):
            k.cyl((-s * 1.7, y, .2), (-s * 1.7, y, .48), .09, "metal_brass", seg=6, bevel=0)
        k.pop()
    k.quadcard(SG, tag("smile"), 1.7, 1.7, T(2.2, 7.4, .30) @ R("Z", 4))
    loop = [(-hw, .1)] + arch(hw, sp, ri) + [(hw, .1)]
    k.add([(x, y, -.01) for x, y in loop], [tuple(range(len(loop)))], "glass_window", smooth=20)
    k.pop()
    k.pop()


@asset(10)
def mkt_windows_front(k):
    k.push(FRONT)
    for b in WIN_F:
        window(k, b)
    k.pop()


@asset(11)
def mkt_ceiling(k):
    k.flat(DARK, (88, 84, .4), (0, 0, CZ + .34), skip="xXyYZ", grain=0)
    n = 30
    for j in range(n):
        w = 87.6 / n
        for y0, y1 in ((-41.9, -21), (-21, 0), (0, 21), (21, 41.9)):
            k.flat(CREAM, (w - .08, y1 - y0, .12), (-43.8 + w * (j + .5), (y0 + y1) / 2, CZ + .06 + k.rng.uniform(-.03, 0)), skip="yYZ", grain=1)


def beam(k, p0, p1, w, h, seg=3, bow=.10, mat=GREEN):
    p0, p1 = V(p0), V(p1)
    ax = 0 if abs(p1.x - p0.x) > abs(p1.y - p0.y) else 1
    for i in range(seg):
        a, b = p0.lerp(p1, i / seg), p0.lerp(p1, (i + 1) / seg)
        za, zb = -bow * math.sin(math.pi * i / seg), -bow * math.sin(math.pi * (i + 1) / seg)
        L = (b - a).length
        sl = math.degrees(math.atan2(zb - za, L))
        k.box((L + .02, w, h) if ax == 0 else (w, L + .02, h), (a + b) / 2 + V((0, 0, (za + zb) / 2)), mat, bevel=.13, grain=ax, rot=(0, -sl, 0) if ax == 0 else (sl, 0, 0))


@asset(12)
def mkt_beams(k):
    for y in (-27.8, -13.9, 0, 13.9, 27.8):
        beam(k, (LX + .1, y, 21.0), (RX - .1, y, 21.0), 1.3, 1.7, 4, .2)
        for s, x in ((1, LX), (-1, RX)):
            a, b = V((x + s * .3, y, 16.4)), V((x + s * 4.4, y, 20.4))
            d = b - a
            k.box((d.length, .8, .8), (a + b) / 2, GREEN, bevel=.1, grain=0, rot=(0, -math.degrees(math.atan2(d.z, d.x)), 0))
    for x in (-29, -14.5, 0, 14.5, 29):
        beam(k, (x, -41.6, 21.6), (x, 41.6, 21.6), .8, .7, 3, .04, HONEY)


# =================================================================== hanging things
@asset(13)
def mkt_lamp(k):
    """Origin = ceiling. Shade rim at -8.4."""
    k.lathe([(.5, -.35), (.55, 0)], "metal_yellow", 10)
    k.cyl((0, 0, -6.0), (.04, .02, -.3), .07, DARK, seg=5, bevel=0, caps=(0, 0))
    prof = [(2.35, -8.40), (2.30, -8.05), (1.95, -7.45), (1.15, -6.85), (.45, -6.55), (.36, -6.0), (.12, -5.9)]
    k.lathe(prof, "metal_yellow", seg=20)
    k.lathe([(2.24, -8.38), (2.36, -8.46), (2.46, -8.38), (2.36, -8.30)], "metal_yellow", seg=20, smooth=80)
    k.lathe([(r - .06, z - .05) for r, z in prof[:5]][::-1], "white", seg=20)
    k.ball((0, 0, -7.75), .62, "bulb_warm", 12, 7)


@asset(14)
def mkt_pinata(k):
    """Balloon piñata: paper fringe in rings. Origin = hook on the beam. No red."""
    k.cyl((0, 0, -3.3), (0, 0, 0), .06, "card", seg=5, bevel=0, caps=(0, 0))
    k.push(T(0, 0, -5.9) @ R("X", 4) @ R("Y", -5))
    cols = ["yellow", "teal", "yellow", "lime", "cream", "grape", "yellow", "teal", "pink", "lime", "yellow", "grape"]
    n = len(cols)
    rr = lambda t: 2.35 * math.sin(math.pi * min(1, t) ** .82) ** .72                    # t 0 top, 1 knot
    zz = lambda t: 2.5 - 5.6 * t
    for i, c in enumerate(cols):
        t0, t1 = .02 + i / n * .93, .02 + (i + 1.35) / n * .93
        a, b = rr(t0), rr(min(t1, .97)) + .14
        z0, z1 = zz(t0), zz(min(t1, .985)) - .05
        seg = 22
        vs, fs = [], []
        for j in range(seg):
            t = math.tau * j / seg
            q = 1 + (.045 if j % 2 else -.03)
            vs += [(a * math.cos(t), a * math.sin(t), z0), (b * q * math.cos(t), b * q * math.sin(t), z1 + (.16 if j % 2 else -.06))]
        for j in range(seg):
            q = (j + 1) % seg
            fs.append((2 * j + 1, 2 * q + 1, 2 * q, 2 * j))
        k.add(vs, fs, c, smooth=35)
    k.lathe([(0, -3.7), (.75, -3.75), (.5, -3.35), (.24, -3.0), (.34, -2.7)], "yellow", 10, smooth=30)
    for i in range(7):
        a = math.tau * i / 7
        c = ("teal", "yellow", "lime", "pink", "grape", "cream", "teal")[i]
        p = [V((.28 * math.cos(a), .28 * math.sin(a), -3.5)), V((.7 * math.cos(a + .3), .7 * math.sin(a + .3), -4.4)), V((.5 * math.cos(a + .7), .5 * math.sin(a + .7), -5.2 - .3 * (i % 3)))]
        w = V((-math.sin(a), math.cos(a), 0)) * .15
        vs = [q + s * w for q in p for s in (-1, 1)]
        f = [(0, 1, 3, 2), (2, 3, 5, 4)]
        k.add(vs, f + [q[::-1] for q in f], c, smooth=60)
    k.pop()
    k.torus((0, 0, -3.3), .2, .07, "card", 8, 5, M=UP)


@asset(15)
def mkt_bunting(k):
    """Cut-paper flags on a cord, 66 studs along X, hung from its ends at z 0."""
    n = 30
    L = 66
    sag = lambda x: -1.9 * (1 - (2 * x / L) ** 2)
    k.tube([(-L / 2 + L * i / 22, 0, sag(-L / 2 + L * i / 22)) for i in range(23)], .05, "white", 4)
    cols = ("green", "yellow", "cream", "teal", "lime", "yellow", "white", "green")
    for i in range(n):
        x = -L / 2 + L * (i + .5) / n
        z, t = sag(x) - .03, k.rng.uniform(-9, 9)
        w, h = .88, 1.55
        o = [(-w, 0), (-w, -h * .8), (-w * .66, -h), (-w * .33, -h * .8), (0, -h), (w * .33, -h * .8), (w * .66, -h), (w, -h * .8), (w, 0)]
        g = [(0, -h * .28), (.24, -h * .46), (0, -h * .64), (-.24, -h * .46)]               # diamond cut out of the middle
        vs = [(a, 0, b) for a, b in o + g]
        f = [(0, 1, 12), (1, 2, 3), (1, 3, 12), (3, 11, 12), (3, 4, 5), (3, 5, 11), (5, 10, 11), (5, 6, 7), (5, 7, 10), (7, 8, 10), (8, 9, 10), (8, 0, 9), (0, 12, 9)]
        k.add(vs, f, cols[i % 8], T(x, 0, z) @ R("Z", 0) @ R("X", t), smooth=20)
        k.add([(a, .03, b) for a, _, b in vs], [q[::-1] for q in f], cols[i % 8], T(x, 0, z) @ R("X", t), smooth=20)


@asset(16)
def mkt_hang_fern(k):
    """Glazed pot with trailing leaves. Origin = hook; basket bottom at -6."""
    for i in range(3):
        a = math.tau * i / 3
        k.cyl((1.15 * math.cos(a), 1.15 * math.sin(a), -4.6), (0, 0, 0), .035, "card", seg=4, bevel=0, caps=(0, 0))
    k.lathe([(0, -6.0), (.7, -5.95), (1.02, -5.5), (1.15, -5.0)], "white", 14, smooth=50)
    k.lathe([(1.15, -5.0), (1.34, -4.95), (1.34, -4.6), (1.1, -4.6), (0, -4.75)], "teal", 14, smooth=40)
    for i in range(22):
        a = i * 2.4
        up, out, fall = k.rng.uniform(.5, 1.2), k.rng.uniform(1.5, 2.5), k.rng.uniform(.4, 3.0)
        d = V((math.cos(a), math.sin(a), 0))
        k.blade([d * .3 + V((0, 0, -4.7)), d * out * .55 + V((0, 0, -4.7 + up)), d * out + V((0, 0, -4.7 + up * .5 - fall * .4)), d * out * 1.15 + V((0, 0, -4.9 - fall))], [.16, .52, .46, 0], across=2, thick=0, under=True)


@asset(17)
def mkt_hang_garlic(k):
    """Braids of garlic, onions and corn on a rail. Origin = middle of the rail."""
    k.cyl((-3.4, 0, 0), (3.4, 0, 0), .13, DARK, seg=6, bevel=0)
    for s in (-1, 1):
        k.cyl((s * 2.8, 0, 0), (s * 2.8, 0, 3.0), .05, "card", seg=4, bevel=0, caps=(0, 0))
    for i, kind in enumerate(("cauli", "onion", "corn", "cauli", "onion")):
        x = -2.6 + 1.3 * i
        L = 3 + (i % 3) * .7
        k.cyl((x, 0, -L), (x, 0, 0), .06, "card", seg=4, bevel=0, caps=(0, 0))
        for j in range(int(L / .55)):
            a = j * 2.2
            z = -.6 - .55 * j
            if kind == "corn":
                k.pod("corn", [(x + .1 * math.cos(a), .1 * math.sin(a), z), (x + .32 * math.cos(a), .32 * math.sin(a), z - .5), (x + .42 * math.cos(a), .42 * math.sin(a), z - 1.0)], [.12, .2, .08], 5)
            else:
                k.orb(kind, (x + .24 * math.cos(a), .24 * math.sin(a), z), .33, seg=6, rings=4, rot=(0, 30, math.degrees(a)))


@asset(18)
def mkt_awnings_rear(k):
    k.push(REAR)
    for x, c in ((-15, 0), (3, 1), (21, 0)):
        k.push(T(x, 19.0, 0) @ R("Z", k.rng.uniform(-.5, .5)))
        k.awning(16.4, 5.4, 3.4, 1.3, c)
        k.pop()
    k.pop()


@asset(19)
def mkt_awnings_right(k):
    k.push(RIGHT)
    for x, c in ((-23, 1), (-7, 0), (9, 1)):
        k.push(T(x, 19.0, 0) @ R("Z", k.rng.uniform(-.5, .5)))
        k.awning(14.4, 4.6, 3.2, 1.3, c)
        k.pop()
    k.pop()


def goose(k, x, y):
    """Little brass gooseneck lamp over a board (wall frame)."""
    k.tube(smoothpath([(x, y, 0), (x, y + .5, .5), (x, y + .4, 1.1), (x, y, 1.3)], 6), .07, "metal_brass", 5)
    k.lathe([(.55, -.3), (.42, 0), (.16, .2), (0, .22)], "metal_yellow", 10, T(x, y - .1, 1.35) @ R("X", -60))


@asset(20)
def mkt_boards(k):
    k.push(REAR)
    k.sign(0, 5.0, T(-15, 11.4, .16) @ R("Z", 1.2))
    k.sign(2, 5.0, T(3, 11.4, .16) @ R("Z", -1.0))
    k.sign(3, 5.0, T(21, 11.4, .16) @ R("Z", 1.4))
    k.sign(2, 5.2, T(36.5, 15.0, .16) @ R("Z", -1.2))
    k.pop()
    k.push(RIGHT)
    k.sign(1, 6.4, T(33.6, 13.4, .16) @ R("Z", 1.2))
    k.sign(3, 5.2, T(23.8, 14.6, .16) @ R("Z", -1.2))
    k.sign(1, 4.6, T(-23, 11.5, .16) @ R("Z", -1.2))
    k.sign(3, 4.6, T(-7, 11.5, .16) @ R("Z", .9))
    k.sign(2, 4.6, T(9, 11.5, .16) @ R("Z", -.6))
    k.pop()
    k.push(LEFT)
    k.sign(1, 6.0, T(34.6, 14.0, .16) @ R("Z", 1.4))
    k.pop()
    k.push(FRONT)
    k.sign(1, 7.2, T(36, 13.6, .16) @ R("Z", -1.4))
    k.pop()


@asset(21)
def mkt_board_lamps(k):
    k.push(REAR)
    for x in (35, 38):
        goose(k, x, 17.6)
    k.pop()
    k.push(RIGHT)
    for x in (32, 35.2):
        goose(k, x, 16.4)
    k.pop()


# =================================================================== produce islands, 12 x 8 x 3.96
IX, IY, IH = 6.0, 4.0, 3.96


def sides():
    """(frame, half length): local x along the side, y up, z out, plane of the box at z 0."""
    return [(wallframe((-1, 0, 0), (0, 1, 0), (0, IY, 0)), IX), (wallframe((1, 0, 0), (0, -1, 0), (0, -IY, 0)), IX),
            (wallframe((0, 1, 0), (1, 0, 0), (IX, 0, 0)), IY), (wallframe((0, -1, 0), (-1, 0, 0), (-IX, 0, 0)), IY)]


def top(k, kinds, rim=HONEY, nx=3, z=IH):
    """Six trays with solid rims; the produce peaks at the box top."""
    w = (IX * 2 - .5) / nx
    for y in (-IY + .17, 0, IY - .17):
        k.box((IX * 2 - .02, .30, .5), (0, y, z - .25 + (.02 if y else 0)), rim, bevel=.07, grain=0)
    for i in range(nx + 1):
        x = -IX + .16 + (IX * 2 - .32) * i / nx
        k.box((.28, IY * 2 - .04, .5), (x, 0, z - .24), rim, bevel=.07, grain=1)
    for i, kind in enumerate(kinds):
        c, r = i % nx, i // nx
        x0 = -IX + .16 + (IX * 2 - .32) * c / nx + .14
        y0 = -IY + .32 if r == 0 else .15
        k.fill(kind, x0, x0 + (IX * 2 - .32) / nx - .28, y0, y0 + IY - .47, z)


def pins(k, names):
    for i, n in enumerate(names):
        k.tagpin(n, -IX + .16 + (IX * 2 - .32) * (i + .5) / len(names), .02, IH - .1, yaw=k.rng.uniform(-10, 10))


def heaps(k, items):
    for kind, x, y, r in items:
        k.heap(kind, x, y, IH + .02, r)


def crates(k, slat=HONEY, post=DARK, pic="lemon"):
    """Stacked slatted crates."""
    k.flat(post, (11.7, 7.7, 3.7), (0, 0, 1.86), skip="zZ")
    for M, h in sides():
        n = 3 if h == IX else 2
        k.push(M)
        w = 2 * h / n
        for i in range(n + 1):
            x = -h + 2 * h * i / n
            x = min(max(x, -h + .22), h - .22)
            k.box((.46, 3.9, .24), (x, 1.96, -.10), post, bevel=.06, grain=1)
        for i in range(n):
            x = -h + w * (i + .5)
            for j, (y, sh) in enumerate(((.50, .84), (1.42, .84), (2.55, .84), (3.42, .84))):
                if j == 3:
                    sh, y = .7, 3.48
                k.box((w - .1, sh, .16), (x, y + k.rng.uniform(-.03, .03), -.05 + k.rng.uniform(-.03, .03)), slat, bevel=.05, grain=0, rot=(0, 0, k.rng.uniform(-.7, .7)))
        if h == IX:                                  # painted plaque on the middle crate
            k.box((1.9, 1.9, .07), (0, 1.98, .045), "metal_yellow", bevel=.03, rot=(0, 0, -3))
            k.quadcard(SG, tag(pic), 1.6, 1.6, T(0, 1.98, .088) @ R("Z", -3))
        k.pop()


def planks(k, paint=GREEN, trim="metal_yellow", tags=("apple", "pear", "lemon")):
    """Painted market stall with a yellow rail and picture plaques."""
    k.flat(DARK, (11.6, 7.6, 3.7), (0, 0, 1.86), skip="zZ")
    for M, h in sides():
        k.push(M)
        n = 6 if h == IX else 4
        w = 2 * h / n
        for i in range(n):
            k.box((w - .05, 2.6, .18), (-h + w * (i + .5), 1.95, -.10 + k.rng.uniform(-.02, .02)), paint, bevel=.05, grain=1)
        k.box((2 * h, .72, .26), (0, .37, -.12), DARK, bevel=.07, grain=0)
        k.box((2 * h + .02, .44, .24), (0, 3.36, -.10), trim, bevel=.08, grain=0)
        for i in range(3 if h == IX else 1):
            x = (i - 1) * 3.9 if h == IX else 0
            k.box((1.62, 1.62, .08), (x, 1.98, .02), HONEY, bevel=.03, rot=(0, 0, 3 * (i - 1)))
            k.quadcard(SG, tag(tags[i % len(tags)]), 1.36, 1.36, T(x, 1.98, .07) @ R("Z", 3 * (i - 1)))
        k.pop()


def hampers(k, frame=HONEY):
    """Wicker hampers in a wooden frame."""
    k.flat(DARK, (11.6, 7.6, 3.7), (0, 0, 1.86), skip="zZ")
    for M, h in sides():
        k.push(M)
        n = 3 if h == IX else 2
        w = 2 * h / n
        for i in range(n):
            x = -h + w * (i + .5)
            k.box((w - .5, 2.6, .20), (x, 1.98, -.10), "mkt_wicker", bevel=.09)
            k.box((w - .4, .34, .20), (x, 3.12, -.02), "mkt_wicker", bevel=.09)
            for s in (-1, 1):
                k.box((.34, .30, .16), (x + s * .5, 2.55, .02), "brown", bevel=.04)
        for i in range(n + 1):
            x = min(max(-h + w * i, -h + .24), h - .24)
            k.box((.48, 3.9, .28), (x, 1.96, -.12), frame, bevel=.08, grain=1)
        k.box((2 * h, .62, .28), (0, .32, -.12), frame, bevel=.08, grain=0)
        k.box((2 * h, .56, .28), (0, 3.62, -.12), frame, bevel=.08, grain=0)
        k.pop()


@asset(30)
def mkt_isle_citrus(k):
    crates(k)
    top(k, ("lemon", "limes", "peach", "ggrape", "pear", "lemon"))
    heaps(k, (("lemon", -3.9, 2.0, .42), ("limes", 3.9, -2.0, .38),))
    pins(k, ("lemon", "pear", "smile"))


@asset(31)
def mkt_isle_greens(k):
    planks(k, tags=("leaf", "corn", "apple"))
    top(k, ("cabbage", "cucumber", "broccoli", "corn", "redcab", "lettuce"))
    heaps(k, (("avocado", 3.9, 2.0, .4),))
    pins(k, ("leaf", "star", "corn"))


@asset(32)
def mkt_isle_orchard(k):
    crates(k, slat=GREEN, pic="apple")
    top(k, ("apple", "pear", "plum", "banana", "apple", "avocado"))
    heaps(k, (("apple", -3.9, -2.0, .44), ("pear", 3.9, 2.0, .42),))
    pins(k, ("apple", "banana", "grapes"))


@asset(33)
def mkt_isle_melon(k):
    planks(k, paint=CREAM, trim=GREEN, tags=("star", "leaf", "banana"))
    top(k, ("melon", "squash", "melon", "coconut", "melon", "banana"))
    heaps(k, (("coconut", 0, 2.1, .5),))
    pins(k, ("star", "glass", "banana"))


@asset(34)
def mkt_isle_bread(k):
    hampers(k)
    top(k, ("loaf", "baguette", "bun", "bun", "loaf", "baguette"))
    heaps(k, (("bun", 0, 2.0, .5),))
    pins(k, ("bread", "star", "bread"))


@asset(35)
def mkt_isle_roots(k):
    hampers(k)
    top(k, ("potato", "onion", "aubergine", "cauli", "carrot", "potato"))
    heaps(k, (("onion", 3.9, 2.0, .42),))
    pins(k, ("carrot", "leaf", "smile"))


@asset(36)
def mkt_isle_fish(k):
    """Tiled counter with crushed ice, invented fish and lemons."""
    k.flat("mkt_tile", (11.9, 7.9, 3.8), (0, 0, 1.9), skip="zZ")
    for M, h in sides():
        k.push(M)
        k.box((2 * h, .72, .30), (0, .36, -.14), DARK, bevel=.07, grain=0)
        k.box((2 * h + .02, .62, .30), (0, 3.62, -.14), "metal_yellow", bevel=.10, grain=0)
        for i in range(3 if h == IX else 1):
            x = (i - 1) * 3.9 if h == IX else 0
            k.box((1.72, 1.72, .10), (x, 2.0, .02), "white", bevel=.04, rot=(0, 0, 45))
            k.quadcard(SG, tag(("fish", "lemon", "fish")[i]), 1.3, 1.3, T(x, 2.0, .075))
        k.pop()
    z = IH
    for y in (-IY + .2, IY - .2):
        k.box((IX * 2, .4, .5), (0, y, z - .25), "white", bevel=.1)
    for x in (-IX + .2, IX - .2):
        k.box((.4, IY * 2 - .1, .5), (x, 0, z - .25), "white", bevel=.1)
    r = k.rng
    n, m = 22, 14
    g = [[(-5.65 + 11.3 * i / n, -3.65 + 7.3 * j / m, z + r.uniform(-.11, .02)) for i in range(n + 1)] for j in range(m + 1)]
    vs = [p for row in g for p in row]
    k.add(vs, [f for j in range(m) for i in range(n) for a in (j * (n + 1) + i,) for f in ((a, a + 1, a + n + 2), (a, a + n + 2, a + n + 1))], "white", smooth=8)
    for q in range(46):                              # broken ice
        x, y, e = r.uniform(-5.3, 5.3), r.uniform(-3.3, 3.3), r.uniform(.26, .46)
        k.box((e, e, e), (x, y, z - e * .42 + .02), "white", bevel=.05, rot=(r.uniform(-25, 25), r.uniform(-25, 25), r.uniform(0, 90)))
    for x, y, yaw, f, c in ((-4.3, -1.9, 14, 1.0, "teal"), (-1.6, -2.1, -10, 1.15, "navy"), (1.7, -1.8, 8, 1.0, "teal"), (4.3, -2.0, -16, 1.1, "grape"), (-3.9, 2.0, 170, 1.1, "navy"), (0.1, 2.0, 192, 1.0, "teal"), (3.7, 2.1, 176, 1.15, "teal")):
        # plump fish nosing up out of the ice, seen side on
        k.push(T(x, y, z + .42) @ R("Z", yaw) @ R("Y", -16) @ S(f))
        k.ball((0, 0, 0), 1, c, 12, 8, M=S(1.15, .24, .52))
        k.ball((.06, 0, -.10), 1, "white", 12, 8, M=S(1.02, .245, .40))
        fin = lambda pts: k.plate(pts, .09, c, UP, bevel=.03)
        fin([(-.95, 0), (-1.65, .52), (-1.42, 0), (-1.60, -.42)])
        fin([(-.45, .42), (-.25, .84), (.35, .48)])
        for s in (-1, 1):
            k.cyl((.72, s * .15, .10), (.72, s * .235, .10), .15, "white", seg=10, bevel=0)
            k.cyl((.75, s * .23, .10), (.75, s * .25, .10), .075, "black", seg=8, bevel=0)
            k.box((.42, .04, .20), (.12, s * .25, -.06), "yellow", bevel=.02, rot=(0, 20, 0))
        k.pop()
    for x, y in ((-5.0, .9), (-1.0, 1.2), (3.3, -1.3), (1.2, -3.2), (5.1, 1.3), (-3.2, -1.2)):
        k.cyl((x, y, z - .05), (x, y, z + .07), .36, "yellow", seg=12, bevel=0, caps=(0, 0))
        k.quadcard(FR, skin("cut"), .72, .72, T(x, y, z + .075))
    pins(k, ("fish", "star", "fish"))


@asset(37)
def mkt_isle_berry(k):
    crates(k, pic="grapes")
    top(k, ("blueberry", "ggrape", "plum", "apple", "limes", "blueberry"))
    heaps(k, (("apple", -3.9, 2.0, .42), ("plum", 3.9, -2.0, .38),))
    pins(k, ("grapes", "glass", "apple"))


# =================================================================== produce wall displays, 16 x 5.7 x 8.4, front +Y
DX, DY, DH = 8.0, 2.85, 8.4
TIER = (.95, 2.80, 4.65, 6.50)


def display(k, frame=HONEY, paint=GREEN):
    k.flat(DARK, (15.7, .1, 7.9), (0, .55, 4.1), skip="xXzZy", grain=2)                      # back board
    for s in (-1, 1):
        k.box((.34, DY * 2, DH - .1), (s * (DX - .17), 0, DH / 2 - .05), paint, bevel=.09, grain=2)
    for x in (-2.62, 2.62):
        k.box((.34, 2.3, DH - .5), (x, DY - 1.17, DH / 2 - .1), paint, bevel=.08, grain=2)
    k.box((DX * 2, DY * 2, .34), (0, 0, DH - .17), frame, bevel=.09, grain=0)
    k.box((DX * 2 + .1, .36, .62), (0, DY - .16, DH - .31), "metal_yellow", bevel=.10, grain=0)
    k.box((DX * 2 - .5, .3, .95), (0, DY - .16, .48), DARK, bevel=.07, grain=0)


def lips(k, tiers, mat=HONEY, h=.82):
    for z in tiers:
        for b in (-1, 0, 1):
            k.box((5.0 if b else 4.92, .22, h), (b * 5.22, DY - .11, z + h / 2 - .02), mat, bevel=.07, grain=0, rot=(0, k.rng.uniform(-.5, .5), 0))


def tray(k, kind, b, z, ang=30):
    k.push(T(b * 5.22, DY - .22, z + .74) @ R("X", -ang))
    k.fill(kind, -2.42, 2.42, -2.0, -.02, 0, size=.86)
    k.pop()


@asset(40)
def mkt_display_greens(k):
    display(k)
    lips(k, TIER)
    grid = (("potato", "squash", "onion"), ("cabbage", "carrot", "redcab"), ("cucumber", "broccoli", "corn"), ("limes", "lettuce", "pear"))
    for z, row in zip(TIER, grid):
        for b, kind in zip((-1, 0, 1), row):
            tray(k, kind, b, z)
    for x, z, n in ((-5.2, TIER[1], "leaf"), (0, TIER[2], "carrot"), (5.2, TIER[3], "pear"), (0, TIER[0], "smile"), (5.2, TIER[1], "corn")):
        k.box((1.0, .08, 1.0), (x, DY + .03, z + .42), DARK, bevel=.02)
        k.quadcard(SG, tag(n), .86, .86, T(x, DY + .075, z + .42) @ R("Z", 180) @ UP)


@asset(41)
def mkt_display_bread(k):
    display(k, paint=CREAM)
    lips(k, TIER[:3], "mkt_wicker")
    for z, row in zip(TIER[:3], (("loaf", "baguette", "loaf"), ("bun", "loaf", "bun"), ("baguette", "bun", "loaf"))):
        for b, kind in zip((-1, 0, 1), row):
            tray(k, kind, b, z)
    z = TIER[3]                                                                        # cakes on the top shelf
    for b in (-1, 0, 1):
        k.box((5.0, 2.2, .2), (b * 5.22, DY - 1.1, z + .02), HONEY, bevel=.05, grain=0)
        for i in range(3):
            x = b * 5.22 - 1.62 + 1.62 * i
            y = DY - .82
            base, ic = (("crust", "white"), ("brown", "lime"), ("yellow", "white"))[(i + b) % 3]
            k.cyl((x, y, z + .12), (x, y, z + .22), .78, "white", seg=12, bevel=0)
            k.cyl((x, y, z + .22), (x, y, z + .78), .64, base, seg=12, bevel=0, caps=(0, 0))
            k.lathe([(.66, .66), (.70, .80), (.60, 1.0), (0, 1.02)], ic, 12, T(x, y, z), smooth=60, wob=lambda a, i, r, zz: (r, zz - (.12 * abs(math.sin(a * 3)) if i == 0 else 0)))
            for q in range(5):
                a = math.tau * q / 5
                k.ball((x + .42 * math.cos(a), y + .42 * math.sin(a), z + 1.06), .10, ("yellow", "grape", "lime")[(i + b) % 3], 5, 4)


@asset(42)
def mkt_display_pantry(k):
    display(k, paint=GREEN)
    for z, kinds in zip(TIER, (("sack", "sack", "box"), ("can", "jar"), ("jar", "bottle", "can"), ("box", "carton"))):
        for b in (-1, 0, 1):
            k.box((5.0, 2.3, .26), (b * 5.22, DY - 1.15, z - .02), HONEY, bevel=.06, grain=0)
            k.goods(b * 5.22 - 2.4, b * 5.22 + 2.4, DY - .06, z + .11, 1.6, kinds)


# =================================================================== juice shelving, 14 x 3.7 x 8.6, front +Y
def shelf(k, seed_kinds, paint, trim):
    HX, HY, H = 7.0, 1.85, 8.6
    k.flat(paint, (13.7, .1, 8.0), (0, .55, 4.2), skip="xXzZy", grain=2)
    k.flat(DARK, (13.8, .1, 8.0), (0, -HY + .06, 4.2), skip="xXzZY", grain=2)
    for s in (-1, 1):
        k.box((.36, HY * 2, H - .1), (s * (HX - .18), 0, H / 2 - .05), paint, bevel=.10, grain=2)
        k.quadcard(SG, tag(("glass", "star", "smile")[k.rng.randrange(3)]), 2.0, 2.0, T(s * (HX + .015), 0, 5.6) @ R("Z", 90) @ R("X", 90) if s > 0 else T(-HX - .015, 0, 5.6) @ R("Z", -90) @ R("X", 90))
    k.box((HX * 2, HY * 2, .34), (0, 0, H - .17), HONEY, bevel=.09, grain=0)
    k.box((HX * 2 + .06, .34, .66), (0, HY - .15, H - .33), trim, bevel=.10, grain=0)
    k.box((HX * 2 - .5, .3, .9), (0, HY - .16, .45), DARK, bevel=.07, grain=0)
    for z, kinds in zip((.92, 2.72, 4.52, 6.32), seed_kinds):
        k.box((HX * 2 - .7, 1.5, .28), (0, HY - .77, z), HONEY, bevel=.06, grain=0, rot=(0, k.rng.uniform(-.25, .25), 0))
        k.goods(-HX + .38, HX - .38, HY - .06, z + .15, 1.55, kinds)


@asset(50)
def mkt_shelf_juice(k):
    shelf(k, (("bottle",), ("bottle", "carton"), ("bottle", "bottle", "jar"), ("carton", "bottle")), GREEN, "metal_yellow")


@asset(51)
def mkt_shelf_breakfast(k):
    shelf(k, (("sack", "box"), ("box",), ("box", "jar"), ("box", "carton")), CREAM, "metal_yellow")


@asset(52)
def mkt_shelf_larder(k):
    shelf(k, (("sack", "can"), ("can", "jar"), ("bottle", "can"), ("jar", "box")), GREEN, "metal_yellow")


# =================================================================== fridges, 5.5 x 5.3 x 11, front +Y
@asset(60)
def mkt_fridge(k):
    HX, HY, H = 2.75, 2.65, 11.0
    w = "metal_green"
    for s in (-1, 1):
        k.box((.42, HY * 2, H - .04), (s * (HX - .21), 0, H / 2), w, bevel=.14)
    k.box((HX * 2 - .6, .3, H - .3), (0, -HY + .2, H / 2), w, bevel=.05)
    k.box((HX * 2, HY * 2, .5), (0, 0, H - .25), w, bevel=.16)
    k.box((HX * 2 - .5, .44, 1.45), (0, HY - .23, H - .85), w, bevel=.12)
    k.box((HX * 2 - .5, .44, 1.2), (0, HY - .23, .62), w, bevel=.12)
    for i in range(5):
        k.box((3.6, .1, .09), (0, HY + .0, .36 + .14 * i), "black", bevel=.02)
    k.quadcard(SG, tag("glass"), 1.2, 1.2, T(0, HY + .01, H - .82) @ R("Z", 180) @ UP)
    k.flat("glow_cool", (4.7, .05, 8.3), (0, .55, 5.4), skip="xXzZy")
    for s in (-1, 1):
        k.box((.12, .16, 8.0), (s * 2.18, HY - .55, 5.35), "glow_cool", bevel=0.02)
    for i, z in enumerate((1.3, 3.35, 5.4, 7.45)):
        k.box((4.6, 1.6, .14), (0, HY - 1.25, z), "white", bevel=.03)
        k.goods(-2.25, 2.25, HY - .55, z + .08, 1.72, (("bottle",), ("carton",), ("bottle",), ("bottle", "carton"))[i])
    k.flat("glass_window", (4.6, .04, 8.1), (0, HY - .12, 5.3), skip="xXzZy")
    for s in (-1, 1):                                                                  # two door frames and handles
        for x in (s * .16, s * 2.2):
            k.box((.24, .26, 8.3), (x, HY - .10, 5.3), "metal_yellow", bevel=.06)
        for z in (1.32, 9.38):
            k.box((2.2, .26, .28), (s * 1.18, HY - .10, z), "metal_yellow", bevel=.06)
        k.box((.13, .16, 2.4), (s * .16, HY + .06, 5.2), "white", bevel=.05)


# =================================================================== counters, 6.2 x 10.2 x 3.26
CX, CY, CH = 3.1, 5.1, 3.26


def csides():
    return [(wallframe((-1, 0, 0), (0, 1, 0), (0, CY, 0)), CX), (wallframe((1, 0, 0), (0, -1, 0), (0, -CY, 0)), CX),
            (wallframe((0, 1, 0), (1, 0, 0), (CX, 0, 0)), CY), (wallframe((0, -1, 0), (-1, 0, 0), (-CX, 0, 0)), CY)]


def till(k, x, y, z, yaw):
    """Old round-shouldered cash register: keys, drawer, picture flag."""
    k.push(T(x, y, z) @ R("Z", yaw))
    k.box((1.75, 1.5, .5), (0, 0, .25), "metal_green", bevel=.08)
    k.box((1.6, 1.0, .95), (0, -.22, .9), "metal_green", bevel=.22, taper=(.92, .8))
    k.box((1.4, .1, .3), (0, .74, .25), "metal_yellow", bevel=.04)
    for i in range(4):
        for j in range(2):
            k.cyl((-.51 + .34 * i, .36 + .2 * j, .5), (-.51 + .34 * i, .40 + .2 * j, .66 - .05 * j), .12, ("yellow", "white")[(i + j) % 2], seg=7, bevel=0, caps=(0, 1))
    k.box((1.2, .12, .62), (0, -.2, 1.6), "wood_dark", bevel=.04)
    for s in (-1, 1):
        k.quadcard(SG, tag("smile"), .52, .52, T(0, -.2 + s * .07, 1.6) @ R("Z", 180 if s > 0 else 0) @ UP)
    k.tube([(.85, -.2, .9), (1.15, -.1, 1.0), (1.2, .25, 1.35)], .06, "metal_yellow", 5)
    k.ball((1.2, .27, 1.4), .13, "white", 7, 5)
    k.pop()


@asset(70)
def mkt_checkout(k):
    """Front (the shop side) is +X. Belt along Y."""
    k.flat(DARK, (5.9, 9.9, 3.0), (0, 0, 1.5), skip="zZ")
    for M, h in csides():
        k.push(M)
        n = 5 if h == CY else 3
        w = 2 * h / n
        for i in range(n):
            k.box((w - .05, 1.9, .18), (-h + w * (i + .5), 1.62, -.10 + k.rng.uniform(-.02, .02)), GREEN, bevel=.05, grain=1)
        k.box((2 * h, .7, .28), (0, .36, -.12), DARK, bevel=.07, grain=0)
        k.box((2 * h + .02, .36, .26), (0, 2.66, -.10), "metal_yellow", bevel=.08, grain=0)
        if h == CY:
            for i in range(3):
                x = (i - 1) * 3.2
                k.box((1.5, 1.5, .08), (x, 1.62, .02), HONEY, bevel=.03, rot=(0, 0, 4 * (i - 1)))
                k.quadcard(SG, tag(("balloon", "smile", "star")[i]), 1.26, 1.26, T(x, 1.62, .07) @ R("Z", 4 * (i - 1)))
        k.pop()
    z = CH
    k.box((CX * 2, CY * 2, .42), (0, 0, z - .23), HONEY, bevel=.11, grain=1)                    # worktop
    k.box((2.5, 6.4, .10), (.9, -1.4, z), "black", bevel=.04)                                    # belt
    for y in (-4.7, 1.9):
        k.box((2.7, .22, .12), (.9, y, z + .01), "metal_yellow", bevel=.04)
    till(k, -1.4, 3.2, z - .02, -90)
    r = k.rng                                                                             # a small shop on the belt
    k.push(T(1.0, -3.4, z + .05) @ R("Z", -80))
    k.product("carton", 1, 0, 0, 0, 1.45)
    k.product("jar", 0, .95, .1, 0, 1)
    k.pop()
    k.orb("apple", (1.4, -1.6, z + .34), .30, seg=8, rings=5)
    k.orb("lemon", (.7, -1.9, z + .30), .27, seg=8, rings=5, sq=(1.2, 1, 1))
    k.pod("banana", [(.5, -.6, z + .12), (.75, -.25, z + .16), (1.2, -.05, z + .16), (1.65, -.12, z + .13)], [.06, .15, .15, .06], 6)


@asset(71)
def mkt_counter_bakery(k):
    """Pastry case. Front (the shop side) is +X."""
    k.flat(DARK, (5.3, 9.3, 2.9), (-.3, 0, 1.45), skip="zZ")
    for M, h in csides():
        k.push(M)
        k.box((2 * h, .7, .30), (0, .36, -.13), DARK, bevel=.07, grain=0)
        if h == CY and M.to_translation().x > 0:                                         # glass front with two shelves of pastry
            k.box((2 * h, .34, .28), (0, .86, -.12), "metal_yellow", bevel=.08, grain=0)
            k.box((2 * h, .30, .28), (0, 2.74, -.12), "metal_yellow", bevel=.08, grain=0)
            for i in range(4):
                x = -h + .2 + (2 * h - .4) * i / 3
                k.box((.32, 2.0, .28), (x, 1.8, -.12), HONEY, bevel=.07, grain=1)
            k.flat("window_warm", (9.6, 1.8, .04), (0, 1.8, -1.28), skip="xXyYz")
            k.flat("glass_window", (9.7, 1.7, .03), (0, 1.8, -.10), skip="xXyYz")
            for j, y in enumerate((1.03,)):
                k.box((9.7, .10, 1.1), (0, y, -.72), "white", bevel=.03)
                for i in range(15):
                    x = -4.6 + .655 * i
                    kind = ("bun", "icing", "choc")[(i // 5) % 3]
                    if min(abs(x - (-h + .2 + (2 * h - .4) * q / 3)) for q in range(4)) < .4:
                        continue
                    k.orb(kind, (x, y + .22, -.45), .32, lo=-30, seg=8, rings=3, rot=(-90, 0, 0))
                    k.orb(("choc", "bun", "icing")[(i // 5) % 3], (x + .1, y + .80, -.72), .30, lo=-90, seg=7, rings=4, rot=(-90, 0, 0))
        else:
            n = 5 if h == CY else 3
            w = 2 * h / n
            for i in range(n):
                k.box((w - .05, 2.1, .18), (-h + w * (i + .5), 1.76, -.10 + k.rng.uniform(-.02, .02)), CREAM, bevel=.05, grain=1)
            k.box((2 * h, .30, .28), (0, 2.74, -.12), "metal_yellow", bevel=.08, grain=0)
        k.pop()
    z = CH
    k.box((CX * 2, CY * 2, .42), (0, 0, z - .23), HONEY, bevel=.11, grain=1)
    till(k, -1.5, -3.4, z - .02, -90)
    k.cyl((.9, 3.4, z - .02), (.9, 3.4, z + .5), .28, "white", seg=10, r1=.2)                      # cake stand
    k.cyl((.9, 3.4, z + .5), (.9, 3.4, z + .62), .95, "white", seg=14, bevel=.04)
    k.orb("icing", (.9, 3.4, z + .62), .78, lo=0, seg=12, rings=4, sq=(1, 1, .9), wob=.05, n=6)
    k.ball((.9, 3.4, z + 1.42), .14, "grape", 7, 5)


# =================================================================== outside, only seen through the glass
@asset(80)
def mkt_street(k):
    """Two streets of the hillside town round the corner shop. Room space. castShadow must be off."""
    r = k.rng
    k.flat("paver_stone", (90, 230, .3), (-89.2, -10, -.9), skip="xXyYz")
    k.flat("paver_stone", (190, 90, .3), (51, -87.2, -.9), skip="xXyYz")
    cols = ("stucco_yellow", "stucco_teal", "stucco_violet", "stucco_cream")

    def house(x, y, z, w, h, d, c, yaw, near):
        k.push(T(x, y, z) @ R("Z", yaw + r.uniform(-4, 4)))                             # front +Y
        k.flat(cols[c], (w, d, h), (0, 0, h / 2), skip="zy", grain=2)
        k.box((w + .9, d + .9, .8), (0, 0, h + .2), "stucco_cream" if c != 3 else "stucco_teal", bevel=.15)
        n = max(2, round(w / 4.4))
        for fl in range(max(1, int(h // 5.6))):
            for i in range(n):
                xx, zz = -w / 2 + w * (i + .5) / n, 2.9 + fl * 5.4
                if fl == 0 and i == (c + n) % n and near:
                    k.flat("wood_paint_green", (2.8, .3, 5.4), (xx, d / 2 + .1, 2.7), skip="yz")
                    continue
                k.flat("stucco_cream" if c != 3 else "wood_paint_green", (2.2, .3, 2.9), (xx, d / 2 + .08, zz + .5), skip="yz")
                k.flat("window_warm", (1.6, .1, 2.3), (xx, d / 2 + .28, zz + .5), skip="yxXzZ")
                if near:
                    for s in (-1, 1):
                        k.flat("wood_paint_green" if c != 1 else "stucco_yellow", (.75, .2, 2.7), (xx + s * 1.45, d / 2 + .12, zz + .5), skip="yz")
        k.pop()
    q = 0
    for row in range(4):
        y = -96 + row * 5
        while y < 84:
            w = r.uniform(9, 13)
            house(-80 - row * 11, y + w / 2, -2 + row * 4.6, w, r.uniform(8.5, 15), 10, (q * 3 + row) % 4, -90, row < 2)
            y += w + r.uniform(.2, 1.6)
            q += 1
        x = -66 + row * 5
        while x < 96:
            w = r.uniform(9, 13)
            house(x + w / 2, -78 - row * 11, -2 + row * 4.6, w, r.uniform(8.5, 15), 10, (q * 3 + row) % 4, 0, row < 2)
            x += w + r.uniform(.2, 1.6)
            q += 1
    for x, y, s in ((-54, -30, .9), (-53, 12, 1.0), (-55, 33, .85), (-20, -53, .95), (12, -54, .85), (33, -53, 1)):
        k.cyl((x, y, -1), (x + .3, y + .2, 6 * s), .5 * s, "bark", r1=.35 * s, seg=7)
        for i in range(4):
            a = i * 2.1 + r.random()
            o = (0, 0) if i == 0 else (1.9 * math.cos(a), 1.9 * math.sin(a))
            k.lathe([(0, -2.2), (1.7, -1.5), (2.5, 0), (2.0, 1.4), (.9, 2.2), (0, 2.4)], "leaf_broad", 8, T(x + o[0] * s, y + o[1] * s, (9.0 if i == 0 else 7.6) * s) @ S((1.1 if i == 0 else .8) * s), smooth=30, dens=.6)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    dd.reset()
    tot = 0
    for n, fn in A.items():
        if not args or any(n.startswith(a) for a in args):
            tot += fn()
    print("[market] unique tris", tot)
