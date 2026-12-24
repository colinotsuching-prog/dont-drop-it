"""Supermarket additions to the material library. Run through gen.py (python3 gen.py mkt_goods ...). Original drawings, no words, no brands."""
import math

import numpy as np

import gen as g
from gen import F, N, U, W, balloon, blur, disc, fbm, grad, mix, noise, per_id, rgb, rng, save, smooth_band, ss, star, tone
from gen_cls import cloud, paint, shrink

R = {}
INK = "17233F"


# ------------------------------------------------------------------ surfaces
def floor(name):
    """Cement tiles, 4 x 4 a tile (2 studs each): quiet cream field, sage corners, a small yellow-hearted flower on every other one."""
    n = 4
    x, y = U * n + .012 * fbm(name + "x", 14), W * n + .012 * fbm(name + "y", 14)
    i, j = np.floor(x).astype(int) % n, np.floor(y).astype(int) % n
    fx, fy = np.mod(x, 1) - .5, np.mod(y, 1) - .5
    ids = i * n + j
    r, a = np.hypot(fx, fy), np.arctan2(fy, fx)
    soft = .010
    cream, sage, deep, sun = rgb("EFE4C6"), rgb("BFD9AE"), rgb("7DB98A"), rgb("EFCB74")
    col = np.broadcast_to(cream, (N, N, 3)).astype(F)
    # quarter rounds in every corner join into circles across four tiles
    cr = np.hypot(.5 - np.abs(fx), .5 - np.abs(fy))
    col = mix(col, sage, ss(.30 + soft, .30 - soft, cr))
    col = mix(col, cream, ss(.215 + soft, .215 - soft, cr))
    col = mix(col, deep, ss(.13 + soft, .13 - soft, cr))
    odd = (i + j) % 2 == 0
    pet = .30 * np.abs(np.cos(2 * a)) ** .55 + .03                                  # four round petals
    m = ss(soft, -soft, r - pet) * odd
    col = mix(col, sage, m)
    pet2 = .19 * np.abs(np.cos(2 * a)) ** .7
    col = mix(col, deep, ss(soft, -soft, r - pet2) * odd)
    col = mix(col, sun, ss(.075 + soft, .075 - soft, r) * odd)
    dm = np.abs(fx) + np.abs(fy)
    col = mix(col, sun, ss(.10 + soft, .10 - soft, dm) * ~odd)
    e = np.minimum(.5 - np.abs(fx), .5 - np.abs(fy)) * N / n + 1.2 * fbm(name + "e", 30, oct=2)
    gap = ss(3.4, 1.4, e)
    walk = ss(-.1, .7, fbm(name + "w", 3, oct=3))
    dirt = ss(.25, 1, fbm(name + "d", 5, oct=4))
    chip = fbm(name + "c", 11, oct=5, gain=.6) + .25 * ss(16, 3, e)
    lim = np.quantile(chip, .994)
    chip = ss(lim, lim + .03, chip)
    t = .13 * per_id(name, ids) + .09 * fbm(name + "m", 9, oct=3) + .10 * (walk - .4) - .16 * dirt + .12 * ss(3, 6, e) * ss(14, 7, e)
    col = tone(col, t)
    col = mix(col, rgb("8D8468"), gap * .8)
    col = mix(col, rgb("C9BB9A"), chip * .8)
    save(name, col, blur(5 * (1 - gap) + 1.4 * per_id(name + "h", ids) - 2.5 * chip + .4 * fbm(name + "g", 60, oct=2), .8),
         .26 + .16 * walk + .16 * dirt + .3 * gap, k=.4, match=0)


def tiles(name):
    """Glazed hand-made wall tiles, running bond, 4 x 8 a tile."""
    b, nx, ny = g.base_hex(name), 4, 8
    y = W * ny + .02 * fbm(name + "y", 12)
    row = np.floor(y).astype(int) % ny
    x = U * nx + .5 * (row % 2) + .02 * fbm(name + "x", 12)
    c = np.floor(x).astype(int) % nx
    ids = row * nx + c
    fx, fy = np.mod(x, 1), np.mod(y, 1)
    e = np.minimum(np.minimum(fx, 1 - fx) * N / nx, np.minimum(fy, 1 - fy) * N / ny) + 2.5 * fbm(name + "e", 20, oct=2)
    face = ss(4, 9, e)
    v = per_id(name, ids)
    t = .30 * v + .16 * fbm(name + "b", 12, oct=3) - .22 * ss(26, 7, e) * face + .30 * ss(8, 12, e) * ss(22, 13, e)
    col = mix(tone(rgb("E9E2C6"), .25 * fbm(name + "g", 30) - .2), tone(b, t), face)
    tilt = per_id(name + "tx", ids) * (fx - .5) + per_id(name + "ty", ids) * (fy - .5)
    save(name, col, blur(7 * face + 8 * tilt * face + 1.4 * fbm(name + "w", 14, oct=2), 1.2), .14 + .66 * (1 - face) + .08 * ss(0, 1, fbm(name + "r", 7)), k=.4)


