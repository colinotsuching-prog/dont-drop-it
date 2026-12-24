"""Living Room additions to the material library. Run through gen.py (python3 gen.py lvg_rug ...). Original drawings, no words."""
import math

import numpy as np

import gen as g
from gen import F, N, U, W, XX, YY, balloon, blur, disc, fbm, grad, mix, noise, per_id, rgb, rng, save, smooth_band, ss, star, stucco, tone, wood
from gen_cls import cloud, hill_town, paint, shrink

R = {}


def weave(name):
    """Fat upholstery twill: plump diagonal yarns, soft slubs, sun fade."""
    b, n = g.base_hex(name), 36
    wx, wy = .22 * fbm(name + "x", 9, oct=2), .22 * fbm(name + "y", 9, oct=2)
    x, y = U * n + wx, W * n + wy
    d = np.mod(np.floor(x) + np.floor(y), 4)
    over = d < 2
    along = np.where(over, np.mod(x, 1) + np.where(np.mod(np.floor(x) + np.floor(y), 4) == 1, 1, 0), np.mod(y, 1) + np.where(d == 3, 1, 0)) / 2
    across = np.where(over, np.mod(y, 1), np.mod(x, 1))
    a = np.maximum(np.sin(across * math.pi), 0) ** .7 * (.45 + .55 * np.maximum(np.sin(np.clip(along, 0, 1) * math.pi), 0) ** .5)
    big, slub = fbm(name + "b", 3, oct=3), np.where(over, noise(name + "s", 5, 36), noise(name + "t", 36, 5))
    fib = np.where(over, fbm(name + "f", 30, 200, 2), fbm(name + "g", 200, 30, 2))
    t = .34 * (a - .66) + .08 * slub + .09 * big + .08 * fib
    save(name, tone(b, t), blur(4.0 * a + .5 * fib + 3 * big, .7), .90, k=.55)


def plaster(name):
    """Deep limewash: cloudy trowel arcs, a few hairlines, no chips (they repeat too clearly on big walls)."""
    b = g.base_hex(name)
    wx, wy = 70 * fbm(name + "wx", 3, oct=2), 70 * fbm(name + "wy", 3, oct=2)
    tr = g.warp(fbm(name + "t", 7, 16, 4), wx, wy)
    big, cl = fbm(name + "b", 2, 3, 3), ss(-.1, .8, fbm(name + "c", 4, oct=4))
    ck = g.cracks(name, 3, (120, 300), 1.6)
    t = .15 * tr + .22 * big + .20 * (cl - .4) - .3 * ck
    save(name, tone(b, t), blur(2.4 * tr + 1.5 * big - 2 * ck, 1), .78 - .10 * cl, k=.34)


def knit(name):
    """Hand knitted: 12 columns of fat V stitches with a cable every fourth."""
    b, n = g.base_hex(name), 12
    x = U * n + .05 * fbm(name + "x", 6)
    fx, c = np.mod(x, 1), np.mod(np.floor(x), n).astype(int)
    s = np.abs(fx - .5) * 2                                    # 0 middle of the V, 1 edge
    y = W * 16 + s * .75
    fy = np.mod(y, 1)
    leg = np.maximum(np.sin(np.clip(s, 0, 1) * math.pi), 0) ** .55
    st = np.maximum(np.sin(fy * math.pi), 0) ** .5
    h = leg * (.45 + .55 * st)
    ids = (c * 16 + np.mod(np.floor(y), 16)).astype(int)
    fib = fbm(name + "f", 110, 60, 2)
    rib = np.where(np.mod(c, 4) == 0, .12, 0)
    t = .62 * (h - .62) + .10 * per_id(name, ids) + .10 * fbm(name + "b", 3, oct=2) + .12 * fib + rib * .6
    save(name, tone(b, t), blur(8 * h + 1.0 * fib + 10 * rib, 1.0), .93, k=.6)


