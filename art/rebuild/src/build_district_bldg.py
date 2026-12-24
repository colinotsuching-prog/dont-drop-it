"""Four stacked street houses.  tools/rebuild/blender.sh art/rebuild/src/build_district_bldg.py -- [a b c d] [--fast]
Origin = ground centre-front, front faces +Y, body runs back to -Y."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_district_kit import *  # noqa: E402,F403
from build_district_kit import coll, export, clear, load, Kit, T, R, V, TAU  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402

UP = R("X", 90) @ R("Y", 180)          # drawing plane -> wall face: outline upright, depth towards +Y
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


class House(Kit):
    def __init__(self, seed):
        super().__init__(seed)
        self.alias = {"metal_brass": "metal_steel", "rubber_black": "metal_navy", "wood_crate": "wood_warm"}     # fewer MeshParts
        self.cols = []

    def storey(self, mat, x, yf, w, d, z0, h, front=(), left=(), right=(), back=(), slab=True, over=.45, slab_mat="concrete", floor=None):
        """Box storey with real openings per side; holes are (x, z above z0, w, h[, depth]) in each face's own frame."""
        self.tag = "walls"
        self.faces = {}
        for key, ww, hs, m in (("front", w, front, T(x, yf, z0)), ("back", w, back, T(x, yf - d, z0) @ R("Z", 180)),
                               ("left", d, left, T(x - w / 2, yf - d / 2, z0) @ R("Z", 90)), ("right", d, right, T(x + w / 2, yf - d / 2, z0) @ R("Z", -90))):
            self.push(m)
            self.wall(mat, ww, 0, h, hs)
            if z0 == 0:                                 # worn concrete skirting, broken at the doors
                xs = [-ww / 2 - .1] + [e for q in sorted(hs) if q[1] < .5 for e in (q[0] - q[2] / 2 - .35, q[0] + q[2] / 2 + .35)] + [ww / 2 + .1]
                for a, b in zip(xs[::2], xs[1::2]):
                    if b - a > .3:
                        self.box(slab_mat, (b - a, .22, 1.0 + self.rnd.uniform(-.1, .1)), ((a + b) / 2, .05, .5), skip="yz", off=(0, 0))
            self.pop()
            self.faces[key] = m
        if slab:
            self.box(slab_mat, (w + over * 2, d + over * 2, .7), (x, yf - d / 2, z0 + h + .3), bev=.14, off=(0, 0))
            if floor:
                self.quad(floor, [(x - w / 2, yf - d, z0 + h + .69), (x + w / 2, yf - d, z0 + h + .69), (x + w / 2, yf, z0 + h + .69), (x - w / 2, yf, z0 + h + .69)])
        self.cols.append(coll((x, yf - d / 2, z0 + (h + .65) / 2), (w, d, h + .65)))
        self.tag = "misc"
        return self.faces

    def on(self, face):
        self.push(self.faces[face])

    def parapet(self, mat, x, yf, w, d, z, h=2.6, sides="fblr", cap="concrete", t=.7):
        self.tag = "parapet"
        for s in sides:
            j = self.rnd.uniform(-.15, .25)
            H = h + j
            if s in "fb":
                yy = yf - t / 2 if s == "f" else yf - d + t / 2
                a, sz = (x, yy, z + H / 2), (w, t, H)
                cs = (w + .3, t + .35, .34)
            else:
                xx = x - w / 2 + t / 2 if s == "l" else x + w / 2 - t / 2
                a, sz = (xx, yf - d / 2, z + H / 2), (t, d - .1, H)
                cs = (t + .35, d + .3, .34)
            self.box(mat, sz, a, skip="zZ", off=(a[0] + a[1], a[2]))
            self.box(cap, cs, (a[0], a[1], z + H + .12 + (.02 if s in "lr" else 0)), bev=.1)
            self.cols.append(coll(a, sz))
        self.tag = "misc"

    def tank(self, x, y, z, r=1.75, stand=1.3):
        self.tag = "tank"
        for sx in (-1, 1):
            self.box("wood_dark", (.45, r * 2.1, stand), (x + sx * r * .7, y, z + stand / 2), skip="z")
        for i in range(3):
            self.box("wood_warm", (r * 2.4, .85, .25), (x, y + (i - 1) * 1.15, z + stand + .1))
        b = z + stand + .22
        self.lathe("metal_blue", [(r * .80, 0), (r * .92, 1.5), (r * .98, 1.58), (r * .98, 1.8), (r * .93, 1.88), (r * 1.0, 2.75), (r * 1.1, 2.85), (r * 1.1, 3.1),
                                  (r * .55, 3.55), (r * .3, 3.6), (r * .3, 3.8), (0, 3.84)], 14, T(x, y, b) @ R("X", 1.5), (0, 0))
        self.tube("metal_steel", [(x + r * .9, y, b + .5), (x + r * 1.35, y, b + .4), (x + r * 1.4, y, z)], .13, 5)
        self.cols.append(coll((x, y, b + 1.6), (r * 1.9, r * 1.9, 3.4)))
        self.tag = "misc"

    def antenna(self, x, y, z, h=5.5, yaw=20):
        self.tag = "antenna"
        self.push(T(x, y, z) @ R("Z", yaw) @ R("X", 4))
        self.cyl("metal_steel", (0, 0, 0), (0, 0, h), .11, 5)
        self.cyl("metal_steel", (-1.5, 0, h - .5), (1.6, 0, h - .35), .08, 4)
        for i, L in enumerate((2.5, 2.1, 1.7, 1.3)):
            self.cyl("metal_steel", (-1.35 + i * .85, -L / 2, h - .48 + i * .04), (-1.35 + i * .85, L / 2, h - .48 + i * .04), .055, 4)
        self.pop()
        self.tag = "misc"

    def dish(self, x, y, z, yaw=0):
        self.tag = "antenna"
        self.push(T(x, y, z) @ R("Z", yaw))
        self.cyl("metal_steel", (0, 0, 0), (0, 0, 1.6), .12, 5)
        m = T(0, .15, 1.8) @ R("X", -62)
        self.lathe("plastic_white", [(0, 0), (.6, .1), (1.1, .38), (1.16, .38), (.6, -.06), (0, -.14)], 12, m, (0, 0))
        self.pop()
        self.tag = "misc"

    def ac(self, x, z, w=2.9):
        """Wall air conditioner with a round fan, face-local."""
        self.tag = "ac"
        self.box("plastic_white", (w, 1.45, 1.9), (x, .85, z + .95), bev=.12)
        self.box("metal_navy", (w * .95, .1, .16), (x, 1.6, z + 1.68))
        c = T(x - w * .14, 1.55, z + .85) @ R("X", -90)
        self.lathe("metal_steel", [(.74, 0), (.74, .14), (.60, .14)], 12, c, (0, 0))
        self.lathe("rubber_black", [(.62, .04), (0, .05)], 12, c, (0, 0))
        for i in range(3):
            self.push(c @ R("Z", 60 * i))
            self.box("metal_steel", (1.24, .1, .05), (0, 0, .12), skip="xXz")
            self.pop()
        for s in (-1, 1):
            self.box("metal_navy", (.18, 1.5, .2), (x + s * w * .34, .7, z - .08))
        self.tube("metal_steel", [(x + w * .42, 1.0, z + .1), (x + w * .5, .8, z - .8), (x + w * .5, .2, z - 1.5)], .1, 5)
        self.tag = "misc"

    def pipe(self, pts, r=.2, mat="metal_steel"):
        self.tag = "pipe"
        self.tube(mat, pts, r, 6)
        for p in pts[1:-1]:
            self.ball(mat, p, r * 1.35, 6, 4)
        self.tag = "misc"

    def laundry(self, a, b, items, n=6):
        self.tag = "laundry"
        a, b = V(a), V(b)
        L = (b - a).length
        yaw = math.degrees(math.atan2(b.y - a.y, b.x - a.x))
        self.push(T(*a) @ R("Z", yaw))
        dz = b.z - a.z
        sag = lambda t: dz * t - 1.0 * 4 * t * (1 - t) * .55
        self.tube("plastic_white", [(L * i / n, 0, sag(i / n)) for i in range(n + 1)], .05, 3, False)
        for t, mat, w, h, kind in items:
            self.cloth(mat, L * t, .02, sag(t) + .02, w, h, kind)
        self.pop()
        self.tag = "misc"

    def awning_posts(self, xs, y, z, r=.42):
        for x in xs:
            self.box("wood_dark", (r, r, z), (x, y, z / 2), (0, self.rnd.uniform(-1.2, 1.2), 0), skip="z")

    def bend(self, H, lean=.35, bow=.3, twist=1.2, ph=0.0, my=-7):
        """Hand-built wobble: leans, bows and twists more towards the top; the ground line stays put."""
        lean, bow, twist = lean * 1.9, bow * 1.5, twist * 2.0

        def fn(p):
            t = max(0, p.z) / H
            a = math.radians(twist) * math.sin(t * 2.6 + ph) * min(1, t * 2)
            x, y = p.x, p.y - my
            x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a) + my
            fl = 1 + .035 * math.sin(t * math.pi * 2 + ph)
            return (x * fl + lean * t + bow * math.sin(t * math.pi * 1.7 + ph) * min(1, t * 3), y + .18 * math.sin(t * 5 + ph) * min(1, t * 3), p.z + .012 * x * math.sin(t * 4 + ph) * min(1, t * 3))
        self.warp(fn)


