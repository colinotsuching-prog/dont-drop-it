"""Gym assets. tools/rebuild/blender.sh art/rebuild/src/build_gym.py [-- name name ...]
Everything is modelled in room space (Blender: +X = scoreboard wall, +Y = open stand, floor top z = -.01) unless noted.
Play surfaces follow src/shared/CollisionData.lua; tools/rebuild/check_room_gym.py compares the two."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_gym_kit import *  # noqa: E402,F403
from build_gym_kit import GKit, P, NORTH, SOUTH, EAST, WEST, WX, WY, FZ, CZ, BADGE, STAR, T, R, S, V, dd  # noqa: E402
from build_gym_kit import align, arch, circle, export, guard, pennant, poster, smoothpath  # noqa: E402

A = {}


def asset(seed=1):
    def deco(fn):
        def go():
            k = GKit(seed)
            fn(k)
            return export(k, fn.__name__)
        A[fn.__name__] = go
        return fn
    return deco


TRUSS = (-37.2, -18.6, 0, 18.6, 37.2)
BAYS = (-46.4, -27.9, -9.3, 9.3, 27.9, 46.4)
WIN = dict(w=12.4, z0=14.6, z1=24.2, rise=3.4)          # side wall clerestory
EWIN = (-37.2, -16.6, 16.6, 37.2)                       # window centres on the end walls
BELT0, BELT1 = 9.5, 10.7
HOOP_X = 43.85


# =================================================================== floor
CX, CY, KX, KY, CR = 46.0, 28.6, 30.6, 7.4, 13.0


def keyshape(s):
    return [(s * x, y) for x, y in [(CX, -KY), (KX, -KY)] + [(KX - KY * math.sin(math.pi * i / 16), -KY * math.cos(math.pi * i / 16)) for i in range(1, 16)] + [(KX, KY), (CX, KY)]]


@asset(3)
def gym_floor_main(k):
    court = [(-CX, -CY), (CX, -CY)] + keyshape(1) + [(CX, CY), (-CX, CY)] + keyshape(-1)[::-1]
    k.poly("gym_floor", court, [circle(CR, n=48)], FZ, grain=0)
    k.poly("gym_court_navy", [(-WX, -WY), (WX, -WY), (WX, WY), (-WX, WY)], [[(-CX, -CY), (CX, -CY), (CX, CY), (-CX, CY)]], FZ, grain=0)
    for s in (-1, 1):
        k.poly("gym_court_mint", keyshape(s), (), FZ, grain=0)
    q = 48
    ring = [(0, 0, FZ)] + [(x, y, FZ) for x, y in circle(CR * .55, n=q)] + [(x, y, FZ) for x, y in circle(CR, n=q)]
    fs = [(0, 1 + i, 1 + (i + 1) % q) for i in range(q)] + [(1 + i, 1 + q + i, 1 + q + (i + 1) % q, 1 + (i + 1) % q) for i in range(q)]
    k.add(ring, fs, "gym_emblem", uvs=[[(.5 + ring[j][0] / CR * .478, .5 + ring[j][1] / CR * .478) for j in f] for f in fs], raw=True)
    z, w, L = FZ + .035, .42, "paint_line"
    k.stripe(L, [(-CX, -CY), (CX, -CY), (CX, CY), (-CX, CY)], w, z, True)
    k.stripe(L, circle(CR, n=64), w, z, True)
    for s in (-1, 1):
        k.stripe(L, [(0, s * (CR + .2)), (0, s * (CY - .2))], w, z)
        a = keyshape(s)
        k.stripe(L, [(s * (CX - .2), -KY)] + a[1:-1] + [(s * (CX - .2), KY)], w, z)
        # the far half of the free throw circle, dashed
        for i in range(5):
            k.stripe(L, [(s * (KX + KY * math.cos(t)), KY * math.sin(t)) for t in (math.radians(-81 + 36 * i + d) for d in (0, 9, 18))], w * .8, z)
        k.stripe(L, [(s * KX, -KY + .2), (s * KX, KY - .2)], w, z)
        r = 23.0
        a0 = math.acos(4.0 / r)
        arc = [(s * (HOOP_X - r * math.cos(t)), r * math.sin(t)) for t in (-(math.pi / 2 - .0) + math.pi * i / 36 for i in range(37))]
        k.stripe(L, [(s * (CX - .2), -r)] + arc + [(s * (CX - .2), r)], w, z)
        for y in (-1, 1):
            for x, ln in ((41.5, 1.3), (38.6, .5), (35.9, .5), (33.2, .5)):
                k.stripe(L, [(s * x, y * (KY + .2)), (s * x, y * (KY + 1.1))], ln, z)
        # serving stripes in the apron
        for x in (-30, -10, 10, 30):
            k.stripe(L, [(x - 1.4, s * 30.4), (x + 1.4, s * 30.4)], .3, z)


# =================================================================== walls
def notched(half, z0, z1, notches):
    """Wall band with openings that start at its lower edge."""
    out = [(-half, z0)]
    for c, a in sorted(notches):
        out += [(c + x, y) for x, y in [a[0]] + a[:0:-1]]
    return out + [(half, z0), (half, z1), (-half, z1)]


def shell(k, half, windows, alcoves=(), rounds=()):
    """windows: [(centre, spec)]; alcoves: [(centre, width, height)]."""
    low = [(c, arch(w, -.2, h - 1.1, 1.1, 8)) for c, w, h in alcoves]
    k.poly("gym_brick_navy", notched(half, -.2, BELT0, low), (), 0)
    k.poly("gym_brick_mint", [(-half, BELT0), (half, BELT0), (half, BELT1), (-half, BELT1)], (), 0, uvo=(0, .02))
    loops = [[(c + x, y) for x, y in arch(s["w"], s["z0"], s["z1"], s["rise"])] for c, s in windows] + [circle(r, c, y, 28) for c, y, r in rounds]
    k.poly("gym_brick_cream", [(-half, BELT1), (half, BELT1), (half, CZ + .1), (-half, CZ + .1)], loops, 0)
    e = half + 1.7
    k.poly("gym_brick_cream", [(-e, 9.0), (e, 9.0), (e, CZ + 1), (-e, CZ + 1)], loops, -1.6, up=-1)
    k.poly("gym_brick_cream", [(-e, -1), (e, -1), (e, 9.2), (-e, 9.2)], (), -5.4 if alcoves else -1.6, up=-1)
    for l in loops:
        k.reveal("gym_brick_cream", l, 0, -1.6)
    for c, a in low:
        k.reveal("gym_brick_navy", [(c + x, y) for x, y in a], 0, -.6)
    for l, (c, s) in zip(loops, windows):
        k.rim("gym_brick_navy", l, .75, -.02, .13)
        k.box((s["w"] + 2.2, .45, .62), (c, s["z0"] - .38, .16), "wood_warm", bevel=.09, grain=0, jitter=.03)


def pier(k, x, w=2.3, d=.42, corbel=True):
    k.box((w, BELT0 + .3, d + .3), (x, BELT0 / 2 - .15, d / 2 - .15), "gym_brick_navy", bevel=.10, grain=1)
    k.box((w + .3, BELT1 - BELT0, d + .36), (x, (BELT0 + BELT1) / 2, d / 2 - .15), "gym_brick_mint", bevel=.10, grain=1)
    k.box((w, CZ - BELT1 - .2, d + .3), (x, (CZ + BELT1) / 2 - .1, d / 2 - .15), "gym_brick_cream", bevel=.10, grain=1)
    if corbel:
        k.box((w + .5, .5, d + .5), (x, 24.6, d / 2), "wood_warm", bevel=.10, grain=0)


def skirting(k, spans, mat="wood_warm"):
    for x0, x1 in spans:
        n = max(1, round((x1 - x0) / 12))
        w = (x1 - x0) / n
        for i in range(n):
            k.box((w - .03, .85, .24), (x0 + w * (i + .5), .42, .02), mat, bevel=.05, grain=0)


def caprail(k, half):
    n = round(half / 5)
    w = 2 * half / n
    for i in range(n):
        k.box((w - .03, .30, .34), (-half + w * (i + .5), BELT1 + .05, .06), "wood_warm", bevel=.06, grain=0, jitter=.015)


def long_wall(k):
    shell(k, WX, [(x, WIN) for x in BAYS])
    for x in TRUSS:
        pier(k, x)
    caprail(k, WX)
    skirting(k, ((-WX, -45.4), (45.4, WX)))


@asset(5)
def gym_wall_side(k):
    """One long wall, used for both stands (turned half round)."""
    k.push(NORTH)
    long_wall(k)
    k.pop()


ALC = ((-17.4, 15.0, 8.9), (17.4, 15.0, 8.9))
EPIER = (-26.8, -8.4, 8.4, 26.8)


@asset(7)
def gym_wall_score(k):
    k.push(EAST)
    shell(k, WY, [(x, WIN) for x in EWIN], ALC)
    for x in EPIER:
        pier(k, x, 1.7, corbel=False)
    caprail(k, WY)
    skirting(k, ((-WY, -46.2), (-36.8, -27.7), (27.7, 36.8), (46.2, WY)))
    k.pop()


@asset(8)
def gym_wall_rose(k):
    k.push(WEST)
    shell(k, WY, [(x, WIN) for x in EWIN], ALC[1:], [(0, 24.6, 6.0)])
    for x in EPIER:
        pier(k, x, 1.7, corbel=False)
    k.rim("gym_brick_navy", circle(6.0, 0, 24.6, 28), .9, -.02, .15)
    caprail(k, WY)
    skirting(k, ((-WY, -46.2), (-36.8, -27.7), (-25.9, -9.3), (27.7, 36.8), (46.2, WY)))
    k.pop()


def window(k, c, s, frame="wood_paint_mint"):
    w, z0, z1, h = s["w"], s["z0"], s["z1"], s["rise"]
    inner = [(c + x, y) for x, y in arch(w - 1.1, z0 + .5, z1, h - .5)]
    k.rim(frame, inner, .62, -1.05, -.55)
    r = (w * w / 4 + h * h) / (2 * h)
    top = lambda x: z1 + h - r + math.sqrt(max(r * r - x * x, 0)) - .3
    for i in (-1, 0, 1):
        x = i * w / 4
        b = .46 if i == 0 else .28
        k.flat(frame, (b, top(x) - z0 - .3, .30), (c + x, (top(x) + z0 + .3) / 2, -.80), skip="yY", grain=1)
    for j, zz in enumerate((z0 + 3.5, z0 + 6.7, z1 + .1)):
        k.flat(frame, (w - .8, .42 if j == 2 else .28, .34), (c, zz, -.80), skip="xX", grain=0)
    k.poly("glass_window", inner, (), -.86)
    k.box((.5, .7, .3), (c + .5, z0 + 1.3, -.55), "gold", bevel=.06)


@asset(9)
def gym_glass_side(k):
    k.push(NORTH)
    for x in BAYS:
        window(k, x, WIN)
    k.pop()


@asset(10)
def gym_glass_score(k):
    k.push(EAST)
    for x in EWIN:
        window(k, x, WIN)
    k.pop()


@asset(12)
def gym_glass_rose(k):
    k.push(WEST)
    for x in EWIN:
        window(k, x, WIN)
    k.pop()
    k.push(WEST @ T(0, 24.6, 0))
    f = "wood_paint_mint"
    k.rim(f, circle(5.4, n=28), .65, -1.05, -.5)
    k.rim(f, circle(2.3, n=20), .45, -1.0, -.45)
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        k.beam((2.6 * math.cos(a), 2.6 * math.sin(a), -.8), (5.5 * math.cos(a), 5.5 * math.sin(a), -.8), .32, .34, f, up=(0, 0, 1), flat=True)
    k.poly("glass_window", circle(5.5, n=28), (), -.9)
    k.dot(P, 0, 0, -.62, 2.35, 20, uv=BADGE)
    k.pop()


# =================================================================== roof
@asset(11)
def gym_ceiling(k):
    f = "wood_paint_mint"
    n = 6
    for i in range(n):
        x0 = -WX - .2 + (2 * WX + .4) * i / n
        k.poly(f, [(x0, -WY - .2), (x0 + (2 * WX + .4) / n, -WY - .2), (x0 + (2 * WX + .4) / n, WY + .2), (x0, WY + .2)], (), CZ, up=-1, grain=1, uvo=(k.rng.randrange(4) / 4, k.rng.random()), dens=.8)
    k.poly("wood_dark", [(-WX - 2, -WY - 2), (WX + 2, -WY - 2), (WX + 2, WY + 2), (-WX - 2, WY + 2)], (), CZ + .9, up=1)
    for y in range(-44, 45, 8):
        for i in range(6):
            x0 = -WX + 2 * WX * i / 6
            k.flat("wood_dark", (2 * WX / 6 - .04, .62, .62), (x0 + WX / 6, y + k.rng.uniform(-.06, .06), CZ - .30), skip="ZxX", grain=0)
    for s in (-1, 1):
        for i in range(6):
            k.box((2 * WX / 6 - .04, .5, .9), (-WX + 2 * WX * (i + .5) / 6, s * (WY - .22), CZ - .45), "wood_dark", bevel=.08, grain=0)
        for i in range(5):
            k.box((.5, 2 * WY / 5 - .04, .9), (s * (WX - .22), -WY + 2 * WY * (i + .5) / 5, CZ - .45), "wood_dark", bevel=.08, grain=1)


def arcz(y):
    return 27.0 + 3.9 * (1 - (y / 49.0) ** 2)


@asset(13)
def gym_truss(k):
    """Bowed timber truss across the hall at x = 0: honey chords, navy steel webs, brass plates."""
    w = "wood_warm"
    n = 8
    ys = [-49.3 + 98.6 * i / n for i in range(n + 1)]
    for a, b in zip(ys, ys[1:]):
        k.beam((k.rng.uniform(-.05, .05), a, 33.75), (k.rng.uniform(-.05, .05), b, 33.75), 1.15, .95, w, over=.02, bevel=.10)
        k.beam((k.rng.uniform(-.05, .05), a, arcz(a)), (k.rng.uniform(-.05, .05), b, arcz(b)), 1.35, 1.25, w, over=.12, bevel=.12)
    for i, y in enumerate(ys[1:-1], 1):
        k.beam((0, y, arcz(y) + .5), (0, y, 33.4), .62, .62, "metal_navy", up=(1, 0, 0), bevel=.07)
        for s in (-1, 1):
            k.push(T(s * .70, y, arcz(y)) @ R("Y", 90))
            k.box((1.7, 1.5, .14), (0, 0, 0), "metal_brass", bevel=.06)
            k.pop()
    for i in range(n):
        a, b = ys[i], ys[i + 1]
        p, q = ((0, a, arcz(a) + .3), (0, b, 33.3)) if i >= n / 2 else ((0, a, 33.3), (0, b, arcz(b) + .3))
        k.beam(p, q, .5, .5, "metal_navy", up=(1, 0, 0), bevel=.06)
    for s in (-1, 1):                                       # wall posts and knee braces
        k.beam((0, s * 49.15, 24.8), (0, s * 49.15, 34.2), 1.5, 1.0, w, up=(0, 1, 0), bevel=.11)
        k.beam((0, s * 49.0, 24.2), (0, s * 43.4, arcz(43.4) - .5), 1.0, .9, w, bevel=.10)
        k.box((1.9, .3, 1.5), (0, s * 48.75, 25.6), "metal_brass", bevel=.06)


@asset(15)
def gym_lamp(k):
    """High bay lamp. Origin = fixing point on the ceiling, bulb about 10.3 below."""
    k.cyl((0, 0, -.7), (0, 0, 0), .55, "metal_brass", seg=12)
    k.cyl((0, 0, -7.7), (0, 0, -.6), .11, "metal_navy", seg=6, bevel=0)
    k.lathe([(2.72, -10.75), (2.80, -10.55), (2.62, -10.1), (2.1, -9.35), (1.35, -8.75), (.80, -8.45), (.72, -7.7), (.42, -7.45), (0, -7.45)], "metal_navy", 20, smooth=50)
    k.lathe([(.0, -8.75), (.7, -8.78), (1.3, -9.0), (2.0, -9.6), (2.48, -10.25), (2.66, -10.75)][::-1], "metal_brass", 20, smooth=70)
    k.torus((0, 0, -10.75), 2.70, .11, "metal_brass", 20, 5)
    k.ball((0, 0, -9.75), .82, "bulb_warm", 12, 8)
    for a in range(4):
        k.tube(smoothpath([(2.62 * math.cos(q), 2.62 * math.sin(q), -10.78) if not i else (r * math.cos(q), r * math.sin(q), z) for i, (r, z) in enumerate(((2.62, -10.78), (1.9, -11.2), (0, -11.4))) for q in (math.radians(90 * a + 20),)], 5), .07, "metal_navy", 4, caps=False)


# =================================================================== stands
def tier(i):
    return .56 + 1.08 * i, 34.5 + 1.86 * i                  # terrace top, front edge


AISLE, SECT = (-42, -14, 14, 42), (-28, 0, 28)


@asset(17)
def gym_stand_benches(k):
    """Three blocks of eight rows. Seat boards sit exactly on the bench boxes; painted boards close the front."""
    for sx in SECT:
        for i in range(8):
            h, y0 = tier(i)
            y0 += .23
            n = 2
            j = k.rng.uniform(-1.6, 1.6)
            cut = [sx - 11.68, sx + j, sx + 11.68]
            for a, b in zip(cut, cut[1:]):
                for q in range(3):
                    k.box((b - a - .05, .50, .24), ((a + b) / 2, y0 + .27 + .545 * q, h + 1.08 - .12 - k.rng.uniform(0, .035)), "wood_warm", bevel=.055, grain=0, rot=(0, 0, k.rng.uniform(-.05, .05)))
            for q in range(6):
                w = 23.0 / 6
                x = sx - 11.5 + w * (q + .5)
                chev = abs(q - 2.5) + .5
                on = int(chev + i) % 4 == 0
                k.flat("wood_paint_mint" if on else "wood_paint_navy", (w - .06, .10, .84), (x, y0 + .12, h + .42), skip="YzxX", grain=0)
            if k.rng.random() < .62:                            # seat cushions people left behind
                for q in range(k.rng.randint(1, 3)):
                    k.box((1.15, 1.1, .16), (sx + k.rng.uniform(-10.4, 10.4), y0 + .85, h + 1.08 + .045), k.pick("gold", "mint", "cream", "teal", "navy", "grape"), bevel=.06, rot=(0, 0, k.rng.uniform(-14, 14)))
            for q in range(7):
                k.flat("wood_warm", (.34, .16, .84), (sx - 11.5 + 23.0 * q / 6, y0 + .10, h + .42), skip="YzZ", grain=2)
            for s in (-1, 1):
                k.box((.16, 1.58, .92), (sx + s * 11.60, y0 + .81, h + .46), "wood_paint_mint" if i % 2 else "wood_paint_navy", bevel=.04, grain=1)
                k.dot("gold" if i % 2 else "mint", 0, 0, 0, .27, 10, M=T(sx + s * 11.715, y0 + .81, h + .48) @ (R("Z", 90) @ R("X", 90) if s > 0 else R("Z", -90) @ R("X", 90)))


@asset(18)
def gym_stand_frame(k):
    """Terraces, aisle steps and the painted stepped ends."""
    for i in range(8):
        h, y0 = tier(i)
        for a, b in ((-45, -15), (-15, 15), (15, 45)):
            k.flat("wood_dark", (b - a - .02, 1.86, 1.08 if i else .56), ((a + b) / 2, y0 + .93, h - (.54 if i else .28)), skip="zYxX", grain=0)
        for x in AISLE:
            k.box((4.5, .94, .54), (x, 35.89 + 1.86 * i, h + .27), "wood_warm", bevel=.05, grain=0)
            k.flat("gold", (4.44, .16, .05), (x, 35.89 + 1.86 * i - .37, h + .54 + .015), skip="zxXyY")
            k.flat("gold", (4.44, .16, .05), (x, y0 + .10, h + .015), skip="zxXyY")
    for s in (-1, 1):
        o = [(34.5, 0)]
        for i in range(8):
            h, y0 = tier(i)
            o += [(y0, h), (y0 + 1.86, h)]
        o += [(49.38, 0)]
        M = T(s * 45.03, 0, 0) @ (R("Z", 90) @ R("X", 90))
        k.plate(o, .10, "wood_paint_mint", M, bevel=.04, grain=1)
        for i in range(8):                                  # navy edge that follows the steps
            h, y0 = tier(i)
            for y1, y2, z1, z2 in ((y0 + .02, y0 + 1.86, h - .52, h - .02), (y0 + .02, y0 + .5, max(.05, h - 1.6), h - .5)):
                k.flat("navy", (.02, y2 - y1, z2 - z1), (s * 45.115, (y1 + y2) / 2, (z1 + z2) / 2), skip="yYzZ" + ("x" if s > 0 else "X"))
        N = T(s * 45.14, 0, 0) @ (R("Z", 90) @ R("X", 90) if s > 0 else R("Z", -90) @ R("X", 90))
        k.dot(P, s * 45.7, 2.8, .0, 1.9, 20, M=N, uv=BADGE)
        k.dot(P, s * 41.0, 1.55, .0, 1.15, 16, M=N, uv=STAR)


@asset(19)
def gym_stand_rail(k):
    """Sloping aisle rail in place at x = 0 of the +Y stand."""
    t = .5261181128313661
    M = T(0, 41.65, 5.96) @ R("X", math.degrees(t))
    k.push(M)
    n = "metal_navy"
    up = V((0, math.sin(t), math.cos(t)))
    k.tube([(0, -8.0, 1.29), (0, 8.0, 1.29)], .135, "metal_brass", 8)
    for z in (.92, -1.18):
        k.flat(n, (.13, 16.1, .22), (0, 0, z), grain=1)
    m = 24
    for i in range(m):
        y = -7.35 + 13.85 * i / (m - 1)
        a, b = V((0, y, -1.2)), V((0, y, -1.2)) + up * (2.1 / math.cos(t))
        if i % 6 == 0 or i == m - 1:
            k.beam(a - up * .5, V((0, y, -1.2)) + up * (2.5 / math.cos(t)), .20, .34, n, up=(1, 0, 0) if 0 else (0, 1, 0), flat=True)
        else:
            k.beam(a, b, .12, .34, "wood_paint_mint", up=(0, 1, 0), flat=True)
    k.pop()


@asset(20)
def gym_guard(k):
    """Painted barrier in front of the lower stand, one 24.32 stud piece round its own ground origin."""
    L = 24.32
    k.flat("metal_navy", (L - .3, .24, 2.75), (0, 0, 1.55), grain=0)
    for f in (0, 180):
        k.push(R("Z", f) @ R("X", 90))
        for i in range(3):
            w = (L - .5) / 3
            k.card(guard((i + (f > 0)) % 2), w - .12, 2.52, x=-L / 2 + .25 + w * (i + .5), y=1.60, z=.16)
        k.pop()
    for z, h in ((.17, .34), (3.0, .22)):
        k.box((L - .02, .37, h), (0, 0, z), "wood_warm", bevel=.06, grain=0)
    for i in range(4):
        x = -L / 2 + .20 + (L - .40) * i / 3
        k.box((.40, .38, 3.35), (x, 0, 1.68), "metal_navy", bevel=.07)
    k.tube([(-L / 2 + .02, 0, 3.41), (L / 2 - .02, 0, 3.41)], .17, "metal_brass", 8)


# =================================================================== hoop
@asset(21)
def gym_hoop(k):
    """Origin = centre of the support box on the floor, court towards -X. Padded pier, gold arm, balloon board."""
    a, b = 3.95, 3.59
    k.box((a - .04, b - .04, .9), (0, 0, .44), "metal_navy", bevel=.10)
    for z0, z1, c in ((.92, 3.6, "navy"), (3.62, 4.4, "cream"), (4.42, 6.22, "mint")):
        k.box((a, b, z1 - z0), (0, 0, (z0 + z1) / 2), c, bevel=.13)
    k.box((a, b, .40), (0, 0, 6.40), "wood_warm", bevel=.09, grain=1)
    for x in (-1.2, 1.2):                                   # bolted feet
        for s in (-1, 1):
            k.cyl((x, s * 1.70, .45), (x, s * 1.83, .45), .22, "metal_yellow", seg=8, bevel=0)
    F = R("Z", -90) @ R("X", 90)
    k.dot(P, 0, 2.28, 2.01, 1.05, 18, M=F, uv=STAR)
    for s in (-1, 1):
        k.dot(P, 0, 2.28, 1.83, 1.05, 18, M=R("Z", 90 + 90 * s) @ R("X", 90), uv=BADGE)
    Yl = "metal_yellow"
    bx = -5.55
    top = 13.3
    for s in (-1, 1):                                       # posts stay over the pier until 11.5, then reach out
        k.beam((-1.1, s * 1.0, 6.3), (-1.1, s * 1.0, top), .62, .72, Yl, up=(1, 0, 0), bevel=.09)
        k.beam((-1.2, s * 1.0, top - .2), (bx + .3, s * 1.0, 14.6), .58, .72, Yl, bevel=.09)
        k.beam((1.35, s * 1.0, 6.4), (-.9, s * 1.0, top + .1), .36, .46, "metal_navy", bevel=.06)
        k.beam((-.9, s * 1.0, top + .2), (bx + .3, s * 1.0, 17.6), .34, .42, "metal_navy", bevel=.06)
        k.cyl((-1.1, s * .55, top), (-1.1, s * 1.46, top), .52, "metal_navy", seg=12)
        k.cyl((-1.1, s * .5, top), (-1.1, s * 1.54, top), .20, Yl, seg=8)
    for z in (7.6, 10.2):
        k.beam((-1.1, -1.0, z), (-1.1, 1.0, z), .34, .42, "metal_navy", bevel=.06)
    # board
    k.push(T(bx, 0, 15.6) @ R("X", 1.2))
    k.box((.36, 10.2, 6.9), (0, 0, 0), "cream", bevel=.10)
    for z in (-3.35, 3.35):
        k.box((.60, 10.7, .55), (0, 0, z), "metal_navy", bevel=.09)
    for y in (-5.1, 5.1):
        k.box((.60, .55, 6.9), (0, y, 0), "metal_navy", bevel=.09)
    for (y, z, h, w) in ((0, -1.95, .28, 3.9), (0, 1.0, .28, 3.9), (-1.8, -.48, 3.2, .28), (1.8, -.48, 3.2, .28)):
        k.flat("teal", (.06, w, h), (-.20, y, z), skip="XyYzZ")
    k.dot(P, 0, 2.1, .215, .78, 14, M=F, uv=STAR)
    k.pop()
    # rim, bracket, net
    rx, rz, r = bx - 2.25, 13.15, 1.55
    k.box((.7, 1.5, .8), (bx - .45, 0, rz - .05), "metal_navy", bevel=.07)
    k.torus((rx, 0, rz), r, .15, Yl, 24, 7)
    m = 12
    rows = ((r, rz - .05), (1.18, rz - .55), (.98, rz - 1.05), (.90, rz - 1.5))
    for j in range(3):
        for i in range(m):
            for s in (-1, 1):
                a0, a1 = math.tau * (i + .5 * (j % 2)) / m, math.tau * (i + .5 * (j % 2) + .5 * s) / m
                p = [(rx + rows[j + q][0] * math.cos(t), rows[j + q][0] * math.sin(t), rows[j + q][1]) for q, t in ((0, a0), (1, a1))]
                k.tube(p, .05, "white", 3, caps=False)


# =================================================================== end wall furniture
def alcove(k, c, w=15.0, h=8.9, d=4.6, back="wood_paint_mint"):
    x0, x1 = c - w / 2 - .4, c + w / 2 + .4
    k.poly(back, [(x0, -.1), (x1, -.1), (x1, h + .3), (x0, h + .3)], (), -d)
    for s, x in ((-1, x0), (1, x1)):
        q = [(x, -.1, -d), (x, -.1, -.55), (x, h + .3, -.55), (x, h + .3, -d)]
        k.add(q, [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], back, grain=1)
    k.add([(x0, FZ, -d), (x1, FZ, -d), (x1, FZ, 0), (x0, FZ, 0)], [(3, 2, 1, 0)], "wood_warm", grain=0)
    k.add([(x0, h + .2, -d), (x1, h + .2, -d), (x1, h + .2, -.55), (x0, h + .2, -.55)], [(0, 1, 2, 3)], "wood_warm", grain=0)
    k.rim("wood_warm", [(c + x, y) for x, y in arch(w, 0, h - 1.1, 1.1, 8)][1:] + [(c - w / 2, 0)], .7, -.3, .32, close=False)


@asset(23)
def gym_lockers(k):
    c = -17.4
    k.push(EAST)
    alcove(k, c)
    n = 8
    w = 14.4 / n
    cols = ["navy", "gold", "mint", "navy", "cream", "teal", "navy", "gold"]
    k.box((14.7, .5, 2.2), (c, .25, -2.2), "wood_dark", bevel=.06, grain=0)
    for i in range(n):
        x = c - 7.2 + w * (i + .5)
        hh = 6.6 + k.rng.uniform(-.05, .05)
        k.push(T(x, .5, -2.25) @ R("Z", k.rng.uniform(-.35, .35)))
        opened = i == 4
        k.box((w - .05, hh, 2.0 if not opened else .1), (0, hh / 2, 0 if not opened else -.95), cols[i], bevel=.07)
        if opened:
            for s in (-1, 1):
                k.slab("cream", s * w / 2 - .06, s * w / 2 + .06, 0, hh, -.95, 1.0, bevel=.02)
            for yy in (.06, 4.9, hh - .06):
                k.slab("cream", -w / 2, w / 2, yy - .06, yy + .06, -.95, .95, bevel=.02)
            k.bball((0, 5.55, .1), .52, "mint", "navy", 20)
            k.box((1.0, 2.2, .3), (-.15, 3.5, -.4), "gold", bevel=.12, rot=(0, 0, 4))
            k.box((.9, .5, 1.2), (0, .4, .2), "navy", bevel=.14)
            k.push(T(w / 2 - .05, 0, 1.0) @ R("Y", -68))
            k.slab("cream", 0, w - .1, .05, hh - .05, -.06, .06, bevel=.03)
            k.card(poster(1), .8, 1.2, x=w / 2, y=4.2, z=-.09, M=None)
            k.pop()
        else:
            k.box((w - .30, hh - .35, .12), (0, hh / 2, 1.0), cols[i], bevel=.05)
            for q in range(3):
                k.flat("deep", (w * .5, .10, .04), (0, hh - .85 - .26 * q, 1.065), skip="z")
                k.flat("deep", (w * .5, .10, .04), (0, .75 + .26 * q, 1.065), skip="z")
            k.box((.16, .62, .22), (w * .30, hh * .50, 1.12), "metal_brass", bevel=.04)
            if i in (0, 3, 6):
                k.dot(P, -.1, hh * .68, 1.075, .42, 12, uv=(BADGE, STAR, BADGE)[i // 3])
        k.pop()
    for x, r, cc in ((c - 5.4, .62, "mint"), (c - 3.9, .62, "navy"), (c - 4.7, .55, "gold")):
        y = 7.12 + r if r > .6 else 8.2
        k.cyl((x, y, -3.1), (x, y, -1.3), r, cc, seg=12, bevel=.08)
    k.box((2.6, .9, 1.6), (c + 3.6, 7.55, -2.2), "cream", bevel=.08, rot=(0, 5, 0))
    k.box((2.7, .22, 1.7), (c + 3.6, 8.05, -2.2), "teal", bevel=.06, rot=(0, 5, 0))
    k.pop()


@asset(25)
def gym_ballroom(k):
    """Ball racks, folded mats and a rope basket in the equipment bay."""
    c = 17.4
    k.push(EAST)
    alcove(k, c)
    x0, x1 = c - 7.0, c + 1.4
    for x in (x0, (x0 + x1) / 2, x1):
        k.box((.35, 7.2, .4), (x, 3.6, -.9), "wood_warm", bevel=.06, grain=1)
        k.box((.35, 7.2, .4), (x, 3.6, -3.0), "wood_warm", bevel=.06, grain=1)
    combos = [("cream", "navy"), ("mint", "cream"), ("gold", "navy"), ("navy", "mint"), ("sky", "cream"), ("cream", "teal"), ("grape", "gold")]
    for j, y in enumerate((.9, 3.0, 5.1)):
        for z in (-.85, -3.0):
            k.box((x1 - x0 + .5, .34, .22), ((x0 + x1) / 2, y, z), "wood_warm", bevel=.05, grain=0)
        k.box((x1 - x0, .12, 2.0), ((x0 + x1) / 2, y - .12, -1.95), "wood_warm", bevel=.03, grain=0)
        for i in range(5):
            r = .76
            if (i + j) % 7 == 5:
                continue
            q = combos[(i * 3 + j * 2) % 7]
            k.bball((x0 + .95 + 1.62 * i, y + r - .02, -1.85 + k.rng.uniform(-.2, .2)), r - k.rng.uniform(0, .08), *q, tilt=k.rng.uniform(-60, 60))
    k.box((x1 - x0 + .7, .3, 2.6), ((x0 + x1) / 2, 7.3, -1.95), "wood_warm", bevel=.06, grain=0)
    for i, cc in enumerate(("navy", "mint", "navy", "gold", "mint", "navy", "cream")):
        k.box((4.7 + k.rng.uniform(-.2, .2), .62, 3.2), (c + 4.6 + k.rng.uniform(-.12, .12), .36 + .64 * i, -2.1), cc, bevel=.14)
    k.bball((c + 4.2, 5.55, -1.9), .82, "gold", "navy", 30)
    for i, cc in enumerate(("mint", "gold", "navy")):
        k.lathe([(.75, 0), (.75, .1), (.45, .12), (.12, 1.35), (0, 1.38)], cc, 10, T(c - 4.6 + 1.7 * i, 7.45, -1.9) @ R("X", -90))
    k.pop()


@asset(27)
def gym_trophies(k):
    """Trophy bay with warm shelves, on the rose window wall."""
    c = 17.4
    k.push(WEST)
    alcove(k, c, back="wood_paint_navy")
    for x in (-6.9, -2.3, 2.3, 6.9):
        k.box((.4, 7.9, 2.3), (c + x, 3.95, -1.9), "wood_paint_mint", bevel=.06, grain=1)
    for y in (1.9, 4.6, 7.4):
        k.box((14.2, .32, 2.5), (c, y, -1.85), "wood_warm", bevel=.06, grain=0)
    k.box((14.0, 1.8, 2.1), (c, .9, -1.85), "wood_paint_navy", bevel=.05, grain=0)
    for i in range(3):
        k.box((4.0, 1.25, .12), (c - 4.6 + 4.6 * i, .92, -.80), "wood_paint_mint", bevel=.05, grain=0)
        k.ball((c - 4.6 + 4.6 * i, .95, -.68), .16, "metal_brass", 8, 5)
    G = "metal_brass"

    def cup(x, y, s):
        k.push(T(x, y, -1.5) @ R("X", -90) @ S(s))
        k.cyl((0, 0, 0), (0, 0, .34), .55, "navy", seg=10, bevel=.04)
        k.lathe([(.36, .34), (.14, .5), (.12, .85), (.34, 1.05), (.58, 1.45), (.66, 1.95), (.60, 1.95), (.3, 1.3), (0, 1.25)], G, 12)
        for q in (-1, 1):
            k.tube([(q * .60, 0, 1.75), (q * .98, 0, 1.72), (q * .95, 0, 1.35), (q * .48, 0, 1.2)], .07, G, 5, caps=False)
        k.pop()

    def balloon(x, y, s, cc):
        k.push(T(x, y, -1.5) @ R("X", -90) @ S(s))
        k.cyl((0, 0, 0), (0, 0, .4), .5, "deep", seg=10, bevel=.04)
        k.cyl((0, 0, .4), (0, 0, 1.0), .06, G, seg=5, bevel=0, caps=(0, 0))
        k.lathe([(.05, .95), (.13, .90), (.06, 1.05), (.36, 1.35), (.62, 1.8), (.66, 2.15), (.50, 2.5), (.25, 2.68), (0, 2.73)], cc, 12, smooth=70)
        k.pop()
    for i, x in enumerate((-5.9, -4.6, -3.3)):
        cup(c + x, 4.76, (.80, 1.12, .78)[i])
    balloon(c, 2.06, .92, G)
    for i, x in enumerate((-1.25, 1.3)):
        cup(c + x, 4.76, 1.0 - .2 * i)
    for i, x in enumerate((3.4, 4.6, 5.8)):
        balloon(c + x, 4.76, (.8, .95, .75)[i], ("mint", G, "cream")[i])
    for i, x in enumerate((-5.7, -4.3)):
        k.bball((c + x, 2.06 + .7, -1.6), .70, ("cream", "mint")[i], ("navy", "gold")[i], 20)
    k.push(T(c - 3.1, 3.2, -1.4) @ R("X", -8))
    k.box((1.0, 1.9, .14), (0, 0, 0), "wood_warm", bevel=.04)
    k.card(poster(2), .8, 1.6, z=.11)
    k.pop()
    k.push(T(c + 4.6, 3.2, -1.5) @ R("X", -8))
    k.box((2.9, 2.0, .16), (0, 0, 0), "wood_warm", bevel=.05)
    k.card(poster(0), 1.3, 1.7, x=-.68, z=.12)
    k.card(poster(3), 1.2, 1.7, x=.70, z=.12)
    k.pop()
    k.tube([(c - 6.6, 7.1, -.75), (c + 6.6, 7.1, -.75)], .09, "bulb_warm", 6)
    k.pop()


@asset(29)
def gym_dress_score(k):
    """Pads behind the hoop, doors, scoreboard and posters on the +X wall."""
    k.push(EAST)
    pads(k)
    for s in (-1, 1):
        door(k, s * 41.5)
    # scoreboard: only dots, stars and balloons
    k.push(T(0, 25.0, 0) @ R("Z", -.8))
    k.box((14.6, 9.4, 1.3), (0, 0, .55), "metal_navy", bevel=.22)
    k.box((13.4, 8.2, .3), (0, 0, 1.18), "deep", bevel=.08)
    k.plate([(-7.6, 0), (7.6, 0), (6.4, 1.1), (3.4, 1.4), (2.2, 2.6), (0, 3.1), (-2.2, 2.6), (-3.4, 1.4), (-6.4, 1.1)], .9, "gold", T(0, 4.6, .6), bevel=.12)
    k.dot(P, 0, 6.0, 1.10, 1.25, 18, uv=STAR)
    for x in (-7.35, 7.35):
        k.box((.55, 9.6, 1.6), (x, 0, .7), "gold", bevel=.14)
    k.box((15.2, .55, 1.6), (0, -4.7, .7), "gold", bevel=.14)
    D = (".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###.")

    def grid(x0, rows, lit, col):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                on = ch == "#"
                k.dot(lit if on else col, x0 + .56 * i, 1.7 - .58 * j, 1.36 + .0 * on, .23, 7)
    dia = ("..#..", ".###.", "#####", "#####", ".###.", "..#..", "..#..")            # balloon made of lamps
    star = ("..#..", "..#..", "#####", ".###.", ".###.", "#...#", "#...#")
    grid(-5.75, dia, "bulb_warm", "navy")
    grid(3.5, star, "bulb_warm", "navy")
    for i in range(16):
        a = math.tau * i / 16
        k.dot("bulb_warm" if i < 11 else "navy", 1.75 * math.sin(a), .1 + 1.75 * math.cos(a), 1.36, .22, 7)
    k.dot(P, 0, .1, 1.37, 1.05, 14, uv=BADGE)
    for i in range(12):
        k.dot("mint" if i % 3 else "gold", -5.8 + 11.6 * i / 11, -3.2, 1.36, .26, 8)
    k.pop()
    for x in (-4.5, 4.5):
        k.beam((x, 30.2, .5), (x, 34.6, .5), .3, .3, "metal_navy", up=(0, 0, 1), flat=True)
    for i, (x, q) in enumerate(((-32.0, 0), (31.2, 1), (33.4, 3))):
        framed(k, x, 6.2 + .3 * (i % 2), q, 1.9 if i else 2.8)
    k.pop()


def pads(k):
    """Crash pads on the wall behind the hoop, round plaques on the piers above."""
    for i, x in enumerate((EPIER[0], EPIER[3])):
        k.cyl((x, 29.6, .4), (x, 29.6, .72), 1.45, "metal_brass", seg=20, bevel=.10)
        k.dot(P, x, 29.6, .76, 1.28, 18, uv=(BADGE, STAR)[i])
    for i in range(6):
        w = 14.6 / 6
        x = -7.3 + w * (i + .5)
        k.box((w - .06, 7.4 + k.rng.uniform(-.05, .05), .5), (x, 4.75, .17), ("navy", "mint")[i % 2], bevel=.16)
        k.dot("gold", x, 7.6, .43, .16, 7)
        k.dot("gold", x, 1.9, .43, .16, 7)


def framed(k, x, y, q, w):
    h = w * 1.5
    k.push(T(x, y, 0) @ R("Z", k.rng.uniform(-2, 2)))
    k.card(poster(q), w, h, z=.10)
    k.rim("wood_warm", [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], .22, .0, .20)
    k.pop()


def door(k, c):
    """Double doors with round lights and brass bars, painted sign above."""
    w, h = 4.05, 8.0
    k.box((9.4, .5, .5), (c, h + .25, .16), "wood_warm", bevel=.08, grain=0)
    for s in (-1, 1):
        k.box((.6, h, .46), (c + s * 4.4, h / 2, .14), "wood_warm", bevel=.08, grain=1)
        k.push(T(c + s * w / 2, 0, 0))
        k.box((w - .06, h - .05, .34), (0, h / 2, .08), "wood_paint_mint", bevel=.07, grain=1)
        k.box((w - .8, 2.3, .12), (0, 1.55, .25), "wood_paint_navy", bevel=.05, grain=0)
        k.rim("metal_brass", circle(.85, 0, 5.7, 16), .22, .2, .38)
        k.dot("bulb_warm", 0, 5.7, .28, .86, 16)
        k.box((w - 1.0, .22, .2), (0, 3.7, .36), "metal_brass", bevel=.05)
        k.pop()
    k.box((3.2, 1.3, .5), (c, h + 1.15, .20), "teal", bevel=.12)
    k.dot(P, c - .75, h + 1.15, .47, .52, 12, uv=STAR)
    k.add([(c + .1, h + .85, .47), (c + .7, h + .85, .47), (c + .7, h + .62, .47), (c + 1.3, h + 1.15, .47), (c + .7, h + 1.68, .47), (c + .7, h + 1.45, .47), (c + .1, h + 1.45, .47)], [(0, 1, 5, 6), (2, 3, 4)], "cream")


@asset(31)
def gym_dress_rose(k):
    """Pads, doors, wall bars, posters and climbing ropes on the rose window wall."""
    k.push(WEST)
    pads(k)
    for s in (-1, 1):
        door(k, s * 41.5)
    for i in range(4):                                      # wall bars
        c = -17.6 + (i - 1.5) * 3.9
        for s in (-1, 1):
            k.box((.42, 8.7, .48), (c + s * 1.72, 4.9, .20), "wood_warm", bevel=.07, grain=1)
        for j in range(11):
            k.tube([(c - 1.7, 1.0 + .78 * j, .24), (c + 1.7, 1.0 + .78 * j, .24)], .15, "wood_warm", 6, caps=False)
    for i, (x, q) in enumerate(((-32.0, 2), (31.0, 1), (33.4, 0))):
        framed(k, x, 6.2 + .3 * (i % 2), q, 2.6 if not i else 1.9)
    k.pop()


@asset(33)
def gym_ropes(k):
    """Climbing ropes and rings hung out of reach from a steel beam."""
    B = "metal_navy"
    for s in (-1, 1):
        x = s * 48.4
        k.box((.6, 22, .6), (x, s * 17.4, 30.6), B, bevel=.08)
        for e in (-10.4, 10.4):
            k.box((.45, .45, 4.0), (x, s * 17.4 + e, 32.7), B, bevel=.06)
    for i in range(4):
        y = -26.0 + 4.6 * i
        x = -48.4
        lo = (12.4, 14.2, 12.2, 13.4)[i]
        k.cyl((x, y, 30.0), (x, y, 30.6), .42, "metal_brass", seg=8)
        sway = .5 * (-1) ** i
        k.tube(smoothpath([(x, y, 30.2), (x + sway * .3, y + .1, 24), (x - sway * .3, y - .1, 18), (x, y, lo)], 8), .23, "sand", 6, caps=False)
        for z in (lo, lo + 3.6, lo + 7.2):
            k.ball((x, y, z), .48 if z > lo else .62, "sand" if z > lo else "mint", 8, 5)
    for i in range(3):
        y = 11.6 + 5.8 * i
        for s in (-1, 1):
            k.tube([(48.4, y + s * .95, 30.3), (48.4, y + s * .95, 16.0)], .09, "gold", 4, caps=False)
            k.torus((48.4, y + s * .95, 15.0), .78, .16, "honey", 14, 6, M=R("Z", 14 * s) @ R("Y", 90))


@asset(35)
def gym_pennants(k):
    """Championship pennants under a truss, printed on both sides. Hung at x = 0."""
    ys = [-31.5 + 10.5 * i for i in range(7)]
    for i, y in enumerate(ys):
        top = arcz(y) - .75
        w, h = 5.2, 7.6
        k.push(T(k.rng.uniform(-.1, .1), y, top) @ R("X", k.rng.uniform(-1.3, 1.3)))
        k.tube([(0, -w / 2 - .35, 0), (0, w / 2 + .35, 0)], .14, "wood_warm", 6)
        for s in (-1, 1):
            k.ball((0, s * (w / 2 + .4), 0), .22, "wood_warm", 6, 4)
        o = [(-.5, .5), (-.5, -.30), (0, -.5), (.5, -.30), (.5, .5)]
        for f in (90, -90):
            k.push(R("Z", f) @ R("X", 90))
            k.card(pennant((i * 3 + 1) % 4 if f > 0 else (i + 2) % 4), w, h, y=-h / 2, z=.03, shape=o)
            k.pop()
        k.pop()


@asset(37)
def gym_sconces(k):
    """Brass wall lamps and small flags on one long wall."""
    k.push(NORTH)
    for x in TRUSS:
        k.box((.7, 1.3, .3), (x, 13.4, .50), "metal_brass", bevel=.08)
        k.tube(smoothpath([(x, 13.3, .6), (x, 13.1, 1.5), (x, 13.9, 1.9)], 5), .11, "metal_brass", 6, caps=False)
        k.lathe([(.0, 1.35), (.35, 1.28), (.75, .75), (.95, .05), (.86, .05), (.62, .65), (0, .95)][::-1], "metal_brass", 12, T(x, 13.3, 1.9) @ R("X", -90))
        k.ball((x, 13.55, 1.9), .42, "bulb_warm", 8, 6)
    cols = ("navy", "gold", "mint", "cream", "teal")
    for b in range(6):
        a0, a1 = (-WX + .3 if not b else TRUSS[b - 1] + 1.3), (WX - .3 if b == 5 else TRUSS[b] - 1.3)
        pt = lambda t: (a0 + (a1 - a0) * t, 13.6 - 4 * .95 * t * (1 - t), .44)
        k.tube([pt(t / 8) for t in range(9)], .05, "sand", 4, caps=False)
        n = 9
        for i in range(n):
            p, q = pt((i + .12) / n), pt((i + .88) / n)
            m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 - 1.45, .50)
            k.add([p, m, q], [(0, 1, 2)], cols[(i + b) % 5])
    k.pop()


@asset(39)
def gym_mats(k):
    """Thin exercise mats for the empty floor corners (under the .4 stud limit)."""
    for i in range(4):
        k.box((8.4, 2.9, .14), (0, -4.6 + 3.0 * i, .05), ("mint", "navy", "cream", "teal")[i], bevel=.06, rot=(0, 0, k.rng.uniform(-.5, .5)))


# =================================================================== the hill outside
@asset(41)
def gym_town(k):
    """Hillside houses. Origin at the foot, faces -Y (towards the hall), about 130 wide. Backdrop only."""
    r = k.rng
    mats = ["stucco_yellow", "stucco_teal", "stucco_violet", "stucco_cream"]
    prev = 0
    for row, (y, base, n) in enumerate(((20, 2, 9), (34, 13, 8), (50, 24, 8))):
        for i in range(n):
            w = r.uniform(11, 14.5)
            x = (i - (n - 1) / 2) * 14.6 + r.uniform(-1.5, 1.5) + 5 * (row % 2)
            h = r.uniform(12, 19)
            d = 11
            m = (prev + r.choice((1, 2, 3))) % 4
            prev = m
            k.push(T(x, y, base) @ R("Z", r.uniform(-5, 5)) @ R("Y", r.uniform(-1.4, 1.4)))
            k.flat(mats[m], (w, d, h + 12), (0, d / 2, h / 2 - 6), skip="zYZ", grain=2)
            col = r.choice(("navy", "teal", "brown", "sand"))
            if r.random() < .68:
                q = r.uniform(3, 4.6)
                e = .8
                vs = [(-w / 2 - e, -e, h), (w / 2 + e, -e, h), (w / 2 + e, d, h), (-w / 2 - e, d, h), (-w / 2 - e, d / 2, h + q), (w / 2 + e, d / 2, h + q)]
                k.add(vs, [(0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4), (1, 0, 3, 2)], col)
                k.box((1.5, 1.5, 3.2), (w * .25, d * .3, h + q * .7), "sand", bevel=.12)
            else:
                k.box((w + .8, d + .6, .9), (0, d / 2, h + .2), "cream", bevel=.12)
                k.cyl((-w * .2, d * .4, h + .6), (-w * .2, d * .4, h + 3.4), 1.6, "sky", seg=10)
            nx = 2 if w < 12.5 else 3
            for a in range(nx):
                for b in range(2):
                    wx, wz = (a - (nx - 1) / 2) * w / (nx + .2), h - 3.6 - 5.4 * b
                    k.box((2.5, .3, 3.3), (wx, -.05, wz), "cream", bevel=.06)
                    k.flat("window_warm" if r.random() < .45 else "deep", (1.8, .1, 2.6), (wx, -.24, wz), skip="xXzZY")
                    if r.random() < .5:
                        for s in (-1, 1):
                            k.flat(col if col != "sand" else "teal", (1.0, .2, 3.3), (wx + s * 1.85, -.10, wz), skip="YzZ")
            k.pop()
    for i in range(13):
        x = -72 + 12 * i + r.uniform(-3, 3)
        s = r.uniform(3.4, 5.2)
        k.ball((x, 13 + r.uniform(-2, 2), 8 + r.uniform(0, 5)), s, "green", 8, 6, M=S(1, 1, 1.2) @ R("Z", r.uniform(0, 90)))


if __name__ == "__main__":
    dd.reset()
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n, fn in A.items():
        if not want or any(n == w or n == "gym_" + w for w in want):
            fn()
