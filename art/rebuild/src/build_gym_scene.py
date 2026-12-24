"""Lay out the Gym, write art/rebuild/layout/gym.json and render it from the exported FBX files.
tools/rebuild/blender.sh art/rebuild/src/build_gym_scene.py -- [--layout-only] [--fast] [eye] [corner] [stands] [high] [detail1] [detail2] [play] [contrast]
Lighting copies what the game will do: one sun, one flat indoor ambient, and exactly the light rows in the JSON."""
import json
import math
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from build_district_kit import load, T, R, V, Matrix  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = dd.ROOT / "art/rebuild/layout/gym.json"
# Roblox ClockTime 10 and Latitude 86.7 give this sun (same formula as the Classroom): 23 degrees up, over the guard-rail stand.
SUN = V((.50, -.773, .39))
SKY = ("gym_town",)
FZ, CZ = -.01, 35.0
TRUSS = (-37.2, -18.6, 0, 18.6, 37.2)
LAMPS = [(x, y) for x in (-27.9, -9.3, 9.3, 27.9) for y in (-17, 17)]

# (asset, x, y, z, yaw, scale) Blender studs, authoring scale (the game scales the finished map by 1.08 or by mode)
P = [(a, 0, 0, 0, 0, 1) for a in ("gym_floor_main", "gym_wall_side", "gym_wall_score", "gym_wall_rose", "gym_glass_side", "gym_glass_score", "gym_glass_rose", "gym_ceiling",
                                  "gym_stand_benches", "gym_stand_frame", "gym_lockers", "gym_ballroom", "gym_trophies", "gym_dress_score", "gym_dress_rose", "gym_ropes", "gym_sconces")]
P += [(a, 0, 0, 0, 180, 1) for a in ("gym_wall_side", "gym_glass_side", "gym_stand_benches", "gym_stand_frame", "gym_sconces")]
P += [("gym_truss", x, 0, 0, 0 if i % 2 else 180, 1) for i, x in enumerate(TRUSS)]
P += [("gym_lamp", x, y, CZ, 40 * i, 1) for i, (x, y) in enumerate(LAMPS)]
P += [("gym_pennants", x, 0, 0, y, 1) for x, y in ((-18.6, 0), (18.6, 180))]
RAILS = (-44, -16, 12, 44)
P += [("gym_stand_rail", x, 0, 0, 0, 1) for x in RAILS] + [("gym_stand_rail", x, 0, 0, 180, 1) for x in RAILS]
P += [("gym_guard", x, -33.72, 0, 0, 1) for x in (-28, 0, 28)]
P += [("gym_hoop", 51.45, 0, 0, 0, 1), ("gym_hoop", -51.45, 0, 0, 180, 1)]
P += [("gym_mats", sx * 50.3, sy * 41.5, 0, 0 if sx * sy > 0 else 180, 1) for sx in (-1, 1) for sy in (-1, 1)]
P += [("gym_town", 0, 62, -4, 0, 1), ("gym_town", 0, -62, -4, 180, 1), ("gym_town", 70, 0, -4, -90, 1), ("gym_town", -70, 0, -4, 90, 1)]


def lights():
    out = []
    d = -SUN.normalized()
    for n, x in enumerate((-27.9, 9.3, 46.4)):
        out.append(dict(type="SpotLight", name="Clerestory morning", pos=(x, -48.6, 21), dir=tuple(d), angle=80, range=60, brightness=1.1, color="#FFE6C2", shadows=n == 1))
    for i, (x, y) in enumerate(LAMPS):
        out.append(dict(type="SpotLight", name="High bay", pos=(x, y, CZ - 10.9), dir=(0, 0, -1), angle=96, range=36, brightness=1.15, color="#FFD6A0", shadows=i in (1, 6)))
    for s in (-1, 1):
        for x in (-37.2, 0, 37.2):
            out.append(dict(type="PointLight", name="Stand sconce", pos=(x, s * 46.8, 13.6), range=22, brightness=2.6, color="#FFC888", shadows=False))
    out.append(dict(type="PointLight", name="Trophy light", pos=(-56.4, 17.4, 6.4), range=14, brightness=2.3, color="#FFE2B4", shadows=False))
    out.append(dict(type="PointLight", name="Locker light", pos=(54.6, 17.4, 8.2), range=15, brightness=1.8, color="#FFD6A0", shadows=False))
    out.append(dict(type="PointLight", name="Ball bay light", pos=(56.4, -17.4, 8.0), range=15, brightness=1.8, color="#FFD6A0", shadows=False))
    for s in (-1, 1):
        out.append(dict(type="SpotLight", name="Hoop wall wash", pos=(s * 40, 0, 27), dir=(s * .78, 0, -.62), angle=100, range=44, brightness=1.7, color="#FFDCA8", shadows=False))
    out.append(dict(type="PointLight", name="Sun bounce", pos=(-4, -6, 3.4), range=40, brightness=.5, color="#FFD2A0", shadows=False))
    return out