def bldg_a():
    """Yellow and coral terrace house: tin porch, balcony, washing on the roof."""
    k = House(11)
    k.storey("stucco_yellow", 0, 0, 20, 15, 0, 10, front=[(5.2, .0, 4.0, 7.4, .6), (-3.9, 2.9, 6.2, 4.4)], left=[(1.5, 3.2, 3.6, 4)], right=[(0, 3.4, 4, 3.8)], over=.5)
    k.on("front")
    k.door(5.2, 4.0, 7.4, "metal_teal", "wood_warm")
    k.window(-3.9, 2.9, 6.2, 4.4, "window_warm", "wood_warm", curtain="fabric_red")
    k.brick_patch(-8.4, .5, 2.6, 3.0)
    k.brick_patch(8.5, 4.6, 2.2, 3.4)
    k.pop()
    k.on("left")
    k.window(1.5, 3.2, 3.6, 4, "glass_window", "plastic_white", shutter="metal_teal", open_deg=16)
    k.brick_patch(-4.6, 5.0, 3.4, 3.2)
    k.pop()
    k.on("right")
    k.window(0, 3.4, 4, 3.8, "window_warm", "plastic_white")
    k.ac(-4.6, 5.6)
    k.pop()
    # tin porch on crooked posts
    k.tag = "awning"
    k.corrugated(19.4, 5.2, T(-.2, -.2, 9.55) @ R("X", -14))
    k.awning_posts((-9.0, 1.7, 8.9), 4.4, 8.3)
    k.box("wood_dark", (19.2, .4, .5), (-.2, 4.4, 8.2))
    k.box("wood_crate", (2.1, 1.9, 1.8), (-7.6, 1.6, .9), (0, 0, 9), bev=.07, skip="z")
    k.box("wood_crate", (1.6, 1.5, 1.3), (-7.4, 1.6, 2.45), (0, 0, -14), bev=.07, skip="z")
    # upper floor, set at a slight angle
    k.push(T(.3, -.3, 0) @ R("Z", 1.6))
    k.storey("stucco_coral", 0, 0, 18.6, 14, 10.65, 9.6, front=[(-4.6, 1.0, 3.8, 6.9, .6), (4.4, 2.6, 5.2, 4.2)], left=[(0, 2.7, 4, 4)], right=[(2.4, 2.7, 3.4, 4)], back=[(-3, 3, 3.6, 3.8)], floor="terracotta")
    k.on("front")
    k.door(-4.6, 3.8, 6.9, "wood_dark", "plastic_white", step=0, z=1.0)
    k.window(4.4, 2.6, 5.2, 4.2, "window_warm", "plastic_white", curtain="fabric_red", shutter="metal_teal", flowers=True, open_deg=12)
    k.brick_patch(.4, 5.4, 2.6, 3.2)
    k.pop()
    k.on("left")
    k.window(0, 2.7, 4, 4, "window_warm", "plastic_white", shutter="metal_teal", open_deg=14)
    k.brick_patch(4.6, .4, 3.6, 2.6)
    k.pop()
    k.on("right")
    k.window(2.4, 2.7, 3.4, 4, "glass_window", "plastic_white", flowers=True)
    k.brick_patch(-4.2, 4.4, 3.4, 4.0)
    k.pop()
    k.on("back")
    k.window(-3, 3, 3.6, 3.8, "window_warm", "plastic_white", curtain="fabric_red")
    k.pop()
    # balcony, notched over the porch
    k.box("concrete", (8.6, 3.0, .6), (-4.6, 1.5, 11.35), bev=.12)
    for s in (-1, 1):
        k.box("wood_dark", (.45, 2.4, .5), (-4.6 + s * 3.4, 1.2, 10.8), (18, 0, 0))
    k.rail("metal_teal", [(-8.7, .3, 11.6), (-8.7, 2.8, 11.6), (-.5, 2.8, 11.6), (-.5, .3, 11.6)], 2.9, 1.25)
    k.tag = "plants"
    k.lathe("terracotta", [(.5, 0), (.75, 1.1), (.85, 1.1), (.85, 1.35), (.6, 1.35)], 8, T(-1.6, 1.9, 11.65), (0, 1))
    k.clump((-1.6, 1.9, 12.9), 1.5, 8, .9)
    # roof terrace
    z = 20.9
    k.parapet("brick_red", 0, .1, 18.8, 14.2, z, 2.5)
    k.tag = "plants"
    k.push(T(0, .15, 0))
    for x in (6.9, 7.8, 5.9):
        k.vine((x, 0, z + 2.7), 4.4 - abs(x - 6.9) * 1.3, 6, .8)
    k.pop()
    k.tank(-6.2, -3.9, z)
    k.box("wood_dark", (.35, .35, 6.6), (8.0, -1.4, z + 3.3), skip="z")
    k.box("wood_dark", (.35, .35, 6.6), (-3.2, -1.0, z + 3.3), skip="z")
    k.laundry((-3.2, -1.0, z + 6.4), (8.0, -1.4, z + 6.4), [(.18, "fabric_red", 2.3, 2.5, "shirt"), (.42, "plastic_white", 2.9, 2.9, "sheet"), (.66, "fabric_navy", 2.2, 2.4, "shirt"), (.86, "stucco_yellow", 1.6, 1.9, "sheet")])
    # stair hut
    k.storey("stucco_cream", 3.2, -6.6, 9.4, 7.0, z, 7.4, front=[(1.6, 0, 3.4, 6.2, .5)], left=[(0, 2.4, 3, 2.8)], right=[(0, 2.6, 3, 2.8)], slab=False)
    k.on("front")
    k.door(1.6, 3.4, 6.2, "metal_blue", "wood_dark", step=0)
    k.brick_patch(-3.2, 3.6, 2.6, 3.0)
    k.pop()
    for f in ("left", "right"):
        k.on(f)
        k.window(0, 2.5, 3, 2.7, "window_warm", "wood_dark")
        k.pop()
    k.tag = "roof"
    k.box("wood_dark", (9.6, 7.2, .5), (3.2, -10.1, z + 7.6), (-8, 0, 0))
    k.corrugated(11.2, 9.4, T(3.2, -14.7, z + 8.7) @ R("X", -8))
    k.antenna(6.6, -11.4, z + 7.8, 4.6, 30)
    k.pop()
    k.pipe([(9.75, .35, .2), (9.75, .35, 9.2), (9.95, -.1, 12), (9.6, 0, 19.5)], .22)
    k.bend(33, .3, .3, 1.0, .4)
    k.cols.append(coll((0, 2.4, 8.9), (19.4, 5.0, .5)))
    k.cols.append(coll((-4.6, 1.5, 11.3), (8.6, 3, .6)))
    return k, "bldg_a", {}


