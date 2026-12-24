"""ability_bench + ability_bench_lever.  tools/rebuild/blender.sh art/rebuild/src/build_props_lab.py -- [asset ...]
Front is +Y, so the viewer's left is +X. Worktop surface z = 3.30."""
import sys, pathlib, math
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from build_props_common import *

TOP = 3.30
CAP = V((0, -.35, 0))                 # capsule axis
PIVOT = V((4.98, .15, 2.25))          # lever hinge
CLEAN = (.65, .45)                   # chip-free texel of the enamel textures
BRASS = (.35, .80)
WALL = -2.12                          # front face of the pegboard
STAND = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))      # XY silhouette -> XZ, thickness along Y


def bolt(k, p, d, r=.075, h=.05, mat="metal_steel"):
    k.lathe([(r, 0), (r * .82, h), (0, h)], mat, 6, align(p, d), smooth=30, tag="bolts")


def hang(x, z, y=WALL + .12, rot=0, s=1.0):
    """Matrix for a silhouette (drawn in XY) hung on the pegboard, mirrored so it reads the right way for the viewer."""
    return T(x, y, z) @ R("Z", 180) @ STAND @ R("Z", rot) @ S(s)


def frame(k):
    g = "frame"
    for i in range(5):                                   # worn top planks with small height differences
        k.box((9.0 + (.05 if i % 2 else -.03), .97, .42), (.02 * (i % 3 - 1), -1.98 + i * .99, TOP - .21 - .012 * (i % 2)), "wood_warm", .055, jitter=.012, dens=1.15, tag=g)
    k.box((9.06, .22, .56), (0, 2.46, TOP - .33), "wood_dark", .06, dens=1.3, tag=g)
    for sx in (1, -1):
        for sy in (1, -1):
            k.box((.52, .52, 2.75), (sx * 4.08, sy * 1.98, 1.5), "metal_navy", .07, tag=g)
            k.box((.74, .74, .16), (sx * 4.08, sy * 1.98, .08), "metal_steel", .05, tag=g)
        k.box((.30, 3.5, .34), (sx * 4.12, 0, 2.62), "metal_navy", .05, tag=g)
        k.box((.26, 3.5, .30), (sx * 4.12, 0, .62), "metal_navy", .05, tag=g)
        k.box((.50, .12, .60), (sx * 4.24, 2.58, TOP - .33), "metal_steel", .04, tag=g)      # corner straps
        for dx in (-.13, .13):
            bolt(k, (sx * 4.24 + dx, 2.64, TOP - .33), (0, 1, 0))
    k.box((7.8, .10, 2.3), (0, -2.05, 1.65), "metal_navy", .02, tag=g)
    k.box((7.8, .22, .30), (0, 1.98, 2.66), "metal_navy", .05, tag=g)


def drawers(k):
    g = "drawers"
    k.box((3.0, 3.9, 2.5), (2.35, .0, 1.62), "metal_red", .06, tag=g)
    for i, (z, h, out) in enumerate(((2.37, .56, .0), (1.68, .70, .52), (.84, .84, .0))):
        y = 2.04 + out
        k.box((2.74, .20, h), (2.35, y, z), "metal_red", .06, tag=g)
        if out:                                                    # open drawer: sides, floor, contents
            for sx in (-1, 1):
                k.box((.10, out + .2, h - .14), (2.35 + sx * 1.24, y - out / 2 - .1, z), "metal_steel", .02, tag=g)
            k.box((2.5, out + .2, .08), (2.35, y - out / 2 - .1, z - h / 2 + .16), "metal_steel", .01, tag=g)
            k.box((2.4, .06, h - .16), (2.35, 1.96, z), "rubber_black", .01, tag=g)
            for j, (m, x) in enumerate((("metal_blue", 1.6), ("metal_yellow", 2.2), ("metal_teal", 2.75), ("metal_red", 3.2))):   # balloons waiting in the drawer
                k.lathe([(0, -.24), (.20, -.1), (.22, .08), (.05, .33), (.10, .42)], m, 7, T(x, y - .32, z + .18) @ R("Z", 60 * j) @ R("X", 70), smooth=80, uvat=CLEAN, tag=g)
        # cup handle + label frame
        k.tube(smoothpath([(1.95, y + .08, z + .02), (1.97, y + .24, z - .02), (2.35, y + .27, z - .03), (2.73, y + .24, z - .02), (2.75, y + .08, z + .02)], 8), .062, "metal_brass", 6, uvat=BRASS, tag=g)
        k.box((.62, .05, .22), (3.30, y + .10, z + .04), "metal_brass", .02, tag=g)
        k.box((.50, .05, .13), (3.30, y + .115, z + .04), "paint_line", .01, tag=g)


