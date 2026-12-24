"""Ground pieces and horizon.  tools/rebuild/blender.sh art/rebuild/src/build_district_ground.py -- [ground_plaza ground_terrace skyline_far] [--fast]"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_district_kit import coll, export, clear, load, Kit, T, R, V, TAU  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def disc(k, mat, c, r, z, a0=0, a1=360, r0=0, n=32, th=.05):
    A = [math.radians(a0 + (a1 - a0) * i / n) for i in range(n + 1)]
    for i in range(n):
        a, b = A[i], A[i + 1]
        q = [(c[0] + r * math.cos(a), c[1] + r * math.sin(a), z), (c[0] + r * math.cos(b), c[1] + r * math.sin(b), z)]
        if r0:
            q += [(c[0] + r0 * math.cos(b), c[1] + r0 * math.sin(b), z), (c[0] + r0 * math.cos(a), c[1] + r0 * math.sin(a), z)]
        else:
            q.append((c[0], c[1], z))
        k.quad(mat, q)
        k.quad(mat, [q[1], q[0], q[0][:2] + (z - th,), q[1][:2] + (z - th,)])


def rect(k, mat, x0, y0, x1, y1, z, th=.05):
    k.box(mat, (x1 - x0, y1 - y0, th), ((x0 + x1) / 2, (y0 + y1) / 2, z - th / 2), skip="z", off=((x0 + x1) / 2, (y0 + y1) / 2), grain=None)


def line(k, a, b, w, z, mat="paint_line"):
    a, b = V((*a, 0)), V((*b, 0))
    d = b - a
    k.box(mat, (d.length, w, .04), (*((a + b) / 2).xy, z - .02), (0, 0, math.degrees(math.atan2(d.y, d.x))), skip="z")


def ground_plaza():
    """90 x 90 plaza, origin at its centre. Pavers, big worn court, half moons, painted lines. Walk height 0 to .13."""
    k = Kit(50)
    for x in (-45, 0):
        for y in (-45, 0):
            rect(k, "paver_stone", x, y, x + 45, y + 45, 0, .5)
    P, C, L = .05, .09, .13
    X0, X1, Y0, Y1 = -37, 37, -41, 26
    # court with chamfered corners
    c = 7
    pts = [(X0 + c, Y0), (X1 - c, Y0), (X1, Y0 + c), (X1, Y1 - c), (X1 - c, Y1), (X0 + c, Y1), (X0, Y1 - c), (X0, Y0 + c)]
    k.prism("court_teal", pts, .08, T(0, 0, P - .08))
    e = [(x * .965, (y + 7.5) * .965 - 7.5) for x, y in pts]
    for a, b in zip(e, e[1:] + e[:1]):
        line(k, a, b, .7, L)
    # half moons under the hoops: yellow west, blue east, white rims
    xx = X0 * .965
    disc(k, "court_red", (xx + .3, -7.5), 10.6, C, -90, 90, n=22)
    disc(k, "paint_line", (xx + .3, -7.5), 11.2, L, -90, 90, 10.6, n=22)
    disc(k, "court_blue", (-xx - .3, -7.5), 10.6, C, 90, 270, n=22)
    disc(k, "paint_line", (-xx - .3, -7.5), 11.2, L, 90, 270, 10.6, n=22)
    for s in (-1, 1):
        rect(k, "court_yellow", min(s * 35, s * 29.5), -10.5, max(s * 35, s * 29.5), -4.5, L, .08)
    # wide coloured collar round the ring
    disc(k, "court_yellow", (0, 0), 23.2, C, 0, 360, 18.4, n=56)
    disc(k, "paint_line", (0, 0), 23.8, L, 0, 360, 23.2, n=56)
    # spawn runway: chevrons pointing at the south gate, centre line
    for i, m in enumerate(("court_yellow", "court_yellow", "court_red")):
        y = -36.5 + i * 3.4
        w = 4.2 - i * .5
        for s in (-1, 1):
            q = [(0, y + 2.4, L), (0, y + 1.0, L), (s * w, y - 1.4, L), (s * w, y, L)]
            k.quad(m, q if s < 0 else q[::-1])
    for s in (-1, 1):
        line(k, (s * 5.6, -39.6), (s * 5.6, -24.0), .45, L)
    # hopscotch by the west lane, three point dashes east
    x, y = -21, -34
    for i, m in enumerate(("court_red", "court_yellow", "pair", "court_red", "pair", "court_yellow")):
        if m == "pair":
            for s, q in ((-1, "court_blue"), (1, "court_yellow")):
                rect(k, "paint_line", x + s * 1.25 - 1.2, y - 1.2, x + s * 1.25 + 1.2, y + 1.2, L)
                rect(k, q, x + s * 1.25 - .95, y - .95, x + s * 1.25 + .95, y + .95, L + .03)
        else:
            rect(k, "paint_line", x - 1.2, y - 1.2, x + 1.2, y + 1.2, L)
            rect(k, m, x - .95, y - .95, x + .95, y + .95, L + .03)
        y += 2.5
    for i in range(7):
        a = math.radians(-75 + i * 10)
        rect(k, "paint_line", 27 * math.cos(a) - .5 - 0, 27 * math.sin(a) - .5, 27 * math.cos(a) + .5, 27 * math.sin(a) + .5, L)
    # drains and a manhole
    for x, y in ((41, -20), (-41, 12), (20, 33)):
        k.box("metal_navy", (2.6, 1.6, .14), (x, y, .05), skip="z")
        for i in range(6):
            k.box("metal_steel", (.16, 1.4, .06), (x - 1.05 + i * .42, y, .14), skip="z")
    k.lathe("metal_navy", [(1.6, 0), (1.5, .1)], 16, T(-14, 31, 0), (0, 1))
    k.lathe("metal_steel", [(1.2, .08), (1.1, .15)], 16, T(-14, 31, 0), (0, 1))
    # weeds in the joints near the edges
    for i in range(26):
        s = i % 4
        t = k.rnd.uniform(-42, 42)
        p = [(t, 43.4), (43.6, t), (t, -43.6), (-43.6, t)][s]
        if abs(p[0]) < 9 and p[1] > 20:
            continue
        k.clump((p[0], p[1], 0), k.rnd.uniform(.7, 1.3), 6, 1.0)
    return k, "ground_plaza", 6000, [coll((0, 0, -.95), (90, 90, 2))], {"walk_height": .05}


def ground_terrace():
    """Three hillside steps behind the plaza. Front (+Y) faces the plaza: deck at 6 (10 deep), lane at 12, house level at 21.
    Notch at -10 takes stairs_wide; mural walls (9 high) stand on the lane at y = -15.2 and hide the raw face of the top level."""
    k = Kit(51)
    W, U = 47, 64
    A, B, C, D = 6.0, 12.0, 20.6, -52.0
    G = 6.6                                              # half width of the centre street
    k.quad("paver_stone", [(-W, -10, A), (W, -10, A), (W, 0, A), (-W, 0, A)])
    for s in (-1, 1):
        a, b = (6.3, W) if s > 0 else (-W, -6.3)
        k.quad("brick_painted", [(b, 0, 0), (a, 0, 0), (a, 0, A), (b, 0, A)])
        k.box("stucco_yellow", (b - a, .14, 1.5), ((a + b) / 2, .05, 1.5), skip="xXy", off=(0, 0))
        k.box("stucco_coral", (b - a, .18, .5), ((a + b) / 2, .06, 2.45), skip="xXy", off=(0, 0))
        n = 8
        for i in range(n + 1):
            x = a + (b - a) * i / n
            k.box("concrete", (1.3, .7, 6.0), (x, .2, 3.0), skip="zZy", off=(0, 0))
        for i in range(n):
            x = a + (b - a) * (i + .5) / n
            w = (b - a) / n - .08
            k.box("concrete", (w, 1.5, .6), (x, .15, A + .12), (0, 0, k.rnd.uniform(-.6, .6)), bev=.12, off=(x, 0))
        k.rail("metal_teal", [(s * 7.0, -.2, A + .35), (s * 26, -.2, A + .35), (s * 46.6, -.2, A + .35)], 2.9, 2.3, post=.4, thick=.2)
        for x in (15, 34):
            k.cyl("metal_steel", (s * x, 0, 4.4), (s * x, .9, 4.3), .28, 8)
        for x in (11, 21.5, 24, 39):
            k.vine((s * x + k.rnd.uniform(-1, 1), .5, 6.3), k.rnd.uniform(2.6, 4.6), 8, .8)
        k.quad("concrete", [(s * W, 0, 0), (s * W, -10, 0), (s * W, -10, A), (s * W, 0, A)][::s])
        # second wall, deck to lane: brick with concrete ribs and a cap
        k.quad("brick_red", [(s * U, -10, 0), (s * 6.3, -10, 0), (s * 6.3, -10, B), (s * U, -10, B)][::s])
        a, b = (6.3, U) if s > 0 else (-U, -6.3)
        for i in range(9):
            x = a + (b - a) * i / 8
            k.box("concrete", (1.5, .7, 6.4), (x, -9.8, 9.0), skip="zZy", off=(0, 0))
        for i in range(8):
            k.box("concrete", ((b - a) / 8 - .08, 1.4, .55), (a + (b - a) * (i + .5) / 8, -9.9, B + .1), (0, 0, k.rnd.uniform(-.5, .5)), bev=.12, off=(i * 3, 0))
        for x in (18, 29, 44):
            k.vine((s * x, -9.2, B + .3), k.rnd.uniform(3, 4.6), 8, .9)
        k.quad("brick_painted", [(s * 6.3, -10, A), (s * 6.3, -18, A), (s * 6.3, -18, B), (s * 6.3, -10, B)][::-s])
        k.quad("paver_stone", [(s * 6.3, -15.4, B), (s * U, -15.4, B), (s * U, -10, B), (s * 6.3, -10, B)][::s])
        # top level
        k.quad("concrete", [(s * U, -15.4, B), (s * G, -15.4, B), (s * G, -15.4, C), (s * U, -15.4, C)][::s])
        k.quad("brick_red", [(s * G, -15.4, B), (s * G, D, B), (s * G, D, C), (s * G, -15.4, C)][::-s])
        for i in range(4):
            k.box("concrete", (.6, 1.3, C - B), (s * (G - .1), -17 - i * 10, (B + C) / 2), skip="zZ", off=(0, 0))
        k.box("concrete", (1.3, -D - 15.4, .6), (s * (G + .1), (D - 15.4) / 2, C + .12), bev=.12, skip="z", off=(0, 0))
        k.quad("asphalt", [(s * G, D, C), (s * U, D, C), (s * U, -15.4, C), (s * G, -15.4, C)][::s])
        k.quad("concrete", [(s * U, -10, 0), (s * U, D, 0), (s * U, D, B), (s * U, -10, B)][::s])
        k.quad("concrete", [(s * U, -15.4, B), (s * U, D, B), (s * U, D, C), (s * U, -15.4, C)][::s])
        for y in (-22, -34):
            k.vine((s * (G - .4), y, C + .2), 5, 9, 1.0)
    k.quad("paver_stone", [(-G, D, B), (G, D, B), (G, -18, B), (-G, -18, B)])
    k.quad("brick_painted", [(6.3, -18, A), (-6.3, -18, A), (-6.3, -18, B), (6.3, -18, B)])
    k.quad("concrete", [(-U, D, 0), (U, D, 0), (U, D, B), (-U, D, B)])
    for s in (-1, 1):
        k.quad("concrete", [(s * G, D, B), (s * U, D, B), (s * U, D, C), (s * G, D, C)][::-s])
    cs = [coll((0, -5, 2.95), (2 * W, 10, 6)), coll((0, -35, 5.95), (2 * U, 34, 12))]
    cs += [coll((s * (6.3 + U) / 2, -14, 5.95), (U - 6.3, 8, 12)) for s in (-1, 1)]
    cs += [coll((s * (G + U) / 2, (D - 15.4) / 2, C / 2), (U - G, -D - 15.4, C)) for s in (-1, 1)]
    cs += [coll((s * 26.8, -.1, 7.8), (39.6, .5, 3.2)) for s in (-1, 1)]
    return k, "ground_terrace", 6000, cs, {"deck": 6, "lane": 12, "top": 20.6, "stairs": [{"pos": dd.b2r((0, 8, 0)), "yaw": 0}, {"pos": dd.b2r((0, -10, 6)), "yaw": 0}]}


def skyline_far():
    """Hillside of little houses with a few towers, bent round the plaza. 300 wide, front faces +Y. No collision."""
    k = Kit(52)
    r = k.rnd
    R0, H = 165, 66
    HILL = lambda a, t: (t ** 1.25) * H * (.62 + .30 * math.sin(a * 3.1 + .9) + .20 * math.sin(a * 7.3 + 2)) + 1
    P = lambda a, rr, z: V((-rr * math.sin(a), R0 - rr * math.cos(a), z))
    A = math.radians(43.5)
    rows = 8
    walls = ["stucco_yellow", "stucco_coral", "stucco_teal", "stucco_violet", "stucco_cream", "brick_red", "stucco_coral", "stucco_cream", "stucco_yellow"]
    # hill body
    n = 22
    prev = None
    for j in range(rows + 1):
        t = j / rows
        ring = [P(-A * 1.0 + 2 * A * i / n, R0 + 50 * t, HILL(-A + 2 * A * i / n, t) - 1.5) for i in range(n + 1)]
        if prev:
            for i in range(n):
                k.quad("soil" if j % 3 == 0 else "leaf_broad", [prev[i + 1], prev[i], ring[i], ring[i + 1]], [(.2, .2), (.3, .2), (.3, .3), (.2, .3)] if j % 3 else None)
        prev = ring
    k.log["hill"] = k.tris()
    for j in range(rows):
        t = (j + .3) / rows
        rr = R0 + 50 * t
        a = -A * .97 + r.uniform(0, .03)
        while a < A * .97:
            w = r.uniform(7.5, 13)
            da = w / rr
            am = a + da / 2
            if r.random() < .06:                                    # a gap with trees
                for q in range(2):
                    k.ball("leaf_broad", P(am + q * .02, rr, HILL(am, t) + 3.4), r.uniform(3, 4.4), 6, 3)
                a += da * .8
                continue
            h = r.choice((6.5, 8, 11, 12, 15.5)) * r.uniform(.9, 1.1)
            d = 8
            base = HILL(am, t) - 2.5
            k.push(Matrix_at(P(am, rr, base), am))
            m = r.choice(walls)
            k.box(m, (w, d, h + 2.5), (0, -d / 2, (h + 2.5) / 2), (0, 0, r.uniform(-7, 7)), skip="zyZ", off=(r.uniform(0, 12), r.uniform(0, 12)))
            top = h + 2.5
            u = r.random()
            if u < .38:
                k.quad("roof_corrugated" if u < .2 else "roof_tile", [(-w / 2 - .6, .9, top - .2), (w / 2 + .6, .9, top - .2), (w / 2 + .6, -d, top + 2.6), (-w / 2 - .6, -d, top + 2.6)][::-1])
            else:
                k.quad("concrete", [(-w / 2 - .4, .5, top), (w / 2 + .4, .5, top), (w / 2 + .4, -d, top), (-w / 2 - .4, -d, top)][::-1])
                k.quad("concrete", [(w / 2 + .4, .5, top - .9), (-w / 2 - .4, .5, top - .9), (-w / 2 - .4, .5, top), (w / 2 + .4, .5, top)])
                if u > .78:
                    k.box(r.choice(walls), (w * .45, 4, 4), (w * .2, -4, top + 2), skip="zy")
                elif u > .66:
                    k.lathe("metal_blue", [(1.3, 0), (1.4, 2.4), (0, 2.9)], 6, T(-w * .22, -3, top), (0, 0))
            for f in range(max(1, int(h // 5.5))):
                for s in (-1, 1):
                    ww, zz = w * .13, 4.3 + f * 5.2
                    x = s * w * .24 + r.uniform(-.4, .4)
                    k.quad("window_warm" if r.random() < .42 else "metal_navy", [(x + ww, .62, zz), (x - ww, .62, zz), (x - ww, .62, zz + 2.5), (x + ww, .62, zz + 2.5)])
            k.pop()
            a += da * r.uniform(.96, 1.05)
    # towers, far behind
    for a, w, h, m in ((-.60, 17, 98, "stucco_cream"), (-.44, 13, 120, "concrete"), (-.30, 16, 92, "stucco_coral"), (-.10, 13, 112, "concrete"), (.05, 15, 126, "stucco_cream"), (.22, 18, 96, "concrete"), (.33, 13, 132, "stucco_cream"), (.56, 16, 108, "concrete")):
        k.push(Matrix_at(P(a, R0 + 52, 0), a))
        k.box(m, (w, 9, h), (0, -4.5, h / 2), skip="zy", off=(0, 0))
        k.box(m, (w * .5, 5, 7), (w * .1, -4.5, h + 3.5), skip="zy", off=(0, 0))
        for c in (-.3, 0, .3):
            k.quad("glass_window", [(w * (c + .11), .15, h * .3), (w * (c - .11), .15, h * .3), (w * (c - .11), .15, h * .95), (w * (c + .11), .15, h * .95)])
        for i in range(5):
            z = h * (.42 + i * .11)
            k.quad(m, [(w / 2, .25, z), (-w / 2, .25, z), (-w / 2, .25, z + 2), (w / 2, .25, z + 2)])
        k.pop()
    return k, "skyline_far", 6000, [], {"cast_shadow": False, "note": "arc centre is 165 studs in front of the origin (asset +Y); no collision; relies on Atmosphere for haze"}


def Matrix_at(p, a):
    return T(*p) @ R("Z", -math.degrees(a))


if __name__ == "__main__":
    dd.reset()
    S = 16 if "--fast" in ARGS else 40
    cams = {"ground_plaza": dict(cam_from=(30, -70, 62), cam_to=(0, -4, 0), ground="asphalt"), "ground_terrace": dict(cam_from=(-34, 44, 26), cam_to=(0, -8, 6), lens=30, ground="asphalt"),
            "skyline_far": dict(cam_from=(0, 135, 7), cam_to=(0, 0, 34), lens=20, ground="asphalt")}
    for fn in (ground_plaza, ground_terrace, skyline_far):
        if [a for a in ARGS if a[0] != "-"] and fn.__name__ not in ARGS:
            continue
        k, nm, budget, cols, extra = fn()
        export(k, nm, budget, cols, extra, ("district", "ground" if "ground" in nm else "backdrop"))
        clear()
        dd_look.render(load(nm), nm, res=(1400, 900), samples=S, **cams[nm])
