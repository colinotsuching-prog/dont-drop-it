"""Compose the rendered sky + cloud passes (art/out/sky/*.npy from render_sky.py) into the 6 Roblox
skybox faces art/sky/Skybox{Bk,Dn,Ft,Lf,Rt,Up}.png, plus Sun.png, sky.json and seam/preview images.

Every operation is a pure function of the view direction (plus the rendered passes), so faces stay
seamless: the lower hemisphere is rebuilt from the sky's own horizon colour at the same azimuth, and
cloud aerial perspective is computed from the elevation angle.
Run: python3 art/sky/src/compose_sky.py [--src art/out/sky] [--preset golden]"""
import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
FACES = {
    "Ft": ((0, 0, -1), (0, 1, 0)), "Lf": ((1, 0, 0), (0, 1, 0)), "Bk": ((0, 0, 1), (0, 1, 0)),
    "Rt": ((-1, 0, 0), (0, 1, 0)), "Up": ((0, 1, 0), (1, 0, 0)), "Dn": ((0, -1, 0), (-1, 0, 0)),
}


def face_dirs(face, n):
    f, u = (np.array(v, float) for v in FACES[face])
    r = np.cross(f, u)
    c = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(c, c)  # x left->right, y top->bottom
    d = f[None, None] + x[..., None] * r[None, None] - y[..., None] * u[None, None]
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


def cube_sample(faces, d):
    """Bilinear lookup of direction array d (...,3) in a dict of face arrays (n,n,C)."""
    n = next(iter(faces.values())).shape[0]
    out = np.zeros(d.shape[:-1] + (next(iter(faces.values())).shape[-1],), np.float32)
    best = np.full(d.shape[:-1], -np.inf)
    sel = np.empty(d.shape[:-1], object)
    for k, (f, u) in FACES.items():
        dot = d @ np.array(f, float)
        m = dot > best
        best[m] = dot[m]
        sel[m] = k
    for k, (f, u) in FACES.items():
        m = sel == k
        if not m.any():
            continue
        f_, u_ = np.array(f, float), np.array(u, float)
        r_ = np.cross(f_, u_)
        dd = d[m]
        df = dd @ f_
        x = (dd @ r_) / df
        y = -(dd @ u_) / df
        px = np.clip((x + 1) / 2 * n - 0.5, 0, n - 1)
        py = np.clip((y + 1) / 2 * n - 0.5, 0, n - 1)
        x0, y0 = np.floor(px).astype(int), np.floor(py).astype(int)
        x1, y1 = np.minimum(x0 + 1, n - 1), np.minimum(y0 + 1, n - 1)
        fx, fy = (px - x0)[:, None], (py - y0)[:, None]
        F = faces[k]
        out[m] = (F[y0, x0] * (1 - fx) * (1 - fy) + F[y0, x1] * fx * (1 - fy)
                  + F[y1, x0] * (1 - fx) * fy + F[y1, x1] * fx * fy)
    return out


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def srgb_to_lin_np(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def aces(x):
    a, b, c, d, e = 2.51, 0.03, 2.43, 0.59, 0.14
    return np.clip((x * (a * x + b)) / (x * (c * x + d) + e), 0, 1)


def to_srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(x, 1 / 2.4) - 0.055)