def bay(k):
    g = "bay"
    k.box((4.4, 3.7, .20), (-1.72, 0, .86), "wood_dark", .04, dens=1.2, tag=g)
    # toolbox
    k.push(T(-2.75, .95, .96) @ R("Z", 6))
    k.box((1.95, .95, .62), (0, 0, .31), "metal_blue", .06, tag=g)
    k.box((2.0, 1.0, .30), (0, 0, .74), "metal_blue", .10, taper=(.97, .62), tag=g)
    k.tube(smoothpath([(-.50, 0, .86), (-.46, 0, 1.12), (.46, 0, 1.12), (.50, 0, .86)], 8), .055, "metal_steel", 6, tag=g)
    for x in (-.6, .6):
        k.box((.20, .08, .30), (x, .50, .60), "metal_brass", .03, tag=g)
    k.pop()
    # paint cans
    for x, y, m, rr in ((-.95, 1.15, "metal_yellow", .42), (-.15, .75, "metal_teal", .42)):
        k.lathe([(rr - .03, 0), (rr, .03), (rr, .82), (rr + .035, .86), (rr - .02, .90), (rr - .07, .84), (0, .84)], "metal_steel", 14, T(x, y, .96), tag=g)
        k.lathe([(rr + .012, .16), (rr + .012, .70)], m, 14, T(x, y, .96), tag=g)
    k.box((.13, .30, .02), (-.95, 1.5, 1.66), "metal_yellow", .008, rot=(80, 0, 0), tag=g)


def pegboard(k):
    g = "pegboard"
    k.box((8.7, .14, 3.95), (0, WALL - .07, 5.32), "metal_teal", .02, dens=.276, uvo=(.70, .60), tag=g)
    for sx in (1, -1):
        k.box((.34, .34, 4.45), (sx * 4.42, WALL - .06, 5.5), "wood_dark", .06, dens=1.3, tag=g)
        k.box((.42, .42, .12), (sx * 4.42, WALL - .06, 7.76), "metal_brass", .04, tag=g)
    k.box((8.6, .30, .30), (0, WALL - .05, 7.36), "wood_dark", .06, dens=1.3, tag=g)
    k.box((8.6, .24, .20), (0, WALL - .03, 3.44), "wood_dark", .04, dens=1.3, tag=g)
    vs, fs = [], []
    for i in range(-10, 11):
        for j in range(9):
            x, z = i * .40, 3.82 + j * .40
            if abs(x) < 1.5 and z < 7.0:
                continue
            o = len(vs)
            vs += [(x - .05 * math.cos(math.tau * a / 5), WALL + .006, z + .05 * math.sin(math.tau * a / 5)) for a in range(5)]
            fs.append([o + a for a in range(5)])
    k.add(vs, fs, "rubber_black", tag=g)
    # marquee over the capsule: plaque, bulbs, red balloon badge
    o = [(-2.0, 0), (2.0, 0), (2.0, .34), (1.72, .62), (.95, .74), (.72, 1.0), (-.72, 1.0), (-.95, .74), (-1.72, .62), (-2.0, .34)]
    k.plate(o, .26, "metal_navy", hang(0, 7.30, WALL + .08), bevel=.06, tag="marquee")
    k.plate([(x * .93, .06 + y * .86) for x, y in o], .06, "metal_brass", hang(0, 7.30, WALL + .22), bevel=.02, back=False, tag="marquee")
    k.plate([(x * .88, .09 + y * .80) for x, y in o], .06, "metal_navy", hang(0, 7.30, WALL + .25), bevel=.015, back=False, tag="marquee")
    bulbs = []
    for x, z in ((-1.55, .36), (-1.12, .36), (-.70, .36), (.70, .36), (1.12, .36), (1.55, .36)):
        c = V((x, WALL + .30, 7.30 + z))
        k.lathe([(.13, 0), (.125, .07), (.075, .15), (0, .18)], "bulb_warm", 8, align(c, (0, 1, 0)), smooth=80, tag="marquee")
        bulbs.append(c + Y * .2)
    m = T(0, WALL + .30, 7.88) @ S(.21, .11, .21)
    k.lathe([(.18, -2.5), (.26, -2.4), (.09, -2.1)] + balloon_profile(n_top=5, n_bot=7)[1:], "metal_red", 12, m, smooth=80, uvat=CLEAN, tag="marquee")
    return bulbs


def wrench(k, x, z, L, s):
    """Combination spanner: open jaw up, ring down."""
    a = .20 * s
    o = [(-.055 * s, -L / 2 + .12), (.055 * s, -L / 2 + .12), (.05 * s, L / 2 - .30 * s), (a, L / 2 - .10 * s), (a * 1.02, L / 2 + .10 * s), (a * .62, L / 2 + .22 * s),
         (a * .46, L / 2 + .02 * s), (0, L / 2 - .09 * s), (-a * .46, L / 2 + .02 * s), (-a * .62, L / 2 + .22 * s), (-a * 1.02, L / 2 + .10 * s), (-a, L / 2 - .10 * s), (-.05 * s, L / 2 - .30 * s)]
    k.plate(o, .09, "metal_steel", hang(x, z, rot=0), bevel=.022, tag="tools")
    k.torus((0, 0, 0), .115 * s, .055 * s, "metal_steel", 9, 5, hang(x, z - L / 2 + .02), tag="tools")
    k.cyl((x, WALL, z - L / 2 + .02), (x, WALL + .26, z - L / 2 + .02), .035, "metal_brass", seg=6, bevel=0, tag="tools")


