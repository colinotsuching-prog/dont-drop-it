"""Check art/rebuild/layout/court_district.json (with ffa_ring.json) without Blender or Studio. Exit code 1 on any failure.
Run: python3 tools/rebuild/check_lobby.py [--packs]"""
import hashlib
import json
import math
import struct
import sys
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
R = ROOT / "art/rebuild"
D, RING = (json.loads((R / f"layout/{n}.json").read_text()) for n in ("court_district", "ffa_ring"))
H = D["hooks"]
fails = []


def check(name, ok, info=""):
    print(("ok   " if ok else "FAIL ") + name, info)
    if not ok:
        fails.append(name)


def man(a):
    return json.loads((R / f"manifest/{a}.json").read_text())


# ---- colliders as yawed boxes
class Box:
    def __init__(s, c):
        s.c, (s.x, s.y, s.z), (s.w, s.h, s.d) = c, c["pos"], c["size"]
        a = math.radians(c["yaw"])
        s.cos, s.sin = math.cos(a), math.sin(a)
        s.name = c["asset"]
        if c.get("pitch"):                                  # treat a ramp as its bounds
            p = math.radians(abs(c["pitch"]))
            s.h, s.d = s.h * math.cos(p) + s.d * math.sin(p), s.d * math.cos(p) + s.h * math.sin(p)

    def local(s, x, z):
        dx, dz = x - s.x, z - s.z
        return dx * s.cos - dz * s.sin, dx * s.sin + dz * s.cos

    def dist(s, x, z):
        a, b = s.local(x, z)
        return math.hypot(max(0, abs(a) - s.w / 2), max(0, abs(b) - s.d / 2))

    def spans(s, y0, y1):
        return s.y - s.h / 2 < y1 and s.y + s.h / 2 > y0

    def hits(s, cx, cz, w, d, yaw=0):                       # separating axis test against another rectangle
        a = math.radians(yaw)
        q = ((math.cos(a), -math.sin(a)), (math.sin(a), math.cos(a)))
        p = ((s.cos, -s.sin), (s.sin, s.cos))
        for ax in (*q, *p):
            r = sum(abs(ax[0] * u[0] + ax[1] * u[1]) * e / 2 for u, e in ((q[0], w), (q[1], d), (p[0], s.w), (p[1], s.d)))
            if abs((s.x - cx) * ax[0] + (s.z - cz) * ax[1]) >= r - 1e-6:
                return False
        return True


ALL = [Box(c) for c in D["colliders"] + RING["colliders"]]
SOLID = [b for b in ALL if b.c["kind"] != "floor"]
FLOOR = [b for b in ALL if b.c["kind"] == "floor"]
EDGE = [b for b in SOLID if b.name == "boundary"]


def free(name, x, z, w, d, y0, y1, yaw=0):
    hit = sorted({b.name for b in SOLID if b.spans(y0, y1) and b.hits(x, z, w, d, yaw)})
    check(f"free of solids: {name}", not hit, hit or "")


def floor(name, x, z, w, d, want=(0, .15)):
    bad = 0
    for i in range(9):
        for j in range(9):
            px, pz = x + (i / 8 - .5) * w, z + (j / 8 - .5) * d
            tops = [b.y + b.h / 2 for b in FLOOR if b.dist(px, pz) == 0]
            bad += not any(want[0] <= t <= want[1] for t in tops)
    check(f"floor under: {name}", bad == 0, f"{bad} of 81 points missing" if bad else "")


# ---- files, indices, budget
used = {p["asset"] for p in D["placements"]} | {p["asset"] for p in RING["placements"]}
miss = [a for a in sorted(used) if not (R / f"manifest/{a}.json").exists()]
check("every placed asset has a manifest", not miss, miss or f"{len(used)} assets")
M = {a: man(a) for a in used}
miss = [p["fbx"] for m in M.values() for p in m["parts"] if not (ROOT / p["fbx"]).exists()]
check("every part has its FBX", not miss, miss or "")
tri = sum(M[p["asset"]]["tris"] for p in D["placements"] + RING["placements"])
big = max((p["tris"], p["key"]) for m in M.values() for p in m["parts"])
check("triangles at most 300000", tri <= 300000, tri)
check("every mesh under 20000 triangles", big[0] < 20000, big)
check("light indices valid", all(0 <= L["index"] < len(D["placements"]) for L in D["lights"]) and all(0 <= L["index"] < len(RING["placements"]) for L in RING["lights"]), f"{len(D['lights'])} + {len(RING['lights'])}")
check("collider indices match assets", all(c["asset"] == "boundary" or q["placements"][c["index"]]["asset"] == c["asset"] for q in (D, RING) for c in q["colliders"]), f"{len(D['colliders'])} + {len(RING['colliders'])}")