def plaster(name):
    """Warm cream lime plaster: soft trowel sweeps, no grey, no chips."""
    tr = g.warp(fbm(name + "t", 6, 12, 3), 60 * fbm(name + "wx", 3, oct=2), 60 * fbm(name + "wy", 3, oct=2))
    big = fbm(name + "b", 3, oct=2)
    t = .055 * tr + .06 * big
    col = tone(g.base_hex(name), t) + np.stack([.0 * big, -.012 * big, -.05 * big], -1)
    save(name, col, blur(2.6 * tr + 1.2 * big, 1), .80, k=.4)


def wicker(name):
    """Basket weave: 8 stakes, 16 fat rods a tile."""
    b, nx, ny = g.base_hex(name), 8, 16
    y = W * ny + .10 * fbm(name + "y", 9, oct=2)
    x = U * nx + .06 * fbm(name + "x", 9, oct=2)
    row = np.floor(y).astype(int) % ny
    over = np.sin((x + (row % 2)) * math.pi)
    rod = np.maximum(np.sin(np.mod(y, 1) * math.pi), 0) ** .6
    h = rod * (.55 + .45 * over)
    ids = row * nx + np.floor(x + .5 * (row % 2)).astype(int) % nx
    fib = fbm(name + "f", 6, 160, 2)
    t = .95 * (h - .52) + .14 * per_id(name, ids) + .10 * fib + .10 * fbm(name + "b", 3, oct=2)
    save(name, tone(b, t), blur(9 * h + .5 * fib, 1.0), .72, k=.55)


def awning(name):
    """Canvas stripes along V. Top half of the picture (V .5-1) green and cream, bottom half yellow and cream. 4 stripe pairs a tile."""
    x = np.mod(U * 4 + .006 * fbm(name + "x", 20), 1)
    st = ss(.0, .012, np.abs(x - .5) - .25)
    top = W < .5
    c1 = np.where(top[..., None], rgb("2E9E5B"), rgb("F6BE36"))
    col = mix(np.broadcast_to(rgb("FBF1D6"), (N, N, 3)).astype(F), c1, st)
    v = np.mod(W * 2, 1)
    weave = np.sin(U * 6.283 * 160) * np.sin(W * 6.283 * 160)
    fade = ss(.0, .9, fbm(name + "f", 3, 5, 3))
    seam = ss(4, 1, np.abs(np.abs(x - .5) - .25) * N / 4)
    t = .05 * weave + .12 * fbm(name + "b", 5, 3, 3) + .10 * fade - .18 * seam - .20 * ss(.86, 1, v) - .08 * ss(.4, 1, fbm(name + "d", 4, oct=4))
    save(name, tone(col, t), .6 * weave - 1.5 * seam + 2 * fbm(name + "h", 6, 3, 2), .82, k=.45, match=0)


