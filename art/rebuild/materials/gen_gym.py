"""Gym additions to the material library. Run through gen.py (python3 gen.py gym_floor ...). Original drawings, no words."""
import math

import numpy as np

import gen as g
from gen import F, N, U, W, XX, YY, balloon, blur, disc, fbm, grad, mix, noise, per_id, rays, rgb, rng, save, smooth_band, ss, star, strokes, tone, wood
from gen_cls import cloud, hill_town, paint, shrink

R = {}
NAVY, CREAM, MINT, GOLD, TEAL = "1F2F63", "F6E9CB", "7FD6B4", "F2B632", "1C8C80"


def strips(name, n=12):
    """Seam mask and strip ids for n narrow boards with staggered butt joints (boards along V)."""
    x = U * n
    k = np.floor(x).astype(int)
    r = rng(name, "butt")
    off = r.uniform(0, 1, n)[k]
    y = W * 2 + off
    ids = k * 2 + np.mod(np.floor(y), 2).astype(int)
    ex = np.minimum(np.mod(x, 1), 1 - np.mod(x, 1)) * N / n
    ey = np.minimum(np.mod(y, 1), 1 - np.mod(y, 1)) * N / 2
    e = np.minimum(ex, ey) + .8 * fbm(name + "e", 30, oct=2)
    return ids, e


def floor(name):
    """Sprung maple: narrow honey strips, soft grain, deep varnish with walked haze."""
    b = g.base_hex(name)
    ids, e = strips("gymstrips")
    v = per_id(name, ids)
    sh = per_id(name + "o", ids, 0, 9)
    gr = np.sin((U * 12 * 3.2 + sh + 1.1 * fbm(name + "g", 6, 2, 3) + .4 * fbm(name + "g2", 14, 3, 2)) * 6.283)
    fib = fbm(name + "f", 200, 8, 2)
    big = fbm(name + "b", 3, oct=3)
    seam, lip = ss(2.4, .8, e), ss(2, 4, e) * ss(9, 5, e)
    scuff = strokes(name, 34, (60, 260), (1.0, 2.6), .9, soft=.8)
    t = .20 * v + .10 * gr + .08 * fib + .10 * big - .62 * seam + .12 * lip + .10 * scuff
    warm = np.stack([.02 * v, 0 * v, -.035 * v], -1)
    save(name, tone(b, t) + warm, blur(-2.6 * seam + .12 * gr + .12 * fib, .7), .24 + .10 * ss(-.2, .7, big) + .25 * seam + .10 * scuff, k=.4)


def court(name):
    """Court paint rolled over the same strips: seams read through, edges walked back to maple in a few places."""
    b = g.base_hex(name)
    ids, e = strips("gymstrips")
    v, big = per_id(name, ids), fbm(name + "b", 3, oct=3)
    roll = fbm(name + "r", 4, 60, 2)
    seam, lip = ss(2.4, .8, e), ss(2, 4, e) * ss(9, 5, e)
    q = fbm(name + "w", 9, 7, 5, .62) + .16 * ss(12, 2, e)
    lim = np.quantile(q, .9965)
    chip = ss(lim, lim + .04, q)
    scuff = strokes(name, 46, (60, 320), (1.0, 3.0), .9, soft=.8)
    t = .08 * v + .15 * big + .07 * roll - .42 * seam + .12 * lip + .16 * scuff
    raw = tone(rgb("E2AE66"), .15 * v)
    save(name, mix(tone(b, t), raw, chip * .85), blur(-2.4 * seam - .8 * chip + .3 * roll, .7), .30 + .12 * ss(-.2, .7, big) + .25 * seam + .3 * chip, k=.4)