def s2l(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# Designed gradients (sRGB keys, interpolated in linear light). The rendered multiple-scattering sky
# only modulates luminance subtly; colour follows the owner's golden-hour reference (deep blue zenith,
# pastel lavender/pink horizon, warm peach glow toward the low sun).
PRESETS = {
    "court": dict(
        # deep blue zenith, turquoise mid sky, amber and coral at the sun: long warm light over the court
        keys=[
            (90, (30, 62, 138), (30, 62, 138)),
            (45, (52, 104, 178), (46, 92, 170)),
            (22, (128, 168, 200), (84, 128, 190)),
            (9, (248, 196, 140), (160, 160, 200)),
            (3, (255, 176, 96), (214, 170, 184)),
            (0, (255, 198, 126), (232, 188, 180)),
        ],
        side=(240, 178, 150),
        glow=[(0.80, 0.08, (255, 206, 130)), (0.36, 0.42, (255, 164, 96))],
        below=(150, 134, 146), below_dim=0.78, physical_mix=0.2,
        cloud_exposure=0.115, cloud_lit=(1.16, 0.90, 0.72), cloud_shade=(0.94, 0.92, 1.14), cloud_fog_km=48.0,
        cloud_h_km=1.8, cirrus=0.20, cirrus_tint=(255, 200, 160)),
    "golden": dict(
        keys=[  # (elevation deg, sun-side sRGB, anti-sun sRGB)
            (90, (44, 86, 166), (44, 86, 166)),
            (45, (70, 118, 196), (66, 110, 190)),
            (22, (124, 160, 214), (112, 146, 206)),
            (9, (214, 200, 206), (176, 176, 214)),
            (3, (255, 214, 176), (212, 188, 214)),
            (0, (255, 228, 196), (222, 204, 224)),
        ],
        side=(226, 196, 210),  # horizon 90 deg from the sun: pink
        glow=[(0.55, 0.09, (255, 214, 160)), (0.30, 0.38, (255, 196, 170))],  # (strength, radians, colour)
        below=(150, 162, 186), below_dim=0.82, physical_mix=0.25,
        cloud_exposure=0.12, cloud_lit=(1.06, 0.90, 0.90), cloud_shade=(1.0, 0.95, 1.08), cloud_fog_km=38.0, cloud_h_km=1.8, cirrus=0.16,
        cirrus_tint=(255, 214, 206)),
    "sunset": dict(
        # owner ref 2: muted lavender-blue zenith, pastel pink band, peach/orange glow where the sun sits
        keys=[
            (90, (70, 96, 160), (70, 96, 160)),
            (45, (104, 124, 184), (98, 116, 176)),
            (22, (170, 162, 204), (146, 146, 198)),
            (9, (238, 184, 172), (200, 170, 200)),
            (3, (255, 186, 136), (226, 180, 196)),
            (0, (255, 204, 158), (234, 198, 208)),
        ],
        side=(238, 184, 196),
        glow=[(0.85, 0.07, (255, 186, 112)), (0.40, 0.36, (255, 168, 146))],
        below=(150, 146, 178), below_dim=0.80, physical_mix=0.2,
        cloud_exposure=0.13, cloud_lit=(1.10, 0.84, 0.82), cloud_shade=(1.0, 0.92, 1.10), cloud_fog_km=34.0,
        cloud_h_km=1.8, cirrus=0.18, cirrus_tint=(255, 196, 178)),
    "day": dict(
        # crisp clear day: deep blue zenith, pale clean horizon, white cumulus
        keys=[
            (90, (28, 74, 168), (28, 74, 168)),
            (45, (50, 106, 196), (50, 104, 194)),
            (22, (94, 146, 214), (90, 142, 212)),
            (9, (150, 186, 226), (146, 182, 224)),
            (3, (196, 214, 236), (188, 208, 234)),
            (0, (210, 224, 240), (204, 220, 238)),
        ],
        side=(198, 214, 236),
        glow=[(0.35, 0.06, (255, 250, 236)), (0.14, 0.40, (236, 242, 252))],
        below=(160, 172, 192), below_dim=0.86, physical_mix=0.2,
        cloud_exposure=0.085, cloud_lit=(1.0, 1.0, 1.0), cloud_shade=(0.97, 1.0, 1.05), cloud_fog_km=45.0,
        cloud_h_km=1.8, cirrus=0.12, cirrus_tint=(250, 252, 255)),
    "overdrive": dict(
        # owner "OVERDRIVE": oil-painting alpenglow. Clear mid-blue (#6f9fd8) down to ~22 deg, then pale
        # yellow/cream, peach, and a pink-orange band right on the horizon. No clouds. Sun just setting.
        # Lower hemisphere = dark indigo so steep shaded faces pick up violet, not grey, from the cubemap.
        keys=[
            (90, (92, 140, 212), (92, 140, 212)),
            (40, (111, 159, 216), (111, 159, 216)),
            (24, (150, 184, 222), (146, 180, 222)),
            (14, (250, 236, 196), (244, 230, 200)),
            (7, (255, 206, 160), (250, 198, 166)),
            (2.5, (255, 160, 112), (248, 154, 128)),
            (0, (250, 140, 108), (240, 134, 124)),
        ],
        side=(250, 156, 124), interp="linear",
        glow=[(0.55, 0.05, (255, 196, 120)), (0.22, 0.35, (255, 170, 120))],
        below=(70, 54, 120), below_dim=0.55, physical_mix=0.0,
        cloud_exposure=0.0, cloud_lit=(1, 1, 1), cloud_shade=(1, 1, 1), cloud_fog_km=30.0, cloud_h_km=1.8,
        cirrus=0.0, cirrus_tint=(255, 200, 170)),
    "snowy": dict(
        # improved overcast: lower, darker, bluer deck with visible rolls; flat bright snow-haze horizon
        keys=[(90, (138, 148, 162), (138, 148, 162)), (30, (160, 168, 180), (158, 166, 178)),
              (8, (184, 190, 199), (182, 188, 197)), (0, (198, 203, 210), (196, 201, 208))],
        side=(196, 201, 208), glow=[(0.06, 0.7, (226, 226, 222))],
        below=(176, 182, 190), below_dim=0.94, physical_mix=0.0,
        cloud_exposure=0.0, cloud_lit=(1, 1, 1), cloud_shade=(1, 1, 1), cloud_fog_km=12.0, cloud_h_km=0.8, cirrus=0.0,
        cirrus_tint=(255, 255, 255), deck=0.30),
    "overcast": dict(
        keys=[(90, (150, 160, 172), (150, 160, 172)), (30, (168, 176, 186), (166, 174, 184)),
              (8, (186, 192, 200), (184, 190, 198)), (0, (196, 201, 207), (194, 199, 206))],
        side=(194, 199, 206), glow=[(0.08, 0.6, (230, 228, 222))],
        below=(170, 176, 184), below_dim=0.92, physical_mix=0.0,
        cloud_exposure=0.0, cloud_lit=(1, 1, 1), cloud_shade=(1, 1, 1), cloud_fog_km=12.0, cloud_h_km=0.8, cirrus=0.0,
        cirrus_tint=(255, 255, 255), deck=0.22),
}


def periodic_dir_noise(d, scale, seed, octaves=4):
    """Smooth 3D value noise evaluated on direction-derived coordinates (seam-free on the cube)."""
    rng = np.random.default_rng(seed)
    P = 64
    lat = rng.random((P, P, P)).astype(np.float32)
    acc = np.zeros(d.shape[:-1], np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        p = d * scale * (2 ** o) + 17.0 * o
        i0 = np.floor(p).astype(int)
        t = p - i0
        t = t * t * (3 - 2 * t)
        v = 0.0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = ((t[..., 0] if dx else 1 - t[..., 0]) * (t[..., 1] if dy else 1 - t[..., 1])
                         * (t[..., 2] if dz else 1 - t[..., 2]))
                    v = v + w * lat[(i0[..., 0] + dx) % P, (i0[..., 1] + dy) % P, (i0[..., 2] + dz) % P]
        acc += amp * v
        tot += amp
        amp *= 0.5
    return acc / tot


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default="art/out/sky")
    ap.add_argument("--preset", default="golden")
    ap.add_argument("--dst", default="art/rebuild/sky")
    ap.add_argument("--size", type=int, default=1024)
    ap.add_argument("--az", type=float, default=None)
    ap.add_argument("--el", type=float, default=None)
    a = ap.parse_args()
    P = dict(PRESETS[a.preset])
    src, dst = ROOT / a.src, ROOT / a.dst
    dst.mkdir(parents=True, exist_ok=True)
    sun = json.loads((ROOT / "art/rebuild/sky/sun.json").read_text())
    az_d = a.az if a.az is not None else sun["azimuthDeg"]
    el_d = a.el if a.el is not None else sun["elevationDeg"]
    az_r, el_r = math.radians(az_d), math.radians(el_d)
    S = np.array([math.sin(az_r) * math.cos(el_r), math.sin(el_r), -math.cos(az_r) * math.cos(el_r)])
    S /= np.linalg.norm(S)
    sky = {k: np.load(src / f"sky_{k}.npy")[..., :3] for k in FACES} if (src / "sky_Ft.npy").exists() else None
    has_clouds = P["cloud_exposure"] > 0 and all((src / f"clouds_{k}.npy").exists() for k in FACES)
    cl = {k: np.load(src / f"clouds_{k}.npy") for k in FACES} if has_clouds else None
    n = int(a.size) if sky is None else sky["Ft"].shape[0]
    sun_flat = np.array([S[0], 0, S[2]]) / np.hypot(S[0], S[2])
    keys = P["keys"]

    def gradient(d):
        """Designed sky colour (linear) for directions d (...,3), above the horizon."""
        el = np.degrees(np.arcsin(np.clip(d[..., 1], -1, 1)))
        hx = np.hypot(d[..., 0], d[..., 2])
        caz = (d[..., 0] * sun_flat[0] + d[..., 2] * sun_flat[2]) / np.maximum(hx, 1e-6)
        ws = ((1 + caz) / 2) ** 2.2  # sun side weight
        wside = np.clip(1 - np.abs(caz), 0, 1) ** 1.5  # 90 deg off the sun
        e = np.clip(el, 0, 90)
        col = np.zeros(d.shape[:-1] + (3,))
        # piecewise-linear in elevation with smoothstep blending between keys
        for (e1, s1, a1), (e0, s0, a0) in zip(keys[:-1], keys[1:]):
            m = (e <= e1) & (e >= e0)
            t = (smoothstep(e0, e1, e[m]) if P.get("interp", "smooth") == "smooth"
                 else np.clip((e[m] - e0) / (e1 - e0), 0, 1))[..., None]  # linear: no plateaus at keys
            lo = s2l(s0) * ws[m][..., None] + s2l(a0) * (1 - ws[m][..., None])
            hi = s2l(s1) * ws[m][..., None] + s2l(a1) * (1 - ws[m][..., None])
            col[m] = lo * (1 - t) + hi * t
        # pink band on the horizon 90 degrees off the sun
        hb = (1 - smoothstep(0, 14, e)) * wside * 0.55
        col = col * (1 - hb[..., None]) + s2l(P["side"]) * hb[..., None]
        # forward-scattering glow around the sun
        cth = np.clip(d @ S, -1, 1)
        th = np.arccos(cth)
        for st, rad, c in P["glow"]:
            col = col + s2l(c) * (st * np.exp(-th / rad))[..., None]
        return col

    phys_norm = 1.0
    if sky is not None and P["physical_mix"] > 0:  # one global normaliser (per-face would break seams)
        rs = np.random.default_rng(0).standard_normal((20000, 3))
        rs[:, 1] = np.abs(rs[:, 1])
        rs /= np.linalg.norm(rs, axis=1, keepdims=True)
        lum0 = cube_sample(sky, rs) @ np.array([0.2126, 0.7152, 0.0722])
        phys_norm = float(np.median(lum0 / np.maximum(gradient(rs) @ np.array([0.2126, 0.7152, 0.0722]), 1e-6)))
    out = {}
    for k in FACES:
        d = face_dirs(k, n)
        y = d[..., 1]
        hd = d.copy()
        hd[..., 1] = np.maximum(hd[..., 1], 0.0)
        flat = hd[..., 1] < 1e-4
        hd[flat, 1] = 0.0
        hd /= np.maximum(np.linalg.norm(hd, axis=-1, keepdims=True), 1e-9)
        col = gradient(hd)  # below the horizon this is the horizon colour at the same azimuth
        if sky is not None and P["physical_mix"] > 0:
            # subtle physical luminance modulation from the rendered multiple-scattering sky
            ph = cube_sample(sky, hd)
            lum = ph @ np.array([0.2126, 0.7152, 0.0722])
            ref = gradient(hd) @ np.array([0.2126, 0.7152, 0.0722])
            ratio = np.clip(lum / np.maximum(ref, 1e-6), 1e-3, 1e3)
            ratio = ratio / phys_norm
            col = col * (ratio ** P["physical_mix"])[..., None]
        # lower hemisphere: dimmed, cooler snow haze
        t = smoothstep(0.0, 0.5, -y)[..., None]
        bl = np.clip(smoothstep(0.004, -0.06, y), 0, 1)[..., None]
        below = col * P["below_dim"] * (1 - t) + s2l(P["below"]) * t
        col = col * (1 - bl) + below * bl
        # ---- clouds (rendered HDR, tonemapped separately) with aerial perspective toward the gradient
        if cl is not None:
            c = cl[k]
            al = np.clip(c[..., 3:4], 0, 1)
            un = c[..., :3] / np.maximum(al, 1e-4)
            disp = srgb_to_lin_np(to_srgb(aces(un * P["cloud_exposure"])))
            # golden-hour grade: sunlit cloud tops go pink-peach, shaded undersides lavender (ref 1)
            cl_l = disp @ np.array([0.2126, 0.7152, 0.0722])
            lit = smoothstep(0.25, 0.8, cl_l)[..., None]
            disp = disp * (np.array(P["cloud_lit"]) * lit + np.array(P["cloud_shade"]) * (1 - lit))
            dist = P["cloud_h_km"] / np.maximum(y, 0.01)
            fog = (1 - np.exp(-dist / P["cloud_fog_km"]))[..., None]
            disp = disp * (1 - fog * 0.85) + col * fog * 0.85
            col = col * (1 - al) + disp * al
        # ---- sparse high cirrus (thin, wind-stretched), only well above the horizon
        if P["cirrus"] > 0:
            pl = d / np.maximum(d[..., 1:2], 0.05)
            q = np.stack([pl[..., 0] * 0.35 + pl[..., 2] * 0.12, pl[..., 2] * 1.4 - pl[..., 0] * 0.2,
                          pl[..., 0] * 0.1 + pl[..., 2] * 0.1], -1)
            nz = periodic_dir_noise(q, 0.9, 7, 5)
            ci = smoothstep(0.56, 0.80, nz) * smoothstep(0.10, 0.32, y) * (1 - smoothstep(0.7, 0.95, y))
            ci = (ci * P["cirrus"])[..., None]
            col = col * (1 - ci) + s2l(P["cirrus_tint"]) * ci
        # ---- overcast: mottled stratus deck (darker rolls, brighter thin spots), fading into the haze
        if P.get("deck", 0) > 0:
            pl = d / np.maximum(d[..., 1:2], 0.04)
            q = np.stack([pl[..., 0] * 0.5, pl[..., 2] * 0.5, pl[..., 0] * 0.13 - pl[..., 2] * 0.21], -1)
            nz = periodic_dir_noise(q, 1.1, 11, 6)
            rolls = periodic_dir_noise(q * np.array([0.6, 2.2, 1.0]), 1.3, 12, 3)
            m = (nz - 0.5) * 1.2 + (rolls - 0.5) * 0.6
            fade = smoothstep(0.03, 0.35, y)[..., None]
            col = col * (1 + P["deck"] * m[..., None] * fade)
        out[k] = col

    # ---- tonemap (ACES fit) + sRGB, 8-bit with blue-noise-free triangular dither (kills banding)
    rng = np.random.default_rng(3)
    imgs = {}
    for k, col in out.items():
        v = to_srgb(col)  # gradient is authored in display-referred linear
        v = v * 255 + (rng.random(v.shape) - rng.random(v.shape))
        im = np.clip(np.round(v), 0, 255).astype(np.uint8)
        imgs[k] = im
        Image.fromarray(im).save(dst / f"Skybox{k}.png", optimize=True)

    # ---- seam check: compare each face's edge row against the neighbour's edge row (same directions)
    worst = 0.0
    edges = []
    for k in FACES:
        d = face_dirs(k, n)
        for name, sl in (("top", (0, slice(None))), ("bottom", (n - 1, slice(None))),
                         ("left", (slice(None), 0)), ("right", (slice(None), n - 1))):
            dirs = d[sl]
            # step just across the edge
            f = np.array(FACES[k][0], float)
            across = dirs - f * 0  # outward: push slightly beyond the face boundary
            if name == "top":
                push = np.array(FACES[k][1], float)
            elif name == "bottom":
                push = -np.array(FACES[k][1], float)
            elif name == "left":
                push = -np.cross(f, np.array(FACES[k][1], float))
            else:
                push = np.cross(f, np.array(FACES[k][1], float))
            nb = across + push * (2.0 / n)
            nb /= np.linalg.norm(nb, axis=-1, keepdims=True)
            here = imgs[k][sl].astype(float)
            there = cube_sample({kk: v.astype(np.float32) for kk, v in imgs.items()}, nb)
            diff = np.abs(here - there).mean()
            edges.append((k, name, round(float(diff), 2)))
            worst = max(worst, diff)
    # interior reference: mean abs difference between adjacent interior rows (natural gradient)
    ref = np.mean([np.abs(np.diff(imgs[k].astype(float), axis=0)).mean() for k in FACES])

    # ---- unfolded cross (Roblox layout: Up above Ft? we lay out Lf Ft Rt Bk row in viewing order)
    s = n // 4
    small = {k: Image.fromarray(v).resize((s, s), Image.LANCZOS) for k, v in imgs.items()}
    cross = Image.new("RGB", (4 * s, 3 * s), (0, 0, 0))
    # turning right from Ft: Ft -> Lf -> Bk -> Rt (Roblox's Lf is +X, to the right of the -Z front)
    for col_i, k in enumerate(["Rt", "Ft", "Lf", "Bk"]):
        cross.paste(small[k], (col_i * s, s))
    # Up: top edge->Lf, right->Ft, so rotate CW to put Ft at its bottom; Dn: right->Ft, rotate CCW
    cross.paste(small["Up"].rotate(-90), (s, 0))
    cross.paste(small["Dn"].rotate(90), (s, 2 * s))
    dr = ImageDraw.Draw(cross)
    for col_i, k in enumerate(["Rt", "Ft", "Lf", "Bk"]):
        dr.text((col_i * s + 6, s + 6), k, fill=(255, 255, 0))
    dr.text((s + 6, 6), "Up", fill=(255, 255, 0))
    dr.text((s + 6, 2 * s + 6), "Dn", fill=(255, 255, 0))
    rd = ROOT / "renders/materials"
    rd.mkdir(parents=True, exist_ok=True)
    tag = "" if a.preset == "golden" else f"_{a.preset}"
    cross.save(rd / f"sky_cross{tag}.png")

    # ---- equirect preview (azimuth 0 = -Z centre, increasing to the right = turning right)
    W, H = 1600, 800
    lon = (np.arange(W) + 0.5) / W * 2 * np.pi - np.pi
    lat = np.pi / 2 - (np.arange(H) + 0.5) / H * np.pi
    LO, LA = np.meshgrid(lon, lat)
    dd = np.stack([np.sin(LO) * np.cos(LA), np.sin(LA), -np.cos(LO) * np.cos(LA)], -1)
    pano = cube_sample({k: v.astype(np.float32) for k, v in imgs.items()}, dd)
    Image.fromarray(np.clip(pano, 0, 255).astype(np.uint8)).save(rd / f"sky_pano{tag}.png")

    print(f"seam: worst edge mean-abs diff {worst:.2f} (interior adjacent-row diff {ref:.2f}) /255")
    print("edges:", edges)
    return worst, ref


if __name__ == "__main__":
    main()