PRESET = {
    "_doc": "Suggested Gym row for the kit lighting. Colours are RGB 0-255. Sun direction from ClockTime and Latitude matches 'sun' below.",
    "Fixture": [255, 199, 130], "Ambient": [72, 71, 88], "Outdoor": [140, 150, 178], "ClockTime": 10.0, "Latitude": 86.7, "Brightness": 3.4, "Exposure": .1,
    "Saturation": .08, "Contrast": .12, "Tint": [255, 249, 238], "SunTint": [255, 200, 130], "Softness": .10, "Specular": .6, "Diffuse": .22,
    "Bloom": .32, "BloomThreshold": 1.2, "BloomSize": 24, "Rays": .08,
    "Air": {"Density": .24, "Offset": .1, "Haze": 1.3, "Glare": .35, "Color": [226, 214, 196], "Decay": [120, 118, 140]}}


def manifest(n):
    return json.loads((dd.MANIFEST_DIR / f"{n}.json").read_text())


def r3(v):
    return [round(c, 3) for c in v]


def write():
    pl, tri, parts, cnt = [], {}, {}, {}
    for a, x, y, z, yaw, s in P:
        m = manifest(a)
        tri[a], parts[a], cnt[a] = m["tris"], len(m["parts"]), cnt.get(a, 0) + 1
        e = {"asset": a, "pos": r3(dd.b2r((x, y, z))), "yaw": yaw}
        if s != 1:
            e["scale"] = s
        if a in SKY:
            e["castShadow"] = False
        pl.append(e)
    ls = []
    for L in lights():
        e = {"type": L["type"], "name": L["name"], "pos": r3(dd.b2r(L["pos"])), "color": L["color"], "range": L["range"], "brightness": L["brightness"], "shadows": L["shadows"]}
        if "dir" in L:
            e["dir"], e["angle"] = r3(dd.b2r(V(L["dir"]).normalized())), L["angle"]
        ls.append(e)
    total, inst = sum(tri[a] * n for a, n in cnt.items()), sum(parts[a] * n for a, n in cnt.items())
    big = max((q["tris"], q["key"]) for a in cnt for q in manifest(a)["parts"])
    doc = {"_doc": "Gym match map. Roblox axes, studs, AUTHORING scale relative to the arena origin on the floor: World.build scales it together with the collision (1.08, less or more by mode). "
                   "pos = asset origin, yaw = degrees about Y. colliders is empty on purpose: src/shared/CollisionData.lua stays the only collision. "
                   "castShadow=false must be applied to every part of that placement, or the hill houses block the sun. The scoreboard wall is +X, the guard-rail stand is +Z.",
           "includes": [], "spawn": {"pos": [-17, 0, 5], "yaw": -60}, "bounds": {"room": [111.4, 99.4], "ceiling": 35},
           "sun": {"direction_to_sun": r3(dd.b2r(SUN.normalized())), "color": "#FFDDA8", "note": "low sun over the +Z stand, through the +Z and +X windows"},
           "arenaLighting": PRESET,
           "tris": {**{a: tri[a] for a in sorted(tri)}, "placed_total": total, "placements": len(P), "mesh_parts": inst, "unique_mesh_parts": sum(parts.values()), "largest_mesh": list(big)},
           "placements": pl, "colliders": [], "lights": ls}
    OUT.write_text(json.dumps(doc, indent=1))
    print("[gym] placed", len(P), "parts", inst, "tris", total, "largest", big)
    for a in sorted(cnt, key=lambda a: -tri[a] * cnt[a])[:12]:
        print("   ", a, cnt[a], "x", tri[a], "=", cnt[a] * tri[a], " parts", parts[a] * cnt[a])
    assert total <= 170000 and inst <= 260 and big[0] <= 10000


def outdoor(m, k=.42):
    """Preview stand-in for OutdoorAmbient plus haze on things outside the window."""
    h = m.copy()
    nt = h.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    src = out.inputs["Surface"].links[0].from_socket
    em, add = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeMixShader")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image.colorspace_settings.name == "sRGB"), None)
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.inputs[0].default_value = .16
    mix.inputs[7].default_value = (*dd_look._lin("F3D9BE"), 1)
    if tex:
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
    nt.links.new(mix.outputs[2], em.inputs[0])
    em.inputs[1].default_value = 1.0
    add.inputs[0].default_value = .50
    nt.links.new(src, add.inputs[1])
    nt.links.new(em.outputs[0], add.inputs[2])
    nt.links.new(add.outputs[0], out.inputs["Surface"])
    return h