def brick(name):
    """Thick wall paint over old brick. Chips show the older coat, never raw red brick, so the balloon owns red."""
    b = g.base_hex(name)
    old = {"gym_brick_navy": "4C6AA0", "gym_brick_cream": "C9BE9C", "gym_brick_mint": "F1E6CB"}[name]
    d, i, nick = g.brickwork(name, 4, 10, gap=6)
    st, bev = ss(-3, 5, d), ss(0, 13, d)
    mid, big = fbm(name + "m", 6, 9, 3), fbm(name + "b", 3, oct=3)
    e = fbm(name + "peel", 6, oct=5, gain=.62) + .10 * (bev - .5)
    lim = np.quantile(e, .986)
    peel = ss(lim, lim + .04, e)
    rim = ss(lim - .06, lim - .01, e) - peel
    t = .15 * per_id(name, i) + .13 * mid + .12 * big + .26 * ss(0, 5, d) * ss(16, 6, d) - .36 * (1 - st) + .22 * rim
    col = mix(tone(b, t), tone(rgb(old), .2 * mid), peel)
    save(name, col, blur(9 * bev + 1.3 * mid + 1.6 * per_id(name + "z", i) * st - 2 * peel, .9), .62 - .10 * bev + .2 * peel, k=.6)


def laurel(c, cx, cy, r, col, ink=8, a0=20, a1=150, n=8):
    for s in (-1, 1):
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * i / (n - 1))
            x, y = cx + s * r * math.sin(a), cy + r * math.cos(a)
            tx, ty = s * math.cos(a), -math.sin(a)
            nx, ny = s * math.sin(a), math.cos(a)
            L = r * .27
            for k in (1, -1):
                dx, dy = tx * .8 + nx * .6 * k, ty * .8 + ny * .6 * k
                p = [(x, y), (x + dx * L * .5 - dy * L * .24, y + dy * L * .5 + dx * L * .24), (x + dx * L, y + dy * L), (x + dx * L * .5 + dy * L * .24, y + dy * L * .5 - dx * L * .24)]
                c.shape([p], rgb(col), ink)


def emblem(name):
    """Centre court: gold balloon over a mint sunburst in a navy star ring. Fills the inscribed circle of the square."""
    w = 1536

    def draw(c, w, h):
        m = w / 2
        c.shape([disc(m, m, m * 1.2)], rgb(NAVY), 0)
        c.shape([disc(m, m, m * .955)], rgb(CREAM), 0)
        c.shape([disc(m, m, m * .915)], rgb(NAVY), 0)
        for i in range(20):
            a = math.tau * i / 20
            if i % 2:
                c.shape([disc(m + m * .815 * math.sin(a), m - m * .815 * math.cos(a), m * .030)], rgb(MINT), 0)
            else:
                c.shape([star(m + m * .815 * math.sin(a), m - m * .815 * math.cos(a), m * .078, a)], rgb(GOLD), 0)
        c.shape([disc(m, m, m * .715)], rgb(GOLD), 0)
        c.shape([disc(m, m, m * .675)], rgb(MINT), 0)
        for i in range(14):
            a, d = math.tau * i / 14, math.tau / 56
            c.shape([[(m, m)] + [(m + m * .672 * math.sin(a + q), m - m * .672 * math.cos(a + q)) for q in np.linspace(-d, d, 7)]], rgb("BFEBD2"), 0)
        laurel(c, m, m * 1.0, m * .50, TEAL, 6)
        balloon(c, m, m * .90, m * .37, .0, "FFC531", 13, string=(m * .99, m * 1.62))
    a = shrink(paint(w, w, draw, NAVY), N, N)
    ids, e = strips("gymstrips", 14)
    seam, v = ss(2.2, .8, e), per_id(name, ids)
    big, sc = fbm(name + "b", 4, oct=3), strokes(name, 60, (60, 320), (1.0, 3.0), .9, soft=.8)
    q = fbm(name + "w", 10, 8, 5, .62) + .1 * ss(12, 2, e)
    lim = np.quantile(q, .994)
    chip = ss(lim, lim + .04, q)
    col = mix(tone(a, .06 * v + .10 * big - .36 * seam + .12 * sc), rgb("E2AE66"), chip * .8)
    save(name, col, blur(-2.4 * seam - .8 * chip, .7), .30 + .08 * big + .25 * seam, k=.35, match=0)


