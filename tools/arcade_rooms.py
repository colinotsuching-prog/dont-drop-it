"""Build editable cartoon rooms without mutating the original Blender files.

Blender --background --factory-startup --python-exit-code 1 --python tools/arcade_rooms.py -- --preview
Optional --only Gym; --require-trim fails if any requested relief library is absent.
"""
from pathlib import Path
import argparse
import hashlib
import json
import re
import sys

import bpy

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"
OUT = ART / "arcade"
OUT.mkdir(parents=True, exist_ok=True)
ROOMS = {
    "Classroom": "Classroom-Reference",
    "LivingRoom": "LivingRoom-Loft",
    "Supermarket": "Supermarket-Produce",
    "Gym": "Gym-School",
}
PALETTE = ROOT / "src/server/ArcadeArt.lua"
WALLS = ART / "wall-details/Wall-Details.blend"


def read_palette():
    block = PALETTE.read_text().split("local colors =", 1)[1].split("for _,set", 1)[0]
    result = {}
    for group, body in re.findall(r"(\w+)\s*=\s*\{([^{}]+)\}", block):
        result[group] = dict(re.findall(r'(\w+)\s*=\s*"([0-9A-Fa-f]{6})"', body))
    assert set(ROOMS).issubset(result) and result.get('common')
    return result


def rgb(hexcode):
    def linear(x):
        return x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4
    return tuple(linear(v / 255) for v in bytes.fromhex(hexcode))


def plastic(mat, token, hexcode):
    # Use true sRGB palette values, with a lift to retain the hue in shadow.
    # Keep a single Principled node for asset interchange and easy editing.
    rgba = (*rgb(hexcode), 1)
    light = token in ("lightcool", "lightwarm")
    alpha = .48 if token == "glass" else 1
    mat.diffuse_color = (*rgba[:3], alpha)
    mat.roughness = .48
    mat.metallic = 0
    mat["ArcadeSwatch"] = hexcode
    mat["ArcadeToken"] = token
    if not mat.node_tree or not mat.use_nodes:
        mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    output = nt.nodes.new('ShaderNodeOutputMaterial')
    output.location = (190, 0)
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.location = (-200, 0)
    bsdf.label = "Toy enamel  /  #" + hexcode
    bsdf.inputs['Base Color'].default_value = rgba
    bsdf.inputs['Metallic'].default_value = 0
    bsdf.inputs['Roughness'].default_value = .38 if token.endswith("fruit") else .54
    bsdf.inputs['Specular IOR Level'].default_value = .16
    bsdf.inputs['Alpha'].default_value = alpha
    bsdf.inputs['Emission Color'].default_value = rgba
    bsdf.inputs['Emission Strength'].default_value = 1.35 if light else .24
    # Ambient lift must not turn every chair and pencil into a sampled light.
    if hasattr(mat, "cycles"):
        mat.cycles.emission_sampling = 'AUTO' if light else 'NONE'
    nt.links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])


def append_walls(scene, key):
    with bpy.data.libraries.load(str(WALLS), link=False) as (source, dest):
        assert key in source.collections, (key, source.collections)
        dest.collections = [key]
    wall = dest.collections[0]
    wall.name = "Arcade | Illustrated walls"
    wall.hide_viewport = wall.hide_render = False
    scene.collection.children.link(wall)
    return len(wall.all_objects)


def append_trim(scene, path):
    if not path.exists():
        return 0
    with bpy.data.libraries.load(str(path), link=False) as (source, dest):
        dest.objects = source.objects[:]
    trim = bpy.data.collections.new("Arcade | Party reliefs")
    scene.collection.children.link(trim)
    for obj in dest.objects:
        if obj and obj.type == "MESH":
            trim.objects.link(obj)
            obj.hide_viewport = obj.hide_render = False
    if not trim.objects:
        raise RuntimeError(f"No relief meshes found in {path}")
    return len(trim.objects)


def paint(objects, colors):
    mapped, unknown = {}, set()
    mats = {s.material for obj in objects if obj.type == 'MESH' for s in obj.material_slots if s.material}
    for mat in sorted(mats, key=lambda m:m.name):
        token = re.sub(r"(?:\.\d+)+$", "", mat.name)
        if token not in colors:
            unknown.add(mat.name)
            continue
        plastic(mat, token, colors[token])
        mapped[mat.name] = colors[token]
    return mapped, sorted(unknown)


