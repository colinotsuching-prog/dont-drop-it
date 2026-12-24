"""Copy of check_room.py for the Living Room: Loft.lua's three rail spans and two pads replace the single rail box, and
the recessed library, nook, windows and log stores count as intended openings (their collision plane stays flat and invisible).

Does the visible room fit its gameplay collision? Reads the exported FBX files, not the build scripts.

    tools/rebuild/blender.sh tools/rebuild/check_room.py -- [Room] [layout.json] [--verbose]
    (defaults: Classroom art/rebuild/layout/classroom.json; also writes .locks/collision_<room>.json, the machine-readable boxes)

Per box: `top` = share of the top face with visible geometry within TOL, `side` = the same for the worst playable side,
`out` = furthest any visible surface leans past a playable side. A side is playable when a player could stand in front of it.
Then: uncovered solids over 0.4 studs inside the play space, floor height, and stacked floor layers closer than 0.03."""
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/rebuild/src"))
import bpy  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from build_district_kit import load, T, R, V, Matrix  # noqa: E402
import dd  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
pos = [a for a in ARGS if not a.startswith("--")]
ROOM = pos[0] if pos else "Living Room"
LAYOUT = ROOT / (pos[1] if len(pos) > 1 else f"art/rebuild/layout/{ROOM.lower().replace(' ', '_')}.json")
VERB = "--verbose" in ARGS
TOL, TALL, RELIEF = .15, .40, .55
RECESS = {"Front plaster wall", "Left window boundary"}
BURIED = {"Back cabinet", "Interior partition", "Return post"}          # tops hidden under the worktop / deck
OPEN = {"Gallery bookcase", "Return post", "Low cabinet", "Studio display", "Dining back", "Rear gallery rail safety", "Fixed cubby storage", "Fixed wall storage", "Tall classroom bookcase"}      # shelving: fronts are allowed gaps between items


def boxes(room):
    s = (ROOT / "src/shared/CollisionData.lua").read_text()
    d = json.loads(re.search(r"\[==\[(.*)\]==\]", s, re.S).group(1))
    (ROOT / ".locks").mkdir(exist_ok=True)
    (ROOT / f".locks/collision_{room.lower().replace(' ', '_')}.json").write_text(json.dumps(d[room], indent=1))
    out = []
    for i, b in enumerate(d[room]):
        if b.get("rotation") and any(abs(a) > 1e-4 for a in b["rotation"]) or abs(b.get("yaw") or 0) > 1e-4:
            raise SystemExit(f"box {i} {b['name']} is rotated: this checker only handles upright boxes")
        if b["name"] == "Rear gallery rail safety":
            for x0, x1 in ((-22, 13.07), (-34.7, -32), (23.07, 34.7)):
                out.append(dict(i=i, name=b["name"], c=V(((x0 + x1) / 2, 16.4, 18.08)), h=V(((x1 - x0) / 2, .33, 2)), floor=False))
            continue
        x, y, z = b["p"]
        sx, sy, sz = b["s"]
        out.append(dict(i=i, name=b["name"], c=V((x, -z, y)), h=V((sx / 2, sz / 2, sy / 2)), floor=b.get("floor")))
    return out


def world():
    """Every triangle of the placed map in Blender axes: (vertex list, triangles, owner name per triangle)."""
    vs, fs, own = [], [], []
    for p in json.loads(LAYOUT.read_text())["placements"]:
        x, y, z = p["pos"]
        m = T(x, -z, y) @ R("Z", p["yaw"]) @ Matrix.Scale(p.get("scale", 1), 4)
        for o in load(p["asset"]):
            b = len(vs)
            vs += [m @ v.co for v in o.data.vertices]
            o.data.calc_loop_triangles()
            for t in o.data.loop_triangles:
                fs.append(tuple(b + i for i in t.vertices))
                own.append((p["asset"], o["mat"]))
    return vs, fs, own


dd.reset()
B = boxes(ROOM)
VS, FS, OWN = world()
TREE = BVHTree.FromPolygons(VS, FS)
walls = [b for b in B if b["h"].z > 6 and min(b["h"].x, b["h"].y) < .6]
ceil = max((b for b in B if not b["floor"] and b["h"].z < .6), key=lambda b: b["c"].z)
floor = next(b for b in B if b["floor"])
lo = V((max(b["c"].x + b["h"].x for b in walls if b["h"].y > b["h"].x and b["c"].x < 0), max(b["c"].y + b["h"].y for b in walls if b["h"].x > b["h"].y and b["c"].y < 0), 0))
hi = V((min(b["c"].x - b["h"].x for b in walls if b["h"].y > b["h"].x and b["c"].x > 0), min(b["c"].y - b["h"].y for b in walls if b["h"].x > b["h"].y and b["c"].y > 0), ceil["c"].z - ceil["h"].z))
print(f"[room] {ROOM}: {len(B)} boxes, {len(FS)} visible triangles, play space x {lo.x:.2f}..{hi.x:.2f} y {lo.y:.2f}..{hi.y:.2f} z 0..{hi.z:.2f}")


