"""Compose the full outdoor lobby, write art/rebuild/layout/court_district.json and render it from the packed GLB files (run pack_kit.py first).
tools/rebuild/blender.sh art/rebuild/src/build_lobby_scene.py -- [--fast] [--layout-only] [spawn aerial gate matchstreet training fountain ...]
Positions are Blender studs around the plaza centre: x right, y = -layout z (north, away from the spawn), z up."""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from build_district_kit import CATALOG, Kit, load, placed, T, R, V, Matrix  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402
import build_fountain  # noqa: E402
import build_district_scene as D  # noqa: E402
import build_lobby_assets as A  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
LAY = dd.ROOT / "art" / "rebuild" / "layout"
S_, E_, W_, N_ = 180, -90, 90, 0
SUN = (-.74, -.40, .56)
SPAWN = (0, -21.85, 1)
FOUNTAIN = (38.2, 6.0, 119)
STALL = (-36.0, 4.5, -126)

P = [(n, 0, 0, 0, 0) for n in ("lobby_ground", "lobby_north", "lobby_street", "lobby_training", "lobby_row_training", "lobby_dress")]
P += [
    # four quarters round one centre, (0, -38): a closed ring of city
    ("lobby_skyline", 0, 127, 0, S_), ("lobby_skyline", 165, -38, 0, W_), ("lobby_skyline", -165, -38, 0, E_), ("lobby_skyline", 0, -203, 0, N_),
    ("lobby_gate", 0, A.WALLY, 0, N_),
    ("lobby_row_west", -31, -95, 0, E_), ("lobby_row_east", 31, -95, 0, W_),
    # houses on the hill, then the plaza level ones
    ("lobby_house_c1", -20.5, 55, 20.6, S_), ("lobby_house_d1", -43.5, 56, 20.6, S_ + 4), ("lobby_house_a1", 19.5, 55.5, 20.6, S_), ("lobby_house_c2", 43, 56, 20.6, S_ - 4),
    ("lobby_house_b1", -48.6, 35.6, 0, E_), ("lobby_house_d2", 47.5, 28, 0, W_), ("lobby_house_b2", 48, 7.5, 0, W_), ("lobby_house_a2", 47.5, -13, 0, W_), ("lobby_house_c1", 48, -35.4, 0, W_),
    ("lobby_stall", STALL[0], STALL[1], 0, STALL[2]),
    ("xmas_tree", -25.0, 30.8, 0, 200), ("xmas_gifts", -25.0, 30.8, 0, 180),
    # vault pieces
    ("lobby_vault_box", 21.5, 42, 6, 90), ("lobby_vault_rail", -21, 41.8, 6, 90), ("lobby_vault_rail", -33.5, -27.5, 0, 40), ("lobby_vault_box", 35.0, -30.5, 0, -25), ("lobby_vault_box", 33.0, 25.5, 0, 35),
]
for m, y, _, _ in A.PADS:
    P += [(f"lobby_board_{m}", -24.3, y, 0, E_), (f"lobby_board_{m}", 24.3, y, 0, W_)]
for _n, _x, _y, _z, _yaw, _s, _tint in build_fountain.placements():
    _p = R("Z", FOUNTAIN[2]) @ V((_x, _y, _z))
    P.append((_n, FOUNTAIN[0] + _p.x, FOUNTAIN[1] + _p.y, _z, FOUNTAIN[2] + _yaw))

# play space outline (x, layout z), clockwise from the north-west lane end. Invisible walls stand just outside it.
EDGE = [(-62.6, -53.2), (-6.5, -53.2), (-6.5, -81.0), (6.5, -81.0), (6.5, -53.2), (62.6, -53.2), (62.6, -46.6), (47.8, -46.6), (47.8, 47.5), (30.6, 47.5), (30.6, 142.6),
        (-30.6, 142.6), (-30.6, 47.5), (-48.6, 47.5), (-48.6, 42.0), (-84.6, 42.0), (-84.6, -26.0), (-48.8, -26.0), (-48.8, -46.6), (-62.6, -46.6)]
WALL_H, WALL_T = 64, 2


def r3(v):
    return [round(c, 3) for c in v]


