"""Classroom assets. tools/rebuild/blender.sh art/rebuild/src/build_classroom.py [-- name name ...]
Room pieces are modelled in room space (Blender: +Y = teaching wall, +X = windows, floor top z = 0).
Furniture is modelled round its own collision box; see tools/rebuild/check_room.py."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_classroom_kit import *  # noqa: E402,F403
from build_classroom_kit import CKit, P, FRONT, REAR, LEFT, RIGHT, LX, RX, FY, RY, CZ, CLOCK, GLOBE, SW, T, R, S, V, dd  # noqa: E402
from build_classroom_kit import drawing, export, panel, poster, smoothpath  # noqa: E402

A = {}


def asset(seed=1):
    def deco(fn):
        def go():
            k = CKit(seed)
            e = fn(k)
            return export(k, fn.__name__, extra=e if isinstance(e, dict) else None)
        A[fn.__name__] = go
        return fn
    return deco


BAYS = (-31.2, -10.4, 10.4, 31.2)
POSTS = (-20.8, 0, 20.8)


# =================================================================== shell
@asset(3)
def cls_floor_main(k):
    k.flat("cls_floor", (71.9, 83.9, .35), (0, 0, -.175), skip="xXyYz")
    # dark border boards, .045 proud of the parquet
    for x0, x1, y0, y1, g in ((-35.6, 35.6, 40.3, 41.6, 0), (-35.6, 35.6, -41.6, -40.3, 0)):
        n = 7
        w = (x1 - x0) / n
        for i in range(n):
            k.box((w - .03, y1 - y0, .10), (x0 + w * (i + .5), (y0 + y1) / 2, -.005), "wood_dark", bevel=.03, grain=0)


def skirting(k, x0, x1, mat="wood_dark", h=.95, d=.13):
    n = max(1, round((x1 - x0) / 11))
    w = (x1 - x0) / n
    for i in range(n):
        k.box((w - .02, h, d + .1), (x0 + w * (i + .5), h / 2, d / 2 - .05), mat, bevel=.05, grain=0)


def wainscot(k, x0, x1, h, mat, cap="wood_warm", d=.10):
    k.flat(mat, (x1 - x0, h, d), ((x0 + x1) / 2, h / 2, d / 2 - .06), skip="xXyYz", grain=1)
    m = round((x1 - x0) / 1.9)                                      # separate boards, each with its own grain, slightly uneven
    b = (x1 - x0) / m
    for i in range(m):
        k.box((b - .05, h, .12), (x0 + b * (i + .5), h / 2, d - .06 + k.rng.uniform(-.02, .02)), mat, bevel=.035, grain=1)
    n = max(1, round((x1 - x0) / 9))
    w = (x1 - x0) / n
    for i in range(n):
        s = k.rng.uniform(-.35, .35)
        k.box((w - .015, .42, .34), (x0 + w * (i + .5), h + k.rng.uniform(-.03, .03), .13), cap, bevel=.07, grain=0, rot=(0, 0, s))


def posts(k, xs, top=CZ, mat="wood_dark"):
    for x in xs:
        k.box((1.25, top, .42), (x + k.rng.uniform(-.06, .06), top / 2, .10), mat, bevel=.09, grain=1, jitter=.03)
        k.box((1.7, .8, .55), (x, .42, .10), mat, bevel=.09, grain=0)
        k.box((1.7, .55, .60), (x, top - 2.15, .12), mat, bevel=.09, grain=0)


@asset(5)
def cls_wall_front(k):
    k.push(FRONT)
    k.flat("stucco_dusk", (72, 18, .6), (0, 9, -.3), skip="xXyYz", dens=.8)
    wainscot(k, -35.7, 35.7, 4.3, "wood_warm")
    skirting(k, -35.7, 35.7)
    k.box((71.4, .7, .5), (0, 17.65, .1), "wood_dark", bevel=.08, grain=0)
    k.pop()


@asset(6)
def cls_wall_left(k):
    k.push(LEFT)
    k.flat("stucco_cream", (84, 18, .6), (0, 9, -.3), skip="xXyYz", dens=.8)
    wainscot(k, -41.7, 41.7, 6.2, "wood_paint_blue")
    skirting(k, -41.7, 41.7)
    posts(k, (-41.1,) + POSTS + (41.1,))
    k.box((83.4, .7, .5), (0, 17.65, .1), "wood_dark", bevel=.08, grain=0)
    k.pop()


@asset(7)
def cls_wall_rear(k):
    k.push(REAR)                                    # local x = -room x
    k.flat("stucco_cream", (72, 18, .6), (0, 9, -.3), skip="xXyYz", dens=.8)
    dx, dw, dh = -24.5, 7.2, 10.6                   # door
    wainscot(k, -35.7, dx - dw / 2 - .5, 6.2, "wood_paint_blue")
    wainscot(k, dx + dw / 2 + .5, 35.7, 6.2, "wood_paint_blue")
    skirting(k, -35.7, dx - dw / 2 - .5)
    skirting(k, dx + dw / 2 + .5, 35.7)
    k.box((71.4, .7, .5), (0, 17.65, .1), "wood_dark", bevel=.08, grain=0)
    # door: painted boards, honey casing, round window, kick plate
    k.push(T(dx, 0, 0) @ R("Z", .5))
    k.slab("wood_paint_teal", -dw / 2, -.04, .1, dh, -.05, .12, .06, grain=1)
    k.slab("wood_paint_teal", .04, dw / 2, .1, dh, -.05, .12, .06, grain=1)
    for s in (-1, 1):
        k.box((.85, dh + .5, .42), (s * (dw / 2 + .32), dh / 2, .1), "wood_warm", bevel=.10, grain=1)
        for yy, h in ((2.7, 3.3), (8.55, 2.9)):
            for q in (-1, 1):
                k.box((.32, h, .16), (s * dw / 4 + q * 1.15, yy, .16), "wood_paint_teal", bevel=.06, grain=1)
                k.box((2.62, .32, .17), (s * dw / 4, yy + q * h / 2, .16), "wood_paint_teal", bevel=.06, grain=0)
        k.box((3.1, .8, .06), (s * dw / 4, .62, .15), "metal_brass", bevel=.02)
        k.cyl((s * .55, 4.6, .12), (s * .55, 4.6, .42), .16, "metal_brass", seg=8)
        k.box((.2, 1.7, .18), (s * .55, 5.1, .42), "metal_brass", bevel=.07)
        k.torus((s * dw / 4, 8.6, .17), .92, .13, "metal_brass", 18, 6)
        k.cyl((s * dw / 4, 8.6, .10), (s * dw / 4, 8.6, .16), .92, "window_warm", seg=18, bevel=0, caps=(0, 1))
    k.box((dw + 2.3, .95, .55), (0, dh + .55, .14), "wood_warm", bevel=.12, grain=0)
    k.pop()
    k.pop()


ARCH = [(-1 + 2 * i / 14) for i in range(15)]
SILL, SPRING, RISE, HW = 5.75, 12.7, 3.0, 7.6


def arch_pts(hw=HW, spring=SPRING, rise=RISE, n=14):
    return [(hw * math.cos(math.pi * (1 - i / n)), spring + rise * math.sin(math.pi * (1 - i / n)) ** .86) for i in range(n + 1)]


@asset(8)
def cls_wall_windows(k):
    k.push(RIGHT)                                   # local x = -room y
    D = 1.7
    half = 10.4
    for b in BAYS:
        ar = arch_pts()
        x0, x1 = b - half, b + half
        if b == BAYS[0]:
            x0 = -42
        if b == BAYS[-1]:
            x1 = 42

        def face(pts):
            k.add([(p[0], p[1], 0) for p in pts], [tuple(range(len(pts)))], "stucco_cream", uvo=(0, 0), dens=.8, smooth=20)
        face([(x0, 0), (x1, 0), (x1, SILL), (x0, SILL)])
        face([(x0, SILL), (b - HW, SILL), (b - HW, SPRING), (x0, SPRING)])
        face([(b + HW, SILL), (x1, SILL), (x1, SPRING), (b + HW, SPRING)])
        # spandrels: fan from the wall top to the arch
        for i in range(14):
            p, q = ar[i], ar[i + 1]
            xa = x0 if i == 0 else b + p[0]
            xb = x1 if i == 13 else b + q[0]
            face([(b + p[0], p[1]), (b + q[0], q[1]), (xb, 18), (xa, 18)])
        face([(x0, SPRING), (b - HW, SPRING), (x0, 18)])
        face([(b + HW, SPRING), (x1, SPRING), (x1, 18)])
        # reveals
        loop = [(b - HW, SILL)] + [(b + p[0], p[1]) for p in ar] + [(b + HW, SILL)]
        vs = [(x, y, z) for x, y in loop for z in (0, -D)]
        fs = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(loop) - 1)]
        c = V((b, 11, -D / 2))
        out = []
        for f in fs:
            p = [V(vs[i]) for i in f]
            out.append(f if (p[1] - p[0]).cross(p[2] - p[0]).dot(c - p[0]) > 0 else f[::-1])
        k.add(vs, out, "stucco_cream", smooth=50)
    wainscot(k, -41.7, -35.2, 5.2, "wood_paint_blue")
    wainscot(k, 35.2, 41.7, 5.2, "wood_paint_blue")
    # sill board bridging the gap behind the cubbies
    for i in (0, 6):                                                # past the cubbies the sill stays inside the reveal
        k.box((6.6, .42, 1.9), ((-38.4, 38.4)[i > 0], 5.52, -.70), "wood_warm", bevel=.09, grain=0)
    for i in range(5):
        k.box((14.0, .42, 3.1), (-35.1 + 14.04 * (i + .5), 5.52 + k.rng.uniform(-.02, .02), -.22), "wood_warm", bevel=.09, grain=0)
    k.box((83.4, .7, .5), (0, 17.65, .1), "wood_dark", bevel=.08, grain=0)
    posts(k, (-41.1, 41.1))
    k.pop()


@asset(9)
def cls_windows(k):
    """Teal arched frames, one set for all four bays, and the panes."""
    k.push(RIGHT)
    m = "wood_paint_teal"
    for b in BAYS:
        k.push(T(b, 0, -1.0) @ R("Z", k.rng.uniform(-.35, .35)))
        ar = arch_pts(HW - .22, SPRING, RISE - .22)
        for s in (-1, 1):
            k.box((.62, SPRING - SILL + .3, .7), (s * (HW - .24), (SPRING + SILL) / 2, 0), m, bevel=.10, grain=1)
        for p, q in zip(ar, ar[1:]):
            d = V((q[0] - p[0], q[1] - p[1], 0))
            k.box((d.length + .12, .6, .7), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0), m, bevel=.09, grain=0, rot=(0, 0, math.degrees(math.atan2(d.y, d.x))))
        k.box((HW * 2, .66, .8), (0, SILL + .3, 0), m, bevel=.10, grain=0)
        k.box((HW * 2, .56, .62), (0, 12.35, 0), m, bevel=.10, grain=0)
        k.box((HW * 2, .30, .36), (0, 9.2, 0), m, bevel=.07, grain=0)
        for x in (-3.75, 0, 3.75):
            t = 12.7 + RISE * math.sqrt(1 - (x / HW) ** 2) - .3
            w = .52 if x == 0 else .34
            k.box((w, t - SILL, .55 if x == 0 else .4), (x, (t + SILL) / 2, 0), m, bevel=.08, grain=1)
        k.box((.22, .9, .2), (.45, 8.3, .32), "metal_brass", bevel=.05)
        loop = [(-HW, SILL)] + arch_pts() + [(HW, SILL)]
        k.add([(x, y, -.06) for x, y in loop], [tuple(range(len(loop)))], "glass_window", smooth=20)
        k.pop()
    k.pop()


@asset(10)
def cls_curtains(k):
    k.push(RIGHT)
    for b in BAYS:
        k.cyl((b - 9.7, 16.75, .42), (b + 9.7, 16.75 + k.rng.uniform(-.08, .08), .42), .13, "metal_brass", seg=8, bevel=0)
        for s in (-1, 1):
            k.ball((b + s * 9.8, 16.75, .42), .27, "metal_brass", 8, 5)
            k.push(T(0, 0, .02))
            k.curtain(b + s * 9.6, 5.95, 16.7, 3.0, -s, n=12)
            k.pop()
    k.pop()


@asset(11)
def cls_ceiling(k):
    k.flat("wood_dark", (72, 84, .4), (0, 0, CZ + .32), skip="xXyYZ", grain=0)
    for j in range(32):                                             # planks run with the windows, joints hidden over the beams
        w = 71.6 / 32
        for i, (y0, y1) in enumerate(((-41.8, -20.8), (-20.8, 0), (0, 20.8), (20.8, 41.8))):
            k.flat("wood_paint_cream", (w - .07, y1 - y0, .12), (-35.8 + w * (j + .5), (y0 + y1) / 2, CZ + .06 + k.rng.uniform(-.025, .0)), skip="yYZ", grain=1)


def beam(k, p0, p1, w, h, seg=3, bow=.10, mat="wood_dark"):
    p0, p1 = V(p0), V(p1)
    ax = 0 if abs(p1.x - p0.x) > abs(p1.y - p0.y) else 1
    for i in range(seg):
        a, b = p0.lerp(p1, i / seg), p0.lerp(p1, (i + 1) / seg)
        za, zb = -bow * math.sin(math.pi * i / seg), -bow * math.sin(math.pi * (i + 1) / seg)
        L = (b - a).length
        c = (a + b) / 2 + V((0, 0, (za + zb) / 2))
        sl = math.degrees(math.atan2(zb - za, L))
        size = (L + .02, w, h) if ax == 0 else (w, L + .02, h)
        k.box(size, c, mat, bevel=.12, grain=ax, rot=(0, -sl, 0) if ax == 0 else (sl, 0, 0))


@asset(12)
def cls_beams(k):
    for y in POSTS:
        beam(k, (-35.6, y, 17.3), (35.6, y, 17.3), 1.35, 1.5, 4, .16)
        for s, x in ((1, LX), (-1, RX)):
            a, b = V((x + s * .3, y, 13.4)), V((x + s * 4.0, y, 16.75))
            d = b - a
            k.box((d.length, .75, .75), (a + b) / 2, "wood_dark", bevel=.1, grain=0, rot=(0, -math.degrees(math.atan2(d.z, d.x)), 0))
            k.cyl((x + s * 4.1, y - .75, 17.0), (x + s * 4.1, y + .75, 17.0), .2, "metal_brass", seg=8)
    for x in (-23, 0, 23):
        for i in range(4):
            y0 = -41.6 + 20.8 * i
            beam(k, (x, y0 + .65, 17.62), (x, y0 + 20.15, 17.62), .8, .75, 2, .05)


@asset(13)
def cls_pendant(k):
    """Origin = ceiling rose. Shade rim at -3.3."""
    k.cyl((0, 0, -.5), (0, 0, 0), .45, "metal_brass", r1=.55, seg=12)
    k.cyl((0, 0, -2.0), (.03, .02, -.45), .06, "metal_brass", seg=6, bevel=0, caps=(0, 0))
    k.cyl((0, 0, -2.25), (0, 0, -1.75), .30, "metal_brass", r1=.18, seg=12)
    prof = [(1.72, -3.32), (1.66, -3.12), (1.28, -2.72), (.75, -2.35), (.32, -2.16), (.22, -2.1)]
    k.lathe(prof, "metal_navy", seg=24)
    k.lathe([(1.62, -3.30), (1.72, -3.36), (1.80, -3.30), (1.72, -3.24)], "metal_brass", seg=24, smooth=80)
    k.lathe([(r - .05, z - .04) for r, z in prof][::-1], "metal_brass", seg=24)
    k.ball((0, 0, -2.95), .46, "bulb_warm", 14, 8)
    return {"lights": [{"pos": [0, -3.6, 0], "color": "#FFBE78"}]}


# =================================================================== furniture that fills a collision box
@asset(20)
def cls_desk(k):
    """Box: top 5.04 x 2.94, z 2.97 to 3.33. Legs at +-2.05, +-1.05. Open underneath: players slide through."""
    k.box((5.06, 2.96, .30), (0, 0, 3.178), "wood_warm", bevel=.12, grain=0)
    k.box((4.92, 2.82, .12), (0, 0, 2.99), "metal_navy", bevel=.04)
    # tray, open at the pupil's side (-Y)
    k.box((3.9, .10, .52), (0, 1.12, 2.70), "metal_navy", bevel=.03)
    k.box((3.9, 2.2, .08), (0, .05, 2.46), "metal_navy", bevel=.03)
    for s in (-1, 1):
        k.box((.10, 2.2, .52), (s * 1.92, .05, 2.70), "metal_navy", bevel=.03)
        for t in (-1, 1):
            k.cyl((s * 2.07, t * 1.06, .12), (s * 2.03, t * 1.04, 2.95), .165, "metal_navy", r1=.19, seg=10, bevel=0, caps=(0, 0))
            k.cyl((s * 2.06, t * 1.06, 0), (s * 2.06, t * 1.06, .26), .22, "metal_navy", r1=.19, seg=10, bevel=.04, caps=(0, 1))
        k.box((.16, 2.1, .16), (s * 2.08, 0, .75), "metal_navy", bevel=.05)


def rrect(w, h, r, n=4, crown=0):
    out = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            x, y = cx + r * math.cos(a), cy + r * math.sin(a)
            out.append((x, y + (crown * (1 - (2 * x / w) ** 2) if y > 0 else 0)))
    return out


def chair(k, shell):
    """Seat box 2.31 x 2.184, z 1.75 to 2.03. Back box at y -.966, z 2.1 to 3.78."""
    n = 6
    # dished seat: a small grid that stays within .08 of the box top
    W, D = 2.33, 2.18
    vs, fs = [], []
    for j in range(n + 1):
        for i in range(n + 1):
            u, v = i / n * 2 - 1, j / n * 2 - 1
            e = max(abs(u), abs(v))
            sq = 1 - .09 * (abs(u) * abs(v)) ** 4
            z = 2.02 - .10 * (1 - u * u) * (1 - v * v) - (.05 * max(0, v) ** 4) - .02 * e ** 8
            vs.append((u * W / 2 * sq, v * D / 2 * sq, z))
    top = len(vs)
    vs += [(x, y, 1.765 - .03 * (z - 2)) for x, y, z in vs]
    for j in range(n):
        for i in range(n):
            a = j * (n + 1) + i
            q = (a, a + 1, a + n + 2, a + n + 1)
            fs.append(q)
    fs.append(tuple(top + i for i in ([j * (n + 1) for j in range(n + 1)] + [n * (n + 1) + i for i in range(1, n + 1)] + [j * (n + 1) + n for j in range(n - 1, -1, -1)] + [i for i in range(n - 1, 0, -1)])))
    rim = [i for i in range(n + 1)] + [j * (n + 1) + n for j in range(1, n + 1)] + [n * (n + 1) + i for i in range(n - 1, -1, -1)] + [j * (n + 1) for j in range(n - 1, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        fs.append((top + a, top + b, b, a))
    k.add(vs, fs, shell, smooth=60)
    # back: two moulded bands with a hand slot between them
    back = T(0, -.966, 0) @ R("X", 90)
    k.plate([(x, y + 2.62) for x, y in rrect(2.28, .92, .22, 3)], .20, shell, back, bevel=.07, smooth=50)
    k.plate([(x, y + 3.50) for x, y in rrect(2.32, .48, .20, 3, .06)], .24, shell, back, bevel=.08, smooth=50)
    for s in (-1, 1):
        k.box((.42, .19, .62), (s * .92, -.966, 3.18), shell, bevel=.06)
        r = .085
        k.tube(smoothpath([(s * 1.02, -1.02, 3.3), (s * 1.02, -.98, 2.2), (s * .98, -.62, 1.74), (s * .98, .5, 1.72), (s * .99, .86, 1.45), (s * 1.06, .98, .06)], 9), r, "metal_steel", 6)
        k.tube([(s * .98, -.55, 1.74), (s * 1.06, -1.0, .06)], r, "metal_steel", 6)
        for y in (.98, -1.0):
            k.cyl((s * 1.06, y, 0), (s * 1.06, y, .2), .14, "metal_steel", r1=.11, seg=8, bevel=0)
    k.cyl((-1.0, -.78, .95), (1.0, -.78, .95), .06, "metal_steel", seg=6, bevel=0, caps=(0, 0))


@asset(21)
def cls_chair_yellow(k):
    chair(k, "metal_yellow")


@asset(22)
def cls_chair_teal(k):
    chair(k, "metal_teal")


def paper_stack(k, x, y, z, w=1.2, h=1.5, rot=0, art=None, n=3):
    for i in range(n):
        k.ink = "white" if i % 2 else "cream"
        k.push(T(x, y, z + .025 + .045 * i) @ R("Z", rot + k.rng.uniform(-7, 7)))
        k.flat(P, (w, h, .045), (0, 0, 0), skip="z")
        if i == n - 1 and art is not None:
            k.card(P, drawing(art), w * .92, w * .92, z=.055)
        k.pop()


def flatbook(k, x, y, z, w, d, h, rot, col):
    k.push(T(x, y, z) @ R("Z", rot))
    k.box((w, d, h * .22), (0, 0, h * .11), col, bevel=.02)
    k.flat("cream", (w - .10, d - .08, h * .62), (-.02, 0, h * .5), skip="zZ")
    k.box((w, d, h * .22), (0, 0, h * .89), col, bevel=.02)
    k.flat(col, (.06, d, h * .7), (-w / 2 + .03, 0, h * .5), skip="zZ")
    k.pop()


def pencil(k, p, d, L, col, r=.06):
    p, d = V(p), V(d).normalized()
    k.cyl(p, p + d * L * .82, r, col, seg=6, bevel=0, caps=(1, 0))
    k.cyl(p + d * L * .82, p + d * L, r, "card", r1=.012, seg=6, bevel=0, caps=(0, 0))


def pot(k, x, y, z, col, n=5, r=.26, h=.62):
    k.lathe([(0, 0), (r * .86, 0), (r, .06), (r, h), (r - .05, h), (r - .06, h * .5), (0, h * .5)], col, 12, T(x, y, z))
    for i in range(n):
        a = i * 6.283 / n + k.rng.random()
        pencil(k, (x + .08 * math.cos(a), y + .08 * math.sin(a), z + h * .5), (.22 * math.cos(a), .22 * math.sin(a), 1), k.rng.uniform(.75, 1.05),
               k.pick("red", "yellow", "blue", "green", "orange", "grape"), .045)


TOPZ = 3.3285


@asset(23)
def cls_desk_stuff_a(k):
    flatbook(k, -1.35, .35, TOPZ, 1.5, 1.15, .26, 8, "red")
    flatbook(k, -1.28, .38, TOPZ + .26, 1.3, 1.0, .2, -6, "teal")
    paper_stack(k, .75, -.25, TOPZ, 1.25, 1.5, -7, 0)
    pencil(k, (1.75, -.75, TOPZ + .06), (-.1, 1, 0), 1.2, "yellow")


@asset(24)
def cls_desk_stuff_b(k):
    pot(k, 1.85, .95, TOPZ, "teal")
    paper_stack(k, -.35, -.3, TOPZ, 1.5, 1.5, 6, 3)
    for i, c in enumerate(("red", "blue", "green")):
        k.push(T(1.35 + .1 * i, -.6 + .28 * i, TOPZ + .055) @ R("Z", 40 * i - 20))
        k.cyl((-.3, 0, 0), (.3, 0, 0), .055, c, seg=6, bevel=0)
        k.pop()


@asset(25)
def cls_desk_stuff_c(k):
    # open exercise book, ruler, apple
    for s in (-1, 1):
        k.push(T(-.2 + s * .62, -.2, TOPZ + .06) @ R("Y", s * 3))
        k.flat("navy", (1.26, 1.62, .03), (0, 0, -.035), skip="z")
        k.flat("white", (1.2, 1.54, .07), (0, 0, .015), skip="z")
        k.pop()
    k.card(P, drawing(4), 1.0, 1.0, .43, -.2, TOPZ + .155, 0)
    k.push(T(-1.9, .1, TOPZ + .025) @ R("Z", 78))
    k.flat("yellow", (1.9, .26, .05), (0, 0, 0), skip="z")
    k.pop()
    k.lathe([(0, .04), (.16, 0), (.30, .16), (.32, .34), (.20, .52), (.06, .47), (0, .42)], "green", 10, T(1.85, .8, TOPZ), smooth=70)
    k.cyl((1.85, .8, TOPZ + .42), (1.9, .82, TOPZ + .66), .03, "card", seg=5, bevel=0)


@asset(26)
def cls_teacher_desk(k):
    """Box: top 8 x 3.4, z 2.97 to 3.33. Legs +-3.3, +-1.25. Open underneath."""
    k.box((8.02, 3.42, .30), (0, 0, 3.178), "wood_warm", bevel=.12, grain=0)
    k.box((7.5, 2.9, .22), (0, 0, 2.95), "wood_dark", bevel=.05, grain=0)
    k.box((7.0, .18, .72), (0, 1.32, 2.58), "wood_dark", bevel=.05, grain=0)
    for i, x in enumerate((-2.25, 0, 2.25)):                      # shallow drawers on the teacher's side, one pulled out a little
        o = .0 if i != 2 else .22
        k.box((2.05, 2.3, .56), (x, -.10 - o, 2.62), "wood_warm", bevel=.06, grain=0)
        k.torus((x, -1.27 - o, 2.60), .17, .045, "metal_brass", 10, 5, M=R("X", 90), arc=360)
    for s in (-1, 1):
        k.box((.18, 2.5, .72), (s * 3.42, 0, 2.58), "wood_dark", bevel=.05, grain=1)
        for t in (-1, 1):
            k.lathe([(.12, 0), (.20, .05), (.23, .22), (.15, .42), (.20, 1.1), (.24, 1.9), (.17, 2.12), (.25, 2.24), (.25, 2.9)], "wood_dark", 10, T(s * 3.3, t * 1.25, 0))


@asset(27)
def cls_teacher_stuff(k):
    z = TOPZ
    flatbook(k, 2.55, .45, z, 1.7, 1.3, .34, 6, "maroon")
    flatbook(k, 2.6, .5, z + .34, 1.55, 1.2, .28, -9, "gold")
    flatbook(k, 2.5, .42, z + .62, 1.35, 1.05, .24, 3, "pine")
    k.lathe([(0, .04), (.18, 0), (.33, .17), (.35, .36), (.22, .55), (.07, .5), (0, .45)], "red", 12, T(2.45, .4, z + .86), smooth=70)
    k.cyl((2.45, .4, z + 1.3), (2.52, .42, z + 1.58), .035, "card", seg=5, bevel=0)
    pot(k, -.9, .95, z, "red", 6, .30, .7)
    paper_stack(k, .45, -.35, z, 1.5, 1.9, 4, 1, 5)
    pencil(k, (1.45, -1.0, z + .06), (.15, 1, 0), 1.2, "red")
    # brass desk bell
    k.lathe([(.42, 0), (.44, .08), (.36, .10), (.34, .16), (.28, .34), (.14, .44), (.05, .46), (.05, .56), (0, .58)], "metal_brass", 14, T(-2.0, -.8, z), smooth=50)
    # mug
    k.lathe([(0, 0), (.26, 0), (.28, .05), (.28, .55), (.23, .55), (.22, .42), (0, .42)], "white", 12, T(-1.2, -.6, z))
    k.torus((-1.52, -.6, z + .3), .15, .045, "white", 10, 5, M=R("X", 90))


def globe(k, x, y, z, r=1.15):
    k.lathe([(0, 0), (.62 * r, 0), (.64 * r, .10), (.30 * r, .22), (.10 * r, .30), (.10 * r, .55 * r)], "metal_brass", 14, T(x, y, z))
    k.push(T(x, y, z + 1.55 * r) @ R("Y", 23))
    k.torus((0, 0, 0), 1.13 * r, .06, "metal_brass", 22, 6, M=R("X", 90) @ R("Z", -100), arc=200)
    n, m = 20, 11
    vs, fs, us = [], [], []
    u0, v0, u1, v1 = GLOBE
    for j in range(m + 1):
        t = math.pi * j / m
        for i in range(n + 1):
            a = 6.2832 * i / n
            vs.append((r * math.sin(t) * math.cos(a), r * math.sin(t) * math.sin(a), -r * math.cos(t)))
            us.append((u0 + (u1 - u0) * i / n, v0 + (v1 - v0) * j / m))
    for j in range(m):
        for i in range(n):
            a = j * (n + 1) + i
            q = [a, a + 1, a + n + 2, a + n + 1]
            if j == 0:
                q = [a, a + n + 2, a + n + 1]
            elif j == m - 1:
                q = [a, a + 1, a + n + 1]
            fs.append(q)
    k.add(vs, fs, P, uvs=[[us[i] for i in f] for f in fs], raw=True, normals=[V(p) for p in vs])
    k.pop()


@asset(28)
def cls_globe(k):
    globe(k, 0, 0, 0, 1.25)


@asset(29)
def cls_bench(k):
    """Seat box 8 x 3, z 1.6 to 2.2. Legs at +-3."""
    k.box((8.0, 3.0, .34), (0, 0, 1.79), "wood_warm", bevel=.10, grain=0)
    for x in (-1.99, 1.99):
        k.box((4.0, 2.98, .30), (x, 0, 2.05), "fabric_navy", bevel=.09)
    for s in (-1, 1):
        k.box((.42, 2.35, 1.62), (s * 3, 0, .81), "wood_dark", bevel=.08, grain=2)
        k.box((.60, 2.54, .24), (s * 3, 0, .12), "wood_dark", bevel=.06, grain=1)


def ring(k, r0, r1, z, col, n=48, M=None):
    vs = []
    for i in range(n):
        a = 6.28318 * i / n
        w = 1 + .006 * math.sin(a * 5)
        for r, zz in ((r1, z - .045), (r1 - .06, z), (r0, z)):
            vs.append((r * w * math.cos(a), r * w * math.sin(a), zz))
    fs = []
    for i in range(n):
        j = (i + 1) % n
        for q in range(2):
            fs.append((3 * i + q, 3 * j + q, 3 * j + q + 1, 3 * i + q + 1))
    k.add(vs, fs, col, M, smooth=60)


@asset(30)
def cls_rug(k):
    """Round story rug, 6.6 radius, .16 thick at most. Rings overlap by a step of .04, never coplanar."""
    ring(k, 0, 6.6, .040, "navy", 56)
    ring(k, 0, 5.75, .075, "cream", 52)
    ring(k, 0, 5.25, .110, "teal", 48)
    ring(k, 0, 3.0, .145, "yellow", 36)
    for i in range(12):                                          # cream triangles round the teal ring
        a = i * 30
        k.push(R("Z", a) @ T(0, 4.1, .145))
        k.add([(-.62, -.55, 0), (.62, -.55, 0), (0, .75, 0)], [(0, 1, 2)], "cream")
        k.pop()
    for i in range(30):                                          # tassels
        k.push(R("Z", i * 12 + 3) @ T(0, 6.72, .02))
        k.flat("cream", (.16, .42, .035), (0, 0, 0), skip="z")
        k.pop()


# ---- casework. Front looks to +Y, origin on the floor under the box centre
def carcass(k, W, D, H, cols, rows, mat="wood_warm", t=.26, plinth=.38, back=None, top=True):
    """Panels whose outer faces lie on the box. cols/rows are fractions. Returns the open cells (x0, x1, z0, z1)."""
    f = D / 2
    if top:
        k.box((W, D + .10, t + .06), (0, .04, H - (t + .06) / 2), mat, bevel=.08, grain=0)
    k.box((W - .06, D - .16, plinth), (0, -.03, plinth / 2), "wood_dark", bevel=.04, grain=0)
    k.flat(back or mat, (W - .1, .1, H - .2), (0, -f + .06, H / 2), skip="xXzZy", grain=0)
    z0, z1 = plinth, H - t - .05
    xs = [-W / 2 + t]
    iw = W - 2 * t - t * .7 * (len(cols) - 1)
    out = []
    for s in (-1, 1):
        k.box((t, D - .02, H - t - .04), (s * (W / 2 - t / 2), 0, (H - t - .04) / 2), mat, bevel=.05, grain=2)
    x = -W / 2 + t
    xsp = []
    for i, c in enumerate(cols):
        xsp.append((x, x + c * iw))
        x += c * iw + t * .7
        if i < len(cols) - 1:
            k.box((t * .7, D - .12, z1 - z0 + .06), (x - t * .35, -.02, (z0 + z1) / 2), mat, bevel=.04, grain=2)
    k.box((W - 2 * t + .02, D - .12, t * .8), (0, -.02, z0 + t * .4), mat, bevel=.04, grain=0)
    ih = z1 - z0 - t * .8 * len(rows)
    z = z0 + t * .8
    zsp = []
    for i, r in enumerate(rows):
        zsp.append((z, z + r * ih))
        z += r * ih + t * .8
        if i < len(rows) - 1:
            k.box((W - 2 * t + .02, D - .14, t * .8), (0, -.03, z - t * .4), mat, bevel=.04, grain=0, rot=(0, k.rng.uniform(-.3, .3), 0))
    return [(a, b, c, d) for c, d in zsp for a, b in xsp]


def binbox(k, x0, x1, z0, z1, y, d, col, fill=.88):
    """Storage tub with a lip and a scooped handle; front face at y."""
    w, h = x1 - x0 - .12, (z1 - z0) * fill
    c = ((x0 + x1) / 2, y - d / 2, z0 + h / 2)
    k.ink = col
    k.box((w, d, h), c, P, bevel=.10, taper=(1.0, 1.0))
    k.box((w + .06, d * .98, h * .16), (c[0], y - d / 2 + .02, z0 + h * .94), P, bevel=.05)
    k.ink = "navy"
    k.box((w * .36, .05, h * .16), (c[0], y + .0, z0 + h * .66), P, bevel=.02)
    k.ink = "cream"
    k.box((w * .5, .05, h * .22), (c[0], y + .0, z0 + h * .32), P, bevel=.02)


STW, STD, STH = 6.8, 4.0, 3.6


@asset(31)
def cls_storage_doors(k):
    k.box((STW, STD + .12, .34), (0, .03, STH - .17), "wood_warm", bevel=.09, grain=0)
    k.box((STW - .06, STD - .14, STH - .3), (0, -.05, (STH - .3) / 2), "wood_warm", bevel=.04, grain=0)
    k.box((STW - .02, STD - .3, .36), (0, .0, .18), "wood_dark", bevel=.04, grain=0)
    f = STD / 2
    w = 2.12
    for i in (-1, 0, 1):
        x = i * 2.2
        a = k.rng.uniform(-.7, .7)
        k.push(T(x, f - .14, 1.80) @ R("Y", a))
        k.box((w, .14, 2.66), (0, 0, 0), "wood_paint_teal", bevel=.05, grain=2)
        for s in (-1, 1):
            k.box((.30, .12, 2.62), (s * (w / 2 - .17), .08, 0), "wood_paint_teal", bevel=.05, grain=2)
            k.box((w - .5, .12, .30), (0, .08, s * 1.15), "wood_paint_teal", bevel=.05, grain=0)
        k.ball((w * .30 * (-1 if i > 0 else 1), .12, .25), .14, "wood_dark", 8, 5)
        k.pop()


@asset(32)
def cls_storage_books(k):
    cells = carcass(k, STW, STD, STH, (.5, .5), (.5, .5), back="wood_dark")
    for i, (x0, x1, z0, z1) in enumerate(cells):
        if i == 2:
            binbox(k, x0, (x0 + x1) / 2, z0, z1, STD / 2 - .1, 1.6, "yellow")
            binbox(k, (x0 + x1) / 2, x1, z0, z1, STD / 2 - .1, 1.6, "teal")
        else:
            k.books(x0, x1, STD / 2 - .10, z0, z1 - z0, 1.5)


@asset(33)
def cls_storage_trays(k):
    cells = carcass(k, STW, STD, STH, (.25, .25, .25, .25), (.34, .33, .33), back="wood_dark")
    cols = ["blue", "teal", "yellow", "navy", "teal", "cream", "orange", "teal", "yellow", "green", "blue", "pine"]
    for (x0, x1, z0, z1), c in zip(cells, cols):
        binbox(k, x0, x1, z0, z1, STD / 2 - .08, 1.7, c, .84)


def backpack(k, x, y, z, w, h, col, col2):
    """Bag whose front is at y."""
    k.push(T(x, y - .55, z))
    k.box((w, 1.0, h), (0, 0, h / 2), col, bevel=.24, taper=(.82, .8))
    k.box((w * .72, .30, h * .42), (0, .42, h * .28), col2, bevel=.11)
    k.box((w * .9, 1.02, .06), (0, 0, h * .66), "navy", bevel=.02)
    k.tube(smoothpath([(-.2, 0, h - .08), (-.17, 0, h + .16), (.17, 0, h + .16), (.2, 0, h - .08)], 6), .05, "navy", 5)
    k.pop()


CBW, CBD, CBH = 10.0, 2.5, 5.3


def boots(k, x, y, z, col):
    for s in (-1, 1):
        k.push(T(x + s * .26, y - .5, z))
        k.box((.40, .46, 1.0), (0, -.22, .52), col, bevel=.12)
        k.box((.42, .92, .40), (0, .02, .22), col, bevel=.14)
        k.box((.44, .96, .10), (0, .02, .05), "navy", bevel=.03)
        k.pop()


def cubby(k, plan):
    cells = carcass(k, CBW, CBD, CBH, (.25, .25, .25, .25), (.54, .46), back="wood_dark")
    f = CBD / 2 - .10
    for (x0, x1, z0, z1), p in zip(cells, plan):
        c = (x0 + x1) / 2
        if p[0] == "bin":
            binbox(k, x0, x1, z0, z1, f, 1.7, p[1], .86)
        elif p[0] == "bag":
            backpack(k, c, f, z0, 1.75, min(1.95, z1 - z0 - .25), p[1], p[2])
        elif p[0] == "books":
            k.books(x0, x1, f, z0, (z1 - z0) * .9, 1.4)
        elif p[0] == "boots":
            k.box((x1 - x0 - .1, 2.0, .12), (c, 0, z0 + .06), "card", bevel=.03)
            boots(k, c - .5, f, z0 + .12, p[1])
            boots(k, c + .55, f - .1, z0 + .12, p[2])


@asset(34)
def cls_cubby_a(k):
    cubby(k, [("bag", "navy", "yellow"), ("boots", "yellow", "red"), ("bag", "teal", "cream"), ("bin", "orange"),
              ("books",), ("bin", "teal"), ("bin", "blue"), ("books",)])


@asset(35)
def cls_cubby_b(k):
    cubby(k, [("bin", "teal"), ("bag", "blue", "orange"), ("books",), ("bag", "green", "yellow"),
              ("bin", "yellow"), ("books",), ("bin", "teal"), ("bin", "navy")])


def bookcase(k, W, seed_items):
    D, H = 2.4, 10.0
    n = 3 if W < 12 else 4
    cells = carcass(k, W, D, H, [1 / n] * n, (.27, .25, .25, .23), mat="wood_warm", t=.36, plinth=.6, back="wood_dark")
    k.box((W + .16, .3, .42), (0, D / 2 - .04, H - .24), "wood_warm", bevel=.10, grain=0)
    f = D / 2 - .10
    for i, (x0, x1, z0, z1) in enumerate(cells):
        it = seed_items.get(i)
        c = (x0 + x1) / 2
        if it is None:
            k.books(x0, x1, f, z0, (z1 - z0) * .92, 1.45)
        elif it[0] == "bin":
            m = (x0 + x1) / 2
            binbox(k, x0, m, z0, z1, f, 1.7, it[1], .74)
            binbox(k, m, x1, z0, z1, f, 1.7, it[2], .74)
        elif it[0] == "half":
            k.books(x0, c - .1, f, z0, (z1 - z0) * .92, 1.45, True)
            if it[1] == "dog":
                dog(k, (c + x1) / 2 + .1, 0, z0, .62)
            elif it[1] == "jar":
                jars(k, c + .5, .3, z0, 2)
            elif it[1] == "art":
                k.push(T((c + x1) / 2 + .05, f - .3, z0 + .85) @ R("X", 80) @ R("Z", 180) @ R("Z", 180))
                k.box((1.45, 1.6, .12), (0, 0, 0), "wood_dark", bevel=.04)
                k.card(P, drawing(it[2]), 1.2, 1.2, 0, 0, .08)
                k.pop()


def dog(k, x, y, z, s, col="blue"):
    """Balloon dog ornament. Blue on purpose: nothing red, round and shiny may stand near the play space."""
    k.push(T(x, y, z) @ S(s))

    def link(a, b, r):
        a, b = V(a), V(b)
        k.push(align_mid(a, b))
        L = (b - a).length
        k.lathe([(0, -L / 2), (r * .6, -L * .42), (r, -L * .2), (r, L * .2), (r * .6, L * .42), (0, L / 2)], col, 10, smooth=80)
        k.pop()
    link((-.75, 0, 1.25), (.75, 0, 1.25), .34)
    for sx in (-1, 1):
        for sy in (-1, 1):
            link((sx * .72, sy * .22, 1.2), (sx * .80, sy * .34, 0), .22)
    link((-.80, 0, 1.2), (-.95, 0, 2.1), .22)
    link((-.85, 0, 2.05), (-1.75, 0, 1.95), .27)
    for sy in (-1, 1):
        link((-.85, sy * .08, 2.05), (-.6, sy * .3, 2.95), .18)
    link((.78, 0, 1.35), (1.25, 0, 2.3), .16)
    k.pop()


def align_mid(a, b):
    from build_props_common import align
    return align((a + b) / 2, b - a)


def jars(k, x, y, z, n=3):
    for i in range(n):
        h, r = k.rng.uniform(.7, 1.05), k.rng.uniform(.26, .34)
        c = k.pick("red", "yellow", "teal", "blue", "orange", "green")
        k.lathe([(0, 0), (r, 0), (r + .02, .08), (r + .02, h * .8), (r * .8, h * .9), (r * .8, h)], c, 12, T(x + i * .72, y + .12 * (i % 2), z), smooth=40)
        k.cyl((x + i * .72, y + .12 * (i % 2), z + h), (x + i * .72, y + .12 * (i % 2), z + h + .16), r * .9, "card", seg=12)


@asset(36)
def cls_bookcase_front(k):
    bookcase(k, 11, {1: ("bin", "teal", "yellow"), 5: ("half", "dog"), 6: ("half", "art", 2), 10: ("half", "jar")})
    # on top: boxes and a rolled map
    z = 10.0
    k.box((2.6, 1.7, 1.5), (-3.6, 0, z + .75), "card", bevel=.06, rot=(0, 0, 5))
    k.box((2.72, 1.8, .4), (-3.6, 0, z + 1.42), "teal", bevel=.06, rot=(0, 0, 5))
    k.box((2.0, 1.5, 1.05), (-1.1, .1, z + .53), "navy", bevel=.06, rot=(0, 0, -7))
    for i in range(3):
        k.cyl((1.0 + .1 * i, -.6 + .5 * i, z + .28 + .0 * i), (4.9 - .4 * i, -.35 + .42 * i, z + .28), .26, ("cream", "white", "cream")[i], seg=10)
        k.torus((2.6, -.5 + .46 * i, z + .28), .27, .05, "red", 10, 4, M=R("Y", 90))


@asset(37)
def cls_bookcase_rear(k):
    bookcase(k, 13, {0: ("bin", "blue", "yellow"), 2: ("bin", "teal", "orange"), 6: ("half", "jar"), 9: ("half", "art", 0), 15: ("half", "dog")})
    z = 10.0
    globe(k, 3.6, 0, z, .95)
    k.box((2.8, 1.7, 1.2), (-4.2, 0, z + .6), "card", bevel=.06, rot=(0, 0, -4))
    k.box((2.9, 1.8, .35), (-4.2, 0, z + 1.1), "maroon", bevel=.06, rot=(0, 0, -4))
    for i, c in enumerate(("teal", "gold", "red", "navy")):
        flatbook(k, -.6, 0, z + .32 * i, 1.9 - .1 * i, 1.3, .3, (-6, 9, -2, 14)[i], c)


# =================================================================== wall dressing
@asset(40)
def cls_chalkboard(k):
    k.push(FRONT)
    w = 8.3
    y0, y1 = 5.0, 13.3
    c = (y0 + y1) / 2
    k.box((3 * w + 2.2, y1 - y0 + 1.2, .22), (0, c, .06), "wood_dark", bevel=.06, grain=0)
    for i in range(3):
        k.push(T((i - 1) * (w + .32), c + (.0, -.05, .06)[i], .20) @ R("Z", (-.55, 0, .7)[i]))
        k.card("cls_board", panel(i), w, w, z=.03)
        for s in (-1, 1):
            k.box((w + .5, .42, .28), (0, s * (w / 2 + .05), .02), "wood_warm", bevel=.08, grain=0)
            k.box((.42, w + .5, .30), (s * (w / 2 + .05), 0, .02), "wood_warm", bevel=.08, grain=1)
        k.pop()
    k.box((3 * w + 1.6, .22, .46), (0, y0 - .42, .25), "wood_warm", bevel=.07, grain=0)
    k.box((3 * w + 1.6, .30, .10), (0, y0 - .30, .46), "wood_warm", bevel=.03, grain=0)
    for i, col in enumerate(("white", "yellow", "pink", "white", "teal", "white", "orange")):
        x = -9.5 + i * .8 + k.rng.uniform(-.15, .15)
        k.cyl((x, y0 - .24, .34), (x + k.rng.uniform(.35, .55), y0 - .24, .36), .065, col, seg=6, bevel=0)
    for x, col in ((3.0, "navy"), (10.2, "maroon")):
        k.box((1.1, .34, .36), (x, y0 - .14, .32), "card", bevel=.05)
        k.box((1.1, .14, .38), (x, y0 - .26, .32), col, bevel=.04)
    for (x, y, r, d) in ((11.2, 11.9, 6, 0), (-12.0, 7.2, -8, 4)):      # notes held by magnets
        k.card(P, drawing(d), 1.7, 1.7, x, y, .40, r, .10)
        k.cyl((x, y + .72, .36), (x, y + .72, .48), .15, "red", seg=10, bevel=.03, caps=(0, 1))
    k.pop()


def framed(k, i, x, y, w, rot=0, frame="wood_dark"):
    h = w * 1.5
    k.push(T(x, y, 0) @ R("Z", rot))
    if frame:
        for s in (-1, 1):
            k.box((w + .7, .38, .26), (0, s * (h / 2 + .12), .12), frame, bevel=.07, grain=0)
            k.box((.38, h + .5, .24), (s * (w / 2 + .12), 0, .12), frame, bevel=.07, grain=1)
        k.card("cls_posters", poster(i), w, h, z=.08)
    else:
        k.card("cls_posters", poster(i), w, h, z=.06, curl=.10)
        for s in (-1, 1):
            k.push(T(s * (w / 2 - .22), h / 2 - .2, .13) @ R("Z", s * -40))
            k.flat(("yellow", "teal")[s > 0], (.95, .34, .03), (0, 0, 0), skip="z")
            k.pop()
    k.pop()


def tacked(k, i, x, y, s, rot, col="red", z=.06):
    k.card(P, drawing(i), s, s, x, y, z, rot, .07)
    a = math.radians(rot + 90)
    k.cyl((x + math.cos(a) * s * .43, y + math.sin(a) * s * .43, z), (x + math.cos(a) * s * .43, y + math.sin(a) * s * .43, z + .13), .09, col, seg=8, bevel=0, caps=(0, 1))


@asset(41)
def cls_dress_front(k):
    k.push(FRONT)
    framed(k, 0, -19.2, 9.6, 5.6, -1.2)
    framed(k, 4, -28.4, 9.3, 5.2, 1.5)
    framed(k, 3, 18.0, 9.8, 4.6, 1.0, None)
    # clock over the board
    k.lathe([(0, 0), (1.62, 0), (1.70, .12), (1.62, .34), (1.40, .38), (1.34, .22)], "metal_brass", 28, T(0, 15.55, .02))
    u = CLOCK
    n = 28
    vs = [(1.36 * math.cos(6.28318 * i / n), 15.55 + 1.36 * math.sin(6.28318 * i / n), .25) for i in range(n)]
    um, vm, ur = (u[0] + u[2]) / 2, (u[1] + u[3]) / 2, (u[2] - u[0]) / 2
    k.add(vs, [tuple(range(n))], P, uvs=[[(um + ur * math.cos(6.28318 * i / n), vm + ur * math.sin(6.28318 * i / n)) for i in range(n)]], raw=True)
    k.pop()


@asset(42)
def cls_dress_left(k):
    k.push(LEFT)                                                    # x = room y
    framed(k, 1, 33.8, 11.6, 5.4, 1.1)
    framed(k, 5, 25.6, 11.4, 4.6, -1.4)
    # wall map on a roller
    k.push(T(10.4, 11.4, 0) @ R("Z", .8))
    k.card(P, GLOBE, 14.6, 7.0, z=.14, n=6)
    for s in (-1, 1):
        k.box((14.9, .22, .10), (0, s * 3.45, .12), "white", bevel=.03)
        k.cyl((-7.9, s * 3.7, .24), (7.9, s * 3.7, .24), .24, "wood_dark", seg=10)
        for q in (-1, 1):
            k.ball((q * 8.0, s * 3.7, .24), .32, "metal_brass", 8, 5)
    k.pop()
    framed(k, 2, -5.4, 11.4, 4.9, -1.0)
    framed(k, 0, -14.4, 11.5, 5.2, 1.3, None)
    # drawings pegged on a line
    pts = smoothpath([(-22.2, 13.6, .22), (-31, 12.5, .22), (-40.4, 13.8, .22)], 12)
    k.tube(pts, .045, "white", 4)
    for i in range(5):
        p = pts[1 + 2 * i] if i < 5 else pts[-2]
        s = 2.75
        k.card(P, drawing((i * 2 + 1) % 5), s, s, p.x, p.y - s / 2 - .02, .20, k.rng.uniform(-3, 3), .12)
        for q in (-.8, .8):
            k.box((.16, .5, .16), (p.x + q, p.y - .05, .24), "yellow" if i % 2 else "red", bevel=.03)
    k.pop()


@asset(43)
def cls_dress_rear(k):
    k.push(REAR)                                                    # x = -room x
    # pin board with children's art, over the reading corner
    k.push(T(6.0, 11.0, 0) @ R("Z", -.6))
    k.box((17.0, 7.0, .14), (0, 0, .06), "card", bevel=.03)
    for s in (-1, 1):
        k.box((17.6, .42, .28), (0, s * 3.5, .12), "wood_dark", bevel=.07, grain=0)
        k.box((.42, 7.2, .28), (s * 8.5, 0, .12), "wood_dark", bevel=.07, grain=1)
    for i in range(10):
        x, y = -6.7 + (i % 5) * 3.35 + k.rng.uniform(-.2, .2), 1.62 - (i // 5) * 3.2 + k.rng.uniform(-.12, .12)
        s = 2.7
        k.flat(("teal", "blue", "yellow", "navy", "orange", "green")[i % 6], (s + .3, s + .3, .03), (x, y, .16), skip="z", M=None)
        tacked(k, (i * 3 + i // 5) % 5, x, y, s, k.rng.uniform(-4, 4), ("red", "yellow", "teal")[i % 3], .21)
    k.pop()
    # coat rail
    k.box((12.6, .75, .22), (-11.6, 6.95, .16), "wood_warm", bevel=.08, grain=0)
    items = (("coat", "blue"), ("bag", "yellow"), ("coat", "teal"), ("coat", "yellow"), ("bag", "blue"), ("coat", "navy"))
    for i, (kind, col) in enumerate(items):
        x = -17.0 + i * 2.15
        k.cyl((x, 6.95, .2), (x, 7.0, .36), .10, "metal_brass", seg=8, bevel=0)
        k.ball((x, 7.02, .38), .15, "metal_brass", 8, 5)
        a = k.rng.uniform(-3, 3)
        k.push(T(x, 6.95, .22) @ R("Z", a))
        if kind == "coat":
            o = [(-.28, .05), (.28, .05), (.72, -.35), (.98, -2.0), (.66, -2.12), (.58, -1.2), (.72, -3.0), (-.72, -3.0), (-.58, -1.2), (-.66, -2.12), (-.98, -2.0), (-.72, -.35)]
            k.plate(o, .36, col, bevel=.13, back=False, smooth=50)
            k.box((.07, 2.7, .05), (0, -1.6, .20), "navy", bevel=.02)
            k.torus((0, -.05, .1), .26, .09, "cream", 10, 5)
        else:
            k.box((1.5, 1.8, .42), (0, -1.75, .02), col, bevel=.18, taper=(1, 1))
            k.box((1.05, .8, .2), (0, -2.05, .20), "orange" if col == "yellow" else "red", bevel=.07)
            for s in (-1, 1):
                k.tube([(s * .45, -.95, .05), (s * .12, 0, .08)], .06, "navy", 5)
        k.pop()
    k.pop()


@asset(44)
def cls_bunting(k):
    """Three swags of paper flags along X (61 studs), hung just under a beam."""
    n = 11
    for x0, x1, sag in ((-34.6, -12.2, 2.3), (-12.2, 12.2, 1.7), (12.2, 34.6, 2.2)):
        f = lambda t: V((x0 + (x1 - x0) * t, .12 * math.sin(t * 9), -sag * 4 * t * (1 - t)))
        k.tube([f(i / 12) for i in range(13)], .05, "white", 4)
        for i in range(n):
            t = (i + .5) / n
            a, b = f(t - .036), f(t + .036)
            c = (a + b) / 2 + V((0, k.rng.uniform(-.2, .2), -1.75))
            m = (a + b) / 2 + V((0, .14, -.45))
            k.add([a, b, c, m], [(0, 3, 1), (0, 2, 3), (3, 2, 1), (1, 3, 0), (3, 2, 0), (1, 2, 3)], ("blue", "cream", "teal", "yellow")[(i + int(x0 > 0)) % 4], smooth=20)


def leafpot(k, h, n, wide, col="terracotta", trail=False):
    """Clay pot with big folded leaves. Two materials only."""
    r = .30 * h if h < 2.4 else .74
    k.lathe([(0, 0), (r * .72, 0), (r * .78, .06), (r * .98, r * 1.25), (r * 1.12, r * 1.27), (r * 1.12, r * 1.55), (r * .96, r * 1.55), (r * .92, r * 1.36), (0, r * 1.40)], col, 16, smooth=35)
    for i in range(n):
        a = i * 2.39996 + k.rng.uniform(-.2, .2)
        f = i / max(1, n - 1)
        d = V((math.cos(a), math.sin(a), 0))
        L = (h - r * 1.4) * (1.02 - .42 * f)
        lean = (.18 + .75 * f) * wide
        base = d * r * .25 + V((0, 0, r * 1.36))
        tip = base + d * L * lean + V((0, 0, L * (1 - .45 * f * wide)))
        mid = base.lerp(tip, .5) + V((0, 0, L * .16)) - d * L * .06
        path = smoothpath([base, mid, tip, tip + d * L * .16 * wide - V((0, 0, L * .12 * wide))], 7)
        w = L * (.11 if wide < .8 else .20)
        k.blade(path, [w * .22, w * .30, w * .85, w * 1.1, w * .95, w * .5, 0], side=V((-d.y, d.x, 0)), cup=.35, thick=.02, across=2)


@asset(45)
def cls_plant_big(k):
    leafpot(k, 4.0, 15, 1.05)


@asset(46)
def cls_plant_tall(k):
    leafpot(k, 3.3, 11, .5)


# =================================================================== things on top of the casework
def flask(k, x, y, z, s, col, kind=0):
    k.push(T(x, y, z) @ S(s))
    if kind == 0:
        k.lathe([(0, 0), (.62, 0), (.68, .08), (.22, 1.02), (.22, 1.5), (.30, 1.56)], "glass_window", 14)
        k.lathe([(0, .05), (.58, .05), (.60, .12), (.38, .58), (0, .58)], col, 14)
    else:
        k.lathe([(0, 0), (.2, 0), (.42, .12), (.60, .42), (.42, .84), (.18, 1.0), (.18, 1.5), (.26, 1.56)], "glass_window", 14)
        k.lathe([(0, .05), (.38, .13), (.55, .42), (.50, .56), (0, .56)], col, 14)
        k.torus((0, 0, .06), .42, .07, "card", 12, 5)
    k.pop()


@asset(50)
def cls_science(k):
    """For a low storage top (4 deep, 6.8 wide). Origin on the top, front +Y."""
    flask(k, -2.6, .55, 0, 1.0, "teal", 0)
    flask(k, -1.35, -.2, 0, .85, "orange", 1)
    flask(k, -2.2, -.95, 0, .7, "grape", 0)
    # microscope
    k.push(T(.35, .1, 0) @ R("Z", 25))
    k.box((1.0, 1.5, .2), (0, 0, .1), "navy", bevel=.07)
    k.box((.3, .32, 1.7), (0, -.5, 1.0), "navy", bevel=.09, rot=(-8, 0, 0))
    k.box((.8, .8, .12), (0, .12, .82), "metal_brass", bevel=.03)
    k.push(T(0, -.12, 1.75) @ R("X", 24))
    k.cyl((0, 0, -.7), (0, 0, .75), .21, "navy", seg=12)
    k.cyl((0, 0, .75), (0, 0, 1.05), .16, "metal_brass", seg=12)
    k.cyl((0, 0, -.95), (0, 0, -.7), .12, "metal_brass", seg=10)
    k.pop()
    for s in (-1, 1):
        k.cyl((s * .15, -.5, 1.25), (s * .33, -.5, 1.25), .17, "metal_brass", seg=10)
    k.pop()
    # brass lamp that lights the corner
    k.push(T(-.55, -1.15, 0))
    k.lathe([(0, 0), (.58, 0), (.6, .1), (.2, .2), (.09, .3), (.08, 2.7)], "metal_brass", 14, smooth=45)
    k.push(T(0, .12, 2.75) @ R("X", -14))
    k.lathe([(1.05, -.55), (.98, -.4), (.55, .25), (.3, .42), (0, .46)], "metal_brass", 18)
    k.lathe([(.26, .40), (.5, .22), (.93, -.42), (1.05, -.55)], "metal_brass", 18)
    k.ball((0, 0, -.22), .30, "bulb_warm", 12, 7)
    k.pop()
    k.pop()
    # papier mache volcano
    prof = [(1.35, 0), (1.05, .45), (.62, 1.05), (.38, 1.45), (.24, 1.42), (0, 1.25)]
    k.lathe(prof, "card", 14, T(2.25, -.35, .06), smooth=55, wob=lambda a, i, r, z: (r * (1 + .08 * math.sin(3 * a + i)), z))
    k.box((3.0, 3.0, .12), (2.25, -.35, .06), "green", bevel=.04, rot=(0, 0, 6))
    for a in (.3, 2.2, 4.4):
        k.tube([(2.25 + r * math.cos(a + .2 * i), -.35 + r * math.sin(a + .2 * i), z + .05) for i, (r, z) in enumerate(((.25, 1.5), (.48, 1.32), (.70, 1.02), (.98, .62)))], [.12, .13, .11, .06], "red", 6)
    k.lathe([(.36, 1.42), (.36, 1.54), (0, 1.58)], "orange", 12, T(2.25, -.35, .06))


@asset(51)
def cls_tops_a(k):
    pot(k, -2.7, .9, 0, "red", 6, .42, .95)
    pot(k, -1.8, .4, 0, "teal", 5, .36, .8)
    for i, c in enumerate(("blue", "yellow", "red")):
        flatbook(k, .1, -.2, .34 * i, 1.9 - .15 * i, 1.4, .32, (4, -8, 12)[i], c)
    dog(k, 2.2, .1, 0, .75)
    jars(k, -2.6, -.9, 0, 3)


@asset(52)
def cls_tops_b(k):
    # wooden blocks, paint tray, folded paper windmill
    for i, (x, z, c, a) in enumerate(((-2.6, 0, "red", 5), (-1.75, 0, "yellow", -8), (-.9, 0, "teal", 12), (-2.15, .8, "blue", 20), (-1.3, .8, "orange", -14), (-1.75, 1.6, "green", 8))):
        k.box((.78, .78, .78), (x, .1, z + .39), c, bevel=.07, rot=(0, 0, a))
    k.box((2.0, 1.1, .16), (1.4, .4, .08), "white", bevel=.05)
    for i, c in enumerate(("red", "yellow", "blue", "green", "grape", "orange")):
        k.cyl((.72 + i % 3 * .66, .16 + i // 3 * .5, .12), (.72 + i % 3 * .66, .16 + i // 3 * .5, .19), .20, c, seg=10, bevel=0, caps=(0, 1))
    k.cyl((2.75, -.8, 0), (2.75, -.8, 2.1), .06, "card", seg=6, bevel=0)
    k.lathe([(0, 0), (.36, 0), (.40, .3), (.3, .55), (0, .5)], "teal", 10, T(2.75, -.8, 0))
    for i in range(4):
        k.push(T(2.75, -.72, 2.1) @ R("Y", 90 * i + 15))
        c = ("red", "yellow", "teal", "blue")[i]
        k.add([(0, .06, 0), (0, .06, 1.0), (.62, .16, .62)], [(0, 1, 2), (2, 1, 0)], c)
        k.pop()


@asset(53)
def cls_planets(k):
    """Model planets on a hoop. Origin = hook on a beam."""
    k.cyl((0, 0, -1.3), (0, 0, 0), .04, "metal_brass", seg=5, bevel=0, caps=(0, 0))
    k.torus((0, 0, -1.3), 2.3, .06, "metal_brass", 24, 5)
    for a in (0, 90):
        k.push(T(0, 0, -1.3) @ R("Z", a))
        k.cyl((-2.3, 0, 0), (2.3, 0, 0), .045, "metal_brass", seg=5, bevel=0, caps=(0, 0))
        k.pop()
    k.ball((0, 0, -2.0), .62, "yellow", 12, 8)
    for i, (a, r, d, c) in enumerate(((20, .28, .8, "orange"), (90, .40, 1.3, "teal"), (165, .34, .9, "maroon"), (240, .50, 1.4, "cream"), (310, .30, 1.0, "grape"))):
        x, y = 2.3 * math.cos(math.radians(a)), 2.3 * math.sin(math.radians(a))
        k.cyl((x, y, -1.3 - d), (x, y, -1.3), .025, "white", seg=4, bevel=0, caps=(0, 0))
        k.ball((x, y, -1.3 - d - r), r, c, 10, 7)
        if i == 3:
            k.lathe([(.62, -.02), (.92, 0), (.62, .02)], "gold", 18, T(x, y, -1.3 - d - r) @ R("X", 18), smooth=20)


# =================================================================== outside, only seen through the glass
@asset(60)
def cls_yard(k):
    """School yard edge: low wall, round trees, near rooftops. Room space."""
    k.flat("leaf_broad", (30, 150, .3), (52, 0, -2.2), skip="xXyYz", uvo=(.3, .3), dens=.12)
    for i in range(10):
        k.box((1.6, 14.6, 3.4), (56, -67 + 15 * i, 3.0), "stucco_terra", bevel=.15)
        k.box((2.2, 14.9, .7), (56, -67 + 15 * i, 4.9), "stucco_cream", bevel=.15)
    r = k.rng
    for x, y, s in ((60, -36, 1.0), (59, -14, .8), (61, 15, 1.05), (59.5, 38, .85), (60, 58, 1.1), (60, -60, 1.1)):
        k.cyl((x, y, -2), (x + .4, y + .3, 7 * s), .7 * s, "bark", r1=.45 * s, seg=8)
        for i in range(5):
            a = i * 1.257 + r.random()
            o = (0, 0) if i == 0 else (2.2 * math.cos(a), 2.2 * math.sin(a))
            k.lathe([(0, -2.2), (1.7, -1.5), (2.5, 0), (2.0, 1.4), (.9, 2.2), (0, 2.4)], "leaf_broad", 9,
                    T(x + o[0] * s, y + o[1] * s, (9.4 if i == 0 else 8 + r.uniform(-.5, .8)) * s) @ S((1.1 if i == 0 else .8) * s), smooth=30,
                    wob=lambda a, i, rr, z: (rr * (1 + .10 * math.sin(a * 4 + i * 2)), z), dens=.6)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    dd.reset()
    tot = 0
    for n, fn in A.items():
        if not args or any(n.startswith(a) for a in args):
            tot += fn()
    print("[classroom] unique tris", tot)