def tools(k):
    g = "tools"
    # ---- hand saw, top left
    n = 15
    teeth = [(-.95 + 1.95 * i / (2 * n), (-.30 if i % 2 else -.22) + .06 * i / (2 * n)) for i in range(2 * n + 1)]
    k.plate(teeth + [(1.02, .02), (-.95, .30)], .05, "metal_steel", hang(2.80, 6.72), bevel=.012, tag=g)
    hd = smoothpath([(-.95, .30, 0), (-1.18, .36, 0), (-1.42, .24, 0), (-1.44, -.06, 0), (-1.34, -.30, 0), (-1.10, -.34, 0), (-.93, -.22, 0), (-.95, .02, 0), (-.93, .18, 0)], 12)
    k.tube(hd, .092, "wood_warm", 5, hang(2.80, 6.72), closed=True, tag=g)
    for y in (.16, -.12):
        bolt(k, (3.70, WALL + .16, 6.72 + y), (0, 1, 0), .05, .04, "metal_brass")
    # ---- wrench set, big to small
    for x, L, s in ((4.02, 1.75, 1.28), (3.58, 1.48, 1.08), (3.20, 1.24, .92), (2.88, 1.02, .78)):
        wrench(k, x, 6.12 - L / 2, L, s)
    # ---- claw hammer
    m = hang(2.18, 5.22)
    k.push(m)
    k.lathe([(0, -1.0), (.10, -.98), (.125, -.80), (.105, -.45), (.075, .15), (.085, .72)], "wood_warm", 8, R("X", -90), smooth=60, tag=g)
    k.lathe([(.135, -1.02), (.135, -.50)], "rubber_black", 8, R("X", -90) @ S(1, 1, 1), tag=g)
    k.box((.30, .30, .26), (0, .78, 0), "metal_steel", .05, tag=g)
    k.cyl((.14, .78, 0), (.34, .78, 0), .105, "metal_steel", seg=10, bevel=.0, tag=g)
    k.cyl((.34, .78, 0), (.52, .78, 0), .165, "metal_steel", seg=10, bevel=.035, tag=g)
    k.plate([(-.12, .92), (-.32, .92), (-.52, .80), (-.66, .56), (-.56, .60), (-.40, .72), (-.12, .66)], .24, "metal_steel", bevel=.03, tag=g)
    k.pop()
    for dx in (-.16, .16):
        k.cyl((2.18 + dx, WALL, 5.82), (2.18 + dx, WALL + .32, 5.86), .035, "metal_brass", seg=6, bevel=0, tag=g)
    # ---- screwdrivers in a rack
    k.box((2.1, .34, .16), (-3.18, WALL + .17, 6.42), "wood_warm", .04, dens=1.5, tag=g)
    for x, c, L in ((-2.36, "metal_red", .95), (-2.90, "metal_yellow", .80), (-3.44, "metal_blue", .66), (-3.98, "metal_red", .52)):
        y = WALL + .19
        k.lathe([(.05, .06), (.10, .10), (.085, .20), (.14, .32), (.14, .56), (.09, .66), (0, .67)], c, 8, T(x, y, 6.42), smooth=50, uvat=CLEAN, tag=g)
        k.cyl((x, y, 6.48), (x, y, 6.42 - L), .042, "metal_steel", seg=6, bevel=0, tag=g)
        k.box((.13, .035, .12), (x, y, 6.42 - L - .03), "metal_steel", .012, tag=g)
    # ---- pliers
    k.push(hang(-2.30, 4.86, WALL + .13))
    for sd in (1, -1):
        jaw = [(.02 * sd, .0), (.17 * sd, .05), (.18 * sd, .22), (.09 * sd, .56), (.012 * sd, .56), (.012 * sd, .14)]
        k.plate(jaw, .11, "metal_steel", T(0, 0, .02 * sd), bevel=.02, tag=g)
        k.tube(smoothpath([(-.04 * sd, .04, .02 * sd), (.13 * sd, -.16, .02 * sd), (.26 * sd, -.50, .02 * sd), (.22 * sd, -.92, .02 * sd)], 8), [.05, .06, .075, .08, .08, .078, .075, .06], "metal_red", 6, uvat=CLEAN, tag=g)
    k.cyl((0, .04, -.08), (0, .04, .12), .13, "metal_steel", seg=10, bevel=.025, tag=g)
    k.pop()
    # ---- tape measure with its tongue out
    k.push(hang(-3.30, 4.98, WALL + .22))
    k.plate([(-.36, -.34), (.40, -.34), (.40, .02), (.30, .26), (.08, .38), (-.16, .38), (-.34, .24), (-.40, 0)], .36, "metal_yellow", bevel=.07, tag=g)
    k.lathe([(.23, 0), (.23, .03), (.19, .045), (0, .045)], "metal_navy", 14, T(-.02, .02, .18), tag=g)
    k.lathe([(.10, .04), (.09, .065), (0, .065)], "metal_brass", 8, T(-.02, .02, .18), tag=g)
    k.box((.05, .95, .20), (.36, -.80, 0), "paint_line", .01, tag=g)
    k.box((.16, .05, .22), (.32, -1.28, 0), "metal_steel", .015, tag=g)
    k.pop()
    # ---- balloon ribbon on a dowel
    k.cyl((-3.72, WALL + .28, 5.42), (-4.28, WALL + .28, 5.42), .05, "wood_warm", seg=6, bevel=0, tag=g)
    for i, c in enumerate(("metal_red", "metal_blue")):
        k.lathe([(0, 0), (.26, 0), (.26, .04), (.20, .05), (.20, .19), (.26, .20), (.26, .24), (0, .24)], "plastic_white", 12, align((-3.74 - i * .28, WALL + .28, 5.42), (-1, 0, 0)), tag=g)
        k.lathe([(.235, .05), (.235, .19)], c, 12, align((-3.74 - i * .28, WALL + .28, 5.42), (-1, 0, 0)), uvat=CLEAN, tag=g)


