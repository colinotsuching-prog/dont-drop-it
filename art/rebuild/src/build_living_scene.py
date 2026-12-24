"""Lay out the Living Room, write art/rebuild/layout/living_room.json and render it from the exported FBX files.
tools/rebuild/blender.sh art/rebuild/src/build_living_scene.py -- [--layout-only] [--fast] [eye] [corner] [loft] [high] [detail1] [detail2] [play]
The preview lighting copies the game: one sun, one flat indoor ambient, and exactly the light rows in the JSON.
The two loft pads and the balls in the play shot are preview stand-ins: the game adds its own."""
import json
import math
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from build_district_kit import load, T, R, V, Matrix  # noqa: E402
import dd  # noqa: E402
import dd_look  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = dd.ROOT / "art/rebuild/layout/living_room.json"
CLOCK, LAT = 16.2, 53.5


def sun_dir(clock, lat):
    """Roblox GetSunDirection (checked against the Classroom and Lobby rows), in Blender axes."""
    a, p = math.tau * clock / 24, math.radians(lat - 23.5)
    return V((math.sin(a), math.cos(a) * math.sin(p), -math.cos(a) * math.cos(p)))


SUN = sun_dir(CLOCK, LAT)
SKY = ("lvg_town",)
NOSHADOW = SKY + ("lvg_festoon",)

# (asset, x, y, z, yaw, scale) Blender studs, authoring scale (the game scales the finished map by about 1.19)
P = [(a, 0, 0, 0, 0, 1) for a in ("lvg_floor_main", "lvg_rug_main", "lvg_wall_west", "lvg_windows", "lvg_curtains", "lvg_wall_south", "lvg_glass_south", "lvg_library", "lvg_nook",
                                  "lvg_wall_east", "lvg_wall_north", "lvg_glass_north", "lvg_ceiling", "lvg_trusses", "lvg_mezz", "lvg_rail", "lvg_kitchen_set", "lvg_hearth_set", "lvg_fire",
                                  "lvg_dining_set", "lvg_gallery_set", "lvg_lamps", "lvg_greens", "lvg_greens_hung", "lvg_coats", "lvg_rail_blankets", "lvg_town")]
P += [("lvg_sofa_teal", 3.1, 4.32, 0, 0, 1), ("lvg_sofa_cream", -1.8, -19.6, 0, 180, 1), ("lvg_coffee", 0, -5, 0, 0, 1), ("lvg_armchair", -14, 7, 0, 0, 1)]
P += [("lvg_cat", -36.05, 1.2, 2.46, 6, 1.05)]
P += [("lvg_rug_small", -13, 25, 16.1, 2, 1), ("lvg_rug_small", 0, -29.4, 0, -1, 1)]
P += [("lvg_festoon", 0, -27.4, 26.4, 0, 1), ("lvg_festoon", 0, 11, 26.6, 0, 1)]
PENDANTS = [(-13, -11), (14, -11), (-9, 7), (22, 7)]


def lights():
    out = []
    d = -SUN.normalized()

    def spot(name, pos, dr, angle, rng, b, col, sh=False):
        out.append(dict(type="SpotLight", name=name, pos=pos, dir=dr, angle=angle, range=rng, brightness=b, color=col, shadows=sh))

    def point(name, pos, rng, b, col):
        out.append(dict(type="PointLight", name=name, pos=pos, range=rng, brightness=b, color=col, shadows=False))
    for y in (-21, 1):
        spot("Window gold", (-34, y, 14), tuple(d), 88, 50, 1.5, "#FFD79A", y == 1)
    for x, y in PENDANTS:
        spot("Pendant", (x, y, 23.6), (0, 0, -1), 108, 30, 1.7, "#FFCB8C")
    spot("Island lamps", (-4.6, 18.6, 12.6), (0, -.05, -1), 125, 20, 2.0, "#FFC788", True)
    point("Kitchen lights", (-4, 29.4, 8.0), 15, 1.1, "#FFCF98")
    point("Pantry lamp", (-28, 25.5, 12.0), 17, 1.1, "#FFC484")
    point("Fire", (20, 16.6, 6.0), 20, 2.4, "#FFAE62")
    point("Nook lamp", (26, -33.0, 7.6), 15, 1.8, "#FFC27C")
    point("Library lamps", (0, -30.5, 10), 20, 1.0, "#FFCE94")
    point("Gallery lamps", (-2, 30, 23), 26, 1.2, "#FFCB90")
    point("Dining lamps", (32.6, 6, 17), 18, 1.0, "#FFCB90")
    point("Sun bounce", (-8, -8, 3.5), 34, .7, "#FFD6A2")
    return out


