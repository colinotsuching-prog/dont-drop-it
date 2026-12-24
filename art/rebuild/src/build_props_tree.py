"""xmas_tree, xmas_gifts.  tools/rebuild/blender.sh art/rebuild/src/build_props_tree.py -- [asset ...]"""
import sys, pathlib, math
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from build_props_common import *

Z0, Z1, RB = 3.05, 11.9, 3.75       # lowest branch height, crown tip, reach of the lowest tier
CLEAN = (.65, .45)                   # chip-free spot of the enamel textures: gives a clean glossy colour


SNOW = False  # clumps on the boughs read as paper scraps; the triangles go to rounder bulbs and ornaments

def reach(z):
    t = min(max((z - Z0) / (Z1 - Z0), 0), 1)
    return RB * (1 - t) ** .88 + .16


def branch_path(a, z, L, droop, n=4):
    d = V((math.cos(a), math.sin(a), 0))
    return smoothpath([d * .10 + Z * (z + .16 * L), d * L * .38 + Z * (z + .13 * L), d * L * .74 + Z * (z - droop * .55 * L),
                       d * L + Z * (z - droop * .62 * L)], n), d


def xmas_tree():
    k = Kit(21)
    r = k.rng
    # ---- crate stand: planks, corner posts, steel straps
    w, h = 2.7, 1.5
    for q in range(4):
        k.push(R("Z", 90 * q))
        for i, z in enumerate((.43, 1.02)):
            k.box((w - .1, .14, .54), (0, w / 2 - .08, z), "wood_crate", .04, dens=1.3, jitter=.01, tag="crate")
        k.box((.30, .30, h + .04), (w / 2 - .06, w / 2 - .06, h / 2 + .02), "wood_dark", .05, tag="crate")
        k.box((w - .3, .10, .17), (0, w / 2 + .03, .72), "metal_navy", .03, tag="crate")
        k.pop()
    k.lathe([(w * .66, h - .22), (1.0, h - .06), (.4, h + .12), (.2, h + .2)], "snow", 12, R("Z", 45), smooth=80,
            wob=lambda a, i, rr, z: (rr * (.94 + .08 * abs(math.sin(2 * a))), z + .04 * math.sin(3 * a)), tag="crate")
    k.cyl((0, 0, .3), (0, 0, 10), .34, "bark", r1=.07, seg=8, bevel=0, caps=(0, 0), tag="trunk")
    # ---- opaque inner volume: ragged drooping skirts, drawn with the solid centre strip of the needle texture
    zs = [3.2, 4.2, 5.2, 6.2, 7.2, 8.1, 9.0, 9.95]
    for i, z in enumerate(zs):
        R0 = reach(z) * .70
        seg = 14 if i < 4 else 10
        dz = 1.55 if i < 7 else 1.2
        prof = [(.12, z - .05), (R0, z - .36), (R0 * .62, z + .34), (.10, z + dz)]
        vs, fs, us = [], [], []
        for j, (rr, zz) in enumerate(prof):
            for s in range(seg):
                a = math.tau * (s + (i % 2) * .5) / seg
                q = rr * (1 + (.14 if s % 2 else -.10) * (j == 1)) * r.uniform(.95, 1.05)
                vs.append((q * math.cos(a), q * math.sin(a), zz - (.14 if (j == 1 and s % 2) else 0)))
        for j in range(3):
            for s in range(seg):
                n = (s + 1) % seg
                fs.append([j * seg + s, j * seg + n, (j + 1) * seg + n, (j + 1) * seg + s])
                v0, v1 = ((.1, .2), (.75, .45), (.45, .18))[j]
                us.append([(.455, v0), (.535, v0), (.535, v1), (.455, v1)])
        k.add(vs, fs, "needles", uvs=us, smooth=60, tag="core")
    # ---- boughs: two staggered layers per tier, tips lift a little like a fir
    tips = []
    tier = []
    n = 10
    for i in range(n):
        z = Z0 + .25 + (Z1 - Z0 - 1.25) * (i / (n - 1)) ** .95
        tier.append((z, [13, 12, 11, 11, 10, 9, 8, 7, 6, 5][i]))
    for i, (z, cnt) in enumerate(tier):
        L = reach(z)
        for lay in (0, 1):
            m = cnt if lay == 0 else max(4, cnt - 4)
            for j in range(m):
                a = math.tau * (j + .5 * (i % 2) + .25 * lay) / m + r.uniform(-.09, .09)
                ln = L * (r.uniform(.94, 1.07) if lay == 0 else r.uniform(.70, .80))
                dr = (.50 if lay == 0 else .30) + r.uniform(-.07, .07)
                p, d = branch_path(a, z + (.0 if lay == 0 else .36), ln, dr)
                half = max(.62, ln * (.46 if i < 7 else .55))
                side = d.cross(Z)
                k.blade(p, [half] * 4, "needles", side=side, cup=-.26, thick=.012, across=2, twist=r.uniform(-10, 10), uvbox=(.12, .03, .90, .95),
                        under=(lay == 0 and i < 7), tag="bough")
                if lay == 0:
                    tips.append((i, a, p, d, ln))
                # wind-packed snow lying on the bough
                if SNOW and (j + i * 2 + lay * 2) % 5 == 0:
                    f = smoothpath(p, 17)
                    st = r.randrange(8, 13)
                    ln2 = min(ln * r.uniform(.26, .36), .92)
                    c = f[st] + side * half * r.uniform(-.25, .25)
                    ux = side.normalized()
                    uy = (f[st] - f[st - 1]).normalized()
                    uz = ux.cross(uy).normalized()
                    if uz.z < 0:
                        uz = -uz
                    pm = Matrix((ux * ln2 * r.uniform(.50, .68), uy * ln2, uz * r.uniform(.20, .28))).transposed().to_4x4()
                    pm.translation = c - uz * .03
                    ph = r.random() * 6
                    k.lathe([(1.0, -.25), (.70, .70), (0, 1.0)], "snow", 10, pm, smooth=85,
                            wob=lambda a, q, rr, z: (rr * (1.0 + .10 * math.sin(2 * a + ph) + .07 * math.sin(3 * a + ph * 2)), z), tag="snow")
    # crown spike
    for j in range(5):
        a = math.tau * j / 5
        d = V((math.cos(a), math.sin(a), 0))
        p = [d * .02 + Z * (Z1 - 1.0), d * .22 + Z * (Z1 - .45), d * .16 + Z * (Z1 + .12)]
        k.blade(p, [.34, .30, .22], "needles", side=d.cross(Z), cup=-.2, thick=.0, across=2, under=False, uvbox=(.2, .1, .8, .95), tag="bough")
    # ---- string lights: one continuous spiral with sag between the boughs
    turns, N = 7.5, 100
    wire, bulbs = [], []
    for i in range(N):
        t = i / (N - 1)
        z = Z0 - .15 + (Z1 - Z0 - .55) * t ** .92
        a = math.tau * turns * t ** .86
        rr = reach(z + .25) * (.91 + .03 * math.sin(a * 5.3)) + .06
        zz = z - .17 * abs(math.sin(a * 3.5)) + .06 * math.sin(a * 1.7)
        wire.append(V((rr * math.cos(a), rr * math.sin(a), zz)))
    k.tube(wire, .034, "needles", 3, uvat=(.5, .3), tag="wire")
    cum = [0]
    for a, b in zip(wire, wire[1:]):
        cum.append(cum[-1] + (b - a).length)
    nb = 56
    for b in range(nb):
        s = cum[-1] * (b + .5) / nb
        i = max(i for i in range(N) if cum[i] <= s)
        p = wire[i].lerp(wire[min(i + 1, N - 1)], (s - cum[i]) / max(cum[min(i + 1, N - 1)] - cum[i], 1e-6))
        o = V((p.x, p.y, 0)).normalized()
        m = align(p, (o * .5 + Z * (.8 if b % 3 else -.6)))
        k.lathe([(.05, .0), (.115, .11), (.09, .23), (0, .31)], "bulb_warm", 5, m, smooth=80, tag="bulb")
        bulbs.append(p + o * .1)
    # ---- balloon ornaments
    mats = ("metal_red", "metal_yellow", "metal_blue", "metal_red", "metal_teal", "metal_yellow")
    prof = [(.25, -2.40), (.085, -2.12)] + [q for q in balloon_profile(n_top=3, n_bot=5)][1:]
    cnt = 0
    for i, a, p, d, ln in tips:
        idx = [t for t in tips if t[0] == i].index((i, a, p, d, ln))
        if i > 6 or idx % (4 if i < 4 else 3) != (i * 2) % (4 if i < 4 else 3):
            continue
        s = (.27 - .013 * i)
        e = p[2].lerp(p[3], .75) + d * .10
        c = e - Z * (2.05 * s * .8)
        # hang knot-up from a short wire so it reads as an ornament, turned so the neck points at the bough
        k.lathe(prof, mats[cnt % 6], 10, T(*c) @ R("X", 180) @ R("Z", 40 * cnt) @ S(s), smooth=80, uvat=CLEAN, tag="ornament")
        cnt += 1
    # ---- star: brass frame with a glowing faceted heart
    def star(ro, ri):
        return [((ro if j % 2 == 0 else ri) * math.sin(math.pi * j / 5), (ro if j % 2 == 0 else ri) * math.cos(math.pi * j / 5)) for j in range(10)]
    sm = T(0, 0, Z1 + .78) @ R("X", 90) @ R("Z", 4)
    k.plate(star(.98, .46), .22, "metal_brass", sm, bevel=.07, tag="star")
    for s in (1, -1):
        o = star(.74, .33)
        vs = [(x, y, s * .115) for x, y in o] + [(0, 0, s * .32)]
        k.add(vs, [([j, (j + 1) % 10, 10] if s < 0 else [(j + 1) % 10, j, 10]) for j in range(10)], "bulb_warm", sm, smooth=5, tag="star")
    k.cyl((0, 0, Z1 - .1), (0, 0, Z1 + .2), .09, "metal_brass", seg=6, tag="star")
    lights = [dd.b2r(p) for p in bulbs[::11]]
    export(k, "xmas_tree", 10000, colliders=[dd.collider_box((0, 0, .77), (2.8, 2.8, 1.54), surface="wood"), dd.collider_cylinder((0, 0, 1.5), (0, 0, 4.6), 2.2, surface="leaf"),
                                             dd.collider_cylinder((0, 0, 4.6), (0, 0, 8), 1.4, surface="leaf")],
           extra={"height": Z1 + 1.76, "emissive_parts": ["bulb_warm"], "cutout_parts": ["needles"],
                  "lights": [{"name": "star", "pos": dd.b2r((0, 0, Z1 + .78)), "color": "#FFD27A", "range": 9, "brightness": 1.6}] +
                            [{"name": f"string{i}", "pos": p, "color": "#FFB964", "range": 7, "brightness": .7} for i, p in enumerate(lights)],
                  "bulbs": [dd.b2r(p) for p in bulbs], "gifts_asset": "xmas_gifts (same origin)"}, tags=["seasonal"])
    look("xmas_tree", [(25, 4), (-70, 16), (170, 34)], res=(1000, 1200), lights=[(tuple(p + V((p.x, p.y, 0)).normalized() * .3), '#FFB05A', 14, .1) for p in bulbs[::6]])


