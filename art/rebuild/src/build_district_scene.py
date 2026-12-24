"""Compose the plaza sample, write art/rebuild/layout/district_sample.json and render it from the exported FBX files.
tools/rebuild/blender.sh art/rebuild/src/build_district_scene.py -- [--fast] [--layout-only] [eye] [aerial] [close] [roof]"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from build_district_kit import load, placed, T, R, V, Matrix  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402
import build_fountain  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
LAY = dd.ROOT / "art" / "rebuild" / "layout"
S_, E_, W_, N_ = 180, -90, 90, 0         # yaw that makes an asset's front look south / east / west / north
SUN = (-.80, -.38, .47)                  # towards the sun: low, camera left and a little behind the spawn

# (asset, x, y, z, yaw) in Blender studs: +y = north, away from the spawn. Spawn is at y = -38.
P = [
    ("ground_plaza", 0, 0, 0, 0), ("ground_terrace", 0, 37, 0, S_),
    ("skyline_far", 0, 100, 4, S_), ("skyline_far", 118, 6, 0, W_), ("skyline_far", -118, 6, 0, E_),
    # focal axis: gate, stairs, stairs, lane, street
    ("stairs_wide", 0, 29, 0, S_), ("stairs_wide", 0, 47, 6, S_),
    # murals: retaining walls under the houses, and the low west side that lets the sun in
    ("wall_mural_2", -14.6, 52.2, 12, S_), ("wall_mural_4", -30.6, 52.2, 12, S_), ("wall_mural_3", 14.6, 52.2, 12, S_), ("wall_mural_1", 30.6, 52.2, 12, S_),
    ("wall_mural_2", 46.6, 52.2, 12, S_), ("wall_mural_3", -46.6, 52.2, 12, S_),
    ("wall_mural_3", -45, -29, 0, E_), ("wall_mural_1", -45, -13, 0, E_), ("wall_mural_4", -45, 3, 0, E_),
    # houses on the top level
    ("bldg_c", -20.5, 55, 20.6, S_), ("bldg_d", -43.5, 56, 20.6, S_ + 4), ("bldg_a", 19.5, 55.5, 20.6, S_), ("bldg_c", 43, 56, 20.6, S_ - 4),
    # plaza level houses; the south-west one throws the long shadow over the spawn side
    ("bldg_b", -46, 24.5, 0, E_), ("bldg_d", 47, 28, 0, W_), ("bldg_b", 47.5, 7.5, 0, W_), ("bldg_a", 47, -13, 0, W_), ("bldg_a", -46.5, -47.2, 0, E_),
    ("hoop", -38.5, -7.5, 0, E_),
    ("court_fence", -38, -45, 0, N_), ("court_fence_gate", 39, -45, 0, N_), ("court_fence", 27, -45, 0, N_), ("court_fence", 45, -30, 0, W_),
    # right: the enchanted ability fountain (added below). left: tree, then the stall
    ("xmas_tree", -36.8, 5.6, 0, 215), ("xmas_gifts", -36.8, 5.6, 0, 215),
    ("market_stall", -30.5, 26.5, 0, 208),
    # parkour: box, rail, stairs, box, ramp to the lane
    ("obstacle_ac_box", 21.5, 42, 6, 90), ("roof_ramp", 31, 42.3, 6, 90), ("vault_rail", -20, 41.8, 6, 90), ("obstacle_ac_box", 38.5, 24.5, 0, 90),
    # light and wires
    ("street_lamp", -9.5, 33.5, 0, S_), ("street_lamp", 9.5, 33.5, 0, S_), ("street_lamp", -41, -19, 0, E_), ("street_lamp", 41.5, -3.5, 0, W_),
    ("power_pole", -16, 35.2, 0, 0), ("power_pole", 16, 35.2, 0, 0), ("power_cables", 0, 35.2, 0, 0),
    ("festoon_lights", 0, 58, 15, 0), ("festoon_lights", 0, 66, 14, 0),
    # greenery and seats
    ("planter_box", -13.5, 30.5, 0, S_), ("planter_box", 13.5, 30.5, 0, S_), ("street_bench", 21, 33.5, 0, S_),
    ("plant_palm", 27.5, 29.5, 0, 40), ("plant_monstera", 42, 1.6, 0, 0), ("plant_snake", 26.5, 13.6, 0, 0), ("plant_palm", -40.5, 14.0, 0, 0),
    ("plant_monstera", -17.5, 30.8, 0, 60), ("street_bench", 40.8, -20, 0, W_), ("planter_box", 41.4, -26.5, 0, W_),
    ("street_bench", -41, -27, 0, E_), ("plant_snake", -41.5, -32.5, 0, 0),
    ("crate_wood", 34.8, 28.5, 0, 12), ("plant_palm", -7.8, 43.6, 6, 30), ("plant_palm", 8.2, 43.6, 6, 80),
]

FOUNTAIN = (35.5, 9.5, 128)              # x, y, yaw: the front steps face the plaza
for _n, _x, _y, _z, _yaw, _s, _tint in build_fountain.placements():
    _p = R("Z", FOUNTAIN[2]) @ V((_x, _y, _z))
    P.append((_n, FOUNTAIN[0] + _p.x, FOUNTAIN[1] + _p.y, _z, FOUNTAIN[2] + _yaw))


def manifest(n):
    return json.loads((dd.MANIFEST_DIR / f"{n}.json").read_text())


def r3(v):
    return [round(c, 3) for c in v]


def write():
    N = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))       # Roblox -> Blender
    places, cols, lights, count, tri, parts = [], [], [], {}, {}, {}
    for i, (a, x, y, z, yaw) in enumerate(P):
        m = manifest(a)
        yaw = (yaw + 180) % 360 - 180
        count[a] = count.get(a, 0) + 1
        tri[a], parts[a] = m["tris"], len(m["parts"])
        places.append({"asset": a, "pos": r3(dd.b2r((x, y, z))), "yaw": yaw})
        M = T(x, y, z) @ R("Z", yaw)
        for c in m["colliders"]:
            rot = Matrix([c["rot"][j * 3:j * 3 + 3] for j in range(3)]) if "rot" in c else Matrix.Identity(3)
            s, e = V(c["size"]), {}
            if c.get("pitch"):
                e = {"pitch": round(-c["pitch"], 2)}
                if a != "roof_ramp":
                    raise RuntimeError("only the ramp is tilted")
            else:                                        # simple yaw-only boxes: cylinders and tilted boxes become their bounds
                s = V([sum(abs(rot[r][k]) * s[k] for k in range(3)) for r in range(3)])
            top = "floor" if a.startswith("ground") and c["size"][0] > 30 and c["size"][1] > 1 and c["size"][2] > 5 else "solid"
            cols.append({"asset": a, "index": i, "shape": "Cylinder" if a == "ability_fountain" and c["shape"] == "Cylinder" else "Block", "pos": r3(dd.b2r(M @ (N @ V(c["pos"])))), "yaw": yaw, "size": r3(s), "kind": top, **e})
            if m["extra"].get("tag"):
                cols[-1]["tag"] = m["extra"]["tag"]
        for L in m["extra"].get("lights", []):
            if a == "xmas_tree" and L["name"] not in ("star", "string0", "string2"):
                continue
            e = {"type": L.get("type", "PointLight"), "index": i, "pos": r3(dd.b2r(M @ (N @ V(L["pos"])))), "color": L["color"], "range": L["range"], "brightness": L["brightness"], "shadows": False}
            if "dir" in L:
                e["dir"] = r3(dd.b2r(M.to_3x3() @ (N @ V(L["dir"])).normalized()))
                e["angle"] = L["angle"]
            lights.append(e)
    ring = json.loads((LAY / "ffa_ring.json").read_text())
    rp = ring["placements"]
    ringparts = sum(len(manifest(p["asset"])["parts"]) for p in rp)
    total = sum(tri[a] * n for a, n in count.items())
    inst = sum(parts[a] * n for a, n in count.items())
    stats = {**{a: tri[a] for a in sorted(tri)}, "placed_total": total, "ring_total": ring["tris"]["placed_total"], "scene_total": total + ring["tris"]["placed_total"],
             "placements": len(P), "mesh_parts": inst, "ring_mesh_parts": ringparts, "scene_mesh_parts": inst + ringparts, "unique_mesh_parts": sum(parts.values())}
    s = V(SUN).normalized()
    out = {"_doc": "Court district plaza sample. Roblox axes, studs, relative to the plaza centre at ground level (= FFA ring centre). pos = asset origin (offset each MeshPart by its manifest part center); "
                   "yaw = degrees for CFrame.Angles(0, rad(yaw), 0). A collider with 'pitch' uses CFrame.new(pos) * Angles(0, rad(yaw), 0) * Angles(rad(pitch), 0, 0). "
                   "The ring itself is NOT repeated here: load the files in 'includes' at the same centre. Colliders tagged DDTraversal are the vault pieces. The spawn looks towards -Z.",
           "includes": ["ffa_ring.json"], "spawn": {"pos": [0, 0, 38], "yaw": 0}, "bounds": {"plaza": [90, 90], "deckTop": 6, "laneTop": 12, "houseLevel": 20.6},
           "sun": {"direction_to_sun": r3(dd.b2r(s)), "color": "#FFE0B4", "note": "long shadows fall from the west; the west side stays low so light reaches the ring"},
           "ringClearRadius": 25, "tris": stats, "placements": places, "colliders": cols, "lights": lights}
    (LAY / "district_sample.json").write_text(json.dumps(out, indent=1))
    print("[scene]", {k: stats[k] for k in list(stats)[-8:]}, len(cols), "colliders", len(lights), "lights")
    # nothing solid may stand in the ring's clear zone
    for c in cols:
        if c["kind"] == "floor":
            continue
        a = math.radians(c["yaw"])
        dx, dz = c["pos"][0], c["pos"][2]
        lx, lz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
        q = math.hypot(max(0, abs(lx) - c["size"][0] / 2), max(0, abs(lz) - c["size"][2] / 2))
        if q < 25:
            print("[scene] WARNING inside ring clear radius:", c["asset"], round(q, 1))


def hazed():
    """Preview stand-in for Roblox Atmosphere: far objects fade to warm haze."""
    made = {}

    def f(m):
        if m.name not in made:
            h = m.copy()
            nt = h.node_tree
            out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
            src = out.inputs["Surface"].links[0].from_socket
            cam, mr = nt.nodes.new("ShaderNodeCameraData"), nt.nodes.new("ShaderNodeMapRange")
            mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = 90, 330
            mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = .10, .80
            em, mix = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeMixShader")
            em.inputs[0].default_value = (*dd_look._lin("E9CDB4"), 1)
            nt.links.new(cam.outputs["View Distance"], mr.inputs["Value"])
            nt.links.new(mr.outputs["Result"], mix.inputs[0])
            nt.links.new(src, mix.inputs[1])
            nt.links.new(em.outputs[0], mix.inputs[2])
            nt.links.new(mix.outputs[0], out.inputs["Surface"])
            made[m.name] = h
        return made[m.name]
    return f


def assemble():
    ring = json.loads((LAY / "ffa_ring.json").read_text())
    build_fountain.tune()
    obs, hz = [], hazed()
    for a, x, y, z, yaw in P:
        for o in load(a):
            if a == "skyline_far" and not o.get("hz"):
                o.data.materials[0] = hz(o.data.materials[0])
                o["hz"] = True
        obs += placed(a, x, y, z, yaw)
        if a == "skyline_far":
            for o in obs[-len(load(a)):]:
                o.visible_shadow = False
    for p in ring["placements"]:
        x, y, z = p["pos"]
        obs += placed(p["asset"], x, -z, y, p["yaw"])
    return obs


SHOTS = {   # name: camera, target, lens, size
    "eye": ((0, -38, 6), (0, 0, 9.2), 19, (1600, 900)),
    "aerial": ((-62, -78, 62), (3, 10, 4), 32, (1600, 1000)),
    "close": ((20.5, -10.5, 5.8), (34.5, 10, 6.4), 24, (1600, 900)),
    "fountain": ((14.5, -30.2, 5.6), (34, 7.5, 7.6), 26, (1600, 900)),
    "left": ((-13, -26, 5.6), (-37, 8, 8.5), 20, (1600, 900)),
    "deck": ((9, 45.5, 17.8), (-9, 8, 2.5), 20, (1600, 900)),
}

_sky = dd_look._world


def contrast(scene, mood):
    """Same sky, less fill: the shared preview lifts shadows more than the plaza should have."""
    _sky(scene, mood)
    next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND").inputs["Strength"].default_value = .50


if __name__ == "__main__":
    dd.reset()
    dd_look._world = contrast
    write()
    if "--layout-only" not in ARGS:
        obs = assemble()
        glow = []
        for f in ("district_sample.json", "ffa_ring.json"):
            for L in json.loads((LAY / f).read_text())["lights"]:
                x, y, z = L["pos"]
                glow.append(((x, -z, y), L["color"], 90 * L["brightness"] if L["color"] in ("#7F6BFF", "#C77CFF", "#43E6D4") else 90 if L["type"] == "PointLight" else 700, .4))
        print("[scene] render objects", len(obs), "lights", len(glow))
        want = [a for a in ARGS if a in SHOTS] or ["eye", "aerial", "close", "left"]
        for n in want:
            c, t, lens, res = SHOTS[n]
            if "--fast" in ARGS:
                res = tuple(int(v * .75) for v in res)
            dd_look.render(obs, f"district_{n}", cam_from=c, cam_to=t, lens=lens, res=res, lights=glow, sun_from=SUN, ground="asphalt", exposure=.34, samples=16 if "--fast" in ARGS else 64)