def lay(x, y, z=0.0):
    return r3((x, z, -y))


def hooks():
    pads, boards = [], []
    for m, y, _, _ in A.PADS:                               # the hall turned 180 degrees: bank A is now on +x
        for side, s in (("A", 1), ("B", -1)):
            yaw = 90 if s > 0 else -90
            pads.append({"name": f"{side}{m}", "pos": lay(s * 16.1, y, .06), "yaw": yaw})
            boards.append({"name": f"{side}{m}", "pos": lay(s * 24.3, y, 6.7), "yaw": yaw})
    sy = A.WALLY + .45
    leader = [{"name": n, "pos": lay(A.BAYS[i][0], sy, A.BAYS[i][3]), "yaw": 0} for n, i in (("LeaderboardDisplay", 0), ("StreakDisplay", 1), ("PlaytimeDisplay", 2))]
    yaw = (STALL[2] + 180) % 360 - 180
    v = T(*STALL[:2]) @ R("Z", STALL[2]) @ V((0, -3.25, 0))
    f = R("Z", FOUNTAIN[2]) @ V((0, 9.6, 0))
    s = R("Z", STALL[2]) @ V((0, 5.5, 0))
    return {"pads": pads, "boards": boards, "leaderboards": leader, "leaderboardPrompt": {"pos": lay(A.BAYS[0][0], A.WALLY + 4.5, 4)},
            "vendor": {"pos": lay(v.x, v.y, .05), "yaw": yaw}, "favoriteBoard": {"pos": lay(A.BAYS[3][0], sy, A.BAYS[3][3]), "yaw": 0},
            "training": {"center": lay(A.CX, A.CY, .05), "yaw": 0},
            "circuit": [{"name": "Training gate", "pos": lay(-41.5, A.CY, 3)}, {"name": "Balloon stand", "pos": lay(STALL[0] + s.x, STALL[1] + s.y, 3)}, {"name": "Rainbow steps", "pos": lay(0, 27.0, 3)},
                        {"name": "Ability fountain", "pos": lay(FOUNTAIN[0] + f.x, FOUNTAIN[1] + f.y, 3)}, {"name": "Match street", "pos": lay(0, -92, 3)}]}


def manifest(n):
    return json.loads((dd.MANIFEST_DIR / f"{n}.json").read_text())