def tile(name):
    """Glazed hand-cut tiles, 6 a tile, uneven glaze and tilt."""
    b, n = g.base_hex(name), 6
    x, y = U * n, W * n
    ids = (np.floor(x) * n + np.floor(y)).astype(int)
    e = np.minimum(np.minimum(np.mod(x, 1), 1 - np.mod(x, 1)), np.minimum(np.mod(y, 1), 1 - np.mod(y, 1))) * N / n + 3 * fbm(name + "e", 18, oct=2)
    face = ss(5, 11, e)
    pool = ss(34, 8, e) * face
    v = per_id(name, ids)
    t = .34 * v + .16 * fbm(name + "b", 14, oct=3) - .22 * pool + .20 * ss(8, 13, e) * ss(24, 14, e)
    col = mix(tone(rgb("E8DCC2"), .3 * fbm(name + "gr", 30) - .25), tone(b, t), face)
    tilt = per_id(name + "tx", ids) * (np.mod(x, 1) - .5) + per_id(name + "ty", ids) * (np.mod(y, 1) - .5)
    save(name, col, blur(7 * face + 9 * tilt * face + 1.6 * fbm(name + "w", 16, oct=2), 1.2), .17 + .65 * (1 - face) + .10 * ss(0, 1, fbm(name + "r", 8)), k=.4)


def terrazzo(name):
    b = g.base_hex(name)
    col, h = tone(b, .10 * fbm(name + "b", 4, oct=3) + .05 * fbm(name + "f", 90, oct=2)), np.zeros((N, N), F)
    pal = ["12706F", "C98F3A", "D9A441", "F8F1E2", "8E5A3C", "2C4A63"]
    for k, (nx, lim, keep) in enumerate(((12, .28, .42), (26, .25, .38))):
        e, f1, i = g.cells(name + str(k), nx, nx, .95, .5 * fbm(name + "w", 20), .5 * fbm(name + "v", 20))
        m = ss(.10, .16, e) * ss(lim + .12, lim + .08, f1) * (per_id(name + "k" + str(k), i, 0, 1) < keep)
        q = (per_id(name + "c" + str(k), i, 0, 5.99)).astype(int)
        c = np.stack([rgb(p) for p in pal])[q]
        col = mix(col, tone(c, .12 * fbm(name + "s", 40, oct=2)), m * .92)
        h -= .25 * m
    save(name, col, blur(h, 1), .26 + .06 * fbm(name + "r", 7, oct=2), k=.4)


def brick(name):
    """Old brick under thin limewash: pale grey-brown, soft edges, so a red balloon stays the reddest thing in the room."""
    b = g.base_hex(name)
    d, i, nick = g.brickwork(name, gap=6)
    st, bev = ss(-1, 3, d), ss(0, 12, d)
    mid = fbm(name + "m", 9, 14, 3)
    hue = per_id(name + "h", i, 0, 1)
    base = mix(mix(np.broadcast_to(b, (N, N, 3)), rgb("C9B394"), ss(.55, .75, hue)), rgb("8C7665"), ss(.26, .12, hue))
    wash = ss(-.15, .55, fbm(name + "w", 3, 4, 4)) * (.45 + .55 * ss(-.4, .3, mid))
    t = .13 * per_id(name, i) + .16 * mid + .26 * ss(0, 5, d) * ss(15, 6, d) + .08 * fbm(name + "b", 3)
    col = mix(tone(rgb("CDBFA6"), .3 * fbm(name + "mo", 50, oct=2) - .20), tone(base, t), st)
    col = mix(col, tone(rgb("E6DAC2"), .14 * mid - .22 * (1 - st)), .62 * wash)
    save(name, col, blur(9 * bev * st + 1.8 * mid + 1.5 * per_id(name + "z", i) * st, .9), .84, k=.6)