def near(p, n, tol=TOL):
    """Signed distance of the first visible surface along -n, looking from tol outside p. None = nothing within tol either way."""
    q = p + n * tol
    for _ in range(3):
        h = TREE.ray_cast(q, -n, 2 * tol + 1e-4)
        if h[0] is None:
            return None
        if abs(h[1].dot(n)) > .3:
            return tol - h[3]
        q = h[0] - n * 1e-3
    return None


def grid(c, u, v, hu, hv, n=9):
    k = 1 - .12 / max(hu, .15) if hu > .3 else .5
    j = 1 - .12 / max(hv, .15) if hv > .3 else .5
    return [c + u * hu * k * (2 * a / (n - 1) - 1) + v * hv * j * (2 * b / (n - 1) - 1) for a in range(n) for b in range(n)]


def playable(b, ax, s):
    """Could an avatar stand in front of this side, i.e. is there about 1.6 studs of free floor there?"""
    p = b["c"].copy()
    p[ax] += s * (b["h"][ax] + .9)
    o = 1 - ax
    if not (lo[0] + .1 < p[0] < hi[0] - .1 and lo[1] + .1 < p[1] < hi[1] - .1):
        return False
    for q in B:
        if q is b or q in walls or q["floor"] or q is ceil:
            continue
        if all(abs(p[a] - q["c"][a]) < q["h"][a] + .05 for a in (0, 1)) and q["c"].z + q["h"].z > b["c"].z - b["h"].z:
            return False
    return True


bad, rows = [], []
for b in B:
    r = {"box": b}
    if b in walls or b is ceil or b["floor"]:
        ax = 2 if (b is ceil or b["floor"]) else (0 if b["h"].x < b["h"].y else 1)
        n = V((0, 0, 0))
        n[ax] = (1 if b["floor"] else -1) if ax == 2 else (-1 if b["c"][ax] > 0 else 1)
        c = b["c"] + n * b["h"][ax]
        o = [a for a in range(3) if a != ax]
        u, v = V((0, 0, 0)), V((0, 0, 0))
        u[o[0]], v[o[1]] = 1, 1
        pts = [p for p in grid(c, u, v, b["h"][o[0]], b["h"][o[1]], 31) if all(lo[a] - .01 <= p[a] <= hi[a] + .01 for a in o)]
        if b["floor"]:
            pts = [p for p in pts if not any(all(abs(p[a] - q["c"][a]) <= q["h"][a] + .5 for a in (0, 1)) for q in B if q not in walls and not q["floor"] and q["c"].z - q["h"].z < 1.9)]
        d = [near(p, n, .5) for p in pts]
        hit = [q for q in d if q is not None]
        r["top"], r["out"] = sum(abs(q) <= TOL for q in hit) / len(pts), max(hit)
        r["note"] = f"covered {len(hit) / len(pts):.0%}, relief up to {max(hit):.2f}"
        ok = r["top"] > (.40 if b["name"] in RECESS else .60) if not b["floor"] else r["top"] > .99
    else:
        X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
        leg = "leg" in b["name"].lower()
        top = b["c"] + Z * b["h"].z
        d = [near(p, Z) for p in grid(top, X, Y, b["h"].x, b["h"].y)]
        r["top"] = 1.0 if leg or b["name"] in BURIED else sum(q is not None for q in d) / len(d)
        side, out = 1.0, 0.0
        for ax in (0, 1):
            for s in (-1, 1):
                if not playable(b, ax, s):
                    continue
                n = V((0, 0, 0))
                n[ax] = s
                u = Y if ax == 0 else X
                c = b["c"] + n * b["h"][ax]
                d = [near(p, n) for p in grid(c, u, Z, b["h"][1 - ax], b["h"].z)]
                share = sum(q is not None for q in d) / len(d)
                if share < side:
                    side, r["face"] = share, "xy"[ax] + "-+"[s > 0]
                    r["miss"] = [tuple(round(a, 1) for a in p) for p, q in zip(grid(c, u, Z, b["h"][1 - ax], b["h"].z), d) if q is None][:14]
                # anything leaning out past the side, over the box's own height and width
                for p in grid(c, u, Z, b["h"][1 - ax], b["h"].z, 13):
                    h = TREE.ray_cast(p + n * .8, -n, .8)
                    if h[0] is not None and not OWN[h[2]][0].startswith("lvg_rug"):
                        g = .8 - h[3]
                        if h[0].z > 11.5 and b["h"].z > 6 or any(q is not b and not q["floor"] and h[0].z < q["c"].z and all(abs(h[0][a] - q["c"][a]) < q["h"][a] + TOL for a in (0, 1)) for q in B):
                            continue        # braces overhead, brackets under a worktop
                        if any(q["floor"] and abs(h[0].z - q["c"].z) < q["h"].z + TOL for q in B):
                            continue
                        if g > out and not any(q is not b and not q["floor"] and all(abs(h[0][a] - q["c"][a]) < q["h"][a] + TOL for a in range(3)) for q in B):
                            out, r["who"] = g, OWN[h[2]]
        r["side"], r["out"] = side, out
        need = .5 if leg else .4 if "rail" in b["name"] else .55 if b["name"] in OPEN else .80
        ok = r["top"] >= .9 and side >= need and out <= TOL
    r["ok"] = ok
    rows.append(r)
    if not ok:
        bad.append(r)