# ------------------------------------------------------------------ little picture alphabet
def icon(c, kind, x, y, s, ink=8):
    q = lambda *a: rgb(a[0])

    def sh(polys, col, w=ink):
        c.shape(polys, grad(*col) if isinstance(col, tuple) else rgb(col), w)

    def P(*pts):
        return [(x + a * s, y + b * s) for a, b in pts]

    def band(pts, w0, col, w1=None, w=ink):
        sh([smooth_band(P(*pts), w0 * s, (w1 if w1 is not None else w0) * s)], col, w)

    def leaf(ax, ay, L, a, col="4FB45F"):
        sh([disc(x + ax * s, y + ay * s, L * s, L * s * .42, a, 24)], col)
    if kind == "lemon":
        sh([disc(x, y, .82 * s, .60 * s, -.5), disc(x + .74 * s, y - .42 * s, .16 * s), disc(x - .74 * s, y + .42 * s, .13 * s)], ("FFE25A", "F0B428"))
        leaf(.30, -.72, .34, -.9)
        sh([disc(x - .25 * s, y - .18 * s, .22 * s, .10 * s, -.5)], "FFF6C0", 0)
    elif kind == "apple":
        sh([disc(x - .28 * s, y + .12 * s, .52 * s, .66 * s, .12), disc(x + .28 * s, y + .12 * s, .52 * s, .66 * s, -.12)], ("9ADB56", "4DA63C"))
        band([(0, -.35), (.04, -.6), (.16, -.82)], .10, "7A4A2C")
        leaf(.38, -.74, .28, -.5)
        sh([disc(x - .36 * s, y - .12 * s, .12 * s, .22 * s, .4)], "E9FBC8", 0)
    elif kind == "pear":
        sh([disc(x, y + .30 * s, .62 * s, .56 * s), disc(x + .04 * s, y - .28 * s, .36 * s, .46 * s)], ("E6E25A", "A3BE36"))
        band([(.05, -.62), (.12, -.95)], .10, "7A4A2C")
        leaf(.34, -.84, .26, -.3)
    elif kind == "banana":
        for k in (1, 0):
            pts = [(-.78 + .1 * k, -.35 + .3 * k), (-.62, .22 + .2 * k), (-.1, .50 + .16 * k), (.50, .32 + .1 * k), (.86, -.18 + .1 * k)]
            p_ = np.polyfit([q_[0] for q_ in pts], [q_[1] for q_ in pts], 2)
            xs = np.linspace(pts[0][0], pts[-1][0], 24)
            n_ = np.sin(np.linspace(.35, 2.8, 24)) * .20 * s
            c_ = [(x + a * s, y + float(np.polyval(p_, a)) * s) for a in xs]
            sh([[(a, b - t) for (a, b), t in zip(c_, n_)] + [(a, b + t) for (a, b), t in zip(c_, n_)][::-1]], ("FFE05A", "F2B52C"))
        sh([disc(x - .78 * s, y - .42 * s, .10 * s)], "7A4A2C")
    elif kind == "grapes":
        for r_, n in enumerate((4, 3, 2, 1)):
            for k in range(n):
                sh([disc(x + (k - (n - 1) / 2) * .40 * s, y + (-.32 + r_ * .34) * s, .235 * s)], ("A57BEB", "6A43B8"))
        band([(0, -.55), (.05, -.92)], .10, "7A4A2C")
        leaf(.32, -.72, .32, -.2)
    elif kind == "carrot":
        sh([P((-.30, -.36), (.30, -.36), (.18, .35), (0, .95), (-.18, .35))], "F79A3C")
        for a in (-.5, 0, .5):
            leaf(a * .5, -.66, .32, 1.57 + a)
    elif kind == "corn":
        sh([disc(x, y - .1 * s, .36 * s, .80 * s)], ("FFE25A", "F2B52C"))
        for j in range(5):
            for k in (-1, 0, 1):
                sh([disc(x + k * .2 * s, y + (-.6 + j * .22) * s, .06 * s)], "E09A1E", 0)
        sh([P((-.55, -.05), (-.1, .5), (0, .95), (-.4, .75))], "4FB45F")
        sh([P((.55, -.05), (.1, .5), (0, .95), (.4, .75))], "4FB45F")
    elif kind == "fish":
        sh([P((.45, 0), (.95, -.42), (.95, .42))], "2F86C9")
        sh([disc(x - .1 * s, y, .72 * s, .42 * s)], ("7CCBF2", "3B95D8"))
        sh([disc(x - .5 * s, y - .08 * s, .10 * s)], "FFFFFF")
        band([(-.18, -.26), (-.08, 0), (-.18, .26)], .06, INK, w=0)
    elif kind == "cheese":
        sh([P((-.85, .55), (-.85, .05), (.75, -.55), (.85, .05), (.85, .55))], ("FFE07A", "F4B93A"))
        for a, b, r_ in ((-.4, .28, .15), (.15, .05, .12), (.45, .34, .13), (-.02, .42, .07)):
            sh([disc(x + a * s, y + b * s, r_ * s)], "DB9626", 0)
        band([(-.85, .05), (.85, .05)], .05, "FFF2B8", w=0)
    elif kind == "milk":
        sh([P((-.42, .85), (-.42, -.35), (0, -.72), (.42, -.35), (.42, .85))], "FFFFFF")
        sh([P((-.36, .80), (-.36, .1), (-.1, .22), (.15, .05), (.36, .18), (.36, .80))], "5DB4FF", 0)
        band([(-.42, -.35), (.42, -.35)], .06, INK, w=0)
        sh([P((-.3, -.92), (.3, -.92), (.3, -.70), (-.3, -.70))], "3E86DE")
    elif kind == "bread":
        sh([disc(x, y + .1 * s, .88 * s, .50 * s)], ("F1BC68", "C27A32"))
        for k in (-1, 0, 1):
            band([(k * .42 - .12, -.22), (k * .42 + .12, .22)], .13, "FFE9B8", .07, 0)
    elif kind == "wheat":
        band([(0, .95), (.02, .2), (0, -.8)], .07, "C98A2C")
        for k in range(4):
            for z in (-1, 1):
                sh([disc(x + z * .20 * s, y + (-.62 + k * .28) * s, .24 * s, .11 * s, -z * .8, 20)], "F0BE4A")
    elif kind == "star":
        sh([star(x, y, s, 0)], ("FFE27A", "FFB92E"))
    elif kind == "sun":
        for t in np.linspace(0, 6.283, 11)[:-1]:
            sh([smooth_band([(x + .66 * s * math.cos(t), y + .66 * s * math.sin(t)), (x + s * math.cos(t), y + s * math.sin(t))], .20 * s, .08 * s)], "FFC531")
        sh([disc(x, y, .56 * s)], ("FFE27A", "FFC02E"))
        for k in (-1, 1):
            sh([disc(x + k * .2 * s, y - .06 * s, .06 * s, .09 * s)], INK, 0)
        band([(-.2, .16), (0, .28), (.2, .16)], .07, INK, w=0)
    elif kind == "moon":
        a = [(math.cos(t), math.sin(t)) for t in np.linspace(.7, 5.0, 30)]
        b = [(.42 + .80 * math.cos(t), -.22 + .80 * math.sin(t)) for t in np.linspace(4.75, 1.05, 30)]
        sh([P(*[(p * .9, q_ * .9) for p, q_ in a + b])], ("FFF3C4", "F6D77A"))
    elif kind == "leaf":
        sh([disc(x, y, .92 * s, .48 * s, -.8)], ("8FDA6E", "36A052"))
        band([(-.55, .58), (.0, .0), (.5, -.52)], .07, "E6F9C8", w=0)
        for k in (-.3, .05, .35):
            band([(k, -k), (k + .30, -k + .06)], .05, "E6F9C8", w=0)
    elif kind == "flower":
        for t in np.linspace(0, 6.283, 7)[:-1]:
            sh([disc(x + .5 * s * math.cos(t), y + .5 * s * math.sin(t), .33 * s)], "FFFFFF")
        sh([disc(x, y, .32 * s)], "FFC531")
    elif kind == "berry":
        for a, b in ((-.42, .2), (.42, .2), (0, -.35), (0, .55)):
            sh([disc(x + a * s, y + b * s, .40 * s)], ("6F8CF0", "3A4FB8"))
            sh([star(x + a * s, y + b * s, .16 * s, 0)], "27347F", 0)
    elif kind == "bee":
        for z in (-1, 1):
            sh([disc(x + (.05 + z * .22) * s, y - .5 * s, .26 * s, .42 * s, z * .4)], "E8F6FF")
        sh([disc(x, y + .1 * s, .80 * s, .48 * s)], ("FFD94F", "F2AE24"))
        for k in (-.1, .3):
            band([(k, -.36), (k + .05, .1), (k, .56)], .16, INK, w=0)
        sh([disc(x - .5 * s, y, .07 * s)], INK, 0)
    elif kind == "drop":
        sh([[(x + .62 * s * math.sin(t) * math.sin(t / 2) ** 1.6, y + .1 * s - .85 * s * math.cos(t)) for t in np.linspace(0, 6.283, 48)]], ("A8E4FF", "3E9BE8"))
        sh([disc(x - .22 * s, y + .42 * s, .10 * s, .2 * s, .3)], "FFFFFF", 0)
    elif kind == "duck":
        sh([disc(x + .1 * s, y + .32 * s, .75 * s, .46 * s), disc(x - .36 * s, y - .32 * s, .42 * s)], ("FFE25A", "F6BB2E"))
        sh([P((-.72, -.38), (-1.05, -.22), (-.70, -.12))], "F2903A")
        sh([disc(x - .46 * s, y - .42 * s, .08 * s)], INK, 0)
        band([(.0, .25), (.3, .45), (.62, .2)], .08, "D9901E", w=0)
    elif kind == "cow":
        for z in (-1, 1):
            sh([disc(x + z * .78 * s, y - .32 * s, .30 * s, .17 * s, z * .35)], "FFFFFF")
        sh([disc(x, y - .1 * s, .62 * s, .72 * s)], "FFFFFF")
        sh([disc(x + .34 * s, y - .34 * s, .24 * s, .30 * s)], "4A3A3A", 0)
        sh([disc(x, y + .42 * s, .52 * s, .34 * s)], "FFB5C0")
        for z in (-1, 1):
            sh([disc(x + z * .26 * s, y - .28 * s, .07 * s, .10 * s)], INK if z < 0 else "FFFFFF", 0)
            sh([disc(x + z * .2 * s, y + .42 * s, .06 * s, .09 * s)], "B0566A", 0)
    elif kind == "glass":
        sh([P((-.5, -.55), (.5, -.55), (.36, .9), (-.36, .9))], "EAF8FF")
        sh([P((-.44, -.2), (.44, -.2), (.33, .82), (-.33, .82))], ("FFE25A", "F2B52C"), 0)
        band([(.1, .3), (.3, -.95), (.62, -1.05)], .09, "2E9E5B")
        sh([disc(x - .48 * s, y - .55 * s, .34 * s)], "FFE25A")
        sh([disc(x - .48 * s, y - .55 * s, .22 * s)], "FFF6C0", 0)
    elif kind == "balloon":
        balloon(c, x, y - .18 * s, .66 * s, .08, "3E9BF2", ink)
    elif kind == "smile":
        sh([disc(x, y, .9 * s)], ("FFE27A", "FFC02E"))
        for z in (-1, 1):
            sh([disc(x + z * .3 * s, y - .18 * s, .09 * s, .15 * s)], INK, 0)
        band([(-.45, .2), (-.2, .46), (.2, .46), (.45, .2)], .10, INK, w=0)