def bow(k, p, mat, s=1.0, turn=0):
    """Real ribbon bow: two standing loops, two notched tails, a wrapped knot."""
    k.push(T(*p) @ R("Z", turn) @ S(s))
    for sd in (0, 180):
        k.push(R("Z", sd))
        loop = smoothpath([(0, 0, .06), (.30, 0, .34), (.62, 0, .42), (.74, 0, .24), (.55, 0, .07), (.25, 0, .04), (0, 0, .05)], 11)
        k.blade(loop, [.08, .13, .17, .19, .19, .19, .19, .19, .17, .12, .07], mat, side=(0, 1, 0), cup=0, thick=.025, across=1, rim=True, uvbox=(0, 0, .1, .3))
        k.pop()
        k.push(R("Z", sd + 58))
        k.blade(smoothpath([(0, 0, .06), (.28, 0, .13), (.55, 0, .035), (.80, 0, .05)], 5), [.07, .13, .15, .16, .17], mat, side=(0, 1, 0), cup=0, thick=.025, across=1, rim=True, uvbox=(0, 0, .1, .2))
        k.pop()
    k.box((.22, .30, .20), (0, 0, .11), mat, .07)
    k.pop()


def gift(k, x, y, z, rot, size, paper, ribbon, bs=1.0):
    w, d, h = size
    k.push(T(x, y, z) @ R("Z", rot))
    lid = min(.3, h * .25)
    k.box((w, d, h - lid), (0, 0, (h - lid) / 2), paper, .05, dens=2 if 'fabric' in paper else 1, uvo=(.70, .32) if 'yellow' in paper else (.68, .62) if 'teal' in paper else (.4, .72))
    k.box((w + .10, d + .10, lid), (0, 0, h - lid / 2), paper, .05, dens=2 if 'fabric' in paper else 1, uvo=(.72, .30) if 'yellow' in paper else (.66, .62) if 'teal' in paper else (.42, .72))
    rw = min(w, d) * .17
    for a, b in ((w, d), (d, w)):
        k.push(R("Z", 0 if a == w else 90))
        k.box((rw, b + .05, h - lid), (0, 0, (h - lid) / 2), ribbon, .02)
        k.box((rw, b + .16, lid + .05), (0, 0, h - lid / 2 + .01), ribbon, .02)
        k.pop()
    bow(k, (0, 0, h + .02), ribbon, bs * min(w, d) / 1.3, 20)
    k.pop()


