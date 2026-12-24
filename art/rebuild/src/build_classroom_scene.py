"""Lay out the Classroom, write art/rebuild/layout/classroom.json and render it from the exported FBX files.
tools/rebuild/blender.sh art/rebuild/src/build_classroom_scene.py -- [--layout-only] [--fast] [eye] [corner] [high] [detail1] [detail2] [contrast]
Lighting here copies what the game will do: one sun, one flat indoor ambient, and exactly the light rows in the JSON."""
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
OUT = dd.ROOT / "art/rebuild/layout/classroom.json"
# Roblox ClockTime 8.0 and Latitude 58.5 give this sun: 24 degrees up, through the window wall, 18 degrees from the rear.
SUN = V((.866, -.287, .410))
SKY = ("skyline_far", "cls_yard")

# (asset, x, y, z, yaw, scale) Blender studs, authoring scale (the game scales the finished map by about 1.19)
P = [(a, 0, 0, 0, 0, 1) for a in ("cls_floor_main", "cls_wall_front", "cls_wall_left", "cls_wall_rear", "cls_wall_windows", "cls_windows", "cls_curtains",
                                  "cls_ceiling", "cls_beams", "cls_chalkboard", "cls_dress_front", "cls_dress_left", "cls_dress_rear", "cls_yard")]