def bldg_b():
    """Tall narrow tower: brick garage, teal and yellow floors that lean out, tiled attic."""
    k = House(23)
    k.storey("brick_painted", 0, 0, 17, 15, 0, 10, front=[(-2.6, 0, 8.4, 7.8, .9), (5.6, 0, 3.4, 7.0, .6)], left=[(-1, 3.4, 4, 3.8)], right=[(1, 3.4, 4, 3.8)])
    k.on("front")
    k.tag = "garage"
    n = 9
    for i in range(n):                                  # roll-up shutter, left a third open
        k.box("metal_red", (8.4, .3, .62), (-2.6, -.72 + .05 * (i % 2), 7.6 - i * .6), (6, 0, 0), skip="xXy")
    k.box("metal_navy", (8.4, .1, 2.6), (-2.6, -.88, 1.2), skip="xXyz")
    k.box("metal_steel", (8.4, .45, .3), (-2.6, -.7, 2.1), skip="xX")
    k.box("wood_crate", (2.3, .7, 1.5), (-4.6, -.45, .75), bev=.06)
    k.box("metal_navy", (9.6, .7, 1.0), (-2.6, .2, 8.3), bev=.12)
    for s in (-1, 1):
        k.box("hazard", (.6, .5, 7.8), (-2.6 + s * 4.5, .1, 3.9), skip="yz")
    k.door(5.6, 3.4, 7.0, "metal_blue", "plastic_white")
    k.tag = "awning"
    k.stripes(5.0, 2.8, T(5.6, .1, 9.2) @ R("X", -26), n=5)
    k.pop()
    for f, x in (("left", -1), ("right", 1)):
        k.on(f)
        k.window(x, 3.4, 4, 3.8, "glass_window", "plastic_white")
        k.pop()
    k.push(T(-.3, .2, 0) @ R("Z", -1.5))
    k.storey("stucco_teal", 0, 0, 16.4, 14.4, 10.65, 9.2, front=[(-4.1, 2.5, 4.4, 4.4), (4.0, 2.5, 4.4, 4.4)], left=[(2, 2.6, 4, 4)], right=[(-2, 2.6, 4, 4)], back=[(3, 2.8, 4, 4)], slab=False)
    k.on("front")
    k.window(-4.1, 2.5, 4.4, 4.4, "window_warm", "plastic_white", shutter="metal_yellow", open_deg=10)
    k.window(4.0, 2.5, 4.4, 4.4, "glass_window", "plastic_white", shutter="metal_yellow", open_deg=15)
    k.pop()
    k.on("left")
    k.window(2, 2.6, 4, 4, "window_warm", "plastic_white", curtain="fabric_red", shutter="metal_yellow", open_deg=12)
    k.ac(-4, 4.6)
    k.pop()
    k.on("right")
    k.window(-2, 2.6, 4, 4, "window_warm", "plastic_white", flowers=True)
    k.brick_patch(3.8, .8, 3.6, 3.4)
    k.pop()
    k.on("back")
    k.window(3, 2.8, 4, 4, "window_warm", "plastic_white", curtain="fabric_red")
    k.pop()
    k.pop()
    # jettied floor on heavy brackets
    k.push(T(.4, 0, 0) @ R("Z", 1.8))
    k.tag = "jetty"
    k.box("concrete", (18.6, 17.4, .8), (0, -6.4, 20.3), bev=.16)
    for x in (-7.2, -2.4, 2.4, 7.2):
        k.box("wood_dark", (.6, 3.4, .7), (x, .7, 19.0), (38, 0, 0), bev=.07)
    k.storey("stucco_yellow", 0, 1.8, 17.6, 16.2, 20.65, 9.4, front=[(-4.4, .3, 3.8, 6.8, .7), (4.2, 2.4, 5.4, 4.3)], left=[(3, 2.6, 4, 4), (-4, 2.6, 3, 4)], right=[(0, 2.6, 5, 4)], back=[(0, 2.8, 5, 4)], floor="terracotta")
    k.on("front")
    k.door(-4.4, 3.8, 6.8, "metal_teal", "wood_warm", step=0, z=.3)
    k.rail("metal_red", [(-7.0, .2, .1), (-7.0, 1.3, .1), (-1.8, 1.3, .1), (-1.8, .2, .1)], 2.8, 1.0)
    k.box("concrete", (5.6, 1.6, .4), (-4.4, .7, .0), bev=.1)
    k.window(4.2, 2.4, 5.4, 4.3, "window_warm", "wood_warm", flowers=True)
    k.tag = "awning"
    k.corrugated(7.0, 2.4, T(4.2, .1, 8.6) @ R("X", -24), mat="roof_corrugated")
    k.brick_patch(-.2, 5.2, 2.4, 3.2)
    k.pop()
    k.on("left")
    k.window(3, 2.6, 4, 4, "glass_window", "wood_warm")
    k.window(-4, 2.6, 3, 4, "window_warm", "wood_warm", curtain="fabric_red")
    k.pop()
    k.on("right")
    k.window(0, 2.6, 5, 4, "window_warm", "wood_warm")
    k.ac(-5.2, 3.4)
    k.brick_patch(5.0, 4.8, 3.6, 3.6)
    k.pop()
    k.on("back")
    k.window(0, 2.8, 5, 4, "glass_window", "wood_warm")
    k.pop()
    # attic with tiled gable, small deck in front
    z = 31.0
    k.parapet("stucco_yellow", 0, 1.8, 17.6, 16.2, z - .05, 1.9, "flr")
    k.storey("stucco_coral", 1.2, -3.8, 13.0, 10.2, z, 6.2, front=[(-2.6, 0, 3.4, 5.6, .5), (3, 1.8, 3.6, 3.0)], left=[(0, 1.6, 3.4, 3)], right=[(0, 1.6, 3.4, 3)], slab=False)
    k.on("front")
    k.door(-2.6, 3.4, 5.6, "wood_dark", "plastic_white", step=0)
    k.window(3, 1.8, 3.6, 3.0, "window_warm", "plastic_white", curtain="fabric_red")
    k.pop()
    for f in ("left", "right"):
        k.on(f)
        k.window(0, 1.6, 3.4, 3, "window_warm", "plastic_white")
        k.prism("stucco_coral", [(-5.1, 6.2), (5.1, 6.2), (0, 10.0)], .5, T(0, -.5, 0) @ UP, off=(0, 0))
        k.pop()
    k.tag = "roof"
    cx, ry = 1.2, -8.9
    a = math.degrees(math.atan2(3.8, 5.1))
    k.tiles(15.2, 7.2, T(cx, ry, z + 10.3) @ R("X", -a))
    k.tiles(15.2, 7.2, T(cx, ry, z + 10.3) @ R("Z", 180) @ R("X", -a), ridge=False)
    k.box("brick_red", (1.8, 1.8, 4.4), (5.2, -11.2, z + 9.4), off=(0, 0))
    k.box("concrete", (2.3, 2.3, .4), (5.2, -11.2, z + 11.6), bev=.1)
    k.tank(-6.2, -1.2, z - .3, 1.45, .6)
    k.antenna(-3.6, -8.9, z + 10.0, 3.8, -25)
    k.pop()
    k.pipe([(-8.75, .4, .2), (-8.75, .4, 9.8), (-8.45, .4, 11), (-8.45, .4, 19.6)], .22)
    k.bend(42, -.4, .35, .9, 1.4)
    k.cols.append(coll((0, 1.0, 20.3), (18.6, 3.0, .8)))
    return k, "bldg_b", {}