PRESET = {
    "_doc": "Suggested ['Living Room'] row for src/shared/ArenaLighting.lua. Colours are RGB 0-255. ClockTime and Latitude give the 'sun' below.",
    "Fixture": [255, 199, 130], "Ambient": [94, 95, 110], "Outdoor": [150, 142, 160], "ClockTime": CLOCK, "Latitude": LAT, "Brightness": 3.4, "Exposure": .08,
    "Saturation": .08, "Contrast": .12, "Tint": [255, 247, 234], "SunTint": [255, 200, 128], "Softness": .10, "Specular": .55, "Diffuse": .24,
    "Bloom": .32, "BloomThreshold": 1.2, "BloomSize": 24, "Rays": .08,
    "Air": {"Density": .22, "Offset": .1, "Haze": 1.3, "Glare": .35, "Color": [238, 206, 174], "Decay": [146, 112, 116]}}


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
        if a in NOSHADOW:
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
    doc = {"_doc": "Living Room match map. Roblox axes, studs, AUTHORING scale relative to the arena origin on the floor: World.build scales it together with the collision (about 1.19). "
                   "pos = asset origin, yaw = degrees about Y, scale = uniform scale of that placement. colliders is empty on purpose: src/shared/CollisionData.lua and Loft.lua stay the only collision. "
                   "castShadow=false must reach every part of that placement, or the hillside blocks the evening sun. The loft pads are NOT here (Loft.lua adds them); the gallery rail is, with gaps at both pads. "
                   "The kitchen and gallery are at -Z, the west windows at -X.",
           "includes": [], "spawn": {"pos": [0, 0, 24], "yaw": 0}, "bounds": {"room": [70, 68], "ceiling": 32, "deck": 16.1},
           "sun": {"direction_to_sun": r3(dd.b2r(SUN.normalized())), "color": "#FFDDA6", "note": "late golden sun through the -X windows"},
           "arenaLighting": PRESET,
           "tris": {**{a: tri[a] for a in sorted(tri)}, "placed_total": total, "placements": len(P), "mesh_parts": inst, "unique_mesh_parts": sum(parts.values()), "largest_mesh": list(big)},
           "placements": pl, "colliders": [], "lights": ls}
    OUT.write_text(json.dumps(doc, indent=1))
    print("[living] placed", len(P), "parts", inst, "tris", total, "largest", big, "lights", len(ls))
    for a in sorted(cnt, key=lambda a: -parts[a] * cnt[a])[:8]:
        print("   ", a, cnt[a], "x", tri[a], "=", cnt[a] * tri[a], " parts", parts[a] * cnt[a])
    if total > 170000 or inst > 260 or big[0] > 10000:
        print("[living] OVER BUDGET")


def outdoor(m):
    """Preview stand-in for OutdoorAmbient plus haze on things outside the window."""
    h = m.copy()
    nt = h.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    src = out.inputs["Surface"].links[0].from_socket
    em, add = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeMixShader")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image.colorspace_settings.name == "sRGB"), None)
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.inputs[0].default_value = .20
    mix.inputs[7].default_value = (*dd_look._lin("F6D3A8"), 1)
    if tex:
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
    nt.links.new(mix.outputs[2], em.inputs[0])
    em.inputs[1].default_value = .9
    add.inputs[0].default_value = .55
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
    b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value, b.inputs["Alpha"].default_value = (.95, .95, .85, 1), .06, .08
    g.surface_render_method = "BLENDED"
    return g


def link(scene, obs, M, hide=False):
    for o in obs:
        c = o.copy()
        c.matrix_world = M
        scene.collection.objects.link(c)
        c.hide_render = hide


PADS = []


def pads():
    """Loft.lua's launcher, as cylinders."""
    if PADS:
        return PADS
    from build_props_common import Kit
    import build_living_kit  # noqa: F401  (registers the swatches)
    k = Kit(1)
    for r, z0, z1, m in ((4.45, 0, .31, "metal_navy"), (4.27, .31, .354, "metal_yellow"), (4.095, .354, .40, "glow_teal"), (3.77, .40, .46, "metal_blue"), (3.41, .46, .50, "metal_navy")):
        k.cyl((0, 0, z0), (0, 0, z1), r, m, seg=40, bevel=.01)
    for j in (-1, 0, 1):
        for s in (-1, 1):
            k.box((2.16, .45, .07), (.86 * s, j * 1.29, .52), "glow_gold" if j < 0 else "glow_teal", bevel=.02, rot=(0, 0, -s * 29))
    ob = k.object("pad")
    PADS.append(dd_look.prepare(ob, keep_uvs=tuple(dd.MATERIALS)))
    bpy.data.objects.remove(ob)
    return PADS