# ---- hooks: names, bounds, positions against the brief (lobby = layout - 5.75 in z)
check("hook names", sorted(p["name"] for p in H["pads"]) == sorted(p["name"] for p in H["boards"]) == ["A1", "A2", "A3", "B1", "B2", "B3"]
      and {q["name"] for q in H["leaderboards"]} == {"StreakDisplay", "LeaderboardDisplay", "PlaytimeDisplay"} and len(H["circuit"]) == 5)
out = D["bounds"]["outline"]


def inside(x, z):
    n, r = len(out), False
    for i in range(n):
        (ax, az), (bx, bz) = out[i], out[i - 1]
        if (az > z) != (bz > z) and x < (bx - ax) * (z - az) / (bz - az) + ax:
            r = not r
    return r


pts = [(q["name"], q["pos"]) for k in ("pads", "boards", "leaderboards", "circuit") for q in H[k]] + [(k, H[k]["pos"]) for k in ("vendor", "favoriteBoard", "leaderboardPrompt")] + [("training", H["training"]["center"])]
bad = [n for n, p in pts if not inside(p[0], p[2])]
check("hooks inside the outline", not bad, bad or len(pts))
LEN = {"1": 12.6, "2": 16.1, "3": 19.5}
ZC = {"1": 54.1, "2": 85.1, "3": 118.4}
WB = {"1": 16.1, "2": 20.7, "3": 26.4}
for p in H["pads"]:
    m = p["name"][1]
    check(f"pad {p['name']} position", abs(abs(p["pos"][0]) - 16.1) < .01 and abs(p["pos"][2] - 5.75 - ZC[m]) < .01 and 0 <= p["pos"][1] <= .5, p["pos"])
    free(f"pad {p['name']}", p["pos"][0], p["pos"][2], 13.9, LEN[m], .3, 9)
    floor(f"pad {p['name']}", p["pos"][0], p["pos"][2], 13.9, LEN[m])
for b in H["boards"]:
    check(f"board {b['name']} faces the lane", abs(abs(b["pos"][0]) - 24.3) < .01 and b["pos"][1] == 6.7 and b["yaw"] == (90 if b["pos"][0] > 0 else -90))
    s = -1 if b["pos"][0] > 0 else 1
    free(f"in front of board {b['name']}", b["pos"][0] + s * 4.02, b["pos"][2], 7.96, WB[b["name"][1]], 2.35, 15.5)
free("18 stud centre lane", 0, 95, 18, 94, .3, 11)
s = D["spawn"]["pos"]
free("spawn", s[0], s[2], 7, 7, .3, 12)
floor("spawn", s[0], s[2], 7, 7)
v = H["vendor"]
a = math.radians(v["yaw"])
f = (-math.sin(a), -math.cos(a))
free("vendor stand", v["pos"][0], v["pos"][2], 2, 1.4, .3, 6, v["yaw"])
c0 = 3.25 + .1                                              # vendor to counter front
free("9 studs in front of the stall", v["pos"][0] + f[0] * (c0 + 4.5), v["pos"][2] + f[1] * (c0 + 4.5), 10, 9, .3, 9, v["yaw"])
floor("stall front", v["pos"][0] + f[0] * (c0 + 4.5), v["pos"][2] + f[1] * (c0 + 4.5), 6, 6)
p = H["leaderboardPrompt"]["pos"]
free("leaderboard prompt", p[0], p[2], 5, 5, .3, 8)
q = H["favoriteBoard"]["pos"]
free("favourite prompt", q[0], q[2] - 5, 6, 6, .3, 8)
for L in H["leaderboards"] + [H["favoriteBoard"]]:
    x, y, z = L["pos"]
    free(f"view of {L.get('name', 'favourite board')}", x, z - 6.5, 12.9, 11, 2.3, 16)