def write():
    N = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    places, cols, lights, tri, parts = [], [], [], {}, {}
    for i, (a, x, y, z, yaw) in enumerate(P):
        m = manifest(a)
        yaw = (yaw + 180) % 360 - 180
        tri[a], parts[a] = m["tris"], len(m["parts"])
        places.append({"asset": a, "pos": r3(dd.b2r((x, y, z))), "yaw": round(yaw, 3)})
        M = T(x, y, z) @ R("Z", yaw)
        for c in m["colliders"]:
            s = V(c["size"])
            e = {}
            if c.get("pitch"):
                e = {"pitch": round(-c["pitch"], 2)}
            elif "rot" in c and "dyaw" not in c:
                rot = Matrix([c["rot"][j * 3:j * 3 + 3] for j in range(3)])
                s = V([sum(abs(rot[r][k]) * s[k] for k in range(3)) for r in range(3)])
            # a wide slab a player stands on is a floor: ground sheets, terrace levels
            level = a in ("lobby_ground", "lobby_street", "lobby_training") and s[1] == 2 or a == "lobby_north" and s[0] > 90
            cols.append({"asset": a, "index": i, "shape": "Cylinder" if a == "ability_fountain" and c["shape"] == "Cylinder" else "Block",
                         "pos": r3(dd.b2r(M @ (N @ V(c["pos"])))), "yaw": round((yaw + c.get("dyaw", 0) + 180) % 360 - 180, 3), "size": r3(s), "kind": "floor" if level else "solid", **e})
            if m["extra"].get("tag"):
                cols[-1]["tag"] = m["extra"]["tag"]
        for L in m["extra"].get("lights", []):
            if a == "xmas_tree" and L["name"] != "star":
                continue
            e = {"type": L.get("type", "PointLight"), "index": i, "pos": r3(dd.b2r(M @ (N @ V(L["pos"])))), "color": L["color"], "range": L["range"], "brightness": L["brightness"], "shadows": False}
            if "dir" in L:
                e["dir"], e["angle"] = r3(dd.b2r(M.to_3x3() @ (N @ V(L["dir"])).normalized())), L["angle"]
            lights.append(e)
    n = len(EDGE)
    for i in range(n):                                       # boundary: overlapping boxes just outside the outline
        (ax, az), (bx, bz) = EDGE[i], EDGE[(i + 1) % n]
        dx, dz = bx - ax, bz - az
        q = math.hypot(dx, dz)
        ox, oz = dz / q, -dx / q                             # outward for a clockwise outline seen from above (z down the page)
        cols.append({"asset": "boundary", "shape": "Block", "pos": r3(((ax + bx) / 2 + ox * WALL_T / 2, WALL_H / 2 - 2, (az + bz) / 2 + oz * WALL_T / 2)), "yaw": 0.0,
                     "size": r3((abs(dx) + 2 * WALL_T if abs(dx) > .01 else WALL_T, WALL_H, abs(dz) + 2 * WALL_T if abs(dz) > .01 else WALL_T)), "kind": "solid"})
    ring = json.loads((LAY / "ffa_ring.json").read_text())
    ringtri = sum(manifest(p["asset"])["tris"] for p in ring["placements"])
    ringparts = sum(len(manifest(p["asset"])["parts"]) for p in ring["placements"])
    total, inst = sum(tri[p[0]] for p in P), sum(parts[p[0]] for p in P)
    s = V(SUN).normalized()
    stats = {**{a: tri[a] for a in sorted(tri)}, "placed_total": total, "ring_total": ringtri, "scene_total": total + ringtri, "placements": len(P), "mesh_parts": inst,
             "ring_mesh_parts": ringparts, "scene_mesh_parts": inst + ringparts, "unique_mesh_parts": sum(parts.values())}
    out = {"_doc": "Full outdoor lobby. Roblox axes, studs, relative to the plaza centre at ground level (= FFA ring centre); lobby coordinates = these + (0, 0, -5.75). pos = asset origin (offset each MeshPart by its "
                   "manifest part center); yaw = degrees for CFrame.Angles(0, rad(yaw), 0). A collider with 'pitch' uses CFrame.new(pos) * Angles(0, rad(yaw), 0) * Angles(rad(pitch), 0, 0). Cylinder colliders use Y-up sizes. "
                   "The ring is NOT repeated here: load the files in 'includes' at the same centre. Rows with asset 'boundary' are invisible walls with no model. Pads are flat paint on ground at y = 0 (paint top .06, collider top .05).",
           "includes": ["ffa_ring.json"], "spawn": {"pos": [0, 1, 21.85], "yaw": 0},
           "bounds": {"plaza": [90, 90], "deckTop": 6, "laneTop": 12, "houseLevel": 20.6, "outline": [list(p) for p in EDGE]},
           "sun": {"direction_to_sun": r3(dd.b2r(s)), "color": "#FFE0B4", "note": "late afternoon from the south-west, about 34 degrees up; houses west of the training court stay one storey so the court is lit"},
           "ringClearRadius": 25, "hooks": hooks(), "tris": stats, "placements": places, "colliders": cols, "lights": lights}
    (LAY / "court_district.json").write_text(json.dumps(out, indent=1))
    print("[scene]", {k: stats[k] for k in list(stats)[-8:]}, len(cols), "colliders", len(lights), "lights")


# ------------------------------------------------------------------ preview
def person(x, y, yaw=0, shirt="metal_blue"):
    """5.6 stud stand-in, preview only."""
    k = Kit(3)
    k.push(T(x, y, 0) @ R("Z", yaw))
    for s in (-1, 1):
        k.box("metal_navy", (.95, .95, 2.0), (s * .5, 0, 1.05), bev=.12)
        k.box("stucco_cream", (.85, .9, 1.95), (s * 1.48, 0, 3.0), bev=.12)
    k.box(shirt, (2.0, 1.0, 2.0), (0, 0, 3.05), bev=.12)
    k.box("stucco_cream", (1.25, 1.25, 1.25), (0, 0, 4.75), bev=.3)
    k.box("wood_dark", (1.4, 1.4, .55), (0, -.05, 5.35), bev=.2)
    k.pop()
    return dd_look.prepare(k.object("person"), tuple(dd.MATERIALS))