def bldg_c():
    """Wide low house: striped shop front, violet wing under tiles, covered party terrace."""
    k = House(37)
    k.storey("stucco_cream", 0, 0, 24, 17, 0, 9.6, front=[(-6.6, 2.7, 7.0, 4.6, .9), (.6, 0, 4.0, 7.2, .7), (7.6, 2.8, 5.2, 4.2)], left=[(0, 3, 4, 4)], right=[(3, 3, 4, 4), (-4, 3, 3.4, 4)], back=[(0, 3, 5, 4)], floor="terracotta")
    k.on("front")
    k.window(-6.6, 2.7, 7.0, 4.6, "window_warm", "metal_red", depth=.9)
    k.tag = "awning"
    k.stripes(8.8, 3.8, T(-6.6, .1, 8.9) @ R("X", -24), n=8)
    k.door(.6, 4.0, 7.2, "metal_red", "plastic_white")
    k.window(7.6, 2.8, 5.2, 4.2, "window_warm", "plastic_white", curtain="fabric_red", shutter="metal_blue", flowers=True, open_deg=10)
    k.brick_patch(4.0, .3, 2.0, 2.4)
    k.brick_patch(10.9, .4, 1.8, 2.4)
    k.pop()
    k.on("left")
    k.window(0, 3, 4, 4, "glass_window", "plastic_white", shutter="metal_blue", open_deg=12)
    k.brick_patch(5.6, 2.4, 3.6, 4)
    k.pop()
    k.on("right")
    k.window(3, 3, 4, 4, "window_warm", "plastic_white", shutter="metal_blue", open_deg=14)
    k.window(-4, 3, 3.4, 4, "window_warm", "plastic_white", curtain="fabric_red")
    k.pop()
    k.on("back")
    k.window(0, 3, 5, 4, "glass_window", "plastic_white")
    k.pop()
    z = 10.28
    # violet wing, roofed with tiles
    k.push(T(-5.2, 0, 0) @ R("Z", -1.8))
    k.storey("stucco_violet", 0, .9, 13.6, 15.2, z, 8.4, front=[(-3.2, 2.2, 3.8, 4.3), (3.2, 2.2, 3.8, 4.3)], left=[(1, 2.4, 4, 4)], right=[(-3, 0, 3.6, 6.8, .5)], back=[(0, 2.4, 4.4, 4)], slab=False)
    k.box("concrete", (14.4, 1.7, .6), (0, .8, z - .1), bev=.12)
    k.on("front")
    k.window(-3.2, 2.2, 3.8, 4.3, "window_warm", "plastic_white", shutter="metal_yellow", open_deg=12)
    k.window(3.2, 2.2, 3.8, 4.3, "window_warm", "plastic_white", curtain="fabric_red", shutter="metal_yellow", flowers=False, open_deg=18)
    k.pop()
    k.on("left")
    k.window(1, 2.4, 4, 4, "glass_window", "plastic_white")
    k.ac(-4.6, 4.2)
    k.brick_patch(5.0, .4, 3.4, 3.2)
    k.pop()
    k.on("back")
    k.window(0, 2.4, 4.4, 4, "window_warm", "plastic_white")
    k.pop()
    k.on("right")
    k.door(-3, 3.6, 6.8, "metal_red", "wood_warm", step=0)
    k.pop()
    k.tag = "roof"
    a = math.degrees(math.atan2(4.2, 7.6))
    for s in (1, -1):
        k.prism("stucco_violet", [(-14.3, z + 8.4), (.9, z + 8.4), (-6.7, z + 12.6)], .4, T(s * 6.6 - .2, 0, 0) @ dd.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), back=True, off=(0, 0))
    k.tiles(15.8, 10.0, T(0, -6.7, z + 12.9) @ R("X", -a))
    k.tiles(15.8, 10.0, T(0, -6.7, z + 12.9) @ R("Z", 180) @ R("X", -a), ridge=False)
    k.pop()
    # terrace side: brick parapet, tin canopy, washing, string lights
    k.parapet("brick_red", 6.9, 0, 10.2, 17, z, 2.7, "frb")
    k.tag = "canopy"
    for x, y, h in ((3.0, -1.0, 8.6), (11.3, -1.0, 8.2), (3.0, -8.6, 9.8), (11.3, -8.6, 9.4)):
        k.box("wood_dark", (.45, .45, h), (x, y, z + h / 2), skip="z")
    k.box("wood_dark", (9.8, .45, .5), (7.2, -1.0, z + 8.4), (0, 2.7, 0))
    k.box("wood_dark", (9.8, .45, .5), (7.2, -8.6, z + 9.6), (0, 2.7, 0))
    k.corrugated(10.6, 10.6, T(7.2, -9.8, z + 10.15) @ R("Y", 2.7) @ R("X", -9))
    k.tag = "bulbs"
    for i in range(7):
        t = i / 6
        k.ball("bulb_warm", (3.2 + 8 * t, -.85, z + 7.9 - 2.4 * t * (1 - t) - .3 * t), .24, 6, 4)
    k.tube("rubber_black", [(3.2 + 8 * i / 6, -.85, z + 8.15 - 2.4 * (i / 6) * (1 - i / 6) - .3 * i / 6) for i in range(7)], .05, 3, False)
    k.laundry((3.1, -8.5, z + 7.4), (11.2, -8.5, z + 7.2), [(.25, "fabric_navy", 2.2, 2.5, "shirt"), (.55, "fabric_red", 2.8, 2.8, "sheet"), (.82, "plastic_white", 2.1, 2.3, "shirt")])
    k.tag = "plants"
    k.push(T(0, .1, 0))
    for x in (9.2, 10.2, 11.1):
        k.vine((x, 0, z + 2.9), 3.6 + (x - 9) * .8, 6, .8)
    k.pop()
    k.tank(8.6, -13.2, z, 1.8, 1.0)
    k.pipe([(12.2, .35, .2), (12.2, .35, 8.6), (12.45, -.5, 10.2)], .22)
    k.bend(26, .25, .25, .8, 2.2, -8)
    k.cols.append(coll((-5.2, 1.0, z - .1), (14.4, 2.2, .6)))
    return k, "bldg_c", {}