def dots(c, w, h, col, step, r_, a=.5):
    for j, y in enumerate(np.arange(step / 2, h, step)):
        for x in np.arange(step / 2 + (j % 2) * step / 2, w + step, step):
            c.shape([disc(x, y, r_, n=16)], rgb(col), 0)


# box fronts: background, second colour, picture
BOXES = [("FFC531", "FFE58A", "star"), ("3E9BF2", "BFE4FF", "fish"), ("4FB45F", "BFE9A8", "leaf"), ("8A5CFF", "D6C6FF", "moon"),
         ("FBF1D6", "2E9E5B", "wheat"), ("1FA396", "A7E8DC", "duck"), ("FF9EB4", "FFE1E8", "flower"), ("2F5FB8", "FFD34F", "sun")]
BOTTLES = [("F6D23A", "lemon"), ("7CC84E", "apple"), ("7B55C9", "grapes"), ("F3EFE0", "drop"), ("5FC7D9", "smile"), ("F9C648", "banana"), ("2F9E6A", "leaf"), ("4A6FD8", "berry")]
CANS = [("2E9E5B", "corn"), ("FFC531", "pear"), ("3E86DE", "fish"), ("FBF1D6", "carrot"), ("8A5CFF", "berry"), ("1FA396", "leaf"), ("F9DE8A", "bee"), ("BFE4FF", "cow")]
JARS = [("F0B63A", "bee"), ("6A43B8", "grapes"), ("7DB84A", "pear"), ("E9D27A", "lemon"), ("4F9A4E", "leaf"), ("EADFC4", "wheat"), ("4757B8", "berry"), ("E6A23C", "banana")]
CARTONS = [("5DB4FF", "cow"), ("4FB45F", "cow"), ("FFC531", "glass"), ("8A5CFF", "cow")]
SACKS = [("EFE0BE", "2E9E5B", "wheat"), ("E8D3A4", "3E86DE", "duck"), ("F4EAD0", "F2B52C", "corn"), ("DCE8C8", "2E9E5B", "leaf")]