def rug(name):
    """Whole rug in 0..1, drawn for 4:3. Calm deep teal middle, all the pattern in the border."""
    w, h = 1024, 768

    def draw(c, w, h):
        r = lambda m: [(m, m), (w - m, m), (w - m, h - m), (m, h - m)]
        c.shape([r(0)], rgb("F1DFB9"), 0)
        c.shape([r(13)], rgb("D79E3C"), 0)
        for m, hx in ((92, "F1DFB9"), (102, "E0A840"), (114, "0E5358")):
            c.shape([r(m)], rgb(hx), 0)
        def dia(x, y, a, b, hx):
            c.shape([[(x, y - b), (x + a, y), (x, y + b), (x - a, y)]], rgb(hx), 0)
        nx, ny = 14, 10
        for i in range(nx):
            x = 53 + (w - 106) * i / (nx - 1)
            for y in (53, h - 53):
                dia(x, y, 30, 32, "F1DFB9" if i % 2 else "0E5358")
                dia(x, y, 14, 15, "2F8C88" if i % 2 else "E0A840")
        for j in range(1, ny - 1):
            y = 53 + (h - 106) * j / (ny - 1)
            for x in (53, w - 53):
                dia(x, y, 30, 32, "F1DFB9" if j % 2 else "0E5358")
                dia(x, y, 14, 15, "2F8C88" if j % 2 else "E0A840")
        # stepped corner fans and a quiet middle ring, two teals apart
        for sx in (0, 1):
            for sy in (0, 1):
                x, y = (w - 114 if sx else 114), (h - 114 if sy else 114)
                for k, hx in ((150, "E0A840"), (134, "0E5358"), (112, "2F8C88"), (74, "0E5358"), (48, "F1DFB9")):
                    qx, qy = (-1 if sx else 1), (-1 if sy else 1)
                    st = [(0, 0)] + [(k * (1 - i / 5), k * ((i + (1 if q else 0)) / 5)) for i in range(5) for q in (0, 1)] + [(0, k)]
                    c.shape([[(x + a * qx, y + b * qy) for a, b in st]], rgb(hx), 0)
        for k, hx in ((250, "17686B"), (226, "0E5358"), (150, "17686B"), (122, "0E5358")):
            c.shape([[(w / 2, h / 2 - k * .92), (w / 2 + k * 1.25, h / 2), (w / 2, h / 2 + k * .92), (w / 2 - k * 1.25, h / 2)]], rgb(hx), 0)
    a = paint(w, h, draw, "0E5358")
    a = shrink(a, N, N)
    j = 1.6 * fbm(name + "j", 60, oct=2)
    from scipy.ndimage import map_coordinates
    a = np.stack([map_coordinates(a[..., k], [np.clip(YY + j, 0, N - 1), np.clip(XX + j, 0, N - 1)], order=1) for k in range(3)], -1).astype(F)
    knots = np.sin(U * 256 * math.pi) * np.sin(W * 192 * math.pi)
    ab = fbm(name + "ab", 2, 40, 2)                           # abrash: soft dye bands
    wear = ss(.1, .8, fbm(name + "wear", 3, oct=3))
    save(name, tone(a, .07 * knots + .10 * ab + .12 * wear + .10 * fbm(name + "f", 120, oct=2) - .03), blur(1.6 * knots + 1.4 * fbm(name + "n", 100), .6), .95, k=.5, match=0)