groups = {}
for r in rows:
    groups.setdefault(r["box"]["name"], []).append(r)
for n, g in groups.items():
    print(f"[fit] {n:26s} x{len(g):3d}  ok {sum(r['ok'] for r in g):3d}  top>={min(r['top'] for r in g):.2f}" +
          (f"  side>={min(r['side'] for r in g):.2f}  out<={max(r['out'] for r in g):.2f}" if "side" in g[0] else f"  {g[0]['note']}"))
for r in bad if VERB else bad[:12]:
    b = r["box"]
    print(f"[MISFIT] #{b['i']} {b['name']} at {tuple(round(q, 2) for q in b['c'])} " + str({k: (round(v, 2) if isinstance(v, float) else v) for k, v in r.items() if k != "box"}))

# ---- visible solids that a player could walk into without collision
solid = [b for b in B if b not in walls and not b["floor"] and b is not ceil]


def covered(p):
    return any(abs(p.x - b["c"].x) <= b["h"].x + TOL and abs(p.y - b["c"].y) <= b["h"].y + TOL for b in solid)


def behind(p):
    """Between a tall case and the wall: closer than an avatar is wide."""
    for b in solid:
        for ax in (0, 1):
            o = 1 - ax
            if b["h"].z > 1.7 and abs(p[o] - b["c"][o]) < b["h"][o] + TOL and (hi[ax] - p[ax] if b["c"][ax] > 0 else p[ax] - lo[ax]) < 1.7 and abs(b["c"][ax]) + b["h"][ax] > abs((hi if b["c"][ax] > 0 else lo)[ax]) - 1.7:
                return True
    return False


loose, over = {}, {}
for f, o in zip(FS, OWN):
    a, b, c = (VS[i] for i in f)
    for p in (a, b, c, (a + b + c) / 3, (a + b) / 2, (b + c) / 2, (a + c) / 2):
        if not (lo.x + RELIEF < p.x < hi.x - RELIEF and lo.y + RELIEF < p.y < hi.y - RELIEF and TALL < p.z < hi.z):
            continue
        if covered(p) or behind(p):
            continue
        if p.z >= 11.5:
            over[o[0]] = min(over.get(o[0], 99), p.z)
        else:
            q = loose.setdefault(o[0], [0, p])
            q[0] += 1
print("[loose] visible solids over 0.4 with no collision:", {k: (v[0], tuple(round(c, 2) for c in v[1])) for k, v in loose.items()} or "none")
print("[overhead] decoration without collision, lowest point:", {k: round(v, 2) for k, v in over.items()})

# ---- floor
z = [near(V((lo.x + .3 + (hi.x - lo.x - .6) * i / 60, lo.y + .3 + (hi.y - lo.y - .6) * j / 60, 0)), V((0, 0, 1)), .39) for i in range(61) for j in range(61)]
main = [VS[i].z for f, o in zip(FS, OWN) if o[1].endswith("_floor") for i in f]
print(f"[floor] main floor z {min(main):.4f}..{max(main):.4f}, collision top {floor['c'].z + floor['h'].z:.4f}, highest rug or trim {max(q for q in z if q is not None):.3f}")
close = {}
for i in range(140):
    for j in range(160):
        p = V((lo.x + .1 + (hi.x - lo.x - .2) * (i + .37) / 140, lo.y + .1 + (hi.y - lo.y - .2) * (j + .41) / 160, .39))
        last, own = None, None
        for _ in range(8):
            h = TREE.ray_cast(p, V((0, 0, -1)), 1)
            if h[0] is None:
                break
            if h[1].z > .9:
                if last is not None and last - h[0].z < .03 and own != OWN[h[2]]:
                    close[(own, OWN[h[2]])] = min(close.get((own, OWN[h[2]]), 9), last - h[0].z)
                last, own = h[0].z, OWN[h[2]]
            p = h[0] - V((0, 0, 1e-4))
print("[floor] layers closer than 0.03:", close or "none")
print(f"[room] RESULT {'PASS' if not bad and not loose and not close else 'FAIL'}: {len(rows) - len(bad)}/{len(rows)} boxes fit, {len(loose)} loose assets, {len(close)} close layers")
