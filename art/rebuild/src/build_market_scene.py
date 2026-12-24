"""Lay out the Supermarket, write art/rebuild/layout/supermarket.json and render it from the exported FBX files.
tools/rebuild/blender.sh art/rebuild/src/build_market_scene.py -- [--layout-only] [--fast] [eye] [corner] [aisle] [high] [detail1] [detail2] [play] [contrast]
Lighting here copies what the game will do: one sun, one flat indoor ambient, and exactly the light rows in the JSON.
Preview functions follow build_classroom_scene.py so both rooms are judged under the same assumptions."""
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
OUT = dd.ROOT / "art/rebuild/layout/supermarket.json"
dd_look.GLOW.update(glow_cool=1.5, glow_gold=.55)
# Roblox ClockTime 16.13 and Latitude 56.5 (same formula as the Classroom row) give this sun: 23 degrees up, from the corner between both shop windows.
SUN = V((-.883, -.256, .393))
SKY = ("mkt_street",)

# (asset, x, y, z, yaw, scale) Blender studs, authoring scale (World.lua scales the finished map by 1.08)
P = [(a, 0, 0, 0, 0, 1) for a in ("mkt_floor_main", "mkt_wall_rear", "mkt_wall_right", "mkt_wall_left", "mkt_wall_front", "mkt_windows_left", "mkt_windows_front",
                                  "mkt_ceiling", "mkt_beams", "mkt_awnings_rear", "mkt_awnings_right", "mkt_boards", "mkt_board_lamps", "mkt_street")]
ISLES = [("bread", -25, 22, 0), ("greens", 0, 22, 0), ("fish", 25, 22, 0), ("orchard", -25, -10, 0), ("citrus", 0, -2, 0), ("melon", 25, -2, 0),
         ("roots", -25, -26, 0), ("berry", -3.7, -26, 0), ("greens", 21.9, -26, 180)]
P += [("mkt_isle_" + n, x, y, 0, a, 1) for n, x, y, a in ISLES]
LAMPS = [(x, y) for _, x, y, _ in ISLES]
P += [("mkt_lamp", x, y, 21.9, 37 * i, 1) for i, (x, y) in enumerate(LAMPS)]
P += [("mkt_display_" + n, x, 38.2, 0, 180, 1) for n, x in (("bread", -15), ("pantry", 3), ("greens", 21))]
P += [("mkt_shelf_" + n, 40.2, y, 0, 90, 1) for n, y in (("juice", 23), ("breakfast", 7), ("larder", -9))]
P += [("mkt_fridge", x, 38, 0, 180, 1) for x in (33.5, 39.5)]
P += [("mkt_counter_bakery", -38, 31, 0, 0, 1), ("mkt_checkout", -38, 8, 0, 0, 1), ("mkt_checkout", -38, -25, 0, 0, 1)]
P += [("mkt_pinata", 12.5, 10.5, 21.7, 0, .80)]
P += [("mkt_bunting", 0, 13.0, 19.6, 0, 1), ("mkt_bunting", 0, -14.8, 19.6, 0, 1)]
P += [("mkt_hang_fern", x, y, 21.2, a, 1) for x, y, a in ((-12.4, 8, 0), (13, -13.5, 70), (-13, -18, 140), (36, -20, 200))]
P += [("mkt_hang_garlic", -31, 36.4, 17.6, 0, 1), ("mkt_hang_garlic", 36, -27, 17.6, 90, 1)]


def lights():
    out = []
    d = tuple(-SUN.normalized())
    for n, y in enumerate((-20.85, 13.9)):
        out.append(dict(type="SpotLight", name="Window afternoon", pos=(-42.8, y, 14.5), dir=(d[0], d[1] * .5, d[2]), angle=88, range=56, brightness=.8, color="#FFE8C4", shadows=n == 0))
    for n, x in enumerate((-22, 14.5)):
        out.append(dict(type="SpotLight", name="Window afternoon", pos=(x, -40.8, 14.5), dir=(d[0] * -.35, -d[1] * 1.3, d[2]), angle=88, range=50, brightness=.7, color="#FFE8C4", shadows=False))
    for i, (x, y) in enumerate(LAMPS):
        far = y > 10 or x > 10
        out.append(dict(type="SpotLight", name="Pendant", pos=(x, y, 13.9), dir=(0, 0, -1), angle=84, range=22, brightness=2.6 if far else 1.6, color="#FFD69A", shadows=i in (2, 5)))
    out.append(dict(type="PointLight", name="Fridge glow", pos=(36.5, 33.2, 5.4), range=20, brightness=2.4, color="#BFEFFF", shadows=False))
    out.append(dict(type="PointLight", name="Oven glow", pos=(-33.2, 38.6, 5.8), range=17, brightness=1.7, color="#FFB45C", shadows=False))
    for x in (-15, 3, 21):
        out.append(dict(type="SpotLight", name="Stall wash", pos=(x, 31.5, 15.5), dir=(0, .62, -.78), angle=105, range=24, brightness=2.0, color="#FFDDA6", shadows=False))
    for y in (15, -1):
        out.append(dict(type="SpotLight", name="Shelf wash", pos=(33.5, y, 15.5), dir=(.62, 0, -.78), angle=112, range=24, brightness=1.1, color="#FFE2B4", shadows=False))
    out.append(dict(type="PointLight", name="Sun bounce", pos=(-20, 4, 3.2), range=30, brightness=.35, color="#FFE3B0", shadows=False))
    out.append(dict(type="PointLight", name="Sun bounce", pos=(4, -14, 3.2), range=30, brightness=.35, color="#FFE3B0", shadows=False))
    return out