def capsule(k):
    g = "capsule"
    m = T(CAP.x, CAP.y, TOP)
    k.lathe([(1.86, 0), (1.86, .10), (1.78, .16)], "metal_brass", 24, m, tag=g)
    k.lathe([(1.76, .10), (1.76, .44), (1.70, .50), (1.60, .52)], "metal_navy", 24, m, tag=g)
    k.lathe([(1.785, .16), (1.785, .40)], "hazard", 24, m, dens=2.2, tag=g)
    k.lathe([(1.70, .50), (1.70, .60), (1.58, .60)], "bulb_warm", 24, m, tag=g)                       # glow ring
    k.lathe([(1.72, .60), (1.74, .66), (1.72, .76), (1.60, .80), (1.44, .80), (1.40, .70), (0, .70)], "metal_brass", 24, m, tag=g)
    k.lathe([(1.0, .70), (.95, .78), (.72, .78)], "metal_steel", 16, m, tag=g)
    k.lathe([(.72, .775), (.45, .80), (0, .80)], "bulb_warm", 16, m, tag=g)                            # emitter
    prof = [(1.55, .78), (1.55, 3.05)] + [(1.55 * math.cos(a), 3.05 + .80 * math.sin(a)) for a in (math.radians(d) for d in (20, 42, 64, 86))]
    k.lathe(prof, "glass_window", 24, m, smooth=60, tag=g)
    k.lathe([(1.55, 2.98), (1.61, 3.0), (1.61, 3.10), (1.55, 3.12)], "metal_brass", 24, m, uvat=BRASS, tag=g)       # collar
    k.lathe([(.44, 3.78), (.46, 3.84), (.30, 3.92), (.16, 3.95), (.10, 4.02), (0, 4.04)], "metal_brass", 12, m, uvat=BRASS, tag=g)
    for a in (-90, -18, 198):                                                                              # ribs, none in front
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts = [(1.60, .78), (1.61, 1.9), (1.61, 3.05)] + [(1.61 * math.cos(b), 3.05 + .85 * math.sin(b)) for b in (.45, .9, 1.32)]
        k.tube([V((c * r, s * r, z)) for r, z in pts], .062, "metal_brass", 5, M=m, uvat=BRASS, tag=g)
    # control pod on the front of the base: gauge and three fat buttons
    k.push(T(CAP.x, CAP.y + 1.80, TOP + .02))
    k.box((1.72, .52, .46), (0, .05, .23), "metal_navy", .07, rot=(-14, 0, 0), tag=g)
    k.push(T(0, .29, .33) @ R("X", -62))
    k.lathe([(.23, 0), (.23, .07), (.19, .09)], "metal_brass", 14, T(-.52, 0, .0), tag=g)
    k.lathe([(.19, .06), (0, .06)], "plastic_white", 14, T(-.52, 0, 0), tag=g)
    k.box((.035, .17, .03), (-.52 + .04, .05, .08), "metal_red", .008, rot=(0, 0, -38), tag=g)
    for x, c in ((-.08, "metal_red"), (.25, "metal_yellow"), (.58, "metal_teal")):
        k.lathe([(.135, 0), (.135, .05)], "metal_steel", 10, T(x, 0, 0), tag=g)
        k.lathe([(.11, .04), (.11, .09), (.06, .13), (0, .135)], c, 10, T(x, 0, 0), smooth=70, uvat=CLEAN, tag=g)
    k.pop()
    k.pop()