def glass():
    g = dd_look.material("glass_window").copy()
    b = next(n for n in g.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    for s in ("Base Color", "Roughness", "Metallic", "Normal"):
        for l in list(b.inputs[s].links):
            g.node_tree.links.remove(l)
    b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value, b.inputs["Alpha"].default_value = (.80, .95, 1, 1), .06, .12
    g.surface_render_method = "BLENDED"
    return g


def assemble(scene, hide=()):
    gl, seen = glass(), {}
    for a, x, y, z, yaw, s in P:
        M = T(x, y, z) @ R("Z", yaw) @ Matrix.Scale(s, 4)
        for o in load(a):
            c = o.copy()
            c.matrix_world = M
            if o["mat"] == "glass_window" and a != "skyline_far":
                c.material_slots[0].link = "OBJECT"
                c.material_slots[0].material = gl
                c.visible_shadow = False
            if a in SKY:
                n = o["mat"]
                seen[n] = seen.get(n) or outdoor(dd_look.material(n))
                c.material_slots[0].link = "OBJECT"
                c.material_slots[0].material = seen[n]
                c.visible_shadow = False
            scene.collection.objects.link(c)
            if a in hide or f"{a}@{yaw}" in hide:
                if a in SKY or "wall" not in a and "glass" not in a and a not in ROOF:
                    c.hide_render = True
                else:
                    c.visible_camera = False                       # still throws its shadow


ROOF = ("gym_ceiling", "gym_truss", "gym_lamp", "gym_pennants")
SHOTS = {   # camera, target, lens, hidden assets
    "eye": ((-33, -21, 5.2), (22, 17, 10.0), 17, ()),
    "corner": ((50.5, 31, 6.0), (-16, -9, 9.0), 17, ()),
    "stands": ((-25, 46.6, 14.4), (12, -10, 6.5), 18, ()),
    "high": ((-78, -78, 86), (3, 1, 0), 28.5, ROOF + ("gym_wall_side@180", "gym_glass_side@180", "gym_sconces@180", "gym_wall_rose", "gym_glass_rose", "gym_dress_rose", "gym_trophies", "gym_ropes", "gym_town")),
    "detail1": ((33, -5, 5.6), (56, 9.5, 7.2), 20, ()),
    "detail2": ((-31, -4, 5.6), (-56, 6.5, 8.4), 18, ()),
    "play": ((-22, -26, 5.4), (6, 14, 9.4), 18, ()),
}
PLAY = {"play": ((-15.5, -13.5, 9.4), (4, -2, 11.0), (30, 25, 13.0))}


CONTRAST = {   # camera, balloon centre. The balloon sits against what is named.
    "scoreboard": ((18, 2, 5), (36, 1, 14.0)),
    "lockers": ((26, -4, 5), (42, 9.5, 5.5)),
    "trophies": ((-28, 4, 5), (-42, 11, 5.8)),
    "stand_near": ((0, 6, 5), (3, 20, 7.0)),
    "stand_far": ((-10, -26, 5), (16, 26, 8.0)),
    "court_sun": ((-20, 34, 14), (-8, 2, 3.0)),
    "emblem": ((-14, -14, 14), (-1, 0, 2.6)),
    "windows": ((0, -18, 5), (8, 18, 14.5)),
    "roof": ((-12, -14, 5), (-4, 0, 17.0)),
    "rose": ((-20, -4, 5), (-40, 0, 14.0)),
}


def put_balloon(sc, at):
    """The default red balloon at .84 of the kit size."""
    red = bpy.data.materials.get("red_balloon")
    if not red:
        red = bpy.data.materials.new("red_balloon")
        red.use_nodes = True
        b = next(n for n in red.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value = (*dd_look._lin("FF3B4E"), 1), .16
    for a in ("hero_balloon", "hero_balloon_string"):
        for o in load(a):
            c = o.copy()
            c.matrix_world = T(*at) @ Matrix.Scale(.84, 4)
            if a == "hero_balloon":
                c.material_slots[0].link = "OBJECT"
                c.material_slots[0].material = red
                c["balloon"] = 1
            sc.collection.objects.link(c)


def contrast(fast):
    """Render every CONTRAST view plus a balloon mask, then let tools/rebuild/contrast_sheet.py measure them."""
    out = dd.ROOT / ".locks/contrast_gym"
    out.mkdir(parents=True, exist_ok=True)
    for f in out.glob("*.png"):
        f.unlink()
    for name, (cam, at) in CONTRAST.items():
        SHOTS[name] = (cam, tuple(c + (t - c) * 1.0 for c, t in zip(cam, at)), 24, ())
        sc = shoot(name, fast, (at,), out / f"{name}.png", (960, 540))
        for o in sc.objects:                                       # mask: what the camera sees of the balloon body
            if o.type == "MESH" and "balloon" not in o:
                o.is_holdout = True
        sc.render.film_transparent = True
        sc.render.image_settings.color_mode = "RGBA"
        sc.eevee.taa_render_samples = 8
        sc.render.filepath = str(out / f"{name}_mask.png")
        bpy.ops.render.render(write_still=True, scene=sc.name)
    env = {k: v for k, v in os.environ.items() if not k.startswith("PYTHON")}
    subprocess.run(["python3", str(dd.ROOT / "tools/rebuild/contrast_sheet.py"), str(out), str(dd.PREVIEW_DIR / "gym_contrast_look.png")], env=env)


def shoot(name, fast, balloons=(), path=None, size=None):
    cam_at, to, lens, hide = SHOTS[name]
    sc = bpy.data.scenes.new("shot")
    bpy.context.window.scene = sc
    assemble(sc, hide)
    for at in PLAY.get(name, balloons):
        put_balloon(sc, at)
    dd_look._world(sc, "sun")
    w = sc.world
    nt = w.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    out = next(n for n in nt.nodes if n.type == "OUTPUT_WORLD")
    amb, mix, lp = nt.nodes.new("ShaderNodeBackground"), nt.nodes.new("ShaderNodeMixShader"), nt.nodes.new("ShaderNodeLightPath")
    amb.inputs[0].default_value = (*[c / 255 for c in PRESET["Ambient"]], 1)
    amb.inputs[1].default_value = 1.0
    bg.inputs[1].default_value = 1.15
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(amb.outputs[0], mix.inputs[1])
    nt.links.new(bg.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    sd = bpy.data.lights.new("sun", "SUN")
    sd.energy, sd.angle, sd.color = 15.5, .012, dd_look._lin("FFEBBA")
    so = bpy.data.objects.new("sun", sd)
    so.rotation_euler = SUN.to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(so)
    for L in lights():
        t = "SPOT" if L["type"] == "SpotLight" else "POINT"
        ld = bpy.data.lights.new(L["name"], t)
        ld.color, ld.shadow_soft_size, ld.use_shadow = dd_look._lin(L["color"]), .6, L["shadows"]
        ld.energy = L["brightness"] * L["range"] ** 2 * (1.6 if t == "POINT" else 6.0 if L["name"] == "High bay" else 2.6)
        ld.use_custom_distance, ld.cutoff_distance = True, L["range"]
        o = bpy.data.objects.new(L["name"], ld)
        o.location = L["pos"]
        if t == "SPOT":
            ld.spot_size, ld.spot_blend = math.radians(L["angle"]), .6
            o.rotation_euler = (-V(L["dir"])).to_track_quat("Z", "Y").to_euler()
        sc.collection.objects.link(o)
    for m in bpy.data.materials:                                   # Roblox draws front faces only
        m.use_backface_culling = True
    cd = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cd)
    cd.lens, cd.clip_end, cam.location = lens, 3000, cam_at
    cam.rotation_euler = (V(to) - V(cam_at)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    r = sc.render
    r.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [i.identifier for i in r.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    sc.eevee.taa_render_samples = 16 if fast else 64
    for k in ("use_raytracing", "use_shadows"):
        if hasattr(sc.eevee, k):
            setattr(sc.eevee, k, True)
    if hasattr(sc.eevee, "shadow_pool_size"):
        sc.eevee.shadow_pool_size = "1024"
    r.resolution_x, r.resolution_y = size or ((1100, 620) if fast else (1600, 900))
    sc.view_settings.view_transform = "Khronos PBR Neutral"
    sc.view_settings.exposure = .32
    r.filepath = str(path or dd.PREVIEW_DIR / f"gym_{name}_look.png")
    bpy.ops.render.render(write_still=True, scene=sc.name)
    print("[look]", r.filepath)
    return sc


if __name__ == "__main__":
    dd.reset()
    write()
    if "--layout-only" not in ARGS:
        for n in [a for a in ARGS if a in SHOTS] or ([] if "contrast" in ARGS else list(SHOTS)):
            shoot(n, "--fast" in ARGS)
        if "contrast" in ARGS or not [a for a in ARGS if a in SHOTS and a not in CONTRAST]:
            contrast("--fast" in ARGS)