P += [("skyline_far", 112, 4, -3, 90, .62)]
P += [("cls_pendant", x, y, 17.75, 0, 1) for y in (-10.4, 10.4) for x in (-12.2, 12.2)] + [("cls_pendant", x, 31.2, 17.75, 0, 1) for x in (-12.2, 12.2)]
i = 0
for cy in (23, 3, -17):
    for cx in (-23, 0, 23):
        for s in (-1, 1):
            x = cx + s * 2.72
            P += [("cls_desk", x, cy, 0, 0, 1), (("cls_chair_yellow", "cls_chair_teal")[(i // 2 + i) % 2], x, cy - 6, 0, 0, 1)]
            if i % 3 != 2:
                P += [("cls_desk_stuff_" + "abc"[(i * 2 + i // 3) % 3], x, cy, 0, 0, 1)]
            i += 1
P += [("cls_teacher_desk", 0, 34, 0, 180, 1), ("cls_teacher_stuff", 0, 34, 0, 0, 1), ("cls_chair_yellow", -8, 34, 0, 0, 1),
      ("cls_bench", -12, -31, 0, 0, 1), ("cls_rug", -10.2, -31.6, 0, 0, 1)]
ST = ("doors", "books", "trays", "doors", "books", "trays", "books", "doors", "trays")
P += [("cls_storage_" + k, -33.7, 30 - 7 * n, 0, -90, 1) for n, k in enumerate(ST)]
P += [("cls_cubby_" + "abababa"[n], 33, 30 - 10 * n, 0, 90, 1) for n in range(7)]
P += [("cls_bookcase_front", 28, 39, 0, 180, 1), ("cls_bookcase_rear", -25, -41, 0, 0, 1)]
P += [("cls_science", -33.9, 23, 3.6, -90, 1), ("cls_globe", -33.8, 30.2, 3.6, 0, 1), ("cls_tops_a", -33.9, 9, 3.6, -90, 1), ("cls_tops_b", -33.9, -5, 3.6, -90, 1),
      ("cls_plant_big", -34.0, 16, 3.6, 20, 1), ("cls_plant_tall", -34.0, 2.2, 3.6, 0, 1), ("cls_plant_big", -34.0, -19, 3.6, 140, 1.1),
      ("cls_plant_tall", 34.4, 20.8, 5.72, 0, .9), ("cls_plant_big", 34.3, -20.8, 5.72, 90, .75),
      ("cls_planets", -23, 31.2, 17.0, 15, 1)]
P += [("cls_bunting", 0, 20.8, 16.5, 0, 1), ("cls_bunting", 0, -20.8, 16.5, 0, 1)]

NOTE = {"window": "morning fill that follows the sun through one window", "bounce": "light the sun patch throws back up; no visible source"}


def lights():
    out = []
    d = -SUN.normalized()
    for n, y in enumerate((-31.2, -10.4, 10.4, 31.2)):
        out.append(dict(type="SpotLight", name="Window morning", pos=(35.2, y - .5, 13.2), dir=tuple(d), angle=84, range=52, brightness=.8, color="#FFE6C2", shadows=n in (1, 2)))
    for a, x, y, z, yaw, s in P:
        if a == "cls_pendant":
            out.append(dict(type="SpotLight", name="Pendant", pos=(x, y, z - 3.1), dir=(-.12 if x < 0 else .08, 0, -1), angle=112, range=26, brightness=3.0 if x < 0 else .9, color="#FFD09A", shadows=x < 0))
    out.append(dict(type="PointLight", name="Science lamp", pos=(-32.8, 23.5, 5.7), range=16, brightness=3.2, color="#FFC988", shadows=False))
    out.append(dict(type="PointLight", name="Sun bounce", pos=(14, 6, 3.2), range=30, brightness=.35, color="#FFD2A0", shadows=False))
    out.append(dict(type="PointLight", name="Sun bounce", pos=(10, -18, 3.2), range=30, brightness=.35, color="#FFD2A0", shadows=False))
    out.append(dict(type="SpotLight", name="Pin board wash", pos=(-4, -27, 15.6), dir=(0, -.86, -.5), angle=140, range=30, brightness=1.6, color="#FFD8A6", shadows=False))
    out.append(dict(type="SpotLight", name="Board light", pos=(0, 30.5, 16.2), dir=(0, .80, -.60), angle=125, range=28, brightness=3.2, color="#FFD8A6", shadows=False))
    return out


PRESET = {
    "_doc": "Suggested Classroom row for src/shared/ArenaLighting.lua. Colours are RGB 0-255. Sun direction from ClockTime and Latitude matches 'sun' below.",
    "Fixture": [255, 199, 130], "Ambient": [90, 80, 88], "Outdoor": [150, 150, 172], "ClockTime": 8.0, "Latitude": 58.5, "Brightness": 3.4, "Exposure": .1,
    "Saturation": .08, "Contrast": .12, "Tint": [255, 247, 234], "SunTint": [255, 196, 122], "Softness": .10, "Specular": .55, "Diffuse": .22,
    "Bloom": .30, "BloomThreshold": 1.2, "BloomSize": 24, "Rays": .06,
    "Air": {"Density": .22, "Offset": .1, "Haze": 1.2, "Glare": .3, "Color": [236, 206, 178], "Decay": [150, 112, 110]}}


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
    doc = {"_doc": "Classroom match map. Roblox axes, studs, AUTHORING scale relative to the arena origin on the floor: World.build scales it together with the collision (about 1.19). "
                   "pos = asset origin, yaw = degrees about Y, scale = uniform scale of that placement (Kit.place takes it as its 4th argument). colliders is empty on purpose: "
                   "src/shared/CollisionData.lua stays the only collision. castShadow=false must be applied to every part of that placement, or the hill blocks the morning sun. "
                   "The teaching wall is -Z, the windows are +X.",
           "includes": [], "spawn": {"pos": [12, 0, 26], "yaw": 15}, "bounds": {"room": [71.35, 83.3], "ceiling": 18},
           "sun": {"direction_to_sun": r3(dd.b2r(SUN.normalized())), "color": "#FFDDA8", "note": "low morning sun through the +X windows"},
           "arenaLighting": PRESET,
           "tris": {**{a: tri[a] for a in sorted(tri)}, "placed_total": total, "placements": len(P), "mesh_parts": inst, "unique_mesh_parts": sum(parts.values()), "largest_mesh": list(big)},
           "placements": pl, "colliders": [], "lights": ls}
    OUT.write_text(json.dumps(doc, indent=1))
    print("[classroom] placed", len(P), "parts", inst, "tris", total, "largest", big)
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
            if a in hide:
                if a in SKY or "wall" not in a and "ceiling" not in a:
                    c.hide_render = True
                else:
                    c.visible_camera = False                       # still throws its shadow


SHOTS = {   # camera, target, lens, hidden assets
    "eye": ((12, -27, 5.0), (-3.5, 20, 6.3), 17.5, ()),
    "corner": ((-28.5, 37, 6.6), (12, -14, 4.6), 17, ()),
    "high": ((-34, -66, 58), (.5, -2.5, 0), 27.5, ("cls_ceiling", "cls_beams", "cls_pendant", "cls_bunting", "cls_planets", "cls_bookcase_rear", "cls_wall_rear", "cls_dress_rear", "cls_wall_left", "cls_dress_left", "cls_yard", "skyline_far")),
    "play": ((2, -30, 5.4), (4, 8, 6.6), 18, ()),               # extra: can you read the balloon at once?
    "window": ((15, 3, 5.6), (36, 15, 7.6), 20, ()),
    "reading": ((6, -17, 6), (-20, -41, 5.2), 22, ()),
    "detail1": ((9.5, 22.5, 5.6), (-4.5, 41, 6.6), 22, ()),
    "detail2": ((-17, 8, 6.4), (-34, 27, 5.6), 24, ()),
}


CONTRAST = {   # camera, balloon centre. The camera looks between them, so the balloon sits against what is named.
    "teaching_near": ((3, 14, 5), (-1, 25, 8.5)),
    "teaching_mid": ((4, -4, 5), (-14, 22, 8.0)),
    "teaching_far": ((6, -32, 5), (11, 26, 8.5)),
    "window": ((-14, -4, 5), (14, 6, 8.5)),
    "window_hill": ((-14, 22, 5), (12, -3, 8.5)),               # the reddest houses in the view
    "rear": ((-4, 22, 5), (4, -18, 7.5)),
    "left": ((20, -4, 5), (-16, -4, 7.0)),
    "ceiling": ((-8, -10, 5), (0, 2, 13.5)),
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
    out = dd.ROOT / ".locks/contrast"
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
    subprocess.run(["python3", str(dd.ROOT / "tools/rebuild/contrast_sheet.py"), str(out), str(dd.PREVIEW_DIR / "classroom_contrast_look.png")], env=env)


def shoot(name, fast, balloons=(), path=None, size=None):
    cam_at, to, lens, hide = SHOTS[name]
    sc = bpy.data.scenes.new("shot")
    bpy.context.window.scene = sc
    assemble(sc, hide)
    for at in {"play": ((7.5, -9, 8.4), (-14, 14, 6.5))}.get(name, balloons):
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
    sd.energy, sd.angle, sd.color = 14.5, .012, dd_look._lin("FFE3B8")
    so = bpy.data.objects.new("sun", sd)
    so.rotation_euler = SUN.to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(so)
    for L in lights():
        t = "SPOT" if L["type"] == "SpotLight" else "POINT"
        ld = bpy.data.lights.new(L["name"], t)
        ld.color, ld.shadow_soft_size, ld.use_shadow = dd_look._lin(L["color"]), .6, L["shadows"]
        ld.energy = L["brightness"] * L["range"] ** 2 * (1.6 if t == "POINT" else 6.0 if L["name"] == "Pendant" else 2.6)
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
    r.filepath = str(path or dd.PREVIEW_DIR / f"classroom_{name}_look.png")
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