def art(name):
    """Top half: one 2:1 landscape. Bottom half: three 2:3 portraits. No words."""
    img = np.zeros((N, N, 3), F)

    def land(c, w, h):
        c.shape([[(0, 0), (w, 0), (w, h), (0, h)]], grad("1C5E73", "F7D48C"), 0)
        c.shape([disc(w * .74, h * .60, h * .19)], rgb("FFE39A"), 0)
        for x, y, s in ((.04, .30, .9), (.60, .20, 1.0), (.86, .36, .7)):
            cloud(c, w * x, h * y, s, "FFD9B0", 0)
        c.shape([[(0, h), (0, h * .74)] + [(w * t, h * (.72 - .09 * math.sin(t * 7))) for t in np.linspace(0, 1, 30)] + [(w, h)]], rgb("2F8C88"), 0)
        hill_town(c, w * .62, h * .97, "lvgtown", .8)
        for x, y, r, hx, a in ((.44, .30, .13, "F0B23A", -.10), (.60, .46, .075, "12B5A6", .1), (.30, .20, .06, "FFF1D6", .05), (.88, .20, .055, "FFF1D6", 0), (.17, .40, .05, "E0A840", .1)):
            balloon(c, w * x, h * y, h * r, a, hx, 7, string=(w * (x - .02), h * (y + r * 3.4)))
        c.shape([[(0, h), (0, h * .93), (w, h * .89), (w, h)]], rgb("0F4C50"), 0)
    img[:512] = shrink(paint(2048, 1024, land, "1C5E73"), 1024, 512)

    def moon(c, w, h):
        c.shape([[(0, 0), (w, 0), (w, h), (0, h)]], grad("0B3A48", "15747A"), 0)
        c.shape([disc(w * .5, h * .36, w * .37)], rgb("F6DFA6"), 0)
        r = rng(name, "st")
        for _ in range(16):
            c.shape([star(r.uniform(.06, .94) * w, r.uniform(.04, .72) * h, r.uniform(8, 17), r.uniform(0, 1), 4, .35)], rgb("FFF1D6"), 0)
        balloon(c, w * .5, h * .37, w * .20, .06, "17A295", 9, string=(w * .47, h * .86))
        for k, hx in ((.80, "0F5560"), (.88, "0A3C46")):
            c.shape([[(0, h), (0, h * k)] + [(w * t, h * (k + .035 * math.sin(t * 8 + k * 20))) for t in np.linspace(0, 1, 20)] + [(w, h)]], rgb(hx), 0)

    def bunch(c, w, h):
        g.rays(c, "F9E2AE", w * .5, h * .4, 16, .55)
        for x, y, r, hx, a in ((.30, .24, .15, "0F6F6E", -.2), (.70, .22, .15, "FFC531", .2), (.18, .46, .13, "FFF1D6", -.3), (.82, .45, .13, "D79E3C", .3), (.5, .40, .19, "17A295", 0)):
            balloon(c, w * x, h * y, w * r, a, hx, 9, string=(w * .5, h * .80))
        c.shape([[(w * .36, h * .78), (w * .64, h * .78), (w * .60, h * .93), (w * .40, h * .93)]], rgb("12706F"), 9)
        c.shape([[(w * .34, h * .755), (w * .66, h * .755), (w * .66, h * .79), (w * .34, h * .79)]], rgb("E0A840"), 9)

    def mid(c, w, h):
        for y, k, hx in ((0, .5, "F4E3C0"), (.5, .5, "5FA7A0")):
            c.shape([[(0, h * y), (w, h * y), (w, h * (y + k)), (0, h * (y + k))]], rgb(hx), 0)
        for x, y, r, hx in ((.36, .30, .25, "D79E3C"), (.68, .44, .20, "0F6F6E"), (.34, .58, .15, "E0A840")):
            balloon(c, w * x, h * y, w * r, 0, hx, 0)
            c.shape([smooth_band([(w * x, h * y + w * r * 1.4), (w * (x + .03), h * .80), (w * (x - .02), h * .99)], 7)], rgb("17233F"), 0)
    for i, (fn, bg) in enumerate(((moon, "0B3A48"), (bunch, "F2D08A"), (mid, "F4E3C0"))):
        x0, x1 = round(i * N / 3), round((i + 1) * N / 3)
        img[512:, x0:x1] = shrink(paint(512, 768, fn, bg), x1 - x0, 512)
    fib = noise(name + "a", 340, 340) * .5 + fbm(name + "c", 90, oct=2) * .5
    save(name, tone(img, .05 * fib), fib, .74 + .04 * fib, k=.3, match=0)


R.update(lvg_plaster=plaster, lvg_weave_cream=weave, lvg_weave_mustard=weave, lvg_brick=brick, lvg_enamel=g.enamel, lvg_flame=g.glow_flat, lvg_weave_teal=weave, lvg_knit=knit, lvg_tile=tile, lvg_terrazzo=terrazzo, lvg_rug=rug, lvg_art=art,
         lvg_floor=lambda n: wood(n, 7, 4, 1.8, .16, .42, stagger=True, rough=.42))


def run(name):
    R[name](name)