WALLS = ("lvg_wall_south", "lvg_wall_east", "lvg_wall_west", "lvg_wall_north", "lvg_ceiling", "lvg_trusses")


def assemble(scene, hide=()):
    gl, seen = glass(), {}
    for a, x, y, z, yaw, s in P:
        M = T(x, y, z) @ R("Z", yaw) @ Matrix.Scale(s, 4)
        for o in load(a):
            c = o.copy()
            c.matrix_world = M
            if o["mat"] == "glass_window":
                c.material_slots[0].link = "OBJECT"
                c.material_slots[0].material = gl
                c.visible_shadow = False
            if a in NOSHADOW:
                c.visible_shadow = False
            if a in SKY:
                n = o["mat"]
                seen[n] = seen.get(n) or outdoor(dd_look.material(n))
                c.material_slots[0].link = "OBJECT"
                c.material_slots[0].material = seen[n]
            scene.collection.objects.link(c)
            if a in hide:
                if a in WALLS:
                    c.visible_camera = False                           # still throws its shadow
                else:
                    c.hide_render = True
    for x, y in ((-27, 6), (18.07, 3.4)):
        link(scene, pads(), T(x, y, 0))


HIGH = ("lvg_ceiling", "lvg_trusses", "lvg_lamps", "lvg_festoon", "lvg_wall_south", "lvg_glass_south", "lvg_library", "lvg_nook", "lvg_wall_east", "lvg_greens_hung", "lvg_coats")
SHOTS = {   # camera, target, lens, hidden assets
    "eye": ((9, -31.5, 6.6), (-4.5, 16, 8.4), 17.5, ()),
    "corner": ((-31.5, 13.5, 7.4), (17, -25, 6.2), 17, ()),
    "loft": ((-13, 18.6, 24.2), (5, -13, 4.5), 17, ()),
    "high": ((44, -66, 60), (1.5, 1.5, 3), 29, HIGH),
    "detail1": ((9.5, 5.6, 6.6), (21.5, 20.5, 6.4), 21, ()),
    "detail2": ((7.5, -13.5, 6.2), (17.6, -34, 7.2), 21, ()),
}


def world(sc):
    dd_look._world(sc, "sun")
    nt = sc.world.node_tree
    ramp = next(n for n in nt.nodes if n.type == "VALTORGB")
    for el, c in zip(sorted(ramp.color_ramp.elements, key=lambda q: q.position), ("C9A78E", "FFE2B4", "C9DDE6", "5E9EDB")):
        el.color = (*dd_look._lin(c), 1)
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    out = next(n for n in nt.nodes if n.type == "OUTPUT_WORLD")
    amb, mix, lp = nt.nodes.new("ShaderNodeBackground"), nt.nodes.new("ShaderNodeMixShader"), nt.nodes.new("ShaderNodeLightPath")
    amb.inputs[0].default_value = (*[(c / 255) ** 1 for c in PRESET["Ambient"]], 1)
    amb.inputs[1].default_value = .80
    bg.inputs[1].default_value = 1.1
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(amb.outputs[0], mix.inputs[1])
    nt.links.new(bg.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])


def scene_for(hide=()):
    sc = bpy.data.scenes.new("shot")
    bpy.context.window.scene = sc
    assemble(sc, hide)
    world(sc)
    sd = bpy.data.lights.new("sun", "SUN")
    sd.energy, sd.angle, sd.color = 11.0, .012, dd_look._lin("FFDDA6")
    so = bpy.data.objects.new("sun", sd)
    so.rotation_euler = SUN.to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(so)
    for L in lights():
        t = "SPOT" if L["type"] == "SpotLight" else "POINT"
        ld = bpy.data.lights.new(L["name"], t)
        ld.color, ld.shadow_soft_size, ld.use_shadow = dd_look._lin(L["color"]), .6, L["shadows"]
        ld.energy = L["brightness"] * L["range"] ** 2 * (1.6 if t == "POINT" else 2.2)
        ld.use_custom_distance, ld.cutoff_distance = True, L["range"]
        o = bpy.data.objects.new(L["name"], ld)
        o.location = L["pos"]
        if t == "SPOT":
            ld.spot_size, ld.spot_blend = math.radians(L["angle"]), .6
            o.rotation_euler = (-V(L["dir"])).to_track_quat("Z", "Y").to_euler()
        sc.collection.objects.link(o)
    return sc