t = H["training"]["center"]
free("training court", t[0], t[2], 33.3, 52.9, t[1] + .2, 23)
floor("training court", t[0], t[2], 33.3, 52.9)
free("training gate way", -46.5, t[2], 5, 9, .3, 9)
for c in H["circuit"]:
    x, y, z = c["pos"]
    free(f"checkpoint {c['name']}", x, z, 4, 4, .3, 8)
    floor(f"checkpoint {c['name']}", x, z, 4, 4)
    check(f"checkpoint {c['name']} within 150 of the lobby origin", math.dist((x, y, z - 5.75), (0, 0, 0)) < 150)
low = [(b.name, round(b.dist(0, 0), 2)) for b in SOLID if b.name not in {p["asset"] for p in RING["placements"]} and b.dist(0, 0) < 25]
check("ring clear radius 25", not low, low or "")
for b in ALL:
    if b.c.get("tag") == "DDTraversal":
        base = max(e.y + e.h / 2 for e in ALL if e.dist(b.x, b.z) == 0 and e.y + e.h / 2 < b.y)
        check(f"vault piece {b.name} at {b.x:.0f},{b.z:.0f}", .5 <= b.y + b.h / 2 - base <= 5.1, f"top {b.y + b.h / 2 - base:.2f} above its floor")

# ---- floodlight masts: tall, outside the ring, clear of everything else and of the view from the spawn
masts = [(i, q) for i, q in enumerate(RING["placements"]) if q["asset"] == "ring_mast"]
check("two to four masts, one spot light each, no shadows", 2 <= len(masts) <= 4 and all([(L["type"], L.get("shadows")) for L in RING["lights"] if L["index"] == i] == [("SpotLight", False)] for i, _ in masts), len(masts))
top = max(a["center"][1] + a["size"][1] / 2 for a in M["ring_mast"]["parts"])
check("mast 24 to 28 studs tall, under 3000 triangles", 24 <= top <= 28 and M["ring_mast"]["tris"] < 3000, (round(top, 1), M["ring_mast"]["tris"]))
for i, q in masts:
    x, _, z = q["pos"]
    mine = [b for b, c in zip(ALL[len(D["colliders"]):], RING["colliders"]) if c["asset"] == "ring_mast" and c["index"] == i]
    hit = sorted({b.name for m in mine for b in SOLID if b not in mine and b.spans(m.y - m.h / 2, m.y + m.h / 2) and b.hits(m.x, m.z, m.w, m.d, m.c["yaw"])})
    check(f"mast at {x:.0f},{z:.0f} touches no other solid", bool(mine) and not hit, hit or f"{len(mine)} blocks")
    foot = min(mine, key=lambda m: m.y)
    near = min((round(b.dist(x, z) - foot.w / 2, 1), b.name) for b in SOLID if b not in mine and b.name != "boundary" and b.spans(.5, 5))
    check(f"mast at {x:.0f},{z:.0f} outside the ring and the 18 stud lanes", math.hypot(x, z) > 30 and abs(x) > 12, f"{math.hypot(x, z):.0f} from the centre, nearest solid {near}")
    a = math.radians(q["yaw"])
    aim = (-math.sin(a) * -x - math.cos(a) * -z) / math.hypot(x, z)     # asset front is -Z in Roblox
    check(f"mast at {x:.0f},{z:.0f} faces the ring", aim > .99, round(aim, 3))
    u = (x - s[0], z - (s[2] + 12))
    check(f"mast at {x:.0f},{z:.0f} not in the middle of the spawn camera", abs(math.degrees(math.atan2(u[0], -u[1]))) > 20, f"{math.degrees(math.atan2(u[0], -u[1])):.0f} degrees")
check("about 20 lights", len(D["lights"]) + len(RING["lights"]) <= 22, len(D["lights"]) + len(RING["lights"]))

# ---- boundary: flood from the spawn past everything except the boundary itself
check("boundary at least 30 high", all(b.y + b.h / 2 >= 30 and b.y - b.h / 2 <= 0 for b in EDGE), len(EDGE))
seen, todo, esc = {(0, 22)}, deque([(0, 22)]), False
while todo:
    x, z = todo.popleft()
    for n in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)):
        if n in seen:
            continue
        if any(b.dist(*n) == 0 for b in EDGE):
            continue
        if abs(n[0]) > 130 or abs(n[1]) > 200:
            esc = True
            continue
        seen.add(n)
        todo.append(n)