def vise(k):
    g = "vise"
    k.push(T(3.35, 1.60, TOP) @ R("Z", -8) @ S(1.12))
    k.lathe([(.50, 0), (.52, .05), (.50, .13), (.36, .18), (.30, .30)], "metal_blue", 14, tag=g)
    for a in (45, 135, 225, 315):
        bolt(k, (.41 * math.cos(math.radians(a)), .41 * math.sin(math.radians(a)), .12), (0, 0, 1), .065, .06)
    k.plate([(-.62, .30), (.22, .30), (.22, .52), (.30, .62), (.30, .98), (.06, .98), (-.02, .80), (-.42, .76), (-.62, .66)], .56, "metal_blue",
            Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), bevel=.06, tag=g)
    k.box((.96, .26, .40), (0, .17, .86), "metal_blue", .06, tag=g)                      # fixed jaw
    k.box((.94, .07, .24), (0, .325, .94), "metal_steel", .02, tag=g)
    k.box((.34, 1.0, .26), (0, .55, .46), "metal_steel", .03, tag=g)                      # slide
    k.box((.96, .28, .42), (0, .80, .85), "metal_blue", .06, tag=g)                       # moving jaw
    k.box((.94, .07, .24), (0, .635, .94), "metal_steel", .02, tag=g)
    k.box((.52, .34, .46), (0, .86, .50), "metal_blue", .07, tag=g)
    k.lathe([(.12, 0), (.12, .14), (.17, .17), (.17, .36), (.12, .40), (0, .40)], "metal_steel", 10, align((0, 1.02, .50), (0, 1, 0)), tag=g)
    k.cyl((-.52, 1.30, .62), (.44, 1.30, .36), .045, "metal_steel", seg=6, bevel=0, tag=g)
    k.ball((-.52, 1.30, .62), .08, "metal_steel", 7, 4, tag=g)
    k.ball((.44, 1.30, .36), .08, "metal_steel", 7, 4, tag=g)
    k.cyl((0, .36, 1.02), (0, .60, 1.02), .16, "metal_brass", seg=10, bevel=.02, tag=g)      # a brass valve held in the jaws
    k.cyl((0, .48, 1.08), (0, .48, 1.42), .075, "metal_brass", seg=8, tag=g)
    k.pop()


