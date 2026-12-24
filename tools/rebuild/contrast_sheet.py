"""Does the red balloon stand out? Lab distance (CIE76) between the balloon and what is right behind it.

    python3 tools/rebuild/contrast_sheet.py <folder of name.png + name_mask.png> <sheet.png>

Body = median balloon colour. Ring = pixels just outside its outline, out to half its radius (string included).
mean = average distance of the ring. sector = the weakest eighth of the ring, by its mean colour distance.
close = share of ring pixels nearer than GOAL. A view passes when mean and sector both reach GOAL."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

GOAL = 35


def lab(a):
    a = a.astype(float) / 255
    a = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
    x = a @ np.array([[.4124, .2126, .0193], [.3576, .7152, .1192], [.1805, .0722, .9505]]) / np.array([.9505, 1, 1.089])
    f = np.where(x > .008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def main(folder, out):
    tiles, fail = [], 0
    for m in sorted(Path(folder).glob("*_mask.png")):
        name = m.name[:-9]
        im = Image.open(m.with_name(name + ".png")).convert("RGB")
        alpha = Image.open(m).convert("RGBA").getchannel("A")
        a = np.asarray(alpha) > 128
        if a.sum() < 60:
            print(f"[contrast] {name:14s} balloon hidden: move it")
            fail += 1
            continue
        ys, xs = np.nonzero(a)
        rad = np.sqrt(a.sum() / np.pi)
        grow = lambda r: np.asarray(alpha.point(lambda v: 255 * (v > 8)).filter(ImageFilter.MaxFilter(2 * max(1, round(r)) + 1))) > 0
        ring = grow(rad * .5) & ~grow(1.5)
        L = lab(np.asarray(im))
        body = np.median(L[a], 0)
        d = np.linalg.norm(L - body, axis=-1)
        yy, xx = np.nonzero(ring)
        k = ((np.arctan2(yy - ys.mean(), xx - xs.mean()) + np.pi) / (2 * np.pi) * 8).astype(int) % 8
        sec = [np.linalg.norm(L[yy[k == i], xx[k == i]].mean(0) - body) for i in range(8) if (k == i).any()]
        mean, low, close = d[ring].mean(), min(sec), (d[ring] < GOAL).mean()
        ok = mean >= GOAL and low >= GOAL
        fail += not ok
        line = f"{name}  mean {mean:.0f}  sector {low:.0f}  close {close:.0%}  {'ok' if ok else 'LOW'}"
        print("[contrast]", line, " body Lab", body.round().astype(int).tolist(), f"radius {rad:.0f}px")
        dr = ImageDraw.Draw(im)
        dr.rectangle((0, 0, im.width, 34), fill=(20, 24, 40))
        dr.text((12, 5), line, fill=(255, 255, 255), font_size=22)
        tiles.append(im)
    w, h = tiles[0].size
    sheet = Image.new("RGB", (w * 2, h * ((len(tiles) + 1) // 2)), (20, 24, 40))
    for i, t in enumerate(tiles):
        sheet.paste(t, (i % 2 * w, i // 2 * h))
    sheet.save(out)
    print(f"[contrast] {'PASS' if not fail else 'FAIL'}: {len(tiles)} views, goal {GOAL}, sheet {out}")


if __name__ == "__main__":
    main(*sys.argv[1:3])