check("boundary closed", not esc, f"{len(seen)} square studs inside")
hole = [n for n in seen if not any(b.dist(*n) < .01 and b.y + b.h / 2 > -.2 for b in ALL if b.name != "boundary")] if not esc else []
check("something solid to stand on everywhere inside", not hole, hole[:6])
# ground level walk with a 1.2 stud radius body, everything above knee height blocks
walk, todo = {(0, 22)}, deque([(0, 22)])
block = [b for b in SOLID if b.spans(1.0, 5.0)]
while todo:
    x, z = todo.popleft()
    for n in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)):
        if n not in walk and n in seen and not any(b.dist(*n) < 1.2 for b in block):
            walk.add(n)
            todo.append(n)
goals = [(q["name"], q["pos"]) for q in H["pads"] + H["circuit"]] + [("training", t), ("prompt", p), ("stall front", [v["pos"][0] + f[0] * 7, 0, v["pos"][2] + f[1] * 7]), ("ring centre", [0, 0, 0])]
lost = [n for n, g in goals if min(math.dist((g[0], g[2]), w) for w in walk) > 2]
check("walkable from the spawn", not lost, lost or f"{len(goals)} goals")

def glb(f):
    """What is really inside a packed file: mesh name -> triangles, and [(texture hash, width)]."""
    raw = f.read_bytes()
    n = struct.unpack("<I", raw[12:16])[0]
    j, blob = json.loads(raw[20:20 + n]), raw[28 + n:]
    tris = {q["name"]: sum(j["accessors"][r["indices"]]["count"] // 3 for r in j["meshes"][q["mesh"]]["primitives"]) for q in j["nodes"] if "mesh" in q}
    tex = []
    for im in j.get("images", []):
        v = j["bufferViews"][im["bufferView"]]
        png = blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        tex.append((hashlib.md5(png).hexdigest(), struct.unpack(">I", png[16:20])[0]))
    return tris, tex


if "--packs" in sys.argv:
    # the packer joins all plain painted parts of an asset into one, so parts are compared through their "from" list
    n, tex, count = {}, set(), {}
    for tag in ("district", "props", "fountain"):
        j = json.loads((R / f"pack/{tag}.json").read_text())
        inside_glb = {}
        for g in j["packs"]:
            f = R / "pack" / g["file"]
            size = f.stat().st_size
            tris, images = glb(f)
            check(f"{g['file']} under 20 MB", size < 20e6, f"{size / 1e6:.1f} MB, {len(tris)} parts, {len(images)} textures")
            inside_glb.update(tris)
            tex |= set(images)
        for q in j["assets"]:
            n.setdefault(q["name"], []).append(tag)
            if q["name"] in used:
                src = {a["material"]: a for a in M[q["name"]]["parts"]}
                ok = sorted(m for a in q["parts"] for m in a["from"]) == sorted(src)
                for a in q["parts"] if ok else []:
                    ps = [src[m] for m in a["from"]]
                    ok &= a["tris"] == sum(p["tris"] for p in ps) == inside_glb.get(a["key"])
                    for i in range(3):
                        lo, hi = min(p["center"][i] - p["size"][i] / 2 for p in ps), max(p["center"][i] + p["size"][i] / 2 for p in ps)
                        ok &= abs(a["center"][i] - (lo + hi) / 2) < .03 and abs(a["size"][i] - (hi - lo)) < .03
                count[q["name"]] = len(q["parts"])
                if not ok:
                    check(f"pack {tag} is current for {q['name']}", False)
    inst = sum(count.get(p["asset"], 0) for p in D["placements"] + RING["placements"])
    check("mesh parts at most 550", inst <= 550, inst)
    check("different textures at most 90", len(tex) <= 90, f"{len(tex)}, {sum(w == 1024 for _, w in tex)} of them 1024")
    check("every used asset packed exactly once", all(len(n.get(a, [])) == 1 for a in used), [(a, n.get(a)) for a in used if len(n.get(a, [])) != 1] or len(used))
    check("no unused asset in the district pack", not [a for a, w in n.items() if "district" in w and a not in used], [a for a, w in n.items() if "district" in w and a not in used])
print(f"\n{len(fails)} failures", fails)
sys.exit(bool(fails))