def tank(k):
    g = "tank"
    c = T(-5.36, 1.0, 0)
    r = .70
    k.lathe([(r - .10, .0), (r, .08), (r, .22)], "rubber_black", 16, c, tag=g)
    k.lathe([(r - .02, .20), (r - .02, 3.75), (r * .90, 4.10), (r * .66, 4.38), (.24, 4.52), (.20, 4.62)], "metal_yellow", 16, c, smooth=60, tag=g)
    k.lathe([(r + .0, 2.00), (r + .0, 3.10)], "plastic_white", 16, c, tag=g)
    k.lathe([(r + .012, 1.88), (r + .012, 2.02)], "metal_navy", 16, c, tag=g)
    k.lathe([(r + .012, 3.08), (r + .012, 3.22)], "metal_navy", 16, c, tag=g)
    # "He" on the label, facing the player
    k.push(T(-5.36, 1.0 + r + .01, 2.55) @ R("Z", 180))
    for x in (-.36, -.10):
        k.box((.09, .06, .54), (x, .045, 0), "metal_navy", .012, tag=g)
    k.box((.22, .06, .09), (-.23, .045, .01), "metal_navy", .012, tag=g)
    e = [V((.22 + .15 * math.cos(a), .045 + (.0), -.10 + .16 * math.sin(a))) for a in (math.radians(d) for d in range(0, 316, 35))]
    k.tube([V((.08, .045, -.10))] + e, .043, "metal_navy", 5, tag=g)
    k.pop()
    # valve: guard collar, brass body, red hand wheel, regulator with gauge
    k.cyl((-5.36, 1.0, 4.58), (-5.36, 1.0, 5.05), .13, "metal_brass", seg=8, tag=g)
    k.torus((-5.36, 1.0, 5.16), .24, .055, "metal_red", 12, 6, tag=g)
    for a in (0, 90):
        d = V((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * .24
        k.cyl(V((-5.36, 1.0, 5.16)) - d, V((-5.36, 1.0, 5.16)) + d, .035, "metal_red", seg=5, bevel=0, caps=(0, 0), tag=g)
    k.cyl((-5.36, 1.03, 4.84), (-5.36, 1.47, 4.84), .10, "metal_brass", seg=8, tag=g)
    k.box((.34, .30, .34), (-5.36, 1.45, 4.84), "metal_brass", .06, tag=g)
    gm = align((-5.36, 1.58, 4.92), (0, 1, .12))
    k.lathe([(.27, 0), (.29, .04), (.29, .12), (.24, .15)], "metal_steel", 16, gm, tag=g)
    k.lathe([(.245, .115), (0, .115)], "plastic_white", 16, gm, tag=g)
    k.push(gm)
    k.box((.04, .22, .03), (.045, .05, .135), "metal_red", .008, rot=(0, 0, -40), tag=g)
    k.pop()
    # strap that ties the bottle to the bench
    k.lathe([(r + .03, 1.36), (r + .03, 1.54)], "metal_steel", 16, c, tag=g)
    k.box((.55, .20, .20), (-4.52, 1.0, 1.45), "metal_steel", .04, tag=g)
    # hose: regulator -> worktop -> balloon neck
    h = smoothpath([(-5.20, 1.45, 4.80), (-4.92, 1.28, 4.72), (-4.66, .95, 4.05), (-4.30, .72, TOP + .10), (-3.70, .66, TOP + .09), (-3.30, .36, TOP + .12), (-3.12, .02, TOP + .42), (-3.10, -.05, TOP + 1.02)], 20)
    k.tube(h, .075, "rubber_black", 7, tag=g)


def balloon_stand(k):
    g = "balloon"
    bx, by = -3.10, -.05
    k.box((1.0, .72, .12), (bx - .22, by - .28, TOP + .06), "metal_steel", .04, tag=g)
    k.cyl((bx - .42, by - .42, TOP + .1), (bx - .42, by - .42, TOP + 1.75), .055, "metal_steel", seg=8, tag=g)
    k.box((.22, .22, .24), (bx - .42, by - .42, TOP + 1.18), "metal_red", .05, tag=g)
    k.cyl((bx - .42, by - .42, TOP + 1.18), (bx - .10, by - .10, TOP + 1.18), .045, "metal_steel", seg=6, bevel=0, tag=g)
    for a in (-60, 120):                                             # two padded fingers around the neck
        k.torus((bx, by, TOP + 1.18), .15, .045, "metal_steel", 6, 5, R("Z", a + 25), arc=130, tag=g)
    k.lathe([(.11, 1.00), (.125, 1.06), (.09, 1.12), (.085, 1.28), (.13, 1.42), (.36, 1.66), (.55, 1.98), (.60, 2.26), (.53, 2.52), (.33, 2.72), (.12, 2.80), (0, 2.81)], "metal_red", 15,
            T(bx, by, TOP) @ R("Z", 20), smooth=80, uvat=CLEAN,
            wob=lambda a, i, r, z: (r * (1 + (.05 if 3 < i < 7 else 0) * math.sin(4 * a)), z), tag=g)


def pump(k):
    g = "pump"
    k.push(T(-3.98, 1.55, TOP) @ R("Z", 24) @ S(1.08))
    k.box((.95, .42, .10), (0, 0, .05), "metal_steel", .04, tag=g)
    k.lathe([(.24, .08), (.24, .16), (.185, .20), (.185, 1.22), (.23, 1.26), (.23, 1.38), (.12, 1.44), (0, 1.44)], "metal_teal", 12, tag=g)
    k.lathe([(.192, .52), (.192, .92)], "paint_line", 12, tag=g)
    k.cyl((0, 0, 1.40), (0, 0, 1.92), .045, "metal_steel", seg=6, bevel=0, tag=g)
    k.lathe([(0, -.46), (.085, -.44), (.10, -.3), (.075, -.08), (.075, .08), (.10, .3), (.085, .44), (0, .46)], "wood_warm", 8, T(0, 0, 1.96) @ R("Y", 90), smooth=60, tag=g)
    k.tube(smoothpath([(.20, 0, .26), (.42, .10, .24), (.62, .34, .10), (.40, .60, .07), (.02, .56, .07), (-.10, .36, .07)], 14), .05, "rubber_black", 6, tag=g)
    k.lathe([(.07, 0), (.07, .1), (.035, .26), (0, .27)], "metal_brass", 7, align((-.10, .38, .07), (-.45, -.9, 0)), tag=g)
    k.pop()


def soldering(k):
    g = "solder"
    k.push(T(-2.42, 1.80, TOP) @ R("Z", 12))
    k.box((.92, .56, .12), (0, 0, .06), "metal_navy", .04, tag=g)
    k.box((.32, .38, .12), (-.24, .0, .15), "metal_yellow", .04, tag=g)                 # sponge
    m = T(.10, 0, .42) @ R("Y", -58)
    coil = [V((math.cos(a) * (.13 + .008 * i / 4), math.sin(a) * (.13 + .008 * i / 4), -.30 + .60 * i / 30)) for i in range(25) for a in (math.tau * i / 6,)]
    k.tube(coil, .024, "metal_steel", 3, m, tag=g)
    k.cyl((.22, 0, .10), (.16, 0, .36), .035, "metal_steel", seg=5, bevel=0, tag=g)
    k.lathe([(0, -.52), (.03, -.46), (.04, -.1), (.05, .32), (.12, .36), (.13, .44), (.10, .50), (.095, .98), (.06, 1.08), (0, 1.09)], "metal_blue", 8, m, smooth=50, uvat=CLEAN, tag=g)
    k.pop()
    top = (T(-2.42, 1.80, TOP) @ R("Z", 12) @ m) @ V((0, 0, 1.08))
    k.tube(smoothpath([top, top + V((-.18, -.05, -.16)), (-3.02, 1.30, TOP + .05), (-2.55, .92, TOP + .05), (-2.0, 1.2, TOP + .05)], 14), .03, "rubber_black", 5, tag=g)


def paper(k):
    g = "paper"
    # spread sheet with an upright balloon drawing and notes, one end still rolled
    k.push(T(1.78, 2.02, TOP + .012) @ R("Z", 5))
    pts = [(-.95, 0, .09), (-.80, 0, .015), (0, 0, .004), (.72, 0, .015), (.86, 0, .10), (.84, 0, .20), (.74, 0, .22), (.68, 0, .15), (.72, 0, .09)]
    k.blade(pts, [.47] * len(pts), "metal_blue", side=(0, -1, 0), cup=0, thick=.012, across=1, rim=True, uvbox=(.60, .40, .70, .50), tag=g)
    k.push(T(.28, -.10, .024) @ R("Z", 180))
    n = 12
    k.tube([(.22 * math.cos(math.tau * i / n), .27 * math.sin(math.tau * i / n) * (1 if i < 7 else 1.12), 0) for i in range(n)], .021, "plastic_white", 3, closed=True, tag=g)
    k.add([(0, -.29, .012), (-.055, -.37, .012), (.055, -.37, .012)], [[0, 1, 2]], "plastic_white", uvs=[[(.2, .2)] * 3], tag=g)
    k.tube([(0, -.36, 0), (.03, -.43, 0), (-.03, -.50, 0)], .016, "plastic_white", 3, tag=g)
    for i, w in enumerate((.46, .34, .42)):
        k.box((w, .045, .012), (.42 + w / 2, .16 - .17 * i, 0), "plastic_white", .004, tag=g)
    k.pop()
    k.pop()
    # rolled plans
    for y, z, rot, x in ((-.98, .16, 3, 3.05), (-.64, .15, -4, 3.12), (-.80, .42, 1, 3.0)):
        m = T(x, y, TOP + z) @ R("Z", rot) @ R("Y", 90)
        k.lathe([(.10, -.92), (.15, -.95), (.15, .95), (.10, .92)], "plastic_white", 9, m, smooth=50, tag=g)
        k.lathe([(0, -.84), (.105, -.84), (.11, -.95)][::-1], "metal_blue", 10, m, uvat=CLEAN, tag=g)
        k.lathe([(.11, .95), (.105, .84), (0, .84)], "metal_blue", 10, m, uvat=CLEAN, tag=g)
        k.lathe([(.158, -.08), (.158, .08)], "metal_red", 10, m, uvat=CLEAN, tag=g)


def jars(k):
    g = "jars"
    for i, (x, y, r, h, lid) in enumerate(((4.05, -1.72, .30, .78, "metal_red"), (3.36, -1.74, .27, .62, "metal_brass"), (2.72, -1.72, .30, .86, "metal_blue"))):
        m = T(x, y, TOP)
        k.lathe([(r - .04, .02), (r, .06), (r, h - .12), (r - .06, h - .02)], "glass_window", 12, m, tag=g)
        k.lathe([(r - .04, h - .04), (r - .01, h), (r - .01, h + .12), (r - .05, h + .15), (0, h + .15)], lid, 12, m, tag=g)
        k.lathe([(r - .05, .05), (r - .05, h * .38), (0, h * .42)], ("metal_brass", "metal_steel", "rubber_black")[i], 8, m, tag=g)
        r2 = k.rng
        for j in range(5):
            a = j * 1.26 + i
            c = ("metal_red", "metal_yellow", "metal_blue", "metal_teal", "metal_red")[j] if i == 2 else ("metal_steel" if i == 1 else "metal_brass")
            p = (x + .11 * math.cos(a), y + .11 * math.sin(a), TOP + h * .44 + .05 * (j % 2))
            if i == 2:
                k.ball(p, .10, c, 6, 4, tag=g)
            else:
                bolt(k, p, (math.cos(a * 2), math.sin(a), .8), .085, .10, c)


def lamp(k):
    """Architect's lamp clamped to the left post, reaching out over the vise."""
    g = "lamp"
    a, b, c = V((4.42, -1.80, 7.05)), V((5.02, -.95, 8.02)), V((4.05, .72, 7.28))
    k.box((.30, .40, .50), (4.42, -1.86, 6.92), "metal_steel", .05, tag=g)
    for p, q in ((a, b), (b, c)):
        d = (q - p).normalized()
        s = d.cross(Z).normalized() * .075
        for o in (s, -s):
            k.cyl(p + o, q + o, .042, "metal_yellow", seg=6, bevel=0, tag=g)
        m = p.lerp(q, .12)
        n = 11
        fr = align(m, d)
        k.tube([fr @ V((math.cos(math.tau * i / 5) * .055, math.sin(math.tau * i / 5) * .055, .42 * i / n)) for i in range(n + 1)], .018, "metal_steel", 3, tag=g)
    for p in (a, b, c):
        s = V((1, .4, 0)).normalized() * .15
        k.cyl(p - s, p + s, .11, "metal_steel", seg=10, bevel=.03, tag=g)
    ax = V((-.16, .22, -1)).normalized()
    m = align(c + V((0, .06, -.10)), ax)
    k.lathe([(.555, -.68), (.53, -.66), (.40, -.42), (.20, -.16), (.17, -.04), (.12, .05), (0, .06)], "metal_yellow", 16, m @ R("X", 180), smooth=50, uvat=CLEAN, tag=g)
    k.lathe([(0, -.20), (.18, -.20), (.37, -.43), (.53, -.68), (.555, -.68)], "plastic_white", 16, m @ R("X", 180), smooth=50, tag=g)
    bc = m @ V((0, 0, .46))
    k.ball(bc, .20, "bulb_warm", 10, 7, tag=g)
    return bc


def lever_bracket(k):
    g = "bracket"
    x, y, z = PIVOT
    k.box((.34, 1.15, 1.30), (4.52, y, z - .12), "metal_navy", .07, tag=g)
    k.lathe([(.50, 0), (.50, .06), (.44, .10), (.30, .10)], "metal_brass", 18, align((4.68, y, z), (1, 0, 0)), tag=g)
    for dy in (-.44, .44):
        for dz in (-.62, .38):
            bolt(k, (4.69, y + dy, z + dz), (1, 0, 0), .07, .05)


def st(p):
    """Blender point -> AbilityStation Base space (the asset is placed with a 180 degree yaw, so +Y faces the room)."""
    return [round(-p[0], 3), round(p[2], 3), round(p[1], 3)]


def ability_bench():
    k = Kit(31)
    frame(k)
    drawers(k)
    bay(k)
    marq = pegboard(k)
    tools(k)
    capsule(k)
    vise(k)
    tank(k)
    balloon_stand(k)
    pump(k)
    soldering(k)
    paper(k)
    jars(k)
    bulb = lamp(k)
    lever_bracket(k)
    disp = V((0, CAP.y, 5.35))
    box = dd.collider_box
    lights = [
        {"name": "capsule", "pos": dd.b2r(disp), "station": st(disp), "color": "#FFD089", "range": 9, "brightness": 1.8},
        {"name": "lamp", "type": "SpotLight", "pos": dd.b2r(bulb), "station": st(bulb), "dir": dd.b2r((-.16, .22, -1)), "angle": 95, "color": "#FFC27A", "range": 10, "brightness": 2.4},
        {"name": "marquee", "pos": dd.b2r((0, WALL + .8, 7.8)), "station": st((0, WALL + .8, 7.8)), "color": "#FFB964", "range": 7, "brightness": .8}]
    export(k, "ability_bench", 16000, colliders=[
        box((0, 0, 1.65), (9.0, 5.0, 3.3), surface="wood"), box((0, -2.18, 5.4), (9.2, .5, 4.4), surface="wood"),
        dd.collider_cylinder((0, CAP.y, 3.3), (0, CAP.y, 7.3), 1.8, surface="metal"), dd.collider_cylinder((-5.36, 1.0, 0), (-5.36, 1.0, 4.9), .75, surface="metal")],
        extra={"placement": "Front is +Y. Base has the room on +Z, so place at Base * Angles(0, pi, 0). 'station' values are already in Base space.",
               "worktop": TOP, "lights": lights, "emissive_parts": ["bulb_warm"],
               "transparent_parts": {"glass_window": {"material": "SmoothPlastic", "transparency": .78, "reflectance": .12, "no_surface_appearance": True, "cast_shadow": False,
                                                      "why": "Enum.Material.Glass hides SurfaceGuis and particles behind it"}},
               "display": {"pos": dd.b2r(disp), "station": st(disp), "clear_size": 2.5, "clear_radius": 1.5, "old_station": [0, 5.63, .4]},
               "side_holograms": "None. The old plates at (+-3.22, 4.6, .74) would sit inside the tools; show one ability in the capsule.",
               "lever": {"asset": "ability_bench_lever", "pivot": dd.b2r(PIVOT), "station": st(PIVOT), "axis": "X", "rest_deg": -22, "pulled_deg": 48,
                         "note": "degrees tip the handle towards the player (Blender +Y)"}}, tags=["station"])
    # the lever is its own asset; show it in place for the preview
    kl = Kit(32)
    kl.push(T(*PIVOT) @ R("X", 22))
    lever(kl)
    kl.pop()
    kl.object("lever_preview")
    look("ability_bench", [(14, 9), (48, 22), (-46, 20), (0, 38)], res=(1600, 1200), fit=1.28, center=(-.2, 0, 3.95),
         lights=[(tuple(disp), "#FFD089", 55, .4), (tuple(bulb + V((-.05, .08, -.3))), "#FFC27A", 70, .15)])


def lever(k):
    k.cyl((-.20, 0, 0), (.20, 0, 0), .24, "metal_steel", seg=14, bevel=.05)
    k.lathe([(.12, 0), (.12, .06), (.06, .09), (0, .09)], "metal_brass", 8, align((.19, 0, 0), (1, 0, 0)))
    k.lathe([(.15, .14), (.13, .34), (.085, .50), (.075, 1.95), (.12, 2.02), (.12, 2.10)], "metal_brass", 10, smooth=50, uvat=BRASS)
    k.lathe([(math.sin(math.pi * i / 11) * .35 if 0 < i < 11 else 0, 2.44 - math.cos(math.pi * i / 11) * .35) for i in range(12)], "metal_red", 18, smooth=80, uvat=CLEAN)


def ability_bench_lever():
    k = Kit(32)
    lever(k)
    export(k, "ability_bench_lever", 1500, extra={"origin": "hinge; rotate about local X", "mount": {"asset": "ability_bench", "pivot": dd.b2r(PIVOT), "station": st(PIVOT)},
                                                  "rest_deg": -22, "pulled_deg": 48, "knob": dd.b2r((0, 0, 2.44))}, tags=["animated"])
    look("ability_bench_lever", [(35, 12)], ground=None, res=(700, 900), fit=.9)


ALL = dict(ability_bench=ability_bench, ability_bench_lever=ability_bench_lever)
for a in ((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else 0) or ALL):
    dd.reset()
    ALL[a]()