SWATCH = [NAVY, CREAM, MINT, GOLD, TEAL, "141C38", "D99A4E", "6A4327", "FFFAEC", "20222B", "9AA6B4", "6FB4E8", "7E67C9", "3E9A5B", "D8384A", "C9AE86"]


def art(name):
    """Atlas. Row 0-256: 16 swatches. 256-640: four pennants 2:3. Below: two guard rail strips, two round stickers, four posters."""
    img = np.zeros((N, N, 3), F)
    fib = noise(name + "a", 340, 340) * .5 + fbm(name + "c", 90, oct=2) * .5
    for i, hx in enumerate(SWATCH):
        x, y = i % 8 * 128, i // 8 * 128
        img[y:y + 128, x:x + 128] = rgb(hx)

    def pen(bg, edge, fn):
        def f(c, w, h):
            c.shape([[(0, 0), (w, 0), (w, h), (0, h)]], rgb(edge), 0)
            c.shape([[(22, 0), (w - 22, 0), (w - 22, h * .80), (w / 2, h - 34), (22, h * .80)]], rgb(bg), 0)
            fn(c, w, h)
        return f

    def p0(c, w, h):
        rays(c, "2C4380", w / 2, h * .36, 14, .8)
        balloon(c, w / 2, h * .33, w * .25, -.05, MINT, 12, string=(w * .48, h * .74))
        for x, y in ((.18, .13), (.82, .13), (.17, .60), (.83, .60)):
            c.shape([star(w * x, h * y, 34, .2)], rgb(GOLD), 8)

    def p1(c, w, h):
        c.shape([[(22, h * .52), (w - 22, h * .42), (w - 22, h * .56), (22, h * .66)]], rgb(MINT), 0)
        for x, y, r, hx, a in ((.32, .27, .16, TEAL, -.25), (.68, .27, .16, NAVY, .25), (.5, .36, .19, GOLD, 0)):
            balloon(c, w * x, h * y, w * r, a, hx, 11, string=(w * .5, h * .78))

    def p2(c, w, h):
        c.shape([disc(w / 2, h * .37, w * .37)], rgb(CREAM), 10)
        laurel(c, w / 2, h * .37, w * .29, TEAL, 6, 15, 150, 7)
        balloon(c, w / 2, h * .34, w * .17, 0, GOLD, 11, string=(w * .5, h * .60))
        for x in (.3, .5, .7):
            c.shape([star(w * x, h * (.73 + .05 * (x == .5)), 30 + 10 * (x == .5))], rgb(CREAM), 8)

    def p3(c, w, h):
        c.shape([[(22, h * .60), (w - 22, h * .60), (w - 22, h * .80), (w / 2, h - 34), (22, h * .80)]], rgb(NAVY), 0)
        balloon(c, w / 2, h * .38, w * .24, .08, "FFFAEC", 12, string=(w * .52, h * .80))
        q = [(.30, .19), (.30, .06), (.40, .12), (.50, .03), (.60, .12), (.70, .06), (.70, .19)]
        c.shape([[(w * x, h * y) for x, y in q]], rgb(GOLD), 10)
    for i, (bg, ed, fn) in enumerate(((NAVY, GOLD, p0), (CREAM, NAVY, p1), (TEAL, CREAM, p2), (MINT, NAVY, p3))):
        img[256:640, i * 256:(i + 1) * 256] = shrink(paint(512, 768, pen(bg, ed, fn), bg), 256, 384)

    def guard(bg, cols, off):
        def f(c, w, h):
            c.shape([[(0, 0), (w, 0), (w, h), (0, h)]], rgb(bg), 0)
            for i in range(9):
                x = (i - .5) * w / 8
                c.shape([[(x, h), (x + 60, h), (x + 60 + h * .5, 0), (x + h * .5, 0)]], tone(rgb(bg), np.array(.16)).reshape(3), 0)
            for i in range(4):
                x = (i + .5) * w / 4
                balloon(c, x, h * .44, h * .27, -.12 + .08 * i, cols[(i + off) % len(cols)], 10, string=(x - 20, h * 1.05))
                c.shape([star(x + w / 8, h * .5, 40, .1 * i)], rgb(CREAM), 9)
        return f
    for k, (bg, cols) in enumerate(((NAVY, [MINT, GOLD, CREAM]), (TEAL, [GOLD, CREAM, "2C4380"]))):
        img[640 + 176 * k:816 + 176 * k, :512] = shrink(paint(1536, 528, guard(bg, cols, k), bg), 512, 176)
    img[992:, :512] = rgb(NAVY)

    def st1(c, w, h):
        c.shape([disc(w / 2, h / 2, w * .47)], rgb(NAVY), 0)
        c.shape([disc(w / 2, h / 2, w * .41)], rgb(CREAM), 0)
        balloon(c, w / 2, h * .43, w * .22, 0, "3FB596", 12, string=(w * .5, h * .85))

    def st2(c, w, h):
        c.shape([disc(w / 2, h / 2, w * .47)], rgb(CREAM), 0)
        c.shape([disc(w / 2, h / 2, w * .41)], rgb(NAVY), 0)
        c.shape([star(w / 2, h * .52, w * .34)], rgb(GOLD), 0)
    img[640:832, 512:704] = shrink(paint(512, 512, st1, CREAM), 192, 192)
    img[640:832, 704:896] = shrink(paint(512, 512, st2, CREAM), 192, 192)
    img[640:832, 896:] = rgb(CREAM)

    def q0(c, w, h):
        c.shape([[(0, 0), (w, 0), (w, h), (0, h)]], grad("6FB4E8", "D7F0E4"), 0)
        cloud(c, w * .1, h * .2, .9)
        hill_town(c, w, h * .98, "gymtown")
        balloon(c, w * .6, h * .26, w * .15, .1, GOLD, 10, string=(w * .55, h * .62))

    def q1(c, w, h):
        rays(c, "A9E4CB", w / 2, h * .4, 16, .9)
        balloon(c, w / 2, h * .32, w * .26, 0, NAVY, 12)
        hand = [(.38, .98), (.36, .80), (.24, .70), (.27, .65), (.38, .70), (.40, .58), (.46, .57), (.49, .67), (.52, .57), (.58, .58), (.60, .68), (.66, .60), (.71, .63), (.66, .80), (.62, .98)]
        c.shape([[(w * x, h * y) for x, y in hand]], rgb("F2B96A"), 12)

    def q2(c, w, h):
        for i in range(5):
            y = h * (.86 - .16 * i)
            c.shape([[(w * (.10 + .08 * i), y), (w * (.90 - .08 * i), y), (w * (.90 - .08 * i), y + h * .12), (w * (.10 + .08 * i), y + h * .12)]], rgb((GOLD, CREAM)[i % 2]), 9)
        balloon(c, w * .5, h * .12, w * .11, 0, MINT, 9)

    def q3(c, w, h):
        c.shape([smooth_band([(w * (.12 + .76 * t), h * (.86 - .62 * abs(math.sin(t * 6.8)) * (1 - .35 * t))) for t in np.linspace(0, .92, 60)], 12)], rgb(NAVY), 0)
        balloon(c, w * .78, h * .24, w * .16, .2, TEAL, 11)
        c.shape([[(0, h), (0, h * .88), (w, h * .88), (w, h)]], rgb(NAVY), 0)
    for i, (fn, bg) in enumerate(((q0, "BFE6F2"), (q1, MINT), (q2, NAVY), (q3, "F7DB93"))):
        img[832:, 512 + i * 128:640 + i * 128] = shrink(paint(512, 768, fn, bg), 128, 192)
    save(name, tone(img, .05 * fib), fib, .62 + .04 * fib, k=.3, match=0)


R.update(gym_floor=floor, gym_court_navy=court, gym_court_mint=court, gym_brick_navy=brick, gym_brick_cream=brick, gym_brick_mint=brick, gym_emblem=emblem, gym_art=art)


def run(name):
    R[name](name)