def goods(name):
    """Products, 8 columns of 128 px. y 0 box fronts (256 high), 256 bottle wraps (256), 512 can wraps (128), 640 jar wraps (128), 768 cartons and sacks (256)."""
    img = np.zeros((N, N, 3), F)

    def put(col, y, h, bg, fn):
        a = paint(256, h * 2, fn, bg)
        img[y:y + h, col * 128:(col + 1) * 128] = shrink(a, 128, h)
    for i, (bg, two, pic) in enumerate(BOXES):
        def f(c, w, h, two=two, pic=pic, i=i):
            if i % 2:
                g.rays(c, two, w / 2, h * .46, 12, .55)
            else:
                c.shape([disc(w / 2, h * .46, w * .60, w * .62)], rgb(two), 0)
            c.shape([smooth_band([(-20, h * .90), (w * .5, h * .84), (w + 20, h * .90)], 74)], rgb(two), 7)
            c.shape([[(0, 0), (w, 0), (w, h * .10), (0, h * .10)]], rgb(two), 0)
            icon(c, pic, w / 2, h * .46, w * .34, 7)
            for q in (-1, 0, 1):
                c.shape([disc(w / 2 + q * 40, h * .875, 11)], rgb(bg_(i)), 0)
        bg_ = lambda i: BOXES[i][0]
        put(i, 0, 256, bg, f)
    for i, (bg, pic) in enumerate(BOTTLES):
        def f(c, w, h, pic=pic, bg=bg):                               # juice colour with a paper label in the lower middle
            b = rgb(bg)
            c.c[:] = tone(np.broadcast_to(b, c.c.shape[:2] + (3,)), np.linspace(.25, -.25, h, dtype=F)[:, None] * np.ones((1, w), F))
            c.shape([[(-9, h * .30), (w + 9, h * .30), (w + 9, h * .78), (-9, h * .78)]], rgb("FFF8E4"), 6)
            icon(c, pic, w / 2, h * .54, w * .30, 6)
            for x in (.13, .87):
                c.shape([smooth_band([(w * x, h * .03), (w * x, h * .27)], 13)], np.clip(b + .3, 0, 1), 0)
        put(i, 256, 256, bg, f)
    for y0, rows in ((512, CANS), (640, JARS)):
        for i, (bg, pic) in enumerate(rows):
            def f(c, w, h, pic=pic, y0=y0, bg=bg):
                c.shape([disc(w / 2, h / 2, w * .40, h * .40)], rgb("FFF8E4"), 6)
                icon(c, pic, w / 2, h * .5, w * .27, 6)
                if y0 == 512:
                    for y in (.03, .97):
                        c.shape([[(0, h * y - 9), (w, h * y - 9), (w, h * y + 9), (0, h * y + 9)]], rgb("C9CED6"), 0)
            put(i, y0, 128, bg, f)
    for i, (bg, pic) in enumerate(CARTONS):
        def f(c, w, h, pic=pic, bg=bg):
            c.shape([[(0, h * .0), (w, 0), (w, h * .22), (0, h * .22)]], rgb(bg), 7)
            p = [(0, h), (0, h * .74)] + [(w * t, h * (.74 + .05 * math.sin(t * 9))) for t in np.linspace(0, 1, 20)] + [(w, h)]
            c.shape([p], rgb(bg), 7)
            icon(c, pic, w / 2, h * .48, w * .34, 7)
        put(i, 768, 256, "FFFFFF", f)
    for i, (bg, two, pic) in enumerate(SACKS):
        def f(c, w, h, pic=pic, two=two):
            for y in (.12, .90):
                c.shape([[(0, h * y - 16), (w, h * y - 16), (w, h * y + 16), (0, h * y + 16)]], rgb(two), 0)
            c.shape([disc(w / 2, h * .50, w * .42, w * .46)], rgb("FFFDF2"), 7)
            icon(c, pic, w / 2, h * .50, w * .29, 7)
        put(4 + i, 768, 256, bg, f)
    fib = fbm(name + "f", 60, oct=2)
    grey = img.mean(-1, keepdims=True)
    img = (grey + (img - grey) * .92) * (1 + .03 * fib)[..., None]
    save(name, img, .4 * fib, .42 + .05 * fib, k=.3, match=0)