def shoot(sc, path, cam_at, to, lens, fast, res=None, transparent=False):
    cd = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cd)
    cd.lens, cd.clip_end, cam.location = lens, 3000, cam_at
    cam.rotation_euler = (V(to) - V(cam_at)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    r = sc.render
    r.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [i.identifier for i in r.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    sc.eevee.taa_render_samples = 4 if transparent else 16 if fast else 64
    for k in ("use_raytracing", "use_shadows"):
        if hasattr(sc.eevee, k):
            setattr(sc.eevee, k, True)
    if hasattr(sc.eevee, "shadow_pool_size"):
        sc.eevee.shadow_pool_size = "1024"
    r.resolution_x, r.resolution_y = res or ((1100, 620) if fast else (1600, 900))
    r.film_transparent = transparent
    r.image_settings.color_mode = "RGBA" if transparent else "RGB"
    sc.view_settings.view_transform = "Khronos PBR Neutral"
    sc.view_settings.exposure = .25
    r.filepath = str(path)
    bpy.ops.render.render(write_still=True, scene=sc.name)
    print("[look]", r.filepath)


# play test: camera, target, then balloon positions near / mid / far (Blender studs). Radius 1.35 in the game = 1.14 here.
PLAY = {
    "north": ((2, -29, 7.0), (-1, 16, 8.6), ((-5.5, -14, 6.4), (6.5, 1, 9.0), (-9, 13, 12.2))),
    "east": ((-26, -6, 7.0), (30, 1, 8.0), ((-13, -8.6, 6.8), (8, 1.5, 8.4), (29, -2.6, 11.5))),
    "south": ((-4, 11, 7.0), (2, -30, 8.0), ((-8.6, -1, 7.0), (2, -13, 8.6), (13, -29, 10.5))),
    "west": ((27, -3, 7.0), (-30, 1, 8.6), ((14, -7, 6.8), (-6, 0, 9.6), (-29, -9.6, 11.0))),
    "loft": ((-9, 21.5, 23.6), (4, -12, 7), ((-9.5, 12.5, 21.6), (4.5, 2, 15.6), (13, -22, 12))),
    "kitchen": ((-13, -2, 6.6), (4, 26, 6.8), ((-9.4, 6, 6.6), (1.5, 12, 7.0), (20, 14, 7.4))),
}


def red_skin():
    """The runtime recolours the balloon mesh; this is the default FF3B4E gloss."""
    m = bpy.data.materials.get("balloon_red")
    if not m:
        m = bpy.data.materials.new("balloon_red")
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*dd_look._lin("FF3B4E"), 1)
        b.inputs["Roughness"].default_value, b.inputs["Coat Weight"].default_value, b.inputs["Coat Roughness"].default_value = .18, .5, .04
    return m


def play_shots(folder, fast):
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    sc = scene_for()
    only = bpy.data.scenes.new("mask")
    for name, (cam, to, balls) in PLAY.items():
        made = []
        red = red_skin()
        for x, y, z in balls:
            for o in load("hero_balloon"):
                c = o.copy()
                c.matrix_world = T(x, y, z) @ Matrix.Scale(.757, 4)
                c.material_slots[0].link = "OBJECT"
                c.material_slots[0].material = red
                sc.collection.objects.link(c)
                made.append(c)
        bpy.context.window.scene = sc
        shoot(sc, folder / f"{name}.png", cam, to, 19, fast, (1100, 620))
        for i, p in enumerate(balls):
            for o in list(only.objects):
                only.collection.objects.unlink(o)
            link(only, load("hero_balloon"), T(*p) @ Matrix.Scale(.757, 4))
            bpy.context.window.scene = only
            shoot(only, folder / f"{name}_{i}_mask.png", cam, to, 19, fast, (1100, 620), True)
            shutil.copy(folder / f"{name}.png", folder / f"{name}_{i}.png")
        for c in made:
            bpy.data.objects.remove(c)


if __name__ == "__main__":
    dd.reset()
    dd_look.GLOW.update(glow_gold=1.0, glow_teal=1.0, lvg_flame=1.0)
    for _n in ("glow_gold", "glow_teal", "lvg_flame"):                     # Neon ignores the lights around it
        _b = next(n for n in dd_look.material(_n).node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        for _l in list(_b.inputs["Base Color"].links):
            dd_look.material(_n).node_tree.links.remove(_l)
        _b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    write()
    if "--layout-only" not in ARGS:
        fast = "--fast" in ARGS
        want = [a for a in ARGS if a in SHOTS or a == "play"] or [*SHOTS, "play"]
        for n in want:
            if n == "play":
                play_shots(next((a[7:] for a in ARGS if a.startswith("--play=")), "/tmp/living_play"), fast)
            else:
                cam, to, lens, hide = SHOTS[n]
                shoot(scene_for(hide), dd.PREVIEW_DIR / f"living_{n}_look.png", cam, to, lens, fast)