PRESET = {
    "_doc": "Suggested Supermarket row for src/shared/ArenaLighting.lua. Colours are RGB 0-255. Sun direction from ClockTime and Latitude matches 'sun' below.",
    "Fixture": [255, 214, 154], "Ambient": [68, 69, 78], "Outdoor": [150, 154, 170], "ClockTime": 16.13, "Latitude": 56.5, "Brightness": 3.4, "Exposure": .1,
    "Saturation": .08, "Contrast": .12, "Tint": [255, 250, 238], "SunTint": [255, 214, 150], "Softness": .10, "Specular": .6, "Diffuse": .22,
    "Bloom": .30, "BloomThreshold": 1.2, "BloomSize": 24, "Rays": .06,
    "Air": {"Density": .20, "Offset": .1, "Haze": 1.1, "Glare": .3, "Color": [232, 222, 186], "Decay": [128, 130, 112]}}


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
    doc = {"_doc": "Supermarket match map. Roblox axes, studs, AUTHORING scale relative to the arena origin on the floor: World.build scales it together with the collision (1.08). "
                   "pos = asset origin, yaw = degrees about Y, scale = uniform scale of that placement (Kit.place takes it as its 4th argument). colliders is empty on purpose: "
                   "src/shared/CollisionData.lua stays the only collision. castShadow=false must be applied to every part of that placement, or the houses across the street block the sun. "
                   "The produce wall is -Z, the shop windows are -X (with the door) and +Z.",
           "includes": [], "spawn": {"pos": [10.5, 0, 17.5], "yaw": 40}, "bounds": {"room": [87.4, 83.4], "ceiling": 21.9},
           "sun": {"direction_to_sun": r3(dd.b2r(SUN.normalized())), "color": "#FFE0A8", "note": "afternoon sun from the corner between the -X and +Z shop windows"},
           "arenaLighting": PRESET,
           "tris": {**{a: tri[a] for a in sorted(tri)}, "placed_total": total, "placements": len(P), "mesh_parts": inst, "unique_mesh_parts": sum(parts.values()), "largest_mesh": list(big)},
           "placements": pl, "colliders": [], "lights": ls}
    OUT.write_text(json.dumps(doc, indent=1))
    print("[market] placed", len(P), "parts", inst, "tris", total, "largest", big)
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


ROOF = ("mkt_ceiling", "mkt_beams", "mkt_lamp", "mkt_bunting", "mkt_pinata", "mkt_hang_fern", "mkt_hang_garlic", "mkt_wall_front", "mkt_windows_front", "mkt_street")
SHOTS = {   # camera, target, lens, hidden assets
    "eye": ((10.5, -17.5, 5.2), (-15, 12, 6.0), 17.5, ()),
    "corner": ((-29.5, 33.5, 7.2), (14, -12, 4.8), 17, ()),
    "aisle": ((12.3, -31, 5.4), (13.5, 30, 7.2), 19, ()),
    "high": ((40, -84, 66), (0, -3, 0), 28, ROOF),
    "play": ((9.5, -21, 5.4), (0, 16, 7.4), 18, ()),            # three balloons, near to far
    "detail1": ((-17.5, 27.5, 6.2), (-32, 41, 6.6), 19, ()),
    "detail2": ((15, 11, 6.6), (34, 36, 5.6), 20, ()),
}


CONTRAST = {   # camera, balloon centre. The camera looks at the balloon, so it sits against what is named.
    "bread_wall": ((-13, 6, 5), (-15, 27, 8.0)),
    "bread_isle_low": ((-14, 8, 6.5), (-24, 21, 5.8)),
    "oven": ((-20, 12, 5), (-31, 33, 7.5)),
    "pantry_far": ((8, -34, 5), (5, 26, 7.5)),
    "greens_fridge": ((14, 6, 5), (27, 28, 8.0)),
    "right_shelves": ((8, 4, 5), (32, 8, 6.5)),
    "windows_left": ((8, -14, 5), (-26, -4, 8.0)),
    "windows_front": ((4, 14, 5), (6, -30, 8.5)),
    "ceiling": ((-8, -14, 5), (2, 0, 14.5)),
    "floor_down": ((13, -8, 9.5), (15, 8, 2.6)),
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
    out = dd.ROOT / ".locks/contrast_market"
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
    subprocess.run(["python3", str(dd.ROOT / "tools/rebuild/contrast_sheet.py"), str(out), str(dd.PREVIEW_DIR / "market_contrast_look.png")], env=env)


def shoot(name, fast, balloons=(), path=None, size=None):
    cam_at, to, lens, hide = SHOTS[name]
    sc = bpy.data.scenes.new("shot")
    bpy.context.window.scene = sc
    assemble(sc, hide)
    for at in {"play": ((12.2, -9, 8.6), (-11.5, 11, 7.4), (11.5, 31, 7.0))}.get(name, balloons):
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
    r.filepath = str(path or dd.PREVIEW_DIR / f"market_{name}_look.png")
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