def classroom_finishes(scene, colors, mapped):
    # The wall shares the plaster mesh material. Change just its material slot.
    wall = scene.objects["Front teaching wall"]
    sage = wall.active_material.copy()
    sage.name = "sage"
    plastic(sage, "sage", colors["sage"])
    wall.active_material = sage
    mapped["sage"] = colors["sage"]

    # World-space tile finish with a quiet grout line, no extra geometry.
    floor = scene.objects["Floor"].active_material
    tree = floor.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    p = tree.nodes.new("ShaderNodeNewGeometry")
    p.location = (-820, 100)
    tile = tree.nodes.new("ShaderNodeTexBrick")
    tile.location = (-555, 125)
    tile.offset = 0
    for socket, code in [("Color1", colors["carpet"]), ("Color2", "D7D5CE"), ("Mortar", "B6B5AD")]:
        tile.inputs[socket].default_value = (*rgb(code), 1)
    for socket, value in [("Scale", 1), ("Brick Width", 4), ("Row Height", 4), ("Mortar Size", .022)]:
        tile.inputs[socket].default_value = value
    tree.links.new(p.outputs["Position"], tile.inputs["Vector"])
    for socket in ("Base Color", "Emission Color"):
        tree.links.new(tile.outputs["Color"], shader.inputs[socket])
    shader.inputs["Roughness"].default_value = .45


def setup(scene, key):
    # Large soft sources keep the authored interiors legible and sculpted.
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0
    scene.view_settings.gamma = 1
    for light in bpy.data.lights:
        light.energy *= {"Classroom": .57, "LivingRoom": .49, "Supermarket": .67, "Gym": .81}[key]
        if key=="Supermarket" and light.type=="AREA" and light.energy>6500:
            light.energy *= .34
        light.color = (1, .982, .963)
        if key == "Classroom" and light.type == "AREA" and light.size > 20:
            light.energy *= 1.68
            light.color = (1, .946, .852)
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (.85, .91, 1, 1) if key == "Classroom" else (.33, .74, 1, 1)
        bg.inputs['Strength'].default_value = 1
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.max_bounces = 3
    scene.cycles.diffuse_bounces = 1
    scene.cycles.glossy_bounces = 1
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(OUT / (key + "-render.png"))
    scene["ArcadeRoom"] = key
    scene["Palette"] = "src/server/ArcadeArt.lua"
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type != "VIEW_3D":
                continue
            space = area.spaces.active
            space.region_3d.view_perspective = "CAMERA"
            space.shading.type = "SOLID"
            space.shading.light = "STUDIO"
            space.shading.color_type = "MATERIAL"
            space.shading.show_cavity = True
            space.shading.cavity_type = "BOTH"
            space.overlay.show_overlays = False


def build(key, options, palette):
    path = ART / (ROOMS[key] + ".blend")
    trim = OUT / "trim" / (key + ".blend")
    if options.require_trim and not trim.exists():
        raise FileNotFoundError(trim)
    bpy.ops.wm.open_mainfile(filepath=str(path), load_ui=False)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    base = sum(o.type == "MESH" for o in scene.objects)
    walls = append_walls(scene, key)
    colors = {**palette["common"], **palette[key]}
    mapped, unknown = paint(scene.objects, colors)
    assert not unknown, f"Unmapped base or wall material: {unknown}"
    if key == "Classroom":
        classroom_finishes(scene, colors, mapped)
    count = append_trim(scene, trim)
    trim_palette = {}
    if count:
        # Relief libraries store the original swatch instead of a token.
        overrides = {code: colors[token] for token, code in palette["common"].items()}
        detail = bpy.data.collections["Arcade | Party reliefs"].objects
        for mat in {s.material for obj in detail for s in obj.material_slots if s.material}:
            token = re.sub(r"(?:\.\d+)+$", "", mat.name)
            code = token if re.fullmatch("[A-Fa-f0-9]{6}",token) else colors[token]
            if key == "Classroom":
                code = overrides.get(code, code)
            plastic(mat, token, code)
            trim_palette[mat.name] = code
    setup(scene, key)
    bpy.context.view_layer.update()
    assert sum(o.type=="MESH" for o in scene.objects) == base + walls + count
    out = OUT / (key + ".blend")
    assert out.resolve() != path.resolve()
    bpy.ops.wm.save_as_mainfile(filepath=str(out), compress=True, relative_remap=True)
    info = {
        "source": path.name, "sourceSha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "roomMeshes": base, "wallMeshes": walls, "reliefMeshes": count,
        "palette": mapped, "trimPalette": dict(sorted(trim_palette.items())),
        "sha256": hashlib.sha256(out.read_bytes()).hexdigest(),
    }
    print("ARCADE", key, base, walls, count, len(mapped), "trim swatches:", len(trim_palette), flush=True)
    if options.preview:
        scene.cycles.samples = 9
        scene.render.resolution_x = 928
        scene.render.resolution_y = 580
        scene.render.filepath = str(OUT / (key + "-preview.png"))
        bpy.ops.render.render(write_still=True)
    return info


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", choices=ROOMS)
    parser.add_argument("--preview", action="store_true")
    parser.add_argument("--require-trim", action="store_true")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    rooms = [options.only] if options.only else list(ROOMS)
    manifest = OUT / "rooms.json"
    report = json.loads(manifest.read_text()) if options.only and manifest.exists() else {}
    palette = read_palette()
    for key in rooms:
        report[key] = build(key, options, palette)
    manifest.write_text(json.dumps(report, indent=2) + "\n")