def screens(h):
    """Preview stand-ins for the live boards, so pictures show what the frames are for."""
    k = Kit(4)
    for b in h["boards"]:
        w = {"1": 16.1, "2": 20.7, "3": 26.4}[b["name"][1]]
        for zz, ww, hh in ((6.7, w, 8.7), (13.8, 9.2, 3.4)):
            k.push(T(b["pos"][0], -b["pos"][2], zz) @ R("Z", b["yaw"]))
            k.box("metal_navy", (ww, .04, hh), bev=0)
            for i in range(int(b["name"][1]) * 2 if hh > 5 else 0):
                q = (i + .5) / (int(b["name"][1]) * 2) - .5
                k.box("court_blue" if q > 0 else "metal_red", (2.4, .1, 2.4), (q * ww * .9, .02, .6))
            if hh < 5:
                k.box("plastic_white", (4.6, .1, 1.3))
            k.pop()
    for b in h["leaderboards"]:
        k.push(T(b["pos"][0], -b["pos"][2], b["pos"][1]))
        for i in range(5):
            k.box("metal_navy", (11.4, .1, 1.5), (0, 0, 3.0 - i * 1.9))
        k.box("plastic_white", (7, .1, 1.1), (0, 0, 5.4))
        k.pop()
    p = h["favoriteBoard"]["pos"]
    k.box("metal_navy", (14.5, .46, 7.8), (p[0], -p[2], p[1]))
    k.box("metal_yellow", (9, .1, 1.4), (p[0], -p[2] + .26, p[1] + 1))
    return dd_look.prepare(k.object("screens"), tuple(dd.MATERIALS))


FOV = 18 / (math.tan(math.radians(35)) * 16 / 9)              # lens for 70 degrees vertical at 16:9
WIDE = (1600, 900)
SHOTS = {
    "spawn": ((0, SPAWN[1] - 11.5, 9.0), (0, SPAWN[1] + 6, 5.6), FOV, WIDE),
    "aerial": ((-150, -62, 98), (-6, -40, 0), 26, (1600, 1000)),
    "aerial2": ((96, 60, 88), (-8, -34, 0), 24, (1600, 1000)),
    "gate": ((7, -17.5, 6.4), (-1, -46, 9.6), 15, WIDE),
    "matchstreet": ((-1.5, -48.5, 7.5), (1.5, -110, 7), 18, WIDE),
    "streetback": ((2, -138, 8), (0, -46, 9), 18, WIDE),
    "training": ((-33.0, -12.5, 6.6), (-70, -5, 7.4), 17, WIDE),
    "court": ((-56, 16, 8.5), (-72, -24, 5), 17, WIDE),
    "fountain": ((21.5, -11.5, 6.4), (38.6, 6.6, 7.0), 21, WIDE),
    "stall": ((-20.5, -9.5, 6), (-37, 5.4, 6.4), 22, WIDE),
    "deck": ((0, 48.5, 18.4), (0, -30, 1), 18, WIDE),
}


def check_rects(obs, h):
    """Every live rectangle: rays from a 9 x 7 grid straight out for 6 studs must meet no model, and a flat panel must sit behind."""
    for o in obs:
        bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    rows = [(b["name"], b["pos"], b["yaw"], {"1": 16.1, "2": 20.7, "3": 26.4}[b["name"][1]], 8.7) for b in h["boards"]]
    rows += [(b["name"] + "Mode", [b["pos"][0], 13.8, b["pos"][2]], b["yaw"], 9.2, 3.4) for b in h["boards"]]
    rows += [(b["name"], b["pos"], b["yaw"], 12.9, 13.9) for b in h["leaderboards"]] + [("Favorite", h["favoriteBoard"]["pos"], 0, 14.5, 7.8)]
    bad = 0
    for name, p, yaw, w, hh in rows:
        M = T(p[0], -p[2], p[1]) @ R("Z", yaw)
        front, back = [], set()
        for i in range(9):
            for j in range(7):
                a = M @ V(((i / 8 - .5) * w * .995, 0, (j / 6 - .5) * hh * .995))
                d = (M.to_3x3() @ V((0, 1, 0))).normalized()
                hit = bpy.context.scene.ray_cast(deps, a + d * .001, d, distance=6)
                if hit[0]:
                    front.append((hit[4].name, round((hit[1] - a).length, 2)))
                hit = bpy.context.scene.ray_cast(deps, a, -d, distance=3)
                back.add(round((hit[1] - a).length, 2) if hit[0] else None)
        bad += bool(front) or len(back) != 1 or None in back
        print("[rect]", name, "clear" if not front else f"BLOCKED {front[:3]}", "panel behind at", back)
    print("[rect] failures", bad)
    for o in obs:
        bpy.context.scene.collection.objects.unlink(o)