def bldg_d():
    """Stepped corner house: outside stairs, yellow middle, raw brick top with rusting rebar and a tin shed."""
    k = House(41)
    k.storey("stucco_coral", 0, 0, 18, 14, 0, 9.8, front=[(5.4, 0, 3.8, 7.2, .6), (-6.0, 5.0, 3.0, 3.0)], left=[(-2, 3, 4, 4)], right=[(0, 3, 4.4, 4)], back=[(0, 3, 4, 4)])
    k.on("front")
    k.door(5.4, 3.8, 7.2, "wood_dark", "plastic_white")
    k.window(-6.0, 5.0, 3.0, 3.0, "window_warm", "plastic_white", curtain="fabric_red")
    k.brick_patch(8.3, 5.0, 1.6, 3.2)
    k.pop()
    k.on("left")
    k.window(-2, 3, 4, 4, "window_warm", "plastic_white", shutter="wood_warm", open_deg=12)
    k.brick_patch(4.2, .5, 4.0, 3.2)
    k.pop()
    k.on("right")
    k.window(0, 3, 4.4, 4, "window_warm", "plastic_white", curtain="fabric_red", shutter="wood_warm", open_deg=16)
    k.pop()
    k.on("back")
    k.window(0, 3, 4, 4, "glass_window", "plastic_white")
    k.pop()
    # outside stair climbing along the front to the gallery
    k.tag = "stairs"
    n = 10
    for i in range(n):
        x, zz = 2.9 - i * .98, (i + 1) * 1.04
        k.box("concrete", (1.08, 3.0, 1.04 if i < 1 else 1.5), (x, 1.75, zz - (.52 if i < 1 else .75)), skip="y" if i else "yz", off=(0, 0))
        k.box("stucco_teal", (1.02, .12, .34), (x, 3.27, zz - .2), skip="yz")
        k.cols.append(coll((x, 1.75, zz / 2), (1.0, 3.0, zz)))
    k.prism("stucco_coral", [(2.4, 0), (-7.6, 0), (-7.6, 9.4), (-6.9, 9.4)], .3, T(0, 3.22, 0) @ R("X", 90) @ T(0, 0, -.2), back=True, off=(0, 0))
    k.rail("metal_steel", [(3.0, 3.1, 1.2), (-6.9, 3.1, 10.9)], 2.7, 1.5)
    k.box("concrete", (3.6, 3.8, .7), (-8.6, 1.6, 10.1), bev=.14)
    k.box("stucco_coral", (2.6, 3.2, 9.7), (-8.4, 1.6, 4.85), skip="yz", off=(0, 0))
    k.rail("metal_steel", [(-7.0, 3.1, 10.5), (-10.1, 3.1, 10.5), (-10.1, .1, 10.5)], 2.8, 1.2)
    k.cols.append(coll((-8.6, 1.6, 5.2), (3.6, 3.6, 10.4)))
    # middle floor
    k.push(T(-.4, -.2, 0) @ R("Z", 1.4))
    k.storey("stucco_yellow", 0, 0, 17.4, 13.4, 10.5, 9.4, front=[(-6.0, 0, 3.6, 6.9, .6), (3.4, 2.3, 6.4, 4.6)], left=[(-1, 2.5, 4, 4)], right=[(1, 2.5, 5, 4)], back=[(3, 2.5, 4, 4)], floor="concrete")
    k.on("front")
    k.door(-6.0, 3.6, 6.9, "metal_teal", "plastic_white", step=0)
    k.window(3.4, 2.3, 6.4, 4.6, "window_warm", "plastic_white", shutter=None, flowers=True)
    k.tag = "awning"
    k.stripes(8.0, 3.0, T(3.4, .1, 8.8) @ R("X", -28), ("stucco_teal", "plastic_white"), n=8)
    k.brick_patch(-2.3, 4.6, 2.4, 3.2)
    k.pop()
    k.on("left")
    k.window(-1, 2.5, 4, 4, "glass_window", "plastic_white", flowers=True)
    k.brick_patch(4.4, 4.0, 3.2, 4.4)
    k.pop()
    k.on("right")
    k.window(1, 2.5, 5, 4, "window_warm", "plastic_white", curtain="fabric_red", shutter="metal_teal", open_deg=10)
    k.ac(-4.6, 4.4)
    k.pop()
    k.on("back")
    k.window(3, 2.5, 4, 4, "window_warm", "plastic_white")
    k.pop()
    k.pop()
    # brick top floor pushed out over the street
    z = 20.6
    k.push(T(1.6, 1.4, 0) @ R("Z", -1.6))
    k.tag = "jetty"
    k.box("concrete", (15.6, 13.4, .8), (0, -6.2, z - .3), bev=.16)
    for x in (-5.6, 0, 5.6):
        k.box("wood_dark", (.6, 2.8, .6), (x, -.4, z - 1.5), (38, 0, 0), bev=.07)
    k.storey("brick_red", 0, 0, 14.8, 12.6, z, 8.8, front=[(-3.5, 2.2, 4.2, 4.4, .9), (3.6, 2.2, 4.2, 4.4, .9)], left=[(0, 2.4, 4.6, 4)], right=[(0, 2.4, 4.6, 4)], back=[(0, 2.4, 4.6, 4)], floor="terracotta")
    k.on("front")
    k.window(-3.5, 2.2, 4.2, 4.4, "window_warm", "metal_teal", curtain="fabric_red", depth=.9)
    k.window(3.6, 2.2, 4.2, 4.4, "glass_window", "metal_teal", depth=.9)
    k.tag = "columns"
    for x in (-7.0, 0, 7.0):
        k.box("concrete", (1.1, .5, 8.8), (x, .1, 4.4), skip="yzZ", off=(0, 0))
    k.pop()
    for f in ("left", "right", "back"):
        k.on(f)
        k.window(0, 2.4, 4.6, 4, "window_warm", "metal_teal")
        k.pop()
    zt = z + 9.5
    k.parapet("brick_red", 0, 0, 14.8, 12.6, zt - .05, 2.2, "flr")
    k.tag = "columns"
    for x, y in ((-6.7, -.7), (6.7, -.7), (-6.7, -11.9)):
        k.box("concrete", (1.2, 1.2, 4.0), (x, y, zt + 2.0), skip="z", off=(0, 0))
        for dx, dy, q in ((-.3, -.3, 2.0), (.3, -.25, 1.5), (0, .3, 2.3)):
            k.cyl("roof_corrugated", (x + dx, y + dy, zt + 3.9), (x + dx * 1.5, y + dy * 1.3, zt + 3.9 + q), .09, 4)
    # tin shed and tank
    k.tag = "roof"
    for x, y, h in ((-2.6, -4.2, 6.4), (6.2, -4.2, 6.4), (-2.6, -11.4, 5.4), (6.2, -11.4, 5.4)):
        k.box("wood_dark", (.45, .45, h), (x, y, zt + h / 2), skip="z")
    k.box("stucco_teal", (8.8, .4, 5.4), (1.8, -11.6, zt + 2.7), skip="z", off=(0, 0))
    k.box("wood_dark", (9.6, .4, .45), (1.8, -4.2, zt + 6.3))
    k.corrugated(10.8, 9.6, T(1.8, -3.0, zt + 6.85) @ R("Z", 180) @ R("X", -7.5))
    k.laundry((-6.6, -.8, zt + 4.0), (6.6, -.8, zt + 4.0), [(.3, "fabric_navy", 2.0, 2.2, "shirt"), (.5, "fabric_red", 2.2, 2.5, "sheet"), (.7, "plastic_white", 2.0, 2.2, "shirt")])
    k.tank(-4.6, -8.4, zt, 1.6, 1.4)
    k.dish(5.6, -1.6, zt + 2.1, -30)
    k.pop()
    k.pipe([(8.7, .35, .2), (8.7, .35, 9.4), (8.5, .3, 11), (8.2, .3, 18.8)], .22)
    k.bend(37, .4, .3, .9, 3.3)
    return k, "bldg_d", {}