# ------------------------------------------------------------------ produce atlas
SW = ["2E9E5B", "1F6B45", "9BCB4C", "FFC531", "D9A441", "F6E9C8", "FBF8EE", "14A093", "1D2B4F", "7B4FC9", "FF9EB4", "7A4A2C", "D79A4E", "B98A58", "2A2C33", "E5394B"]
SKIN = {  # base, under side, top mark, speckle amount, streaks
    "lemon": ("FBD935", "E2A81E", "B9B83A", .10, 0), "lime": ("7CC242", "3F8A2C", "C5DA6A", .10, 0), "apple": ("9BD44E", "5FA436", "7A5A2C", .08, .10), "pear": ("D9D84A", "9EB235", "7A4A2C", .16, 0),
    "orange": ("F7A234", "D9781E", "6E9A3A", .10, 0), "avocado": ("4E7F3A", "2A4F28", "7A5A2C", .22, 0), "potato": ("D2A565", "9C6E3A", "B98A4C", .24, 0), "onion": ("E3A94A", "B87428", "F0D9A0", .04, .22),
    "plum": ("7E4AA8", "4A2A70", "C9A8E0", .06, .06), "blueberry": ("5468C8", "2F3C86", "1E2A5E", .05, 0), "aubergine": ("553079", "2E1A4A", "4FA04A", .03, .05), "tomato": ("E5493F", "B32A2C", "3E8A3A", .03, 0),
    "corn": ("FFD447", "E8A828", "9BCB4C", 0, 0), "broccoli": ("3F9A48", "1E6433", "5DB455", .45, 0), "cauli": ("F6EED2", "D8C894", "FFFBEA", .30, 0), "cabbage": ("A5D66A", "5DA544", "CFEB98", .04, .28),
    "redcab": ("8B4FA8", "57307A", "D3A6DE", .04, .28), "banana": ("FFD940", "E9B224", "6B4A22", .06, .05), "cucumber": ("4FA047", "2C6B36", "9BCB4C", .16, .16), "carrot": ("F59A3A", "D9741E", "4FA04A", .02, .12),
    "ggrape": ("B9DC62", "7DB040", "DDF0A0", .02, 0), "peach": ("FFCB7A", "F2A25A", "7A4A2C", .05, .06), "coconut": ("8A5A34", "57351E", "B98A58", .20, .30), "squash": ("F6C53C", "D9962A", "5D8A3A", .03, .34),
    "crust": ("DE9A4A", "A8622A", "F0C27A", .12, 0), "baguette": ("E8AE5C", "B8742E", "F7DDA4", .08, 0), "bun": ("E9A64C", "BF7430", "F6D79A", .12, 0), "cheese": ("FFD35A", "EDB036", "FFE79A", .04, 0),
    "rind": ("F4E6BE", "D9C08A", "FFF6DC", .06, 0), "icing": ("FFC2D0", "F29CB2", "FFFFFF", .10, 0), "choc": ("6B4228", "45291A", "8F5C3A", .05, 0), "radish": ("F06C9C", "FFF0F2", "4FA04A", .02, 0)}


