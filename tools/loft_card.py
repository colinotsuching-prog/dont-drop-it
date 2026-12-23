"""Build the voting card from the loft and the playable launcher coordinates."""
from pathlib import Path
from mathutils import Vector
import json
import math
import re
import sys
import bpy

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / "tools"))
bpy.ops.wm.open_mainfile(filepath=str(root / "art/reference/LivingRoom.blend"))
scene = bpy.context.scene
for obj in scene.objects:
    name = obj.name.split(".")[0]
    if "stair" in name.lower() or name in {"Ivory stringer", "Newel", "Rail"}:
        obj.hide_render = True


def material(name, color, strength=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    p = mat.node_tree.nodes.get("Principled BSDF")
    rgb = tuple((v / 255) ** 2.2 for v in bytes.fromhex(color)) + (1,)
    p.inputs["Base Color"].default_value = rgb
    p.inputs["Emission Color"].default_value = rgb
    p.inputs["Emission Strength"].default_value = strength
    p.inputs["Roughness"].default_value = 0.36
    return mat


def finish(name, mat, edge):
    part = bpy.context.object
    part.name = name
    part.data.materials.append(mat)
    bevel = part.modifiers.new("Rolled edge", "BEVEL")
    bevel.width = edge
    bevel.segments = 3


layers = [
    (.155, 8.9, .31, material("Bumper", "242943")),
    (.314, 8.55, .08, material("Rim", "FCB147", .48)),
    (.36, 8.19, .08, material("Pulse", "73F5FF", 4.1)),
    (.41, 7.55, .10, material("Cushion", "335794")),
    (.47, 6.82, .06, material("Launch surface", "172953")),
]
chevron = material("Launch", "83F8FF", 3.5)
gold = material("Top", "FFF5B9", 3)
source = (root / "src/server/Loft.lua").read_text()
pads = re.findall(r"center=V\(([-.\d]+),0,([-.\d]+)\)", source)
assert len(pads) == 2
gap = float(re.search(r"local openingHalfWidth=([.\d]+)", source)[1])
west, east = [float(p[0]) for p in pads]
metal = material("Balcony graphite", "333745")


def railing(x, h, width, depth, height):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, 16.4, h))
    bpy.context.object.dimensions = (width, depth, height)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish("Balcony", metal, .045)


for a, b in [(-34.7, west-gap), (west+gap, east-gap), (east+gap, 34.7)]:
    steps = max(1, math.floor((b-a-.6)/7 + .5))
    for i in range(steps+1):
        railing(a+.3+(b-a-.6)*i/steps, 18.08, .6, .57, 4)
    for height in (17.22, 18.76, 20):
        railing((a+b)/2, height, b-a, .69 if height == 20 else .29, .68 if height == 20 else .24)


for sx, sz in pads:
    x, y = float(sx), -float(sz)
    for h, d, thick, mat in layers:
        bpy.ops.mesh.primitive_cylinder_add(vertices=80, radius=d / 2, depth=thick, location=(x, y, h))
        finish(mat.name, mat, min(thick * .34, .06))
    for j in (-1, 0, 1):
        for sign in (-1, 1):
            bpy.ops.mesh.primitive_cube_add(size=1, location=(x + .86 * sign, y - j * 1.29, .51))
            part = bpy.context.object
            part.dimensions = (2.16, .45, .065)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            part.rotation_euler.z = -.51 * sign
            finish("Arrow", gold if j == -1 else chevron, .02)
    for i in range(12):
        a = i * math.pi / 6
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x + 3.93 * math.sin(a), y + 3.93 * math.cos(a), .43))
        part = bpy.context.object
        part.dimensions = (.22, .42, .08)
        part.rotation_euler.z = -a
        finish("Inset", layers[0][-1], .01)

cam = scene.camera
cam.location = (8, -32.5, 14.5)
cam.rotation_euler = (Vector((-3, 8, 10)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 19.5
cam.data.dof.use_dof = False
draft = "--draft" in sys.argv
scene.render.resolution_x = 1536
scene.render.resolution_y = 1344
scene.render.resolution_percentage = 35 if draft else 100
scene.cycles.samples = 5 if draft else 32
scene.cycles.use_denoising = True
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(root / ("art/reference/LoftCard-draft.png" if draft else "art/reference/LoftCard.png"))
bpy.ops.render.render(write_still=True)
if "--pack" in sys.argv and not draft:
    from pack_card_rgba import pack
    index = root / "art/reference/cards.json"
    catalog = json.loads(index.read_text())
    catalog["MapLivingRoom"] = dict(png="reference/LoftCard.png",
                                     **pack("MapLivingRoom", Path(scene.render.filepath), 960))
    index.write_text(json.dumps(catalog, indent=2) + "\n")