if __name__ == "__main__":
    dd.reset()
    S = 20 if "--fast" in ARGS else 40
    want = [a for a in ARGS if a in "abcd"] or list("abcd")
    for key in want:
        k, name, ex = {"a": bldg_a, "b": bldg_b, "c": bldg_c, "d": bldg_d}[key]()
        ex = {"opaque": ["glass_window"], "emissive_parts": ["window_warm", "bulb_warm"], "note": "glass_window is opaque here: use the texture, not Enum.Material.Glass", **ex}
        export(k, name, 6000, k.cols, ex, ("district", "building"))
        clear()
        obs = load(name)
        zs = max((o.matrix_world @ V(c)).z for o in obs for c in o.bound_box)
        dd_look.render(obs, name, cam_from=(18, 34, 13), cam_to=(0, -5, zs * .46), lens=30, res=1100, ground="paver_stone", samples=S)
        if "--fast" not in ARGS:
            dd_look.render(obs, name + "_2", cam_from=(-24, 26, zs + 12), cam_to=(0, -6, zs * .5), lens=32, res=1100, ground="paver_stone", samples=S)
            dd_look.render(obs, name + "_eye", cam_from=(3, 10, 5.2), cam_to=(-.5, -2, 9.5), lens=20, res=1100, ground="paver_stone", samples=S)