def fresh(name):
    """8 x 8 cells of 128 px: two rows of plain swatches, four rows of skins (V bottom to stem, U round), then four 256 px pictures."""
    img, h = np.zeros((N, N, 3), F), np.zeros((N, N), F)
    fine, mid = fbm(name + "fine", 90, oct=2), fbm(name + "mid", 26, oct=3)
    ucol = np.mod(U * 8, 1)
    v = 1 - np.mod(W * 8, 1)
    for i, hx in enumerate(SW):
        m = (np.floor(U * 8) == i % 8) & (np.floor(W * 8) == i // 8)
        img[m] = tone(rgb(hx), .10 * mid + .04 * fine)[m]
    spots = ss(.42, .62, fbm(name + "sp", 70, oct=2))
    for i, (k, (a, b, c, sp, st)) in enumerate(SKIN.items()):
        q = i + 16
        m = (np.floor(U * 8) == q % 8) & (np.floor(W * 8) == q // 8)
        col = mix(np.broadcast_to(rgb(b), (N, N, 3)), rgb(a), ss(.0, .62, v + .10 * mid))
        s = np.sin(ucol * 6.283 * (10 if k in ("squash",) else 16)) * .6 + .4 * np.sin(ucol * 6.283 * 7 + 2 * mid)
        col = tone(col, st * s + .10 * mid - sp * spots * 1.2 + .20 * ss(.55, .85, v))
        if k == "corn":
            kx, ky = np.abs(np.sin(ucol * math.pi * 12)), np.abs(np.sin(v * math.pi * 12))
            col = tone(col, .55 * np.minimum(kx, ky) ** .6 - .38)
        if k == "bun":
            col = mix(col, rgb("FFF3CE"), ss(.35, .5, fbm(name + "ses", 80, oct=1)) * ss(.55, .75, v))
        if k == "icing":
            col = mix(col, rgb("FFE27A"), ss(.45, .55, fbm(name + "spk", 64, oct=1)) * .9)
        if k in ("crust", "baguette"):
            top = np.abs(np.mod(ucol * 2 + (v - .6) * 1.0, 1) - .5)                      # slashes across the crust, seen from above
            col = mix(col, rgb("FBE3AE"), ss(.10, .02, np.abs(np.mod(v * 5.2 + .35 * np.sin(ucol * 6.283), 1) - .5) - .06) * .8)
        if k not in ("crust", "baguette", "bun", "icing", "choc", "loaf"):
            col = mix(col, rgb(c), ss(.955, .985, v + .015 * mid))
        img[m] = col[m]
        h[m] = (1.5 * mid - 2 * sp * spots + 1.5 * st * s)[m]

    def big(i, col):
        m = (np.floor(U * 4) == i) & (W >= .75)
        img[m] = col[m]
    u4, v4 = np.mod(U * 4, 1), 1 - np.mod(W * 4, 1)
    st = np.sin(u4 * 6.283 * 8 + 1.6 * fbm(name + "wm", 24, 10, 3))
    big(0, mix(tone(rgb("8CCB5A"), .15 * mid), rgb("2A6B36"), ss(-.1, .25, st)))                       # watermelon skin
    vein = ss(.05, .015, np.abs(u4 - .5) - .012) + .8 * ss(.05, .0, np.abs(np.mod(v4 * 5 - np.abs(u4 - .5) * 4, 1) - .5) - .02)
    big(1, mix(tone(mix(np.broadcast_to(rgb("E4F2B4"), (N, N, 3)), rgb("6DB84A"), ss(.05, .55, np.hypot(u4 - .5, v4 * .7))), .12 * mid), rgb("EAF6C6"), np.clip(vein, 0, 1) * .6))
    hol = np.zeros((N, N), F)
    r = rng(name, "holes")
    for _ in range(12):
        x, y, q = r.uniform(.08, .92), r.uniform(.08, .92), r.uniform(.03, .09)
        hol = np.maximum(hol, ss(q, q - .015, np.hypot(u4 - x, v4 - y)))
    big(2, mix(tone(rgb("FFD968"), .10 * mid), rgb("D99C2E"), hol * .85))                               # holey cheese
    rr = np.hypot(u4 - .5, v4 - .5)
    seg = np.abs(np.sin(np.arctan2(v4 - .5, u4 - .5) * 4))
    lem = mix(np.broadcast_to(rgb("FFF3C0"), (N, N, 3)), rgb("FFD93A"), ss(.12, .3, seg) * ss(.40, .38, rr) * ss(.02, .05, rr))
    big(3, mix(lem, rgb("F6C52C"), ss(.44, .455, rr)))                                                  # cut lemon
    save(name, img, blur(h, 1), .46 + .10 * mid, k=.35, match=0)


# ------------------------------------------------------------------ painted boards
def board(c, w, h, i):
    c.shape([[(18, 18), (w - 18, 18), (w - 18, h - 18), (18, h - 18)]], rgb(("2E7F55", "F9DE8A", "BFE4F2", "2E9E5B")[i % 4]), 0)
    for a, col in ((18, "FBF1D6"), (34, ("2E7F55", "2E9E5B", "2F7FB8", "F6C53C")[i % 4])):
        c.shape([[(a, a), (w - a, a), (w - a, h - a), (a, h - a)]], rgb(col), 0)
    bg = ("256B48", "FBE9A8", "DDF1F7", "227A48")[i % 4]
    c.shape([[(44, 44), (w - 44, 44), (w - 44, h - 44), (44, h - 44)]], rgb(bg), 0)
    x, y, s = w / 2, h / 2, w
    if i == 0:                                                       # bakery: loaf between wheat, steam
        g.rays(c, "2E7F55", x, h * .56, 16, .8)
        for z in (-1, 1):
            for k in range(3):
                icon(c, "wheat", x + z * s * (.24 + .07 * k), h * (.40 + .06 * k), s * .15, 6)
        icon(c, "bread", x, h * .64, s * .30, 13)
        for z in (-1, 0, 1):
            t = np.linspace(0, 1, 24)
            c.shape([smooth_band(np.stack([x + z * s * .10 + 14 * np.sin(t * 6.3), h * (.44 - .20 * t)], 1), 20, 7)], rgb("FBF1D6"), 0)
    elif i == 1:                                                     # fruit bowl
        for k, a, b, q in (("banana", -.17, .40, .20), ("pear", .02, .33, .19), ("grapes", .22, .42, .17), ("apple", -.03, .47, .16), ("lemon", .13, .52, .14)):
            icon(c, k, x + a * s, b * h, q * s, 10)
        c.shape([[(x - s * .34, h * .56), (x + s * .34, h * .56), (x + s * .22, h * .78), (x - s * .22, h * .78)], disc(x, h * .80, s * .14, 22)], grad("2FB0A0", "17786E"), 12)
        for q in (-.2, 0, .2):
            c.shape([star(x + q * s, h * .665, s * .035, 0)], rgb("FFE27A"), 0)
    elif i == 2:                                                     # dairy
        c.shape([disc(x, h * .78, s * .36, 30)], rgb("9CCFE0"), 0)
        icon(c, "milk", x - s * .16, h * .50, s * .27, 11)
        icon(c, "cheese", x + s * .16, h * .64, s * .20, 11)
        icon(c, "cow", x + s * .18, h * .29, s * .13, 9)
    else:                                                            # greens
        g.rays(c, "2E9E5B", x, h * .5, 14, .9)
        icon(c, "corn", x - s * .20, h * .50, s * .24, 10)
        icon(c, "carrot", x + s * .20, h * .50, s * .23, 10)
        icon(c, "apple", x, h * .58, s * .20, 11)
        icon(c, "sun", x, h * .25, s * .10, 8)


TAGS = [("lemon", "FBF1D6"), ("fish", "FBF1D6"), ("smile", "2E9E5B"), ("glass", "BFE4F2"), ("apple", "FBF1D6"), ("bread", "FBF1D6"), ("grapes", "FBF1D6"), ("balloon", "FFE58A"),
        ("banana", "FBF1D6"), ("leaf", "FBF1D6"), ("corn", "FBF1D6"), ("pear", "FBF1D6"), ("cheese", "FBF1D6"), ("milk", "FBF1D6"), ("carrot", "FBF1D6"), ("star", "2F5FB8")]


def signs(name):
    """Top 3/4: 2 x 2 boards of 512 x 384. Bottom quarter: 2 x 8 picture tags of 128 px."""
    img = np.zeros((N, N, 3), F)
    for i in range(4):
        x, y = i % 2 * 512, i // 2 * 384
        img[y:y + 384, x:x + 512] = shrink(paint(1024, 768, lambda c, w, h, i=i: board(c, w, h, i), "7A4A2C"), 512, 384)
    for i, (k, bg) in enumerate(TAGS):
        def f(c, w, h, k=k, bg=bg):
            c.shape([[(10, 10), (w - 10, 10), (w - 10, h - 10), (10, h - 10)]], rgb(bg), 9)
            icon(c, k, w / 2, h / 2, w * .32, 7)
        x, y = i % 8 * 128, 768 + i // 8 * 128
        img[y:y + 128, x:x + 128] = shrink(paint(256, 256, f, "2E7F55"), 128, 128)
    fib, wear = fbm(name + "f", 90, oct=2), ss(.35, .9, fbm(name + "w", 9, oct=4))
    img = mix(img * (1 + .04 * fib)[..., None], rgb("E9DDBE"), wear * .16)
    save(name, img, .6 * fib, .62, k=.35, match=0)


R.update(mkt_floor=floor, mkt_tile=tiles, mkt_plaster=plaster, mkt_wicker=wicker, mkt_awning=awning, mkt_goods=goods, mkt_fresh=fresh, mkt_signs=signs)


def run(name):
    R[name](name)