NEON = {"bulb_warm": ("E3B277", 2.2), "window_warm": ("B97A3C", 1.5), "glow_violet": ("B25CFF", 1.6), "glow_teal": ("2FE6D0", 1.6), "glow_gold": ("FFC94A", 1.6)}     # as build_kit.luau


def from_packs(tags=("district", "props", "fountain")):
    """Fill the loader with the packed GLB parts, placed by the numbers in the pack JSON: pictures show the files that get uploaded."""
    for tag in tags:
        j = json.loads((dd.ROOT / f"art/rebuild/pack/{tag}.json").read_text())
        got = {}
        for g in j["packs"]:
            old = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=str(dd.ROOT / "art/rebuild/pack" / g["file"]))
            for o in set(bpy.data.objects) - old:
                if o.type == "MESH":
                    got[o.name] = o
        for a in j["assets"]:
            out = []
            for p in a["parts"]:
                o = got[p["key"]]
                me = o.data
                c = p["center"]
                me.transform(T(c[0], -c[2], c[1]) @ o.matrix_world)
                m = me.materials[0]
                if p["material"] in NEON:
                    hx, e = NEON[p["material"]]
                    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
                    b.inputs["Base Color"].default_value = b.inputs["Emission Color"].default_value = (*dd_look._lin(hx), 1)
                    b.inputs["Emission Strength"].default_value = e
                q = bpy.data.objects.new(p["key"] + "_packed", me)
                q["dd_look"], q["mat"] = True, p["material"]
                bpy.data.objects.remove(o)
                out.append(q)
            CATALOG[a["name"]] = out


def glow():
    out = []
    for f in ("court_district.json", "ffa_ring.json"):
        for L in json.loads((LAY / f).read_text())["lights"]:
            x, y, z = L["pos"]
            out.append(((x, -z, y), L["color"], 90 * L["brightness"] if L["color"] in ("#7F6BFF", "#C77CFF", "#43E6D4") else 110 * L["brightness"] / 1.5 if L["type"] == "PointLight" else 700, .4))
    return out


if __name__ == "__main__":
    dd.reset()
    dd_look._world = D.contrast
    write()
    if "--layout-only" not in ARGS:
        D.P = P
        h = hooks()
        from_packs()
        obs = D.assemble()
        for o in obs:
            if o.name.startswith("lobby_skyline"):
                o.visible_shadow = False
        if "--rects" in ARGS:
            check_rects(obs, h)
        me = person(0, SPAWN[1], 0)
        extra = [screens(h), person(h["vendor"]["pos"][0], -h["vendor"]["pos"][2], h["vendor"]["yaw"], "metal_yellow")]
        g = glow()
        print("[scene] render objects", len(obs), "lights", len(g))
        for n in [a for a in ARGS if a in SHOTS] or ["spawn", "aerial", "gate", "matchstreet", "training", "fountain"]:
            c, t, lens, res = SHOTS[n]
            fast = "--fast" in ARGS
            dd_look.render(obs + extra + ([me] if n in ("spawn", "aerial") else []), f"lobby_{n}", cam_from=c, cam_to=t, lens=lens, res=tuple(int(v * .6) for v in res) if fast else res,
                           lights=g, sun_from=SUN, ground=None, exposure=.34, samples=12 if fast else 64)