def xmas_gifts():
    k = Kit(22)
    gift(k, 1.9, 2.1, 0, 14, (1.7, 1.5, 1.35), "fabric_red", "metal_brass")
    gift(k, -.35, 2.75, 0, -9, (1.35, 1.2, .85), "stucco_teal", "plastic_white")
    gift(k, -2.35, 1.75, 0, 31, (1.5, 1.5, 1.9), "stucco_violet", "metal_brass")
    gift(k, -.30, 2.72, .87, 24, (.9, .85, .6), "stucco_yellow", "fabric_red", 1.0)
    export(k, "xmas_gifts", 3000, colliders=[dd.collider_box((1.9, 2.1, .68), (1.8, 1.6, 1.36), surface="cloth"), dd.collider_box((-.35, 2.75, .7), (1.4, 1.3, 1.45), surface="cloth"),
                                           dd.collider_box((-2.35, 1.75, .95), (1.8, 1.8, 1.9), surface="cloth")],
           extra={"origin": "same as xmas_tree", "side": "+Y (front)"}, tags=["seasonal"])
    look("xmas_gifts", [(20, 20), (-50, 30), (165, 25)])


ALL = dict(xmas_tree=xmas_tree, xmas_gifts=xmas_gifts)
for a in ((sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else 0) or ALL):
    dd.reset()
    ALL[a]()
