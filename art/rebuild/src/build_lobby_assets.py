"""Assets of the full outdoor lobby. tools/rebuild/blender.sh art/rebuild/src/build_lobby_assets.py -- [names...] [--look]
Pieces named lobby_* that carry "world": true are built in plaza coordinates (Blender, plaza centre = origin, +Y = north, away from
the spawn) and are placed at 0,0,0. The others have the origin at ground centre-front, front facing +Y."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_lobby_kit import *  # noqa: E402,F403
from build_lobby_kit import Set, AX, UP, T, R, V, TAU, coll, emblem, lamp_head, remap, strip, compact, row_house, moved  # noqa: E402
from build_district_kit import balloon2d, export, clear, load  # noqa: E402
import build_district_bldg as B  # noqa: E402
import build_district_ground as G  # noqa: E402
import build_district_props as P  # noqa: E402
import dd  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
S_, E_, W_, N_ = 180, -90, 90, 0
CY = -8.0                                   # training court centre in Blender y (layout z = +8)
CX = -66.0
WALLY = -46.5                               # face of the south gateway wall
PADS = [(1, -59.85, 12.6, 16.1), (2, -90.85, 16.1, 20.7), (3, -124.15, 19.5, 26.4)]     # mode, y, pad length, board width
ENDY = -143.0

STEEL = {"metal_brass": "metal_steel"}
WORLD = {"world": True}


# ------------------------------------------------------------------ hero houses: the four district houses in new coats, about half the parts
def without(k, *mats):
    """Leave out every face of a material (weeds, vines)."""
    keep = [i for i, m in enumerate(k.mi) if k.mats[m] not in mats]
    k.f, k.uv, k.mi, k.ft = ([a[i] for i in keep] for a in (k.f, k.uv, k.mi, k.ft))
    return compact(k)


def hero(which, table, drop=("antenna", "brick", "laundry", "pipe", "ac", "plants")):
    k, _, ex = {"a": B.bldg_a, "b": B.bldg_b, "c": B.bldg_c, "d": B.bldg_d}[which]()
    strip(k, *drop)
    metal = table.pop("metal")
    t = {m: metal for m in ("metal_red", "metal_blue", "metal_navy", "metal_teal", "metal_yellow", "metal_steel", "rubber_black", "hazard")}
    t.update({"fabric_navy": table.get("fabric_red", "fabric_navy"), "wood_warm": "wood_dark", "terracotta": "concrete", "bulb_warm": "window_warm"})
    t.update(table)
    remap(k, t)
    return k, k.cols


HERO = {
    # north row, left to right as seen from the spawn
    "lobby_house_d1": ("d", dict(metal="metal_teal", stucco_coral="stucco_violet", stucco_teal="stucco_violet", brick_red="brick_painted", fabric_red="fabric_mustard", glass_window="window_warm")),
    "lobby_house_c1": ("c", dict(metal="metal_blue", stucco_violet="stucco_teal", brick_red="brick_painted", roof_tile="metal_yellow", roof_corrugated="wood_dark", fabric_red="fabric_navy")),
    "lobby_house_a1": ("a", dict(metal="metal_teal", stucco_coral="stucco_cream", stucco_cream="stucco_yellow", brick_red="brick_painted", fabric_red="fabric_navy", glass_window="window_warm")),
    "lobby_house_c2": ("c", dict(metal="metal_yellow", stucco_violet="stucco_violet", stucco_cream="stucco_yellow", brick_red="brick_painted", roof_tile="metal_teal", roof_corrugated="wood_dark", fabric_red="fabric_navy", window_warm="glass_window")),
    # plaza level
    "lobby_house_b1": ("b", dict(metal="metal_blue", stucco_coral="stucco_cream", brick_red="brick_painted", stucco_yellow="stucco_cream", fabric_red="fabric_navy", glass_window="window_warm", roof_corrugated="wood_dark", roof_tile="metal_blue")),
    "lobby_house_b2": ("b", dict(metal="metal_navy", stucco_teal="stucco_cream", stucco_coral="stucco_teal", stucco_yellow="stucco_teal", brick_red="brick_painted", fabric_red="fabric_navy", window_warm="glass_window", roof_corrugated="wood_dark", roof_tile="stucco_violet")),
    "lobby_house_d2": ("d", dict(metal="metal_blue", stucco_coral="stucco_teal", stucco_yellow="stucco_cream", brick_red="brick_painted", fabric_red="fabric_navy", stucco_teal="stucco_cream", window_warm="glass_window")),
    "lobby_house_a2": ("a", dict(metal="metal_blue", stucco_coral="stucco_violet", stucco_cream="stucco_violet", brick_red="brick_painted", fabric_red="fabric_mustard", roof_corrugated="metal_blue", glass_window="window_warm")),
}


def hero_builder(name):
    def go():
        w, table = HERO[name]
        k, cols = hero(w, dict(table))
        return k, name, 6000, cols, {"emissive_parts": [m for m in ("window_warm",) if m in k.mats], "opaque": ["glass_window"]}
    return go


# ------------------------------------------------------------------ ground
def lobby_ground():
    k, _, b, cols, ex = G.ground_plaza()
    without(remap(k, {"court_red": "court_blue"}), "leaf_broad")
    # everything outside the play space: one dark sheet, far below the pavers, so no gap ever shows the void
    k.quad("paver_stone", [(-420, -480, -.7), (420, -480, -.7), (420, 420, -.7), (-420, 420, -.7)])
    # pavers under the houses and out to the training court
    for x0, y0, x1, y1 in ((45, -48, 64, 47), (-64, 23, -45, 47), (-48.6, -48, -45, 23), (33, -48, 45, -45), (-45, -48, -33, -45)):
        k.box("paver_stone", (x1 - x0, y1 - y0, .5), ((x0 + x1) / 2, (y0 + y1) / 2, -.25), skip="z", off=((x0 + x1) / 2, (y0 + y1) / 2))
    # the runway arrows used to point at the ring; the way into match street is south now, so mirror them
    me = {i for i, p in enumerate(k.v) if abs(p.x) < 5 and -38.2 < p.y < -26.4 and p.z > .1}
    for i in me:
        k.v[i].y = -64.6 - k.v[i].y
    for f, u in zip(k.f, k.uv):
        if all(i in me for i in f):
            f.reverse()
            u.reverse()
    # painted arrows from the spawn to the training gate
    for i in range(3):
        x = -40.2 - i * 2.4 + 2.4
        for s in (-1, 1):
            q = [(x - 1.8, CY, .17), (x - .6, CY, .17), (x + 1.2, CY + s * 3.0, .17), (x, CY + s * 3.0, .17)]
            k.quad("paint_line", q if s < 0 else q[::-1])
    cs = list(cols) + [coll((54.5, -.5, -.95), (19, 95, 2)), coll((-54.5, 35, -.95), (19, 24, 2)), coll((-46.8, -12.5, -.95), (3.6, 71, 2))] + [coll((s * 39, -46.5, -.95), (12.2, 3.2, 2)) for s in (-1, 1)]
    return k, "lobby_ground", 6000, cs, {**WORLD, "walk_height": .05}


def lobby_street():
    """Match street floor with six painted pads, festoons overhead and the house row that closes the far end."""
    k = Set(61)
    rect = G.rect
    X, Y0, Y1 = 33, -45, -160
    for y0, y1 in ((-83, -45), (-121, -83), (-160, -121)):
        rect(k, "asphalt", -24, y0, 24, y1, 0, .5)
        for s in (-1, 1):
            rect(k, "paver_stone", min(s * 24, s * X), y0, max(s * 24, s * X), y1, 0, .5)
    for s in (-1, 1):
        k.box("concrete", (.7, 98, .1), (s * 24, -94, 0), skip="z", off=(0, 0))
    # centre lane: teal carpet, white edges, arrows and a crossing at the gateway
    rect(k, "court_teal", -7.4, -141, 7.4, -50.5, .05)
    for s in (-1, 1):
        G.line(k, (s * 7.6, -141), (s * 7.6, -50.5), .4, .06)
    for i in range(7):
        rect(k, "paint_line", -7.6 + i * 2.34, -49.8, -7.6 + i * 2.34 + 1.3, -46.8, .06)
    for y in (-71.5, -75.4, -105.6, -109.5):
        for s in (-1, 1):
            q = [(0, y - 2.4, .075), (0, y - .9, .075), (s * 4.2, y + 1.6, .075), (s * 4.2, y + .1, .075)]
            k.quad("court_yellow", q if s > 0 else q[::-1])
    # pads: flat paint, one colour per mode, white rim and corner ticks. Nothing here is higher than .06
    for mode, y, L, _ in PADS:
        c = ("court_yellow", "court_blue", "court_teal")[mode - 1]
        for s in (-1, 1):
            x = s * 16.1
            rect(k, "paint_line", x - 6.95, y - L / 2, x + 6.95, y + L / 2, .035)
            rect(k, c, x - 6.4, y - L / 2 + .55, x + 6.4, y + L / 2 - .55, .06)
            # mode pips on the kerb side of the pad towards the lane
            for i in range(mode):
                rect(k, "paint_line", s * 8.35 - .28, y + (i - (mode - 1) / 2) * 1.6 - .5, s * 8.35 + .28, y + (i - (mode - 1) / 2) * 1.6 + .5, .06)
    # wires over the street, hung off the house fronts
    for i, (y, z) in enumerate(((-55, 20), (-79, 21), (-104, 20.5), (-131, 21))):
        k.string((-30, y - 2 * (-1) ** i, z), (30, y + 2 * (-1) ** i, z), 3.6, 13, light=i > 0)
    # far end: a low terrace with a mural and three houses, the tall one on the axis
    k.push(T(0, ENDY))
    row_house(k, 0, 17, 3, (["stucco_teal", "stucco_yellow", "stucco_violet"], "plastic_white", "metal_yellow", "fabric_navy", "metal_blue", "window_warm"), "metal_teal", "shop", lean=.3)
    row_house(k, -18.6, 17, 2, (["stucco_yellow", "stucco_violet"], "plastic_white", "metal_teal", "fabric_navy", "metal_blue", "window_warm"), "flat", "door", lean=-.5)
    row_house(k, 18.6, 17, 2, (["stucco_violet", "stucco_cream"], "plastic_white", "metal_blue", "fabric_navy", "metal_yellow", "window_warm"), "tank", "garage", lean=.6)
    for s in (-1, 1):
        k.planter(s * 13.4, 2.0, 5.2, 2.0)
        k.lamp(s * 10.0, 3.0, 0, light=False)
    k.pop()
    cs = [coll((0, -102.5, -.95), (2 * X, 115, 2))] + k.cs
    return k, "lobby_street", 14000, cs, {**WORLD, "walk_height": .05, "lights": k.ls, "emissive_parts": ["bulb_warm", "window_warm"]}


def side_row(name, spec, dress, seed):
    """One side of the match street as a single asset, local X along the street, front +Y at y = 0."""
    k = Set(seed)
    for args in spec:
        row_house(k, *args[0], **args[1])
    dress(k)
    k.box("brick_painted", (96, .8, 8), (0, -2.4, 4), skip="zxXy", off=(0, 0))          # closes the slits between houses
    return k, name, 14000, k.cs, {"lights": k.ls, "emissive_parts": ["window_warm", "bulb_warm"]}


def lobby_row_west():
    w, m, t = "plastic_white", "metal_blue", "metal_yellow"
    spec = [((-39, 17, 3, (["stucco_yellow", "stucco_teal", "stucco_yellow"], w, m, "fabric_navy", m, "window_warm"), "flat", "shop"), dict(lean=.4)),
            ((-20.5, 18, 2, (["brick_painted", "stucco_violet"], w, t, "fabric_navy", m, "window_warm"), "metal_teal", "garage"), dict(lean=-.5)),
            ((-.5, 20, 3, (["stucco_teal", "stucco_cream", "stucco_violet"], w, m, "fabric_mustard", t, "window_warm"), "tin", "shop"), dict(lean=.3)),
            ((19, 17.5, 2, (["stucco_violet", "stucco_yellow"], w, m, "fabric_navy", m, "window_warm"), "tank", "door"), dict(lean=.6)),
            ((38, 19, 3, (["stucco_cream", "stucco_teal", "stucco_cream"], w, t, "fabric_mustard", t, "window_warm"), "metal_yellow", "shop"), dict(lean=-.4))]

    def dress(k):
        for x in (-21.0, 9.0):                              # the gaps between the boards
            k.lamp(x - 3.2, 3.4, 0, light=False)
    return side_row("lobby_row_west", spec, dress, 71)


def lobby_row_east():
    w, m, t = "plastic_white", "metal_teal", "metal_blue"
    spec = [((-38.5, 18, 2, (["stucco_teal", "stucco_yellow"], w, t, "fabric_navy", t, "glass_window"), "tin", "garage"), dict(lean=.5)),
            ((-19.5, 18.5, 3, (["stucco_cream", "stucco_violet", "stucco_cream"], w, m, "fabric_mustard", m, "glass_window"), "metal_blue", "shop"), dict(lean=-.4)),
            ((.5, 19.5, 2, (["stucco_yellow", "stucco_cream"], w, t, "fabric_navy", t, "glass_window"), "tank", "shop"), dict(lean=.4)),
            ((19.5, 17, 3, (["brick_painted", "stucco_teal", "stucco_yellow"], w, m, "fabric_mustard", m, "glass_window"), "flat", "door"), dict(lean=-.3)),
            ((38, 18.5, 2, (["stucco_violet", "stucco_teal"], w, t, "fabric_navy", t, "glass_window"), "stucco_violet", "shop"), dict(lean=.5))]

    def dress(k):
        for x in (21.0, -9.0):
            k.lamp(x + 3.2, 3.4, 0, light=False)
    return side_row("lobby_row_east", spec, dress, 72)


# ------------------------------------------------------------------ north hillside in one piece
def lobby_north():
    k = Set(62)
    paint = {"brick_red": "brick_painted", "stucco_coral": "stucco_violet", "asphalt": "paver_stone", "court_red": "court_yellow", "brick_painted": "stucco_cream",
             "metal_red": "metal_yellow", "metal_navy": "metal_blue", "metal_steel": "metal_blue"}
    terrace = G.ground_terrace()
    without(terrace[0], "leaf_broad")
    k.merge(terrace, T(0, 37) @ R("Z", S_), paint)
    # the level parts of the terrace are floors, the rest are walls: the scene script tells them apart by size
    for y, z in ((29, 0), (47, 6)):
        k.merge(P.stairs_wide(), T(0, y, z) @ R("Z", S_), paint)
    for n, x in ((2, -14.6), (4, -30.6), (3, 14.6), (1, 30.6), (2, 46.6), (3, -46.6)):
        k.merge(P.wall_mural(n)(), T(x, 52.2, 12) @ R("Z", S_), {"metal_navy": "metal_blue"})
    k.merge(P.roof_ramp(), T(31, 42.3, 6) @ R("Z", 90), {"wood_warm": "wood_dark", "metal_navy": "metal_blue", "metal_steel": "metal_blue", "rubber_black": "metal_blue", "hazard": "metal_yellow"})
    for s in (-1, 1):
        k.lamp(s * 9.5, 33.6, S_, light=False)
        k.palm_tree(s * 8.6, 44, 13, 6, lean=(s * 1.3, -1.0))
        # lane ends: wall, posts and ivy instead of a drop
        k.box("brick_painted", (1.0, 6.4, 9), (s * 63.4, 49.8, 16.5), skip="z", off=(0, 0))
        k.box("concrete", (1.6, 6.8, .6), (s * 63.4, 49.8, 21.1), bev=.1, skip="z")
        k.solid((s * 63.4, 49.8, 16.5), (1.0, 6.4, 9))
        k.lamp(s * 38.8, 49.6, S_, 12, light=False)
        # deck ends, 6 high, get the same railing
        k.box("metal_teal", (.36, 9.6, .3), (s * 46.7, 42, 9.2))
        for i in range(5):
            k.box("metal_teal", (.3, .3, 3.2), (s * 46.7, 37.6 + i * 2.2, 7.6), skip="z")
        k.solid((s * 46.7, 42, 7.8), (.5, 10, 3.4))
    k.light((0, 33.0, 12), 30, 2.2)
    k.string((-7, 57, 28.5), (7, 58, 28.5), 1.5, 7)
    # the lane in the middle ends at a house, not at the sky
    row_house(k, 0, 13, 2, (["stucco_teal", "stucco_yellow"], "plastic_white", "metal_blue", "fabric_navy", "metal_blue", "window_warm"), "metal_yellow", "door", y=82, d=7, z=12, yaw=S_, lean=.2)
    k.tag = "misc"
    return k, "lobby_north", 18000, k.cs, {**WORLD, "deck": 6, "lane": 12, "top": 20.6, "lights": k.ls, "emissive_parts": ["bulb_warm", "window_warm"]}


# ------------------------------------------------------------------ gateway wall with four boards
BAYS = [(-21.4, 12.9, 13.9, 9.2), (21.4, 12.9, 13.9, 9.2), (36.8, 12.9, 13.9, 9.2), (-36.8, 14.5, 7.8, 10.2)]


def icon(k, kind, x, z, y):
    m = T(x, y, z) @ UP
    n = 20
    k.prism("metal_navy", [(2.1 * math.cos(TAU * i / n), 2.1 * math.sin(TAU * i / n)) for i in range(n)], .5, m, back=True, bev=.12)
    k.prism("metal_yellow", [(1.8 * math.cos(TAU * i / n), 1.8 * math.sin(TAU * i / n)) for i in range(n)], .6, m)
    d = .85
    w = "plastic_white"
    if kind == "crown":
        k.prism("metal_navy", [(-1.15, -.8), (1.15, -.8), (1.35, .75), (.6, .1), (0, 1.15), (-.6, .1), (-1.35, .75)], d, m, bev=.08)
    elif kind == "flame":
        k.prism("metal_navy", [(0, -1.2), (.8, -.9), (1.05, -.1), (.7, .55), (.5, .2), (.1, 1.35), (-.6, .5), (-1.0, -.2), (-.8, -.9)], d, m, bev=.08)
        k.prism(w, [(0, -1.0), (.42, -.7), (.35, -.15), (0, .3), (-.4, -.2), (-.42, -.7)], d + .12, m)
    elif kind == "clock":
        k.prism(w, [(1.3 * math.cos(TAU * i / 16), 1.3 * math.sin(TAU * i / 16)) for i in range(16)], d, m, bev=.06)
        k.push(m)
        k.box("metal_navy", (.24, 1.05, .16), (0, .42, d + .05), skip="z")
        k.box("metal_navy", (.8, .24, .16), (.3, 0, d + .05), skip="z")
        k.pop()
    else:
        k.prism("metal_navy", [(r * math.sin(TAU * i / 10), r * math.cos(TAU * i / 10)) for i in range(10) for r in ((1.4 if i % 2 == 0 else .6),)], d, m, bev=.06)


def lobby_gate():
    """South wall of the plaza: arch into match street, three leaderboards and the favourite board. Front (+Y) faces the plaza; the wall face is y = 0,
    the live rectangles sit at y = .45 with a flat teal panel .3 behind them and nothing in front."""
    k = Set(63)
    D = 2.4
    HW = 17.6
    for s in (-1, 1):
        # wall body: painted brick with a yellow plaster band, concrete foot and cap
        a, b = 14.0, 48.6
        c, w = s * (a + b) / 2, b - a
        k.box("brick_painted", (w, D, HW), (c, -D / 2, HW / 2), skip="zZ", off=(0, 0))
        n = 6
        for i in range(n):
            k.box("concrete", (w / n - .08, D + .9, .7), (s * (a + w * (i + .5) / n), -D / 2, HW + .2), (0, 0, k.rnd.uniform(-.5, .5)), bev=.14, off=(i * 3, 0))
        k.box("concrete", (w, D + .7, 1.1), (c, -D / 2, .55), bev=.12, skip="z", off=(0, 0))
        for x, bw in ((28.75, .9), (45.6, 1.5)):
            k.box("stucco_yellow", (bw, D + 1.0, HW), (s * x, -D / 2, HW / 2), skip="zZ", off=(0, 0))
            k.box("metal_yellow", (bw + (.4 if bw > 1 else 0), D + 1.1, .5), (s * x, -D / 2, HW * .72), bev=.1)
        k.solid((c, -D / 2, 9.5), (w, D + .8, 19))
        # gate towers
        k.push(T(s * 11.9, -.8, 0))
        k.box("concrete", (5.0, 5.4, 1.6), (0, 0, .8), bev=.2, skip="z", off=(0, 0))
        k.box("stucco_yellow", (4.2, 4.6, 17.4), (0, 0, 10.2), skip="zZ", off=(0, 0))
        k.box("hazard", (4.34, 4.74, 1.0), (0, 0, 2.3), skip="zZ")
        for z in (6.4, 14.6):
            k.box("metal_yellow", (4.6, 5.0, .55), (0, 0, z), bev=.12)
        k.box("metal_navy", (4.9, 5.3, 1.1), (0, 0, 19.0), bev=.2)
        k.box("metal_yellow", (3.6, 4.0, .6), (0, 0, 19.8), bev=.12)
        k.lathe("metal_navy", [(1.0, 20.0), (.7, 20.9)], 10, None, (0, 0))
        k.ball("metal_red", (0, 0, 23.3), 1.75, 14, 8, drop=True)
        for f in (0, 180):                              # lantern column on both faces
            k.push(R("Z", f))
            k.box("metal_navy", (2.2, .5, 6.2), (0, 2.45, 10.5), bev=.14)
            for i in range(3):
                k.lathe("bulb_warm", [(.62, 0), (.55, .3), (0, .42)], 10, T(0, 2.68, 8.6 + i * 1.9) @ R("X", -90), (0, 0))
            k.pop()
        k.solid((0, 0, 10), (4.8, 5.2, 20))
        k.pop()
        k.light((s * 11.9, 4.2, 10.5), 26, 3.2)
        k.light((s * 29.0, 4.0, 14.5), 28, 2.6)
    # crown over the opening
    arch = [(-10, 13.2), (10, 13.2), (10, 17.6), (7.6, 19.6), (4.2, 20.9), (-4.2, 20.9), (-7.6, 19.6), (-10, 17.6)]
    k.prism("metal_navy", [(x, z) for x, z in arch], 2.6, T(0, -2.1, 0) @ UP, back=True, bev=.2)
    inner = [(x * .955, 16.9 + (z - 16.9) * .90) for x, z in arch]
    for f in (0, 180):
        k.push(T(0, -.8, 0) @ R("Z", f))
        k.prism("metal_teal", inner, .2, T(0, 1.24, 0) @ UP, back=False)
        k.text("metal_yellow", "MATCH", T(0, 1.42, 17.05) @ UP, 2.5, .45, bev=.07)
        k.text("plastic_white", "STREET", T(0, 1.42, 14.0) @ UP, 2.3, .45, bev=.07)
        pts = [(-9.8, 13.4)] + [(a + (b - a) * t, c + (d - c) * t) for (a, c), (b, d) in zip([(-9.8, 13.4), (-9.8, 17.5), (-7.5, 19.4), (-4.2, 20.65), (4.2, 20.65), (7.5, 19.4), (9.8, 17.5)], [(-9.8, 17.5), (-7.5, 19.4), (-4.2, 20.65), (4.2, 20.65), (7.5, 19.4), (9.8, 17.5), (9.8, 13.4)]) for t in ((.5, 1) if abs(a - b) < 5 else (.25, .5, .75, 1))]
        for x, z in pts:
            k.ball("bulb_warm", (x, 1.42, z), .33, 7, 4)
        k.pop()
    emblem(k, T(0, .55, 22.6) @ UP, 1.9, ring="metal_yellow")
    emblem(k, T(0, -2.15, 22.6) @ R("Z", 180) @ UP, 1.9, ring="metal_yellow")
    k.box("metal_navy", (1.0, 1.4, 2.2), (0, -.8, 20.8))
    k.box("hazard", (19, 2.7, .55), (0, -.8, 13.05), skip="")
    k.solid((0, -.8, 17), (19.4, 2.6, 7.6))
    # bays
    for (x, w, h, z), ic in zip(BAYS, ("crown", "flame", "clock", "star")):
        back = "metal_teal" if ic != "star" else "metal_navy"
        k.box(back, (w + .3, .15, h + .3), (x, .075, z), skip="yxXzZ")
        k.frame("metal_navy", x, z, w, h, 0, .95, .7, .14)
        k.frame("metal_yellow", x, z, w + 1.5, h + 1.5, 0, .6, .34, 0)
        icon(k, ic, x, HW + 1.5, -.3)
        for s in (-1, 1):                               # picture lamps, above the rectangle
            xx = x + s * w * .27
            k.tube("metal_yellow", [(xx, .1, HW - .1), (xx, 1.3, HW + .5), (xx, 2.4, HW + .1)], .12, 5)
            k.lathe("metal_navy", [(.85, 0), (.35, .7), (0, .75)], 8, T(xx, 2.5, HW - .7), (0, 0))
            k.lathe("bulb_warm", [(0, -.2), (.55, 0), (.5, .1)], 8, T(xx, 2.5, HW - .7), (0, 0))
    # star board is lower: a planked ledge with balloons fills the bay under it
    k.box("wood_dark", (13.5, .5, .5), (-36.8, .3, 4.6), bev=.08)
    for i, m in enumerate(("metal_yellow", "metal_teal", "metal_blue", "plastic_white", "metal_yellow")):
        k.ball(m, (-41.8 + i * 2.5, .75, 3.2), .8, 9, 5, drop=True)
        k.tube("plastic_white", [(-41.8 + i * 2.5, .75, 4.1), (-41.8 + i * 2.5, .55, 4.6)], .05, 3, False)
    # street side: the wall is a gallery wall
    for s, mu in ((1, "mural_1"), (-1, "mural_4")):
        x0, x1 = s * 21.9 + 7.3, s * 21.9 - 7.3
        k.quad(mu, [(x1, -D - .12, 3), (x0, -D - .12, 3), (x0, -D - .12, 10.3), (x1, -D - .12, 10.3)], [(0, 0), (1, 0), (1, 1), (0, 1)])
        k.push(T(s * 21.9, -D, 0) @ R("Z", 180))
        k.frame("concrete", 0, 6.65, 14.6, 7.3, -.1, .35, .5)
        k.pop()
    return k, "lobby_gate", 12000, k.cs, {"lights": k.ls, "emissive_parts": ["bulb_warm"], "screen_y": .45, "bays": BAYS}


# ------------------------------------------------------------------ match boards
def board_frame(mode, w):
    def go():
        """Scaffold billboard. The live board is the plane y = 0, w x 8.7, centre 6.7 high; the mode sign is 9.2 x 3.4, centre 13.8."""
        k = Set(80 + mode)
        c = ("metal_yellow", "metal_blue", "metal_teal")[mode - 1]
        k.box("metal_navy", (w + .3, .2, 9.0), (0, -.42, 6.7), skip="xXzZ")
        k.frame("metal_navy", 0, 6.7, w, 8.7, -.5, .5, .62, .12)
        k.frame(c, 0, 6.7, w + 1.4, 8.7 + 1.24, -.5, .25, .26)
        k.box("metal_navy", (9.4, .2, 3.6), (0, -.42, 13.8), skip="xXzZ")
        k.frame("metal_navy", 0, 13.8, 9.2, 3.4, -.5, .45, .42, .1)
        k.frame(c, 0, 13.8, 10.2, 4.4, -.5, .2, .28)
        # bulbs run round the sign
        for i in range(6):
            for z in (15.82, 11.9 - .12):
                if z > 12:
                    k.ball("bulb_warm", (-4.5 + i * 1.8, .52, z), .26, 7, 4)
        # scaffold: two posts a side, ledgers, crossed braces, sand bags
        xe = w / 2 + 1.55
        for s in (-1, 1):
            for y in (-.6, -2.6):
                k.cyl("metal_steel", (s * xe, y, .1), (s * xe, y, 13.0 if y > -1 else 11.4), .2, 7)
                k.box("concrete", (1.0, 1.0, .4), (s * xe, y, .2), skip="z", taper=(.85, .85))
            for z in (1.7, 6.2, 11.0):
                k.cyl("metal_steel", (s * xe, -.6, z), (s * xe, -2.6, z), .14, 5, caps=(0, 0))
            k.cyl("metal_steel", (s * xe, -.6, 1.7), (s * xe, -2.6, 6.2), .12, 5, caps=(0, 0))
            k.cyl("metal_steel", (s * xe, -2.6, 6.2), (s * xe, -.6, 11.0), .12, 5, caps=(0, 0))
            k.lathe(c, [(.34, 13.0), (.34, 13.3), (0, 13.6)], 8, T(s * xe, -.6, 0), (0, 0))
            k.cyl("metal_steel", (s * 4.2, -.7, 11.2), (s * 4.2, -.7, 16.2), .16, 6)
            # arms with lamps, higher than the live rectangle
            x = s * w * .36
            k.tube("metal_steel", [(x, -.2, 11.6), (x, 1.2, 12.5), (x, 2.3, 12.4)], .11, 5)
            k.lathe(c, [(.75, 0), (.3, .6), (0, .65)], 8, T(x, 2.4, 11.6), (0, 0))
            k.lathe("bulb_warm", [(0, -.2), (.48, 0), (.42, .1)], 8, T(x, 2.4, 11.6), (0, 0))
        for z in (1.0, 11.4):
            k.cyl("metal_steel", (-xe, -2.6, z), (xe, -2.6, z), .15, 5, caps=(0, 0))
        # skirt under the board: planks in the mode colour with hazard tape
        k.box("wood_dark", (w + 1.6, .3, 1.35), (0, -.35, .75), skip="zy")
        k.box("hazard", (w + 1.6, .1, .42), (0, -.15, 1.2), skip="yxX")
        cols = [coll((0, -1.4, 6), (w + 4, 2.8, 12))]
        return k, f"lobby_board_{mode}", 2200, cols, {"live": {"w": w, "h": 8.7, "y": 6.7}, "emissive_parts": ["bulb_warm"]}
    return go


# ------------------------------------------------------------------ training court
def target(k, x, z, r=2.3):
    """Balloon target board, face-local, hung on the fence."""
    m = T(x, .25, z) @ UP
    for i, (q, mat) in enumerate(((1, "metal_navy"), (.86, "plastic_white"), (.62, "metal_blue"), (.38, "plastic_white"))):
        k.prism(mat, [(r * q * math.cos(TAU * j / 18), r * q * math.sin(TAU * j / 18)) for j in range(18)], .22 + .09 * i, m, back=i == 0)
    k.prism("metal_red", [(a, b + r * .05) for a, b in balloon2d(r * .27, 14)], .62, m, bev=.05)
    for s in (-1, 1):
        k.tube("metal_steel", [(x + s * r * .6, .3, z + r * .7), (x + s * r * .4, .1, z + r * 1.25)], .07, 4, False)


def lobby_training():
    k = Set(64)
    k.push(T(CX, CY))
    HX, HY = 18.0, 33.6                                  # fence lines
    PX, PY = 16.65, 26.45                                # playable half size
    rect = G.rect
    for y0, y1 in ((-HY - 3, 0), (0, HY + 3)):
        rect(k, "concrete", -HX - 2, y0, HX - .6, y1, 0, .5)
    # painted court: blue field, yellow keys, balloon target at centre
    rect(k, "court_blue", -PX, -PY, PX, PY, .05)
    L = .09
    for a, b in (((-PX, -PY), (PX, -PY)), ((PX, -PY), (PX, PY)), ((PX, PY), (-PX, PY)), ((-PX, PY), (-PX, -PY)), ((-PX, 0), (PX, 0))):
        G.line(k, a, b, .5, L)
    for s in (-1, 1):
        y = s * PY
        rect(k, "court_yellow", -5.2, min(y, y - s * 11), 5.2, max(y, y - s * 11), .07)
        for q in (-1, 1):
            G.line(k, (q * 5.2, y), (q * 5.2, y - s * 11), .4, L)
        G.line(k, (-5.2, y - s * 11), (5.2, y - s * 11), .4, L)
        G.disc(k, "paint_line", (0, y - s * 11), 5.4, L, 180 if s > 0 else 0, 360 if s > 0 else 180, 5.0, n=16)
        G.disc(k, "court_teal", (0, y - s * 11), 5.0, .075, 180 if s > 0 else 0, 360 if s > 0 else 180, 0, n=16)
    G.disc(k, "paint_line", (0, 0), 6.9, .1, 0, 360, 6.4, n=30)
    G.disc(k, "court_yellow", (0, 0), 6.4, .085, 0, 360, 4.4, n=30)
    G.disc(k, "paint_line", (0, 0), 4.4, .1, 0, 360, 4.0, n=24)
    G.disc(k, "court_teal", (0, 0), 4.0, .085, n=24)
    # fence: posts, rails, mesh. The plaza side leaves a 12 wide gate at the centre
    H = 13.0
    GATE = 6.0

    def run(m, spans, kick="metal_teal"):
        k.push(m)
        for a, b in spans:
            w = b - a
            n = max(1, round(w / 7.3))
            for i in range(n + 1):
                x = a + w * i / n
                k.lathe("metal_teal", [(.24, .1), (.24, H)], 7, T(x, 0, 0), (0, 0))
                k.lathe("metal_yellow", [(.36, H - .1), (.36, H + .15), (0, H + .5)], 7, T(x, 0, 0), (1, 0))
                k.box("concrete", (1.0, 1.0, .36), (x, 0, .16), skip="z", taper=(.86, .86))
            for z, r in ((H - .4, .16), (8.4, .12)):
                k.cyl("metal_teal", (a, 0, z), (b, 0, z), r, 5, caps=(0, 0))
            k.box("metal_teal", (w, .3, .5), ((a + b) / 2, 0, .7), skip="xX")
            P.fence_mesh(k, w, .9, H - .4, (a + b) / 2)
            k.solid(((a + b) / 2, 0, H / 2), (w + .4, .6, H))
        k.pop()
    west, north, south = T(-HX, 0) @ R("Z", E_), T(0, HY) @ R("Z", S_), T(0, -HY)
    east = T(HX, 0) @ R("Z", E_)
    run(west, [(-HY, HY)])
    run(north, [(-HX, HX)])
    run(south, [(-HX, HX)])
    run(east, [(-HY, -GATE), (GATE, HY)])
    # murals bolted to the inside of the fence, west side and one at each end
    def mural(m, n, x):
        k.push(m)
        k.quad(f"mural_{n}", [(x + 7.4, .34, 1.2), (x - 7.4, .34, 1.2), (x - 7.4, .34, 8.6), (x + 7.4, .34, 8.6)], [(0, 0), (1, 0), (1, 1), (0, 1)])
        k.quad("metal_navy", [(x - 7.4, .1, 1.2), (x + 7.4, .1, 1.2), (x + 7.4, .1, 8.6), (x - 7.4, .1, 8.6)])
        k.frame("metal_navy", x, 4.9, 14.6, 7.2, .1, .5, .3, 0)
        k.pop()
    for x, n in ((-22, 4), (0, 3), (22, 1)):
        mural(west, n, x)
    # targets above and beside the hoops
    for m in (north, south):
        k.push(m)
        for x in (-12.5, 12.5):
            target(k, x, 7.2)
        k.pop()
    k.push(west)
    for x in (-11, 11):
        target(k, x, 10.6, 1.7)
    k.pop()
    # hoops stand off the playing area at both ends
    hc = {"metal_red": "metal_yellow", "rubber_black": "metal_navy", "hazard": "metal_yellow"}
    k.merge(P.hoop(), T(0, PY + 1.3, 0) @ R("Z", S_), hc)
    k.merge(P.hoop(), T(0, -PY - 1.3, 0), hc)
    for sy in (-1, 1):
        for sx in (-1, 1):
            k.bench(sx * 10.5, sy * (PY + 3.6), S_ if sy > 0 else 0, 7)
    # floodlight masts outside the corners
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (HX - .1), sy * (HY - .1)
            k.push(T(x, y))
            k.lathe("metal_navy", [(.6, 0), (.42, 6), (.3, 21)], 8, None, (0, 0))
            yaw = math.degrees(math.atan2(sx * 1.0, -sy * 1.4))
            k.push(T(0, 0, 21) @ R("Z", yaw) @ R("X", -26))
            k.box("metal_navy", (4.6, .7, 3.4), (0, .2, .6), bev=.16)
            k.box("metal_yellow", (4.9, .3, .3), (0, .5, 2.4))
            for i in range(3):
                for j in range(2):
                    k.lathe("bulb_warm", [(.58, 0), (.5, .16), (0, .24)], 9, T(-1.4 + 1.4 * i, .56, -.15 + 1.5 * j) @ R("X", -90), (0, 0))
            k.pop()
            d = V((-x, -y * .7, -21)).normalized()
            if sx * sy > 0:
                k.light((-sx * 1.2, -sy * 1.2, 20.6), 46, 2.4, "#FFE2B0", type="SpotLight", dir=tuple(d), angle=85)
            k.pop()
    # gate: portal with name board, leaves swung open to the plaza
    k.push(east @ R("Z", 0))
    for s in (-1, 1):
        k.box("metal_navy", (1.3, 1.3, 15.2), (s * GATE, 0, 7.6), bev=.14, skip="z")
        k.box("hazard", (1.4, 1.4, 1.2), (s * GATE, 0, 1.6), skip="zZ")
        k.box("metal_yellow", (1.7, 1.7, .5), (s * GATE, 0, 15.3), bev=.12)
        k.ball("bulb_warm", (s * GATE, 0, 16.1), .62, 9, 6)
        k.solid((s * GATE, 0, 7.6), (1.4, 1.4, 15.2))
        k.push(T(s * (GATE - .5), .7, 0) @ R("Z", 88 if s > 0 else 92))
        for x in (.1, 4.4):
            k.cyl("metal_yellow", (x, 0, .5), (x, 0, 8.6), .16, 6)
        for z in (.6, 4.6, 8.5):
            k.cyl("metal_yellow", (.1, 0, z), (4.4, 0, z), .14, 5, caps=(0, 0))
        P.fence_mesh(k, 4.2, .6, 8.5, 2.25)
        k.pop()
    k.box("metal_navy", (12.4, .9, 3.9), (0, 0, 12.7), bev=.2)
    k.box("metal_teal", (11.6, 1.0, 3.1), (0, 0, 12.7), skip="xXzZ")
    for f in (0, 180):
        k.text("plastic_white", "TRAINING", T(0, 0, 0) @ R("Z", f) @ T(0, .5, 11.75) @ UP, 1.9, .3)
    emblem(k, T(0, .1, 16.3) @ UP, 1.35, ring="metal_yellow")
    k.light((0, 3, 11), 20, 1.6)
    k.pop()
    k.pop()
    floor = [coll((CX - 1.3, CY, -.95), (2 * HX + 2.6, 2 * HY + 6, 2))]
    return k, "lobby_training", 16000, floor + k.cs, {**WORLD, "lights": k.ls, "emissive_parts": ["bulb_warm"], "cutout_parts": ["chainlink"]}


def lobby_row_training():
    """Low houses west of the court (they must not shade it), taller ones north and south of it."""
    k = Set(73)
    w, m, t, g = "plastic_white", "metal_blue", "metal_yellow", "window_warm"
    k.push(T(-88.6, CY) @ R("Z", E_))
    for x, ww, f, walls, roof, shop, awn in ((-29, 15, 2, ["stucco_teal", "stucco_yellow"], "tin", "door", "fabric_navy"), (-11, 18, 1, ["stucco_violet"], "flat", "shop", "fabric_mustard"),
                                             (9, 19, 1, ["stucco_yellow"], "metal_blue", "garage", "fabric_navy"), (29, 18, 1, ["stucco_teal"], "tank", "shop", "fabric_navy")):
        row_house(k, x, ww, f, (walls, w, m if f == 1 else t, awn, t, g), roof, shop, lean=.3, solid=False)
    k.box("brick_painted", (78, .8, 8), (0, -2, 4), skip="zxXy", off=(0, 0))
    for x in (-19.8, -.8, 19.4):
        k.palm_tree(x, 1.6, 15 + abs(x) * .1, lean=(1, .6))
    k.pop()
    k.push(T(0, CY - 37.0))
    row_house(k, -77, 19, 2, (["stucco_cream", "stucco_teal"], w, m, "fabric_navy", m, g), "stucco_violet", "shop", lean=.4, solid=False)
    row_house(k, -57.6, 17.5, 3, (["stucco_teal", "stucco_violet", "stucco_cream"], w, t, "fabric_mustard", t, g), "flat", "door", lean=-.4, solid=False)
    k.box("brick_painted", (42, .8, 8), (-68, -2, 4), skip="zxXy", off=(0, 0))
    k.pop()
    k.push(T(0, CY + 37.0) @ R("Z", S_))
    row_house(k, 77, 19, 3, (["stucco_violet", "stucco_cream", "stucco_teal"], w, t, "fabric_mustard", t, g), "tank", "shop", lean=.4, solid=False, d=11)
    k.box("brick_painted", (30, .8, 9), (75, -2, 4.5), skip="zxXy", off=(0, 0))
    k.pop()
    return k, "lobby_row_training", 14000, [], {**WORLD, "emissive_parts": ["window_warm"]}


# ------------------------------------------------------------------ plaza dressing in one piece
def lobby_dress():
    k = Set(65)
    # east edge: wall behind the houses, lamps, seats
    k.box("brick_painted", (.8, 94, 9), (51.5, 0, 4.5), skip="zyYX", off=(0, 0))
    k.lamp(42.5, 17.6, W_)
    k.lamp(42.5, -23.4, W_, light=False)
    k.bench(43.2, -12.5, W_)
    k.planter(43.4, 1.0, 5, 2.2, yaw=90)                    # the one planted spot on this side
    # west edge: a seat and a planter beside the training gate, backs to the fence
    k.bench(-45.7, 18.6, E_)
    k.planter(-45.9, -22.6, 5, 2.0, yaw=90)
    # finger post near the spawn
    k.push(T(-28.5, -16.5) @ R("Z", 258))
    k.lathe("concrete", [(1.0, 0), (.95, .5), (.6, .7)], 8, None, (0, 1))
    k.lathe("metal_navy", [(.26, .6), (.24, 10.4)], 8, None, (0, 0))
    k.ball("metal_yellow", (0, 0, 10.7), .45, 8, 5)
    q = [(3.6, -.85), (-3.4, -.85), (-4.6, 0), (-3.4, .85), (3.6, .85)]
    k.prism("metal_teal", q[::-1], .34, T(0, .2, 8.9) @ UP, back=True, bev=.06)
    k.text("plastic_white", "TRAINING", T(0, .55, 8.4) @ UP, 1.0, .1)
    k.prism("metal_blue", [(3.4, -.85), (3.4, .85), (-3.6, .85), (-3.6, -.85), (4.6, 0)][:4], .34, T(0, .2, 6.7) @ UP, back=True, bev=.06)
    k.prism("metal_blue", [(3.4, -.85), (4.7, 0), (3.4, .85)], .34, T(0, .2, 6.7) @ UP, back=True)
    k.text("plastic_white", "MATCHES", T(0, .55, 6.2) @ UP, 1.0, .1)
    k.solid((0, 0, 4), (1.2, 1.2, 8))
    k.pop()
    return k, "lobby_dress", 9000, k.cs, {**WORLD, "lights": k.ls, "emissive_parts": ["bulb_warm"]}


def lobby_stall():
    k, _, b, cols, ex = P.market_stall()
    remap(k, {"fabric_red": "fabric_mustard", "metal_navy": "metal_blue", "wood_crate": "wood_warm", "stucco_teal": "metal_teal"})
    s = Set(66)
    s.merge((k, "stall", b, cols, ex), lights=1)
    s.push(T(0, .35, 11.1) @ UP)
    s.pop()
    s.box("metal_blue", (7.6, .4, 2.5), (0, 1.35, 10.2), bev=.14)
    s.text("plastic_white", "BALLOONS", T(0, 1.55, 9.55) @ UP, 1.3, .2)
    for x in (-3, 3):
        s.box("wood_dark", (.3, 1.6, .3), (x, .7, 10.4))
    return s, "lobby_stall", 3000, s.cs, {"counter": 3.3, "vendor": dd.b2r((0, -3.25, 0)), "lights": s.ls, "emissive_parts": ["bulb_warm"]}


def lobby_vault_box():
    k, _, b, cols, ex = P.obstacle_ac_box()
    remap(k, {"metal_steel": "metal_navy", "rubber_black": "metal_navy", "metal_red": "metal_yellow", "wood_dark": "metal_navy"})
    return k, "lobby_vault_box", b, cols, ex


def lobby_vault_rail():
    k, _, b, cols, ex = P.vault_rail()
    remap(k, {"metal_steel": "metal_navy", "metal_red": "metal_blue", "metal_teal": "metal_navy"})
    return k, "lobby_vault_rail", b, cols, ex


def lobby_skyline():
    """Calm backdrop: a hazy hill, a street of low blocks, a middle row and a few stepped towers. Quarter circle, arc centre 165 in front
    (+Y) of the origin. Four pieces round one centre close without a gap: hill height and slope match at both ends. No collision."""
    k = Set(52)
    r = k.rnd
    R0, HALF = 165, math.radians(45.3)
    hill = lambda a, t: 1 + t ** 1.2 * (31 - 5 * math.cos(4 * a))
    at = lambda a, rr, z: V((-rr * math.sin(a), R0 - rr * math.cos(a), z))
    n = 16
    rings = [[at(-HALF + 2 * HALF * i / n, R0 - 3 + 62 * t, hill(-HALF + 2 * HALF * i / n, t) - 1.5) for i in range(n + 1)] for t in (0, .3, .65, 1)]
    for p, q in zip(rings, rings[1:]):
        for i in range(n):
            k.quad("haze_hill", [p[i + 1], p[i], q[i], q[i + 1]])

    def tower(a, rr, w, h, m, tiers, floor):
        """Stepped block. h counts from the hill. Bands are one long window strip per few floors, no single windows."""
        t = (rr - R0) / 62
        k.push(G.Matrix_at(at(a, rr, hill(a, t) - 6), a))
        z, h = 0, h + 6
        cut = [1] if tiers == 1 else [.68, 1] if tiers == 2 else [.52, .8, 1]
        for i, c in enumerate(cut):
            ww, dd_ = w * (1 - .24 * i), 11 - 2.4 * i
            z1 = h * c
            k.box(m, (ww, dd_, z1 - z), (w * .05 * i * (-1) ** int(w), -dd_ / 2 - 1.2 * i, (z + z1) / 2), skip="zy", off=(0, 0))
            zz = max(z + 3.2, 11)
            while zz + floor * .42 < z1 - 1.6:
                x0 = w * .05 * i * (-1) ** int(w)
                y = -1.2 * i + .14
                hw = ww * .40
                k.quad("haze_band", [(x0 + hw, y, zz), (x0 - hw, y, zz), (x0 - hw, y, zz + floor * .34), (x0 + hw, y, zz + floor * .34)])
                zz += floor
            k.box(m, (ww + .9, dd_ + .9, .9), (w * .05 * i * (-1) ** int(w), -dd_ / 2 - 1.2 * i, z1), skip="z", off=(0, 0))
            z = z1
        u = r.random()
        if tiers == 3:
            k.lathe("haze_band", [(.55, h), (.35, h + 9)], 5, T(0, -5, 0), (0, 0))
        elif u < .3:
            k.lathe("haze_rose", [(2.1, 0), (2.2, 3.4), (0, 4.8)], 8, T(w * .2, -5, h + .4), (0, 0))
        elif u < .6:
            k.box(m, (w * .42, 5, 3.2), (-w * .18, -5, h + 1.8), skip="zy", off=(0, 0))
        elif u < .8 and tiers == 1:                                              # gable
            k.prism("haze_rose", [(-w / 2 - .5, 0), (w / 2 + .5, 0), (0, w * .3)], 9, T(0, -10, h + .4) @ UP, off=(0, 0))
        k.pop()

    def row(count, rr, lo, hi, mats, tiers, floor, fill):
        prev = None
        for i in range(count):
            a = -HALF + 2 * HALF * (i + .5) / count
            m = r.choice([q for q in mats if q != prev])
            prev = m
            w = 2 * HALF * rr / count * fill * r.uniform(.94, 1.08)
            tower(a, rr + r.uniform(-2, 2), w, lo + (hi - lo) * (.5 + .5 * math.sin(i * 2.4 + rr)) * r.uniform(.85, 1.0), m, r.choice(tiers), floor)
    row(20, R0 + 4, 15, 30, ["haze_sand", "haze_rose", "haze_sand", "haze_lilac"], [1, 1, 2], 5.4, 1.0)
    row(12, R0 + 28, 34, 58, ["haze_sand", "haze_lilac", "haze_rose"], [1, 2, 2], 6.4, .92)
    row(7, R0 + 54, 62, 108, ["haze_blue", "haze_lilac", "haze_blue"], [2, 3, 3], 7.6, .60)
    return k, "lobby_skyline", 6000, [], {"cast_shadow": False, "note": "arc centre is 165 studs in front of the origin (asset +Y); no collision"}


ALL = {f.__name__: f for f in (lobby_ground, lobby_street, lobby_row_west, lobby_row_east, lobby_north, lobby_gate, lobby_training, lobby_row_training, lobby_dress, lobby_stall,
                               lobby_vault_box, lobby_vault_rail, lobby_skyline)}
ALL.update({f"lobby_board_{m}": board_frame(m, w) for m, _, _, w in PADS})
ALL.update({n: hero_builder(n) for n in HERO})

if __name__ == "__main__":
    dd.reset()
    todo = [a for a in ARGS if a in ALL] or list(ALL)
    for n in todo:
        k, nm, budget, cols, extra = ALL[n]()
        print(f"[lobby] {nm} mats {k.mats}")
        export(k, nm, budget, cols, extra, ("lobby", "district"))
        clear()
    if "--look" in ARGS:
        import dd_look
        for n in todo:
            dd_look.render(load(n), n, res=900, ground="paver_stone", samples=12)
