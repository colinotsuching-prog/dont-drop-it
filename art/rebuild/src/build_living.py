"""Living Room assets. tools/rebuild/blender.sh art/rebuild/src/build_living.py [-- name name ...]
Blender axes: +Y = kitchen and hearth, -X = west windows, floor top z = 0. Room pieces are modelled in room space,
furniture round its own collision boxes (tools/rebuild/check_room_living.py measures the fit)."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_living_kit import A, Matrix, asset, arch, portrait, rect, rrect, LAND, NORTH, SOUTH, EAST, WEST, R, S, T, V, Z, smoothpath, align, dd  # noqa: E402

WD, WW, PT = "wood_dark", "wood_warm", "wood_paint_teal"
TEAL, CREAM, MUST = "lvg_weave_teal", "lvg_weave_cream", "lvg_weave_mustard"
BR, EN = "metal_brass", "lvg_enamel"


# =================================================================== shell
@asset(3)
def lvg_floor_main(k):
    k.fslab("lvg_floor", -35.05, 35.05, -34.05, 34.05, -.3, 0, skip="xXyYz", grain=0)


@asset(4)
def lvg_rug_main(k):
    rug(k, 30, 22.5, 0, -7.4, .4)


@asset(5)
def lvg_rug_small(k):
    rug(k, 12, 9, 0, 0, 0)


def rug(k, w, h, x, y, rot):
    """.09 thick, wavy edge, tassels at both ends."""
    k.push(T(x, y, 0) @ R("Z", rot))
    nx, ny = 10, 8
    vs, us = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            a, b = i / nx, j / ny
            e = i in (0, nx) or j in (0, ny)
            vs.append(((a - .5) * w + (.06 * math.sin(j * 2.1) if i in (0, nx) else 0), (b - .5) * h + (.06 * math.sin(i * 1.7) if j in (0, ny) else 0), .05 if e else .09))
            us.append((a, b))
    g = nx + 1
    fs = [(j * g + i, j * g + i + 1, (j + 1) * g + i + 1, (j + 1) * g + i) for j in range(ny) for i in range(nx)]
    rim = [i for i in range(g)] + [j * g + nx for j in range(1, ny + 1)] + [ny * g + i for i in range(nx - 1, -1, -1)] + [j * g for j in range(ny - 1, 0, -1)]
    b = len(vs)
    for q in rim:
        vs.append((vs[q][0] * 1.002, vs[q][1] * 1.002, 0))
        us.append(us[q])
    for i in range(len(rim)):
        n = (i + 1) % len(rim)
        fs.append((b + i, b + n, rim[n], rim[i]))
    k.add(vs, fs, "lvg_rug", uvs=[[us[q] for q in f] for f in fs], raw=True, smooth=80)
    n = int(h / .55)
    for s in (-1, 1):
        for i in range(n):
            yy = (i + .5) / n * h - h / 2
            k.flat("cream", (.55, .16, .05), (s * (w / 2 + .24), yy + k.rng.uniform(-.05, .05), .03), skip="z")
    k.pop()


WIN = [(-21, 8.6, 2.4, 19.5, 6.6), (1, 8.6, 2.4, 19.5, 6.6)]         # centre y, half width, sill, spring, rise
WIN_K = (25.6, 5.2, 5.2, 12.6)                                        # kitchen: rectangular
WIN_G = (25.6, 5.6, 18.6, 23.2, 4.0)                                  # gallery arch
DEP = 3.4


def west_loops():
    out = [arch(*w) for w in WIN]
    y, h, a, b = WIN_K
    return out + [rect(y - h, y + h, a, b), arch(*WIN_G)]


@asset(6)
def lvg_wall_west(k):
    k.push(WEST)
    k.holed("lvg_brick", [(-34, 0), (-34, 32), (34, 32), (34, 0)], west_loops(), DEP, "lvg_brick")
    k.holed("lvg_brick", [(-37.5, -1), (-37.5, 33), (37.5, 33), (37.5, -1)], west_loops(), 0, z=-DEP, back=True)      # outside skin: keeps the sun out
    # soldier course over the arches: single bricks, a little uneven
    for y, hw, sill, sp, ri in WIN + [WIN_G]:
        n = 19 if hw > 6 else 13
        for i in range(n):
            t = math.pi * (i + .5) / n
            x, z = y + (hw + .75) * math.cos(t), sp + (ri + .75) * math.sin(t) ** .86
            k.box((1.55, 1.18, .34), (x, z, -.02 + k.rng.uniform(-.03, .03)), "lvg_brick", bevel=.09, rot=(0, 0, math.degrees(t) + k.rng.uniform(-2, 2)), dens=1.2)
    # deep honey sills reaching out through the wall
    for y, hw, z in [(w[0], w[1], w[2]) for w in WIN] + [(WIN_K[0], WIN_K[1], WIN_K[2]), (WIN_G[0], WIN_G[1], WIN_G[2])]:
        k.box((2 * hw + 1.2, .42, 3.75), (y, z - .16, -1.55), WW, bevel=.10, grain=0, rot=(0, 0, k.rng.uniform(-.3, .3)))
    # skirting and posts
    for a, b in ((-34, -12.2), (-12.2, 9.7), (9.7, 34)):
        k.slab(WD, a + .02, b - .02, 0, 1.0, -.05, .14, .05, grain=0)
    for y in (-10, 12.8):
        k.box((1.5, 32, .40), (y, 16, .08), WD, bevel=.10, grain=1, jitter=.03)
        k.box((2.0, .9, .52), (y, .46, .08), WD, bevel=.10, grain=0)
    k.pop()


@asset(7)
def lvg_windows(k):
    k.push(WEST)
    m = PT
    for y, hw, sill, sp, ri in WIN + [WIN_G]:
        big = hw > 6
        k.push(T(0, 0, -2.85))
        lp = arch(y, hw - .28, sill + .30, sp, ri - .28)
        k.trim(lp, .72 if big else .6, .62, m, bevel=.11)
        xs = (-hw / 3, hw / 3) if big else (0,)
        for dx in xs:
            top = sp + (ri - .3) * math.sqrt(max(0, 1 - (dx / hw) ** 2)) ** .9
            k.box((.42, top - sill, .46), (y + dx, (top + sill) / 2, 0), m, bevel=.09, grain=1)
        for z in ((7.6, 13.3, sp) if big else (sp,)):
            k.box((2 * hw - .6, .5 if z == sp else .34, .5 if z == sp else .38), (y, z, 0), m, bevel=.09, grain=0)
        if big:
            for dx in (-.5, .5):
                k.box((.24, .9, .2), (y + dx, 7.1, .30), BR, bevel=.05)
        lg = arch(y, hw, sill, sp, ri)
        k.add([(a, b, -.05) for a, b in lg], [tuple(range(len(lg)))[::-1]], "glass_window", smooth=20)
        k.pop()
    y, hw, a, b = WIN_K
    k.push(T(0, 0, -2.85))
    k.trim(rect(y - hw + .26, y + hw - .26, a + .26, b - .26), .56, .6, m, bevel=.1)
    for dx in (-hw / 3, hw / 3):
        k.box((.36, b - a, .42), (y + dx, (a + b) / 2, 0), m, bevel=.08, grain=1)
    k.box((2 * hw - .6, .34, .4), (y, a + (b - a) * .62, 0), m, bevel=.08, grain=0)
    k.add([(p, q, -.05) for p, q in rect(y - hw, y + hw, a, b)], [(3, 2, 1, 0)], "glass_window", smooth=20)
    k.pop()
    k.pop()


@asset(8)
def lvg_curtains(k):
    """Oat cream drapes on brass rods, gathered at the piers: at most .75 out and never lower than the sill line in the way."""
    k.push(WEST)
    for y, hw, sill, sp, ri in WIN:
        zz = 27.6
        k.cyl((y - hw - 2.2, zz, .30), (y + hw + 2.2, zz + k.rng.uniform(-.1, .1), .30), .14, BR, seg=8, bevel=0)
        for s in (-1, 1):
            k.ball((y + s * (hw + 2.25), zz, .30), .32, BR, 8, 6)
            drape_side(k, y + s * (hw + 1.9), 1.0, zz - .1, 3.6, -s)
    k.pop()


def drape_side(k, x, y0, y1, w, side, n=12, mat=TEAL):
    lv = [1.0, .92, .72, .50, .36, .44, .56, .62]
    ys = [1, .80, .60, .44, .345, .26, .10, 0]
    vs, us, fs = [], [], []
    for j, (q, f0) in enumerate(zip(lv, ys)):
        yy = y0 + (y1 - y0) * f0
        for i in range(n + 1):
            f = i / n
            amp = .13 * (1.15 - .5 * q)
            vs.append((x + side * f * w * q, yy - .7 * f * (j in (2, 3)) - .3 * f * (j == 1), .27 + amp * math.cos(i * math.pi) + (.03 if 0 < j < 6 else 0)))
            us.append((f * w * 1.35 / 2.8, yy / 2.8))
    g = n + 1
    for j in range(len(ys) - 1):
        for i in range(n):
            q = (j * g + i, (j + 1) * g + i, (j + 1) * g + i + 1, j * g + i + 1)
            fs.append(q if side > 0 else q[::-1])
    k.add(vs, fs, mat, uvs=[[us[q] for q in f] for f in fs], smooth=85)
    yt = y0 + (y1 - y0) * .345
    k.torus((x + side * w * .18, yt, .22), w * .22, .13, "lvg_knit", 12, 6, M=R("X", 90) @ S(1, .30, 1))


def wainscot(k, x0, x1, h, mat=PT, cap=WW):
    m = max(1, round((x1 - x0) / 1.95))
    b = (x1 - x0) / m
    for i in range(m):
        k.box((b - .05, h, .14), (x0 + b * (i + .5), h / 2, .04 + k.rng.uniform(-.02, .02)), mat, bevel=.04, grain=1)
    n = max(1, round((x1 - x0) / 9))
    w = (x1 - x0) / n
    for i in range(n):
        k.box((w - .015, .42, .34), (x0 + w * (i + .5), h + k.rng.uniform(-.03, .03), .12), cap, bevel=.08, grain=0, rot=(0, 0, k.rng.uniform(-.3, .3)))
        k.box((w - .015, .95, .22), (x0 + w * (i + .5), .47, .08), WD, bevel=.05, grain=0)


LIB = (-14.8, 14.8, 1.0, 19.4)
NOOK = (-26.2, 6.5, 2.7, 8.6, 3.4)                  # reading nook, wall x = room -x
DOOR = 24.6
ROUND = [(-11.5, 26.0, 2.7), (0, 26.4, 3.1), (11.5, 26.0, 2.7)]


def ring(x, y, r, n=22):
    return [(x + r * math.sin(math.tau * i / n), y + r * math.cos(math.tau * i / n)) for i in range(n)]


@asset(9)
def lvg_wall_south(k):
    k.push(SOUTH)
    k.holed("lvg_plaster", [(-35, 0), (-35, 32), (35, 32), (35, 0)], [rect(*LIB), arch(*NOOK)] + [ring(*r) for r in ROUND], 2.0, "lvg_plaster")
    k.holed("lvg_plaster", [(-38.5, -1), (-38.5, 33), (36, 33), (36, -1)], [ring(*r_) for r_ in ROUND], 0, z=-3.7, back=True)
    x0, x1, y0, y1 = LIB
    k.fslab("lvg_plaster", x0, x1, y0, y1, -2.1, -2.0, skip="xXyYz")
    wainscot(k, -35, NOOK[0] - NOOK[1] - .6, 4.6)
    wainscot(k, NOOK[0] + NOOK[1] + .6, x0 - .5, 4.6)
    wainscot(k, NOOK[0] - NOOK[1] - .6, NOOK[0] + NOOK[1] + .6, 2.2)
    wainscot(k, x1 + .5, DOOR - 4.3, 4.6)
    wainscot(k, DOOR + 4.3, 35, 4.6)
    # nook casing and round window casings
    k.trim(arch(*NOOK)[1:-1], .75, .42, WW, z=.06, closed=False, bevel=.12)
    for r in ROUND:
        k.trim(ring(r[0], r[1], r[2] + .18, 18), .55, .5, WW, z=.02, bevel=.10)
        k.trim(ring(r[0], r[1], r[2] - .12, 18), .34, .4, PT, z=-1.0, bevel=.07)
        k.box((.28, 2 * r[2], .3), (r[0], r[1], -1.0), PT, bevel=.06, grain=1)
        k.box((2 * r[2], .28, .3), (r[0], r[1], -1.0), PT, bevel=.06, grain=0)
    # picture rail
    for i in range(6):
        k.box((11.62, .55, .36), (-29.2 + 11.66 * i, 21.6 + k.rng.uniform(-.03, .03), .08), WD, bevel=.09, grain=0)
    # front door
    k.push(T(DOOR, 0, 0) @ R("Z", -.6))
    dw, dh = 7.0, 11.0
    for i in range(5):
        k.box((dw / 5 - .05, dh, .20), (-dw / 2 + dw / 5 * (i + .5), dh / 2, .04 + k.rng.uniform(-.015, .015)), WW, bevel=.05, grain=1)
    for y in (2.2, 6.0):
        k.box((dw - .5, .8, .16), (0, y, .19), WD, bevel=.07, grain=0)
    k.torus((0, 8.4, .16), 1.25, .20, BR, 20, 6)
    k.cyl((0, 8.4, .10), (0, 8.4, .17), 1.25, "window_warm", seg=20, bevel=0, caps=(0, 1))
    k.box((.14, 2.5, .10), (0, 8.4, .20), BR, bevel=.03)
    k.box((2.5, .14, .10), (0, 8.4, .20), BR, bevel=.03)
    k.ball((2.7, 4.9, .24), .24, BR, 10, 7)
    for s in (-1, 1):
        k.box((.95, dh + .5, .42), (s * (dw / 2 + .42), dh / 2, .08), PT, bevel=.11, grain=1)
    k.box((dw + 3.0, 1.1, .50), (0, dh + .55, .10), PT, bevel=.14, grain=0)
    k.pop()
    k.pop()


@asset(10)
def lvg_glass_south(k):
    k.push(SOUTH)
    for r in ROUND:
        k.add([(a, b, -1.05) for a, b in ring(*r)], [tuple(range(22))[::-1]], "glass_window", smooth=20)
    k.pop()


@asset(11)
def lvg_library(k):
    """Built-in shelves, recessed 2 studs behind the wall plane, so nothing sticks into the arena."""
    k.push(SOUTH)
    x0, x1, y0, y1 = LIB
    r = k.rng
    n, rows = 5, 7
    bw, rh = (x1 - x0) / n, (y1 - y0) / rows
    for s in (0, 1):
        k.box((.9, y1 - y0 + 1.3, .5), ((x0 - .25, x1 + .25)[s], (y0 + y1) / 2, .06), WW, bevel=.12, grain=1)
    k.box((x1 - x0 + 2.6, 1.15, .62), (0, y1 + .45, .06), WW, bevel=.15, grain=0, rot=(0, 0, .25))
    k.box((x1 - x0 + 1.6, .5, .5), (0, y1 - .25, .02), WD, bevel=.09, grain=0)
    k.box((x1 - x0 + 1.4, 1.0, .55), (0, y0 - .45, .02), WW, bevel=.10, grain=0)
    for i in range(1, n):
        k.box((.46, y1 - y0, 1.9), (x0 + bw * i, (y0 + y1) / 2, -1.0), WW, bevel=.08, grain=1, rot=(0, 0, r.uniform(-.25, .25)))
    for j in range(rows):
        for i in range(n):
            k.box((bw - .4, .30, 1.85), (x0 + bw * (i + .5), y0 + rh * j + .02, -1.05), WW, bevel=.07, grain=0, rot=(0, 0, r.uniform(-.7, .7)))
    deco = {(0, 2): "vase", (1, 4): "plant", (2, 3): "lamp", (3, 1): "globe", (4, 4): "vase2", (3, 5): "lamp", (0, 5): "box", (2, 0): "box", (4, 2): "plant", (1, 1): "lamp2", (2, 5): "vase"}
    B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))        # book axes: spine +Y -> wall +Z, up +Z -> wall +Y
    for j in range(rows):
        for i in range(n):
            a, b = x0 + bw * i + .28, x0 + bw * (i + 1) - .28
            z = y0 + rh * j + .19
            d = deco.get((i, j))
            m = b
            if d:
                left = r.random() < .5
                c = a + 1.0 if left else b - 1.0
                shelf_thing(k, d, c, z, rh)
                a, m = (a + 2.1, b) if left else (a, b - 2.1)
            k.push(B)
            k.books(-m, -a, -.42 - r.uniform(0, .15), z, rh - .52, 1.35, full=.93, k=1.28)
            k.pop()
    # brass ladder rail and a ladder parked flat against the shelves (.36 deep)
    k.cyl((x0 - .3, 14.1, .30), (x1 + .3, 14.1, .30), .11, BR, seg=8, bevel=0)
    for x in (x0 + .1, 0, x1 - .1):
        k.box((.3, .5, .28), (x, 14.1, .14), BR, bevel=.05)
    k.push(T(-9.3, 0, .20) @ R("Z", 1.2))
    for s in (-1, 1):
        k.box((.34, 14.9, .30), (s * 1.05, 7.45, 0), WD, bevel=.07, grain=1)
    for i in range(9):
        k.box((2.0, .26, .26), (0, 1.3 + 1.55 * i, 0), WW, bevel=.07, grain=0)
    k.pop()
    k.pop()


def shelf_thing(k, d, x, y, rh):
    """In wall axes on a shelf at height y."""
    k.push(T(x, y, -.95) @ R("X", -90))
    if d == "vase":
        k.lathe([(0, 0), (.38, 0), (.62, .35), (.66, .7), (.42, 1.15), (.24, 1.4), (.32, 1.62), (.24, 1.60)], EN, 14)
    elif d == "vase2":
        k.lathe([(0, 0), (.45, 0), (.72, .5), (.60, 1.0), (.30, 1.22), (.40, 1.42), (.32, 1.40)], "cream", 14)
    elif d == "plant":
        k.pot(.52, .85, "terracotta")
        for i in range(4):
            a = i * 1.7
            k.trail((.4 * math.cos(a), .35 * math.sin(a) - .3, .8), .9, 5, d=(math.cos(a), math.sin(a), 0), w=.26)
        k.leaves((0, 0, .7), 1.0, 7, .7, w=.55)
    elif d in ("lamp", "lamp2"):
        k.lathe([(0, 0), (.45, 0), (.48, .1), (.12, .22), (.10, .8), (0, .8)], BR, 12)
        k.lathe([(.62, .72), (.36, 1.55), (0, 1.60)], "window_warm", 14)
    elif d == "globe":
        k.lathe([(0, 0), (.5, 0), (.5, .12), (.1, .2), (.1, .4), (0, .4)], WD, 12)
        k.ball((0, 0, 1.0), .66, "teal", 14, 9)
        k.torus((0, 0, 1.0), .74, .05, BR, 16, 5, M=R("X", 70))
    elif d == "box":
        k.box((1.5, 1.2, .9), (0, 0, .46), PT, bevel=.08)
        k.box((.4, .06, .22), (0, .62, .5), BR, bevel=.02)
    k.pop()


@asset(12)
def lvg_nook(k):
    """Reading nook behind the wall plane: bench, cushions, warm lamp, window with a view of dusk light."""
    k.push(SOUTH)
    x, hw, sill, sp, ri = NOOK
    zb = -3.4
    # box of boards behind the opening
    a, b, t = x - hw - .1, x + hw + .1, sp + ri + .3
    k.fslab('stucco_cream', a, b, sill - .6, t, zb - .1, zb, skip="xXyYz", grain=1)
    for i in range(7):
        k.box(((b - a) / 7 - .06, t - sill, .14), (a + (b - a) / 7 * (i + .5), (t + sill) / 2, zb + .05), 'stucco_cream', bevel=.05, grain=1)
    for s, xx in ((1, a), (-1, b)):
        k.flat('stucco_cream', (.1, t - sill + .6, 1.8), (xx, (t + sill) / 2 - .3, -2.6), grain=1)
    k.fslab('stucco_cream', a, b, t - .05, t, zb, -1.8, grain=0)
    k.box((2 * hw + 1.4, .55, 3.7), (x, sill - .18, -1.62), WW, bevel=.12, grain=0)
    k.soft((2 * hw - .3, .9, 2.7), (x, sill + .50, -1.75), MUST, r=.30, puff=.05)
    for (dx, rot, mat, w), z in zip(((-4.9, 9, TEAL, 2.5), (-3.2, -7, CREAM, 2.1), (4.7, -8, "lvg_knit", 2.4)), (-2.4, -2.2, -2.4)):
        k.cushion(w, w, 1.0, T(x + dx, sill + .95 + w / 2, z) @ R("Z", rot) @ R("X", -14), mat, "cream" if mat == TEAL else None)
    # round window with warm evening light
    k.torus((x + .6, 8.4, zb + .2), 1.9, .24, PT, 22, 6)
    k.cyl((x + .6, 8.4, zb + .1), (x + .6, 8.4, zb + .16), 1.9, "window_warm", seg=22, bevel=0, caps=(0, 1))
    k.box((.18, 3.8, .14), (x + .6, 8.4, zb + .24), PT, bevel=.04)
    k.box((3.8, .18, .14), (x + .6, 8.4, zb + .24), PT, bevel=.04)
    # hanging lamp inside the arch
    k.cyl((x - 3.6, 9.6, -1.8), (x - 3.6, t, -1.8), .04, BR, seg=5, bevel=0, caps=(0, 0))
    k.push(T(x - 3.6, 8.7, -1.8) @ R("X", -90))
    k.lathe([(.85, 0), (.66, .55), (.22, .95), (.1, 1.0)], EN, 16)
    k.ball((0, 0, .18), .34, "bulb_warm", 10, 7)
    k.pop()
    k.push(T(x + 1.6, sill + .98, -1.2) @ R("X", -90) @ R("Z", 20))
    k.box((1.5, 1.1, .22), (0, 0, .11), "teal", bevel=.04)
    k.box((1.3, 1.0, .20), (.1, .05, .33), "yellow", bevel=.04)
    k.pop()
    k.pop()


@asset(13)
def lvg_wall_east(k):
    k.push(EAST)
    k.holed("lvg_brick", [(-34, 0), (-34, 32), (34, 32), (34, 0)], [], 0)
    for a, b in ((-15.6, 8.1), (8.1, 34)):
        k.slab(WD, a + .02, b - .02, 0, 1.0, -.05, .14, .05, grain=0)
    for y in (-14.9, 8.1):
        k.box((1.5, 32, .40), (y, 16, .08), WD, bevel=.10, grain=1, jitter=.03)
        k.box((2.0, .9, .52), (y, .46, .08), WD, bevel=.10, grain=0)
    k.box((66, 1.0, .40), (0, 22.4, .06), WD, bevel=.10, grain=0)
    # big painting of the hillside town
    k.frame(20.6, 13.6, 19.0, 10.0, LAND, WW, rot=.7, mw=.75)
    k.box((4.2, .22, .34), (20.6, 19.25, .22), BR, bevel=.08)
    for i, (y, z, w) in enumerate(((3.2, 13.4, 5.4), (-3.0, 12.9, 5.0), (-9.4, 13.5, 5.4))):
        k.frame(y, z, w, w * 1.42, portrait(i), (WD, WW, PT)[i], rot=(-1.2, .9, -.6)[i], mw=.48)
    k.pop()


PAN = (-32.5, -23.2, 3.6, 12.2)


@asset(14)
def lvg_wall_north(k):
    k.push(NORTH)
    k.holed("stucco_cream", [(-35, 0), (-35, 14.6), (-20, 14.6), (-20, 0)], [rect(*PAN)], 1.9, "stucco_cream")
    k.fslab("lvg_tile", -20, 6.6, 3.6, 14.6, -.2, 0, skip="xXyYz", uvo=(0, 0))
    k.fslab("stucco_cream", -20, -14, 0, 14.6, -.3, .01, skip="xXyYz")
    wainscot(k, -35, -20.1, 3.0)
    # pantry: jars and baskets, recessed
    x0, x1, y0, y1 = PAN
    k.fslab("lvg_plaster", x0, x1, y0, y1, -2.0, -1.9, skip="xXyYz")
    k.trim(rect(x0 - .1, x1 + .1, y0 - .1, y1 + .1), .7, .42, WW, z=.06, bevel=.11)
    for j in range(3):
        z = y0 + .12 + 2.85 * j
        if j:
            k.box((x1 - x0, .30, 1.75), ((x0 + x1) / 2, z - .12, -1.0), WW, bevel=.07, grain=0, rot=(0, 0, k.rng.uniform(-.5, .5)))
        x = x0 + .75
        while x < x1 - .6:
            r_, h = k.rng.uniform(.40, .62), k.rng.uniform(1.0, 1.9)
            col = k.pick("yellow", "cream", "teal", "green", "gold", "white")
            k.push(T(x + r_ - .4, z + .04, -.95) @ R("X", -90))
            k.lathe([(0, 0), (r_ * .92, 0), (r_, .08), (r_, h * .8), (r_ * .72, h), (0, h)], col, 12)
            k.cyl((0, 0, h - .02), (0, 0, h + .20), r_ * .78, WD, seg=12, bevel=.03)
            k.pop()
            x += 2 * r_ + .22
    # gallery: teal plaster with a round window
    k.holed("lvg_plaster", [(-35, 14.6), (-35, 32), (35, 32), (35, 14.6)], [ring(-22, 24.6, 3.4)], 1.6)
    k.trim(ring(-22, 24.6, 3.6, 20), .62, .5, WW, z=.02, bevel=.11)
    k.trim(ring(-22, 24.6, 3.25, 20), .36, .4, PT, z=-.9, bevel=.07)
    k.box((.3, 6.6, .32), (-22, 24.6, -.9), PT, bevel=.07, grain=1)
    k.box((6.6, .3, .32), (-22, 24.6, -.9), PT, bevel=.07, grain=0)
    for i in range(6):
        k.box((11.62, .9, .20), (-29.2 + 11.66 * i, 16.55, .04), WD, bevel=.05, grain=0)
    k.frame(4.0, 24.8, 11.4, 6.6, LAND, WW, rot=-.8, mw=.6)
    k.frame(-10.8, 24.2, 4.6, 6.5, portrait(1), WD, rot=1.0, mw=.45)
    k.pop()


@asset(15)
def lvg_glass_north(k):
    k.push(NORTH)
    k.add([(a, b, -.95) for a, b in ring(-22, 24.6, 3.4)], [tuple(range(22))[::-1]], "glass_window", smooth=20)
    k.pop()


@asset(16)
def lvg_ceiling(k):
    k.fslab(WD, -38.6, 36, -38, 36, 32.3, 32.6, skip="xXyY", grain=0)
    n = 26
    w = 70 / n
    for j in range(n):
        for y0, y1 in ((-34, -19), (-19, -1), (-1, 16), (16, 34)):
            k.flat(WW, (w - .08, y1 - y0, .14), (-35 + w * (j + .5), (y0 + y1) / 2, 32.09 + k.rng.uniform(-.02, .0)), skip="yYZ", grain=1)


def beam(k, p0, p1, w, h, seg=2, bow=.12, mat=WD):
    p0, p1 = V(p0), V(p1)
    ax = 0 if abs(p1.x - p0.x) > abs(p1.y - p0.y) else 1
    for i in range(seg):
        a, b = p0.lerp(p1, i / seg), p0.lerp(p1, (i + 1) / seg)
        za, zb = -bow * math.sin(math.pi * i / seg), -bow * math.sin(math.pi * (i + 1) / seg)
        L = (b - a).length
        sl = math.degrees(math.atan2(zb - za, L))
        k.box((L + .02, w, h) if ax == 0 else (w, L + .02, h), (a + b) / 2 + V((0, 0, (za + zb) / 2)), mat, bevel=.13, grain=ax, rot=(0, -sl, 0) if ax == 0 else (sl, 0, 0))


@asset(17)
def lvg_trusses(k):
    for y in (-19, -1, 14.6):
        beam(k, (-34.9, y, 26.6), (34.9, y, 26.6), 1.5, 1.7, 4, .22)
        beam(k, (-34.9, y, 31.4), (34.9, y, 31.4), 1.3, 1.2, 2, .05)
        for x in (-17.5, 0, 17.5):
            k.box((1.2, 1.1, 4.0), (x, y, 29.1), WD, bevel=.1, grain=2)
            k.box((1.6, 1.62, .5), (x, y, 27.2), BR, bevel=.05)
            for s in (-1, 1):
                a, b = V((x + s * .5, y, 27.6)), V((x + s * 6.4, y, 30.9))
                d = b - a
                k.box((d.length, .8, .8), (a + b) / 2, WD, bevel=.09, grain=0, rot=(0, -math.degrees(math.atan2(d.z, d.x)), 0))
    for x in (-23, 0, 23):
        for a, b in ((-33.9, -19.6), (-18.4, -1.6), (-.4, 14), (15.2, 33.9)):
            beam(k, (x, a, 31.55), (x, b, 31.55), .85, .9, 1, 0)


# =================================================================== mezzanine
COLS = (-20.9, 7.0, 32.6)


@asset(18)
def lvg_mezz(k):
    k.fslab("lvg_floor", -35, 35, 16.05, 34, 15.9, 16.1, skip="xXyYz", grain=0)
    k.fslab(WW, -35, 35, 16.3, 34, 15.38, 15.45, skip="xXyYZ", grain=0)
    n = 5
    for i in range(n):
        w = 70 / n
        k.box((w - .02, .62, 1.6), (-35 + w * (i + .5), 16.32, 15.3), WD, bevel=.11, grain=0, jitter=.012)
        k.box((w - .02, .16, .34), (-35 + w * (i + .5), 16.0, 15.88), WW, bevel=.05, grain=0)
    for x in (-34.4, -27.8, -20.9, -13.9, -7, 0, 7, 13.4, 19.8, 26.2, 32.6):
        k.box((.95, 17.4, .90), (x, 25.3, 14.98), WD, bevel=.09, grain=1)
    for x in COLS:
        k.box((2.08, 2.46, 14.5), (x, 17.25, 7.25), WD, bevel=.17, grain=2, jitter=.02)
        k.box((2.3, 2.68, .85), (x, 17.25, .43), WD, bevel=.12, grain=0)
        k.box((2.3, 2.68, .34), (x, 17.25, 12.2), BR, bevel=.06)
        for s in (-1, 1):
            if x > 30 and s > 0:
                continue
            a, b = V((x + s * 1.0, 17.0, 12.0)), V((x + s * 3.2, 17.0, 14.6))
            d = b - a
            k.box((d.length, .75, .75), (a + b) / 2, WD, bevel=.1, grain=0, rot=(0, -math.degrees(math.atan2(d.z, d.x)), 0))


SPANS = ((-22, 13.07), (-34.7, -32), (23.07, 34.7))


@asset(19)
def lvg_rail(k):
    for a, b in SPANS:
        n = max(1, round((b - a - .7) / 7))
        for i in range(n + 1):
            x = a + .35 + (b - a - .7) * i / n
            k.box((.7, .64, 4.0), (x, 16.4, 18.08), WD, bevel=.09, grain=2)
            k.box((.86, .70, .26), (x, 16.4, 20.02), BR, bevel=.07)
        for i in range(n):
            x0, x1 = a + .7 + (b - a - .7) * i / n, a + (b - a - .7) * (i + 1) / n
            w = x1 - x0
            k.box((w + .1, .62, .46), ((x0 + x1) / 2, 16.4, 19.82), WW, bevel=.13, grain=0, rot=(0, k.rng.uniform(-.25, .25), 0))
            k.box((w + .1, .34, .30), ((x0 + x1) / 2, 16.4, 16.75), WW, bevel=.07, grain=0)
            m = max(1, round(w / 1.06))
            for j in range(m):
                k.box((.46, .42, 2.8), (x0 + w * (j + .5) / m, 16.4, 18.25), PT, bevel=.06, grain=2, taper=None, rot=(0, k.rng.uniform(-1.3, 1.3), 0))


@asset(62)
def lvg_rail_blankets(k):
    for x, w, m, d0, d1 in ((-18.2, 3.4, "lvg_knit", 2.5, 1.4), (9.2, 2.8, "lvg_weave_cream", 1.7, 2.3)):
        k.push(T(x, 16.4, 20.08))
        k.drape([(-.36, -d0), (-.36, -d0 * .5), (-.35, -.22), (-.24, -.03), (0, .0), (.24, -.03), (.35, -.22), (.36, -d1 * .5), (.36, -d1)][::-1], w, m, n=6, th=.045, wav=.02, fringe="teal" if m != "lvg_knit" else "cream")
        k.pop()


@asset(63)
def lvg_cat(k):
    """The cat asleep on the window sill, behind the collision wall. Origin on the sill, head +Y, back towards -X."""
    k.ball((0, 0, .50), .62, "cream", 14, 9, M=S(.92, 1.45, .82))
    k.ball((.12, .95, .42), .42, "cream", 12, 8, M=S(1, 1, .88))
    k.ball((.05, -.62, .42), .50, "gold", 12, 8, M=S(.95, .9, .84))
    k.ball((-.02, .12, .84), .36, "gold", 10, 6, M=S(.9, 1.2, .55))
    for s_ in (-1, 1):
        k.cyl((.12 + s_ * .24, .92, .68), (.12 + s_ * .29, .90, .98), .15, "gold", r1=.02, seg=6, bevel=0)
        k.box((.13, .03, .03), (.12 + s_ * .16, 1.34, .46), "black", bevel=.01, rot=(0, 0, s_ * 12))
    k.ball((.12, 1.37, .36), .05, "black", 6, 4)
    k.tube(smoothpath([(.1, -1.0, .35), (.55, -.8, .2), (.68, -.1, .17), (.62, .55, .17)], 9), [.15, .15, .14, .14, .13, .13, .12, .11, .08], "gold", 7)


# =================================================================== kitchen
def cab_door(k, w, h, x, z, y, mat=PT, knob=1, drawer=False):
    """Panelled front looking -Y."""
    k.box((w, .16, h), (x, y, z), mat, bevel=.06, grain=2 if not drawer else 0)
    if not drawer:
        k.box((w - .75, .10, h - .8), (x, y - .10, z), mat, bevel=.07, grain=2)
    if knob:
        px = x if drawer else x + knob * (w / 2 - .28)
        pz = z if drawer else z + (h * .22 if z < 6 else -h * .28)
        k.box((.9, .12, .16) if drawer else (.16, .12, .9), (px, y - .18, pz), BR, bevel=.05)


@asset(20)
def lvg_kitchen(k):
    """Five base units and the worktop. Cabinet box fronts y 29.265, worktop front 27.625 overhangs on brackets."""
    f = 29.34
    for i, x in enumerate((-12, -8, -4, 0, 4)):
        k.fslab(PT, x - 1.99, x + 1.99, f, 33.9, .55, 3.95, skip="YzZ", grain=2)
        k.fslab(WD, x - 1.99, x + 1.99, f + .35, 33.9, 0, .6, skip="YzZ")
        if i == 2:                                  # oven
            k.box((3.7, .2, 3.2), (x, f - .02, 2.2), EN, bevel=.10)
            k.box((2.9, .12, 1.55), (x, f - .10, 1.75), "black", bevel=.10)
            k.box((2.6, .06, 1.25), (x, f - .15, 1.75), "window_warm", bevel=.04)
            k.cyl((x - 1.4, f - .22, 2.85), (x + 1.4, f - .22, 2.85), .10, BR, seg=8)
            for q in range(4):
                k.cyl((x - 1.2 + .8 * q, f - .10, 3.4), (x - 1.2 + .8 * q, f - .26, 3.4), .17, BR, seg=10)
        elif i in (0, 4):
            for z, h in ((3.35, .95), (2.25, 1.05), (1.12, 1.05)):
                cab_door(k, 3.7, h, x, z, f, drawer=True)
        else:
            for s in (-1, 1):
                cab_door(k, 1.80, 3.15, x + s * .95, 2.2, f, knob=-s)
    for x in (-13.6, -9.98, -6, -2, 2, 5.6):
        k.box((.34, 1.3, .8), (x, 28.6, 3.45), WW, bevel=.09, grain=1, taper=None)
    for x0, x1 in ((-14.2, -7.4), (-7.38, -.62), (-.6, 6.2)):
        k.slab("lvg_terrazzo", x0, x1, 27.64, 34, 3.83, 4.28, .09)
    # hob, sink and wall tap (everything .4 or lower, or inside .4 of the wall)
    k.box((3.4, 2.6, .10), (-4, 30.6, 4.32), "black", bevel=.04)
    for dx, dy in ((-.85, -.6), (.85, -.6), (-.85, .65), (.85, .65)):
        k.torus((-4 + dx, 30.6 + dy, 4.42), .42, .06, BR, 12, 5)
    k.box((4.0, 2.7, .08), (1.4, 30.6, 4.30), BR, bevel=.03)
    k.box((3.5, 2.2, .06), (1.4, 30.6, 4.33), "white", bevel=.02)
    k.cyl((1.4, 30.6, 4.35), (1.4, 30.6, 4.40), .22, BR, seg=10, bevel=.01)
    k.tube(smoothpath([(1.4, 33.95, 6.1), (1.4, 33.65, 6.15), (1.4, 33.55, 5.8)], 6), .12, BR, 7)
    for s in (-1, 1):
        k.cyl((1.4 + s * .5, 33.98, 6.1), (1.4 + s * .5, 33.7, 6.1), .15, BR, seg=8)
    k.box((2.6, 1.7, .16), (-9.6, 30.2, 4.36), WW, bevel=.06, grain=0, rot=(0, 0, 12))      # board and bread knife
    k.box((1.5, .16, .06), (-9.3, 30.0, 4.46), "metal_steel", bevel=.02, rot=(0, 0, 24))
    # utensil rail on the tiles
    k.cyl((-13.4, 33.78, 7.8), (-6.6, 33.78, 7.8), .07, BR, seg=6, bevel=0)
    for i, x in enumerate((-13, -12.1, -11.2, -10.2, -9.2, -8.2, -7.2)):
        k.box((.16, .10, 1.5), (x, 33.78, 6.95), (WW, BR)[i % 2], bevel=.04, grain=2, rot=(0, k.rng.uniform(-4, 4), 0))
        k.lathe([(0, -.05), (.30, -.05), (.34, .05), (0, .06)], (WW, BR)[i % 2], 10, T(x, 33.8, 6.0) @ R("X", 90) @ S(1, 1.2, 1))


@asset(21)
def lvg_cupboards(k):
    f = 30.62
    for i, x in enumerate((-12, -8, -4, 0, 4)):
        if i == 2:                                  # hood: plaster box with a brass band
            k.box((3.96, 3.45, 4.95), (x, 32.25, 10.97), "stucco_cream", bevel=.16)
            k.box((4.08, 3.5, .5), (x, 32.2, 8.95), BR, bevel=.08)
            k.box((3.9, 3.42, .4), (x, 32.2, 12.95), WD, bevel=.08, grain=0)
            continue
        k.fslab(PT, x - 1.99, x + 1.99, f, 33.98, 8.50, 13.42, skip="Y", grain=2)
        for s in (-1, 1):
            cab_door(k, 1.82, 4.6, x + s * .95, 10.95, f - .05, knob=-s)
        k.box((4.0, .35, .30), (x, f + .06, 13.36), WW, bevel=.08, grain=0)
    k.box((8.0, .5, .2), (-10, 31.2, 8.42), "bulb_warm", bevel=.05)
    k.box((8.0, .5, .2), (2, 31.2, 8.42), "bulb_warm", bevel=.05)


@asset(22)
def lvg_fridge(k):
    """Box x +-3, y +-3.025, z 0 to 10. Front -Y. Mustard enamel, rounded, brass trim."""
    k.soft((6.0, 6.0, 9.6), (0, .0, 5.19), EN, r=.34, s=3, puff=.03)
    k.box((5.6, 5.5, .5), (0, .1, .25), "black", bevel=.05)
    k.box((5.7, .06, .10), (0, -3.01, 6.55), "black", bevel=.02)
    for z, h in ((8.0, 1.5), (4.9, 2.2)):
        k.tube(smoothpath([(2.25, -2.94, z - h / 2), (2.25, -3.06, z - h / 2 + .25), (2.25, -3.06, z + h / 2 - .25), (2.25, -2.94, z + h / 2)], 8), .11, BR, 7)
    k.box((3.4, .10, .16), (-.4, -3.03, 6.9), BR, bevel=.04)
    k.card("lvg_art", portrait(0), 1.0, 1.45, M=T(-1.2, -3.05, 5.3) @ R("X", 90) @ R("Z", 5))
    k.card("lvg_art", portrait(2), .9, 1.3, M=T(.2, -3.045, 5.0) @ R("X", 90) @ R("Z", -7))
    for x, z, c in ((-1.2, 5.95, "teal"), (.2, 5.6, "white"), (-1.9, 4.1, "blue")):
        k.cyl((x, -3.0, z), (x, -3.10, z), .13, c, seg=8, bevel=.02)


@asset(23)
def lvg_island(k):
    """Local origin = island centre. Body 16 x 4.8 x 3.7, top 17 x 5.5 x .42 to 4.16."""
    k.fslab(PT, -7.95, 7.95, -2.36, 2.36, .4, 3.75, skip="zZ", grain=2)
    k.fslab(WD, -7.9, 7.9, -2.3, 2.3, 0, .45, skip="zZ")
    n = 8
    for s in (-1, 1):
        for i in range(n):
            w = 15.9 / n
            k.box((w - .06, .12, 3.2), (-7.95 + w * (i + .5), s * 2.37, 2.1), PT, bevel=.05, grain=2)
        for x in (-7.8, 0, 7.8):
            k.box((.5, .22, 3.65), (x, s * 2.36, 1.9), WW, bevel=.07, grain=2)
    for s in (-1, 1):
        for i in range(3):
            k.box((.12, 1.5, 3.2), (s * 7.97, -1.55 + 1.55 * i, 2.1), PT, bevel=.05, grain=2)
    for a, b in ((-8.5, -2.85), (-2.83, 2.83), (2.85, 8.5)):
        k.slab("lvg_terrazzo", a, b, -2.75, 2.75, 3.72, 4.15, .10)
    k.cyl((-7.4, -2.55, 3.0), (7.4, -2.55, 3.0), .09, BR, seg=7)        # towel rail
    for x in (-7.4, 0, 7.4):
        k.box((.14, .3, .14), (x, -2.45, 3.0), BR, bevel=.03)
    k.push(T(3.9, -2.55, 0))
    k.drape([(-.16, 1.4), (-.14, 2.2), (-.12, 2.95), (0, 3.08), (.10, 2.9)], 1.7, "lvg_knit", n=5, th=.03, wav=.02)
    k.pop()
    # low tray with lemons, .36 high
    k.lathe([(0, .02), (1.15, .02), (1.35, .20), (1.28, .20), (1.10, .08), (0, .08)], WW, 18, T(-4.6, .3, 4.15))
    for i in range(6):
        a = i * 1.05
        k.ball((-4.6 + .6 * math.cos(a), .3 + .6 * math.sin(a), 4.38), .20, "yellow", 8, 6, M=S(1.25, 1, 1))
    k.box((1.8, 1.3, .14), (4.8, .5, 4.22), "teal", bevel=.04, rot=(0, 0, 18))


@asset(24)
def lvg_stool(k):
    """Seat box 3.42 x 2.82, z 2.01 to 2.83."""
    k.box((3.3, 2.7, .34), (0, 0, 2.18), WW, bevel=.10, grain=0)
    k.soft((3.4, 2.8, .52), (0, 0, 2.55), MUST, r=.22, puff=.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.cyl((sx * 1.42, sy * 1.12, 0), (sx * 1.2, sy * .95, 2.05), .15, WD, r1=.21, seg=9, bevel=.03)
        k.box((.16, 2.0, .16), (sx * 1.34, 0, .75), BR, bevel=.04)
    k.box((2.6, .16, .16), (0, 0, .75), BR, bevel=.04)


@asset(25)
def lvg_pans(k):
    """Pegboard on the kitchen side of the hearth block, all within .4 of x = 6.51."""
    k.push(T(6.51, 0, 0))
    k.box((.06, 8.6, 5.4), (-.03, 28.2, 9.4), PT, bevel=.04, grain=2)
    for i, (y, z, r) in enumerate(((25.6, 10.0, .95), (28.0, 10.4, .75), (30.2, 9.9, 1.0), (31.6, 8.0, .5))):
        k.lathe([(0, 0), (r * .85, 0), (r, .08), (r * .93, .08), (r * .80, .035), (0, .035)], (BR, "metal_steel")[i % 2], 16, T(-.06, y, z) @ R("Y", -90))
        k.box((.07, .26, 1.6), (-.09, y, z + r + .7), WD, bevel=.04, grain=2)
    k.pop()


# =================================================================== hearth
@asset(26)
def lvg_chimney(k):
    """Brick block x 6.51 to 34.99, front y 20.805, to z 14.4; and the return post as a book tower."""
    k.fslab("lvg_brick", 6.53, 35, 20.83, 34, 0, 14.5, skip="YXzZ", grain=2)
    for i in range(10):                              # quoins on the kitchen corner
        k.box((1.5 if i % 2 else 1.1, .9 if i % 2 else 1.3, 1.36), (6.53 + (.74 if i % 2 else .54), 20.84 + (.44 if i % 2 else .64), .72 + 1.42 * i), "lvg_brick", bevel=.09, dens=1.3)
    k.slab(WD, 6.45, 7.0, 21.5, 34, 0, .9, .05, grain=1)
    for x, w, r_ in ((11.4, 3.0, .8), (28.7, 2.8, -1)):      # flat plates and small pictures beside the breast
        k.push(T(x, 20.80, 7.6) @ R("X", 90))
        k.frame(0, 0, w, w * 1.4, portrait(2 if x < 20 else 1), WD, rot=r_, mw=.34)
        k.pop()


@asset(27)
def lvg_hearth(k):
    """Low cabinet box x 9 to 30.9, y 15.66 to 21.25, top 3.5: terrazzo bench over tiles, log stores and drawers."""
    x0, x1, f = 9.0, 30.9, 15.70
    for a, b in ((x0, 16.3), (16.32, 23.6), (23.62, x1)):
        k.slab("lvg_terrazzo", a, b, 15.66, 21.24, 3.08, 3.49, .10)
    k.fslab("lvg_tile", 14.2, 25.8, f + .10, f + .2, .3, 3.1, skip="xXYzZ", uvo=(.2, .05))
    k.fslab(WD, x0 + .1, x1 - .1, f + .25, 20.8, 0, .4, skip="YzZ")
    for s, a, b in ((-1, x0 + .08, 14.2), (1, 25.8, x1 - .08)):
        # open log stores
        k.fslab("black", a, b, 18.9, 19.0, .3, 3.1, skip="xXYzZ")
        k.slab(WW, a, a + .35, f, 20.8, 0, 3.1, .07, grain=2)
        k.slab(WW, b - .35, b, f, 20.8, 0, 3.1, .07, grain=2)
        k.slab(WW, a, b, f, 20.8, .25, .6, .07, grain=0)
        z = .60
        for r_ in range(3):
            n = 5 - r_ % 2
            w = (b - a - .8) / 5
            for i in range(n):
                x = a + .4 + w * (i + .5 + (r_ % 2) * .5)
                rad = w * .47
                zz = z + rad + r_ * w * .80
                k.cyl((x, f + .28 + k.rng.uniform(0, .25), zz), (x, 18.8, zz), rad, "bark", seg=9, bevel=0, caps=(0, 0))
                k.lathe([(rad, 0), (0, .02)], WW, 9, T(x, f + .28, zz) @ R("X", 90), smooth=20)
    # flat record player, .38 high
    k.box((3.3, 2.9, .24), (28.4, 18.2, 3.62), WD, bevel=.06, grain=0)
    k.lathe([(1.2, 0), (1.22, .07), (0, .07)], "black", 24, T(28.05, 18.2, 3.74), smooth=30)
    k.lathe([(.42, .0), (0, .01)], "yellow", 14, T(28.05, 18.2, 3.815), smooth=30)
    k.tube([(29.6, 19.2, 3.84), (29.5, 18.2, 3.86), (28.95, 17.7, 3.85)], .05, BR, 5)
    k.cyl((29.6, 19.2, 3.74), (29.6, 19.2, 3.87), .16, BR, seg=8, bevel=.02)
    for i, c in enumerate(("teal", "yellow", "cream")):
        k.box((2.1, 2.1, .09), (11.2 + .12 * i, 18.3 - .1 * i, 3.54 + .095 * i), c, bevel=.02, rot=(0, 0, (4, -9, 13)[i]))


@asset(28)
def lvg_fireplace(k):
    """Fills the 'Studio display' box (x 13.85 to 26.15, front y 18.205, z 3.99 to 10.11) back to the brick."""
    cx, f, z0, z1 = 20.0, 18.24, 3.49, 10.10
    k.push(T(cx, f, 0) @ R("X", 90))                  # wall axes: x right, y up, z towards the room
    lp = arch(0, 4.3, z0 + .35, 6.6, 2.0, 12)
    k.holed("lvg_tile", [(-6.13, z0), (-6.13, z1), (6.13, z1), (6.13, z0)], [lp], 2.2, "lvg_brick")
    k.trim(lp[1:-1], .55, .22, BR, z=0, closed=False, bevel=.08)
    for s in (-1, 1):
        k.box((.62, z1 - z0, .34), (s * 5.85, (z0 + z1) / 2, -.13), WW, bevel=.10, grain=1)
    k.box((12.28, .62, .34), (0, z1 - .30, -.13), WW, bevel=.10, grain=0)
    k.fslab("black", -4.6, 4.6, z0, 9.0, -2.25, -2.2, skip="xXyYz")
    k.box((8.6, .34, 2.4), (0, z0 + .17, -1.1), "lvg_brick", bevel=.06)
    # spark guard: brass bars in the plane of the collision box
    for i in range(9):
        x = -3.6 + .9 * i
        t = 6.6 + 2.0 * max(0, 1 - (x / 4.3) ** 2) ** .45
        k.cyl((x, z0 + .4, -.06), (x, t, -.06), .055, BR, seg=5, bevel=0, caps=(0, 0))
    for y in (z0 + .55, 6.3):
        k.box((8.4, .13, .12), (0, y, -.05), BR, bevel=.03)
    k.pop()
    for s in (-1, 1):                                  # cheeks back to the wall
        k.slab("lvg_brick", *sorted((cx + s * 6.1, cx + s * 5.4)), f + .1, 20.85, z0, z1, .06)
    k.slab("lvg_brick", cx - 6.1, cx + 6.1, f + .1, 20.85, z1 - .5, z1 - .02, .06)


@asset(29)
def lvg_fire(k):
    k.push(T(20, 19.5, 3.84))
    for x, y, a, r_ in ((-.2, -.25, 8, .34), (.3, .3, -14, .36), (0, 0, 24, .28)):
        k.push(T(x, y, .30 + (.5 if a == 24 else 0)) @ R("Z", a))
        k.cyl((-2.3, 0, 0), (2.3, 0, 0), r_, "bark", seg=9, bevel=.05)
        k.pop()
    for i, (x, y, h, w) in enumerate(((-1.6, .15, 1.7, .62), (-.7, -.05, 2.8, .82), (.35, .15, 3.3, .95), (1.4, 0, 2.2, .74), (2.2, .2, 1.3, .48), (-2.4, .2, 1.0, .42))):
        for q, m in ((1, "lvg_flame"), (.70, "glow_gold"), (.42, "bulb_warm")):
            hh, ww = h * q, w * q
            k.push(T(x, y - w * .62 * (1 - q) * 1.5, .22) @ S(1, .62, 1))
            k.lathe([(0, 0), (ww * .70, .06 * hh), (ww, .24 * hh), (ww * .86, .46 * hh), (ww * .50, .70 * hh), (ww * .18, .88 * hh), (0, hh)], m, 10, smooth=80,
                    wob=lambda a, j, r_, z, i=i, h=h: (r_ * (1 + .10 * math.sin(3 * a + i)), z))
            k.pop()
    k.pop()


@asset(30)
def lvg_mantel(k):
    """Floating shelf box x 11 to 29, y 17.645 to 20.815, z 10.97 to 11.81. Things on it stay within .4 of the brick."""
    for a, b in ((11.0, 29.0),):
        k.slab(WW, a, b, 17.66, 20.8, 10.98, 11.80, .16, grain=0)
    for x in (12.2, 27.8):
        k.box((.7, .38, .9), (x, 20.64, 10.55), WD, bevel=.09, grain=2)
    k.push(T(20, 20.80, 13.1) @ R("X", 90))
    k.lathe([(0, .02), (1.02, .02)], "metal_steel", 24, smooth=20)
    k.torus((0, 0, .10), 1.06, .16, BR, 24, 7)
    for i in range(12):
        a = math.tau * i / 12
        k.box((.62, .13, .08), (1.52 * math.cos(a), 1.52 * math.sin(a) * .82, .08), BR, bevel=.03, rot=(0, 0, math.degrees(a)))
    k.pop()
    for x, w, h, c, rr in ((13.2, 1.9, 2.0, 0, 2), (15.4, 1.5, 1.9, 2, -3), (25.4, 1.6, 2.1, 1, 2)):
        k.push(T(x, 20.80, 11.80 + h / 2) @ R("X", 90))
        k.frame(0, 0, w, h, portrait(c), (WD, PT, WD)[c], rot=rr * .4, mw=.22)
        k.pop()
    for x, r_, h in ((23.3, .17, 1.3), (23.8, .17, .9), (17.0, .17, 1.1)):
        k.cyl((x, 20.60, 11.80), (x, 20.60, 11.80 + h), r_, "cream", seg=9, bevel=.03)
        k.ball((x, 20.60, 11.80 + h + .16), .09, "bulb_warm", 7, 6, M=S(1, 1, 1.9))


@asset(31)
def lvg_booktower(k):
    """Return post box x 31.84 to 35, y 15.81 to 20.89, z 0 to 14.5: books on the front, ladder of boxes on the side."""
    x0, x1, f = 31.86, 35.0, 15.83
    k.slab(PT, x0, x0 + .34, f, 20.88, 0, 14.48, .07, grain=2)
    k.slab(PT, x1 - .34, x1, f, 20.88, 0, 14.48, .07, grain=2)
    k.fslab("lvg_plaster", x0 + .3, x1 - .3, 17.3, 17.4, 0, 14.4, skip="xXYzZ")
    k.box((x1 - x0, .5, .6), ((x0 + x1) / 2, f + .24, 14.18), PT, bevel=.10, grain=0)
    k.box((x1 - x0, .4, .7), ((x0 + x1) / 2, f + .2, .36), PT, bevel=.08, grain=0)
    n = 6
    for i in range(n):
        z = .7 + 2.2 * i
        k.slab(WW, x0 + .3, x1 - .3, f + .04, 17.35, z - .22, z, .05, grain=0)
        k.push(T(0, f + .05, 0) @ R("Z", 180))
        if i == 3:
            k.pop()
            k.lathe([(0, 0), (.4, 0), (.62, .4), (.5, .95), (.24, 1.2), (.3, 1.4)], EN, 14, T(33.0, 16.6, z))
            k.lathe([(.0, 0), (.42, 0), (.5, .5), (.42, .9), (0, .9)], "teal", 12, T(34.1, 16.6, z))
            continue
        k.books(-x1 + .36, -x0 - .36, 0, z, 1.85, 1.2, k=1.15)
        k.pop()


# =================================================================== sofas and seats
def sofa(k, W, mat, trim, n, blanket, pillows):
    """Origin = base centre on the floor, seat faces -Y. Base z .7 to 1.66, cushion top 2.635, arm top 3.45, back top 4.49."""
    hw = W / 2
    k.soft((W - .08, 6.0, .98), (0, 0, 1.19), mat, r=.16, puff=0)
    k.box((W - .5, 5.6, .16), (0, 0, .72), WD, bevel=.05, grain=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.cyl((sx * (hw - .8), sy * 2.45, 0), (sx * (hw - 1.0), sy * 2.3, .72), .19, WD, r1=.30, seg=10, bevel=.03)
            k.cyl((sx * (hw - .8), sy * 2.45, 0), (sx * (hw - .81), sy * 2.44, .16), .21, BR, seg=10, bevel=.02)
        # rolled arm: body and a fat roll on top
        x = sx * (hw - .85)
        k.soft((1.66, 5.2, 2.80), (x, -.38, 2.04), mat, r=.26, puff=.01)
        k.cyl((x, -2.97, 2.62), (x, -3.02, 2.62), .56, trim, seg=16, bevel=.02)
        k.torus((x, -3.00, 2.62), .60, .07, trim, 16, 5, M=R("X", 90))
        k.box((.95, .08, 1.7), (x, -2.95, 1.55), mat, bevel=.04)
    w = (W - 3.5) / n
    k.soft((W - .06, 1.12, 3.26), (0, 2.50, 2.85), mat, r=.20, puff=.0)
    for i in range(n):
        x = -(W - 3.5) / 2 + w * (i + .5)
        k.soft((w - .06, 4.72, 1.02), (x, -.52, 2.12), mat, r=.26, puff=.05, rot=(0, 0, k.rng.uniform(-.3, .3)))
        k.push(T(x, -.52, 0))
        k.piping(w - .10, 4.70, .28, 2.50, trim, .055)
        k.pop()
        k.soft((w - .10, .52, 1.95), (x, 1.86, 3.40), mat, r=.24, puff=.08)
        for q in (-1, 1):
            k.ball((x + q * w * .22, 1.58, 3.45), .10, trim, 7, 5)
    for x, sz, m, rr, tr in pillows:
        k.cushion(sz, sz, .75, T(x, 1.62, 2.66 + sz / 2 * .92) @ R("Z", 0) @ R("X", 90) @ R("Z", rr) @ R("X", -4), m, tr)
    if blanket:
        x, wd, m = blanket
        # over the back and down the seat side
        k.push(T(x, 0, 0))
        k.drape([(3.09, 2.0), (3.10, 2.9), (3.10, 3.9), (3.07, 4.38), (2.88, 4.54), (2.4, 4.54), (2.0, 4.53), (1.66, 4.46), (1.50, 4.05), (1.45, 3.6), (1.46, 3.05)][::-1], wd, m, n=8, th=.05, wav=.02, fringe="cream")
        k.pop()


@asset(33)
def lvg_sofa_teal(k):
    sofa(k, 19.5, TEAL, "gold", 2, (4.6, 3.6, "lvg_knit"), [(-6.7, 1.75, CREAM, 6, "gold"), (-5.0, 1.5, MUST, -9, None)])


@asset(34)
def lvg_sofa_cream(k):
    sofa(k, 22.4, CREAM, "teal", 2, (-5.4, 4.0, "lvg_knit"), [(8.0, 1.75, TEAL, -7, "gold"), (6.2, 1.5, MUST, 10, None), (.3, 1.6, TEAL, 5, None)])


@asset(35)
def lvg_coffee(k):
    """Top 13.4 x 5.84, z 2.07 to 2.61. Sides at +-5.93. Free underneath: players slide through."""
    for s in (-1, 1):
        k.slab(WW, -6.68, 6.68, *sorted((s * 2.90, s * .02)), 2.08, 2.60, .14, grain=0)
        k.box((.93, 4.8, 2.0), (s * 5.93, 0, 1.08), WW, bevel=.13, grain=2)
        k.box((1.02, 4.9, .22), (s * 5.93, 0, .11), WD, bevel=.05, grain=1)
        k.box((.34, 3.6, .07), (s * 3.2, 0, 2.60), WD, bevel=.03, grain=1)
    k.box((2.1, 1.5, .13), (-3.4 + 5.0, .7, 2.67), "teal", bevel=.03, rot=(0, 0, 12))
    k.box((1.9, 1.35, .12), (1.7, .72, 2.79), "yellow", bevel=.03, rot=(0, 0, -6))
    k.card("lvg_art", portrait(0), 1.0, 1.25, M=T(1.7, .72, 2.86) @ R("Z", 84))
    k.lathe([(0, .02), (.95, .02), (1.1, .16), (1.03, .16), (.9, .07), (0, .07)], EN, 18, T(-1.7, -.6, 2.60))


@asset(36)
def lvg_dining(k):
    """Origin = table centre. Top 6 x 10, z 3.0 to 3.4. Legs at +-2.56, +-4.31."""
    for i in range(3):
        k.box((1.98, 9.98, .39), (-2 + 2 * i, 0, 3.20), WW, bevel=.13, grain=1, jitter=.01)
    k.box((4.9, 8.4, .30), (0, 0, 2.90), WD, bevel=.05, grain=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.cyl((sx * 2.56, sy * 4.31, 0), (sx * 2.56, sy * 4.31, 3.02), .17, WD, r1=.27, seg=10, bevel=.03)
            k.cyl((sx * 2.56, sy * 4.31, 0), (sx * 2.56, sy * 4.31, .20), .20, BR, seg=10, bevel=.02)
    k.drape([(-5.03, 2.5), (-5.02, 3.0), (-4.96, 3.32), (-4.7, 3.39), (-2, 3.40), (2, 3.40), (4.7, 3.39), (4.96, 3.32), (5.02, 3.0), (5.03, 2.5)][::-1], 1.9, TEAL, n=5, th=.045, wav=.006, fringe="gold")
    for sx in (-1, 1):
        for y in (-3.43, 3.43):
            k.lathe([(0, .0), (.62, 0), (.84, .09), (.80, .10), (.58, .035), (0, .035)], "white", 20, T(sx * 1.85, y, 3.41))
            k.lathe([(0, 0), (.40, 0), (.54, .06), (0, .02)], EN, 16, T(sx * 1.85, y, 3.45))
    k.lathe([(0, 0), (.7, 0), (1.05, .22), (.98, .22), (.66, .07), (0, .07)], "teal", 20, T(0, 0, 3.46))
    for i in range(4):
        k.ball((.38 * math.cos(i * 1.57), .38 * math.sin(i * 1.57), 3.68), .20, "yellow", 8, 6)


@asset(37)
def lvg_chair(k):
    """Origin = seat centre, back towards -X (box x -1.29 to -.87, z 1.82 to 4.04). Seat 2.48 x 2.56, top 2.125."""
    k.box((2.42, 2.5, .28), (0, 0, 1.86), PT, bevel=.09, grain=1)
    k.soft((2.34, 2.42, .26), (.02, 0, 2.0), MUST, r=.12, puff=.02)
    for sy in (-1, 1):
        k.cyl((1.05, sy * 1.08, 0), (.95, sy * 1.0, 1.8), .12, PT, r1=.17, seg=8, bevel=.02)
        k.box((.30, .30, 4.05), (-1.08, sy * 1.10, 2.02), PT, bevel=.08, grain=2)
        k.box((2.0, .14, .14), (0, sy * 1.05, .8), PT, bevel=.03)
    k.box((.34, 2.5, .72), (-1.08, 0, 3.66), PT, bevel=.12, grain=1)
    k.box((.22, 2.1, .40), (-1.08, 0, 2.05), PT, bevel=.07, grain=1)
    for y in (-.76, -.38, 0, .38, .76):
        k.box((.24, .28, 1.9), (-1.08, y, 2.75), PT, bevel=.05, grain=2)


@asset(38)
def lvg_armchair(k):
    """Seat box 3.8 x 3.6, z 1.63 to 2.33; back box y +1.175 to +1.825, z 1.85 to 3.95. Faces -Y, no arms (none in the collision)."""
    k.box((3.6, 3.4, .30), (0, 0, 1.62), WD, bevel=.08, grain=0)
    k.soft((3.76, 3.5, .66), (0, -.03, 1.99), MUST, r=.24, puff=.03)
    k.push(T(0, -.03, 0))
    k.piping(3.72, 3.46, .26, 2.22, "teal", .05)
    k.pop()
    k.soft((3.74, .62, 2.35), (0, 1.5, 2.78), MUST, r=.27, puff=.02)
    for x in (-.95, 0, .95):
        for z in (2.7, 3.3):
            k.ball((x, 1.19, z), .09, "teal", 7, 5)
    for sx in (-1, 1):
        k.cyl((sx * 1.55, -1.5, 0), (sx * 1.35, -1.3, 1.5), .13, WD, r1=.20, seg=9, bevel=.03)
        k.cyl((sx * 1.55, 1.75, 0), (sx * 1.35, 1.35, 1.5), .13, WD, r1=.20, seg=9, bevel=.03)
    k.push(T(-.95, 0, 0) @ R("Z", -2))
    k.drape([(1.85, 2.6), (1.88, 3.3), (1.86, 3.78), (1.72, 3.93), (1.5, 3.96), (1.28, 3.93), (1.16, 3.75), (1.14, 3.2)][::-1], 1.5, "lvg_knit", n=5, th=.04, wav=.015, fringe="cream")
    k.pop()


# =================================================================== gallery
@asset(39)
def lvg_settee(k):
    """Daybed box 10 x 4.3 x 2.92, flat top. Origin = centre on the deck, front -Y."""
    k.box((9.9, 4.2, 1.1), (0, 0, .62), WW, bevel=.12, grain=0)
    for x in (-3.3, 0, 3.3):
        k.box((3.1, .14, .8), (x, -2.12, .62), PT, bevel=.06, grain=0)
        k.box((.8, .12, .16), (x, -2.22, .66), BR, bevel=.04)
    k.soft((9.94, 4.26, 1.76), (0, 0, 2.03), TEAL, r=.20, puff=.02)
    k.piping(9.94, 4.26, .2, 1.95, "gold", .05)
    for a in (-4, -2.4, -.8, .8):
        for b in (-1.0, 1.0):
            k.ball((a, b, 2.88), .09, "gold", 7, 5)
    k.push(T(3.0, 0, 0))
    k.drape([(-2.26, .9), (-2.24, 1.8), (-2.18, 2.6), (-1.95, 2.86), (-1.5, 2.92), (0, 2.93), (1.5, 2.92), (2.0, 2.86)][::-1], 2.6, "lvg_knit", n=6, th=.04, wav=.02, fringe="cream")
    k.pop()


@asset(40)
def lvg_bookcase(k):
    """Gallery bookcase 11 x 3.38 x 8.8, origin centre on the deck, front -Y."""
    W, D, H = 11.0, 3.38, 8.8
    f = -D / 2 + .04
    for x in (-W / 2 + .2, -1.85, 1.85, W / 2 - .2):
        k.box((.40, D - .06, H - .1), (x, 0, H / 2), WW, bevel=.08, grain=2)
    k.box((W, D, .45), (0, 0, H - .23), WW, bevel=.12, grain=0)
    k.box((W, D - .1, .7), (0, 0, .36), WD, bevel=.08, grain=0)
    k.fslab("lvg_plaster", -W / 2 + .1, W / 2 - .1, .55, .6, .5, H - .3, skip="xXYzZ")
    for i in range(3):
        x = -3.7 + 3.68 * i
        for j in range(4):
            z = .72 + 1.95 * j
            if j:
                k.box((3.4, 2.1, .20), (x, f + 1.1, z - .1), WW, bevel=.05, grain=0)
            if (i, j) in ((1, 2), (0, 0), (2, 3)):
                k.push(T(x, 0, z))
                if j == 2:
                    k.balloon((0, -.7, 1.0), .52, "teal")
                    k.cyl((0, -.7, 0), (0, -.7, .3), .4, WD, seg=10)
                else:
                    k.lathe([(0, 0), (.42, 0), (.68, .4), (.62, .8), (.3, 1.1), (.4, 1.3)], EN, 14, T(-.8, -.7, 0))
                    k.lathe([(0, 0), (.4, 0), (.5, .5), (.3, .85), (0, .85)], "cream", 12, T(.6, -.7, 0))
                k.pop()
                continue
            k.push(T(0, f + .03, 0) @ R("Z", 180))
            k.books(-x - 1.62, -x + 1.62, 0, z, 1.62, 1.3, k=1.15, full=.94)
            k.pop()


# =================================================================== lights and plants
@asset(41)
def lvg_pendant(k):
    """Big enamel dome. Origin = ceiling rose, rim 8.6 below."""
    k.cyl((0, 0, -.4), (0, 0, 0), .5, BR, r1=.62, seg=12)
    k.tube([(0, 0, -.35), (.05, .02, -3), (0, 0, -6.5)], .06, "black", 5, caps=False)
    k.cyl((0, 0, -7.0), (0, 0, -6.2), .34, BR, r1=.20, seg=12)
    prof = [(2.7, -8.75), (2.62, -8.35), (2.15, -7.65), (1.35, -7.1), (.5, -6.88), (.3, -6.85)]
    k.lathe(prof, "metal_teal", 26)
    k.lathe([(2.6, -8.72), (2.7, -8.80), (2.80, -8.72), (2.7, -8.64)], BR, 26, smooth=80)
    k.lathe([(r - .06, z - .05) for r, z in prof][::-1], "cream", 26)
    k.ball((0, 0, -8.0), .62, "bulb_warm", 14, 9)


@asset(42)
def lvg_pendant_small(k):
    """Island lamp. Origin on the soffit, rim 2.9 below."""
    k.cyl((0, 0, -.2), (0, 0, 0), .3, BR, seg=10)
    k.tube([(0, 0, -.15), (0, 0, -1.7)], .04, "black", 4, caps=False)
    k.lathe([(1.05, -2.9), (.98, -2.6), (.5, -1.95), (.18, -1.75), (.10, -1.6)], EN, 18)
    k.lathe([(1.0, -2.86), (.93, -2.6), (.46, -2.0)][::-1], "cream", 18)
    k.ball((0, 0, -2.55), .32, "bulb_warm", 10, 7)


@asset(43)
def lvg_sconce(k):
    """Wall lamp, .4 deep. Origin on the wall, front +Y."""
    k.box((.7, .12, 1.3), (0, .06, 0), BR, bevel=.05)
    k.lathe([(.52, 0), (.46, .5), (.30, .95)], "cream", 10, T(0, .02, .1) @ S(1, .72, 1), arc=180)
    k.ball((0, .14, .42), .20, "bulb_warm", 8, 6, M=S(1, .7, 1))


@asset(44)
def lvg_festoon(k):
    """Bulbs on a cord from the west truss to the east wall, 60 long, high over the play space."""
    pts = [V((-34, 0, 0)), V((-23, 0, -2.0)), V((-12, 0, -.2)), V((0, 0, -2.3)), V((12, 0, -.2)), V((23, 0, -2.0)), V((34, 0, 0))]
    p = smoothpath(pts, 37)
    k.tube(p, .05, "black", 4, caps=False)
    for i in range(2, 36, 2):
        q = p[i]
        k.cyl(q, q - Z * .30, .10, "black", seg=6, bevel=0, caps=(0, 0))
        k.ball(q - Z * .50, .24, "bulb_warm", 8, 6, M=S(1, 1, 1.2))


@asset(45)
def lvg_plant_big(k):
    """Broad leaves in a teal band pot, about 5.5 high."""
    k.pot(1.25, 1.9, "terracotta", band="cream")
    k.leaves((0, 0, 1.6), 3.9, 13, 2.4, w=.62, droop=.8)


@asset(46)
def lvg_plant_tall(k):
    k.pot(.95, 1.5, EN)
    for i in range(3):
        a = i * 2.1
        k.leaves((.2 * math.cos(a), .2 * math.sin(a), 1.2), 4.4, 6, .85, w=.26, droop=.12, seg=4)


@asset(47)
def lvg_plant_hang(k):
    """Origin = hook. Pot hangs 2.4 down, stems trail about 4 below it."""
    k.pot(.85, 1.15, "cream", z=-3.5)
    for i in range(3):
        a = i * 2.094
        k.tube([(.9 * math.cos(a), .9 * math.sin(a), -2.4), (0, 0, 0)], .035, "gold", 4, caps=False)
    for i in range(7):
        a = i * .9
        d = (math.cos(a), math.sin(a), 0)
        k.trail((.8 * d[0], .8 * d[1], -2.4), k.rng.uniform(2.2, 4.8), 9, d=d, w=.42)
    k.leaves((0, 0, -2.6), 1.3, 8, 1.1, w=.75)


@asset(48)
def lvg_plant_vine(k):
    """Trailing plant for a high ledge: origin on the ledge, front +Y. Trails stay within .4 of the wall below."""
    k.pot(.7, 1.0, "terracotta")
    k.leaves((0, 0, .8), 1.4, 9, 1.0, w=.7)


@asset(49)
def lvg_sill_a(k):
    """Things on a deep window sill, behind the collision wall. 15 long, y is towards the room."""
    k.pot(.85, 1.25, "terracotta", x=-5.8, band="cream")
    k.leaves((-5.8, 0, 1.0), 2.9, 11, 1.2, w=.55, droop=.6)
    k.pot(.6, .95, EN, x=-3.6, y=.1)
    k.leaves((-3.6, .1, .8), 1.8, 9, .6, w=.3, droop=.1, seg=4)
    k.pot(.7, 1.05, "cream", x=5.9)
    k.leaves((5.9, 0, .85), 2.3, 10, 1.0, w=.5, droop=.6)
    for i, c in enumerate(("teal", "yellow", "pine")):
        k.box((1.5, 1.05, .24), (3.3 + .08 * i, 0, .12 + .25 * i), c, bevel=.03, rot=(0, 0, 5 * i))


# =================================================================== the town outside
@asset(60)
def lvg_town(k):
    """Hillside houses west of the windows, x -48 to -110. Seen through glass, so big shapes only."""
    r = k.rng
    cols = ["stucco_yellow", "stucco_teal", "stucco_violet", "stucco_cream", "stucco_coral"]
    c = 0
    for row, (x, base, n, w) in enumerate(((-56, -16, 7, 13.5), (-74, -5, 8, 14.0), (-94, 7, 9, 15.5))):
        for i in range(n):
            y = (i - (n - 1) / 2) * w * 1.03 + r.uniform(-1.2, 1.2) + 2
            h, ww, d = r.uniform(13, 19), w * r.uniform(.84, .96), 13
            m = cols[(c * 2 + row) % 5]
            c += 1
            k.push(T(x + r.uniform(-1.5, 1.5), y, base) @ R("Z", r.uniform(-7, 7)))
            k.flat(m, (d, ww, h + 14), (-d / 2, 0, h / 2 - 7), skip="zx", grain=2)
            k.box((.7, ww + .5, .7), (.02, 0, h * .52), "concrete", bevel=.12)
            if r.random() < .72:
                q, e = ww / 2 + .7, h + r.uniform(3.4, 5)
                k.add([(.9, -q, h - .2), (.9, q, h - .2), (-d, q, h - .2), (-d, -q, h - .2), (-d / 2, -q, e), (-d / 2, q, e)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], "roof_tile", smooth=20)
            else:
                k.flat("concrete", (d + .6, ww + .7, 1.2), (-d / 2, 0, h + .3), skip="z")
                k.cyl((-4, ww * .2, h + .8), (-4, ww * .2, h + 3.4), 1.3, "metal_blue", seg=10, bevel=.2)
            for zz in (h * .22, h * .72):
                for s in (-1, 1):
                    yy = s * ww * .24
                    k.fslab("window_warm", 0, .12, yy - 1.25, yy + 1.25, zz - 1.5, zz + 1.5, skip="xzZyY")
                    for a, b, u, v in ((-1.5, -1.2, -1.8, 1.8), (1.2, 1.5, -1.8, 1.8), (-1.5, 1.5, 1.5, 1.9), (-1.7, 1.7, -2.0, -1.5), (-.12, .12, -1.5, 1.5)):
                        k.fslab("plastic_white", 0, .3, yy + a, yy + b, zz + u, zz + v, skip="xz")
                    if row < 2 and r.random() < .6:
                        for q in (-1, 1):
                            k.fslab(PT, 0, .28, *sorted((yy + q * 1.55, yy + q * 2.6)), zz - 1.6, zz + 1.6, skip="xz")
            k.pop()


@asset(61)
def lvg_coats(k):
    """Peg rail beside the front door. Everything stays within .4 of the wall."""
    k.push(SOUTH @ T(18.0, 0, 0))
    k.box((4.6, .7, .2), (0, 8.6, .08), WW, bevel=.07, grain=0)
    for x in (-1.6, 0, 1.6):
        k.cyl((x, 8.6, .15), (x, 8.75, .38), .10, BR, seg=7, bevel=.02)
    k.push(T(-1.45, 6.6, .10))                         # mustard raincoat, flat against the wall
    k.plate([(-.35, 1.9), (.35, 1.9), (.95, 1.5), (1.25, -.4), (.92, -.5), (.72, .8), (.95, -2.1), (-.95, -2.1), (-.72, .8), (-.92, -.5), (-1.25, -.4), (-.95, 1.5)], .26, "lvg_enamel", bevel=.10)
    for y in (1.0, .2, -.6):
        k.ball((.06, y, .15), .08, "teal", 7, 5)
    k.pop()
    k.push(T(1.6, 0, .16))                             # striped scarf
    for s_, L in ((-.24, 3.6), (.24, 2.9)):
        for i in range(int(L / .45)):
            k.box((.46, .46, .16), (s_ + .03 * math.sin(i * 1.7), 8.4 - .45 * i, 0), ("cream", "teal")[i % 2], bevel=.05)
    k.pop()
    k.pop()


def merged(name, *items):
    """One asset from several, so shared materials become one MeshPart."""
    @asset(70)
    def go(k):
        for fn, x, y, z, yaw, s_ in items:
            k.push(T(x, y, z) @ R("Z", yaw) @ S(s_))
            fn(k)
            k.pop()
    A[name] = lambda: _named(go, name)
    del A["go"]


def _named(fn, name):
    from build_living_kit import LKit, export
    k = LKit(70)
    fn(k)
    return export(k, name)


O = (0, 0, 0, 0, 1)
merged("lvg_kitchen_set", (lvg_kitchen, *O), (lvg_cupboards, *O), (lvg_pans, *O), (lvg_fridge, -17, 30.91, 0, 0, 1), (lvg_island, -5, 18.6, 0, 0, 1),
       (lvg_stool, -10.4, 13.98, 0, 1.5, 1), (lvg_stool, -5, 13.98, 0, -1, 1), (lvg_stool, .4, 13.98, 0, 1, 1))
merged("lvg_hearth_set", (lvg_chimney, *O), (lvg_hearth, *O), (lvg_fireplace, *O), (lvg_mantel, *O), (lvg_booktower, *O))
merged("lvg_dining_set", (lvg_dining, 29, 6, 0, 0, 1), (lvg_chair, 24.58, 9.43, 0, 0, 1), (lvg_chair, 24.58, 2.57, 0, 0, 1), (lvg_chair, 33.42, 9.43, 0, 180, 1), (lvg_chair, 33.42, 2.57, 0, 180, 1))
merged("lvg_gallery_set", (lvg_settee, 4, 31.7, 16.1, 0, 1), (lvg_bookcase, 19.4, 32.29, 16.1, 0, 1))
PENDANTS = [(-13, -11), (14, -11), (-9, 7), (22, 7)]
merged("lvg_lamps", *[(lvg_pendant, x, y, 32, 0, 1) for x, y in PENDANTS], *[(lvg_pendant_small, x, 18.6, 15.38, 0, 1) for x in (-10.4, -4.6, 1.2)], (lvg_pendant_small, -28, 25.5, 15.38, 0, 1.15),
       *[(lvg_sconce, 34.98, y, 17.6, 90, 1) for y in (12.4, .1)], *[(lvg_sconce, x, 33.98, 22.8, 180, 1) for x in (-14.9, 10.8)], *[(lvg_sconce, x, -33.98, 9.4, 0, 1) for x in (-15.95, 17.4)])
merged("lvg_greens", (lvg_sill_a, -36.35, -21, 2.45, -90, 1), (lvg_sill_a, -36.35, 1, 2.45, 90, 1), (lvg_plant_tall, -36.3, 29, 5.25, 0, .8), (lvg_plant_big, -36.3, 22.3, 5.25, 40, .62),
       (lvg_plant_big, -36.3, 25.6, 18.65, 0, .8), (lvg_plant_vine, 16.4, 32.2, 24.9, 0, 1.25), (lvg_plant_tall, 22.6, 32.3, 24.9, 0, .8), (lvg_plant_vine, -15.8, 31.6, 9.95, 0, 1.1))
merged("lvg_greens_hung", (lvg_plant_hang, -31.2, -19, 25.8, 0, 1.15), (lvg_plant_hang, -31.2, -1, 25.8, 70, 1.15), (lvg_plant_hang, 31, -19, 25.8, 130, 1.1))
for _n in ("lvg_kitchen", "lvg_cupboards", "lvg_pans", "lvg_fridge", "lvg_island", "lvg_stool", "lvg_chimney", "lvg_hearth", "lvg_fireplace", "lvg_mantel", "lvg_booktower", "lvg_dining", "lvg_chair",
           "lvg_settee", "lvg_bookcase", "lvg_pendant", "lvg_pendant_small", "lvg_sconce", "lvg_sill_a", "lvg_plant_tall", "lvg_plant_big", "lvg_plant_vine", "lvg_plant_hang"):
    del A[_n]


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    dd.reset()
    todo = [n for n in A if not args or n in args or any(a.endswith("*") and n.startswith(a[:-1]) for a in args)]
    bad = []
    for n in todo:
        try:
            A[n]()
        except Exception as e:                         # keep going, report all of them at the end
            import traceback
            traceback.print_exc()
            bad.append(f"{n}: {e}")
    if bad:
        raise SystemExit("FAILED " + " | ".join(bad))
