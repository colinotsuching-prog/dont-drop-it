"""Blender --background --factory-startup --python tools/transfer_balloons.py

Reconstruct the 21 in-game Court Collection shells, 11 independently animated
details and one reusable tether. Use a shared swatch atlas so uploaders that
discard per-face colors cannot change the printed designs. Keep a name ->
bounds map so Studio can restore the exact center of flight after import.
"""
import base64
import json
import re
import struct
from pathlib import Path

import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
out = root / 'art' / 'transfer'
out.mkdir(exist_ok=True, parents=True)
source = root / 'src' / 'shared'
collection = json.loads((root / 'art/court-balloons/manifest.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = 'NONE'
swatches = {}
manifest = {}
frames = {}
grid = 16
neutral = bpy.data.materials.new('White')
neutral.diffuse_color = (1, 1, 1, 1)


def to_blender(vec):
    return Vector((vec[0], -vec[2], vec[1]))


def unpack(blob, count, palette):
    data = base64.b64decode(blob, validate=True)
    vertices = list(struct.iter_unpack('<hhhbbb', data[:count * 9]))
    points = [Vector(row[:3]) / 8192 for row in vertices]
    normals = [Vector(row[3:]).normalized() for row in vertices]
    faces = [(a, b, c, palette[tag % 128], tag >= 128)
             for a, b, c, tag in struct.iter_unpack('<HHHB', data[count * 9:])]
    return points, normals, faces


def tether():
    chunks = sorted((source/'BalloonGeometry').glob('Chunk*.lua'))
    geometry = json.loads(''.join(p.read_text().strip()[len('return [==['):-4] for p in chunks))
    string = next(row for row in geometry if row['Name'] == 'BalloonString')
    placement = Vector(string['Center']) + Vector((0, .085, 0))
    vs, fs = string['Vertices'], string['Faces']
    points = [Vector(vs[k:k+3]) + placement for k in range(0, len(vs), 6)]
    normals = [Vector(vs[k+3:k+6]).normalized() for k in range(0, len(vs), 6)]
    faces = [(fs[k]-1, fs[k+1]-1, fs[k+2]-1, 'FFF8EC', False) for k in range(0, len(fs), 3)]
    return points, normals, faces


def emit(skin, name, finish, motion, position, points, normals, faces):
    label = f'DP{len(manifest)+1:03}'
    lower = Vector(map(min, zip(*points)))
    upper = Vector(map(max, zip(*points)))
    center = (lower + upper) * .5
    size = upper - lower
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata([to_blender(p - center) for p in points], [], [f[:3] for f in faces])
    mesh.materials.append(neutral)
    mesh.update()
    assert 0 < len(mesh.polygons) == len(faces) < 6000
    uv = mesh.uv_layers.new(name='Swatches')
    corner_normals = []
    for poly, face in zip(mesh.polygons, faces):
        assert poly.area > 0
        index = swatches.setdefault(face[3], len(swatches))
        x, y = index % grid, index // grid
        assert y < grid
        # Give each face a nonzero UV area within the middle eighth of its tile.
        # Derivatives remain local, even at the shell's sharply printed seams.
        poly.use_smooth = not face[4]
        for k, (u, v) in zip(poly.loop_indices, ((.44,.44), (.56,.44), (.50,.56))):
            uv.data[k].uv = (x + u) / grid, (y + v) / grid
            i = mesh.loops[k].vertex_index
            corner_normals.append(poly.normal.copy() if face[4] else to_blender(normals[i]))
    mesh.normals_split_custom_set(corner_normals)
    mesh.update()
    obj = bpy.data.objects.new(label, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = position + to_blender(center)
    manifest[label] = dict(skin=skin, name=name, finish=finish, motion=motion,
                           center=list(center), size=list(size), triangles=len(faces))
    frames.setdefault(skin, []).append(label)


for index, (skin, row) in enumerate(collection.items()):
    data = (source / 'CourtBalloons' / (skin + '.lua')).read_text()
    parts = re.findall(r'Name="(\w+)",Finish="(\w+)",Motion="(\w*)",Count=(\d+),Palette=\{(.+?)\},Data="(.+?)"', data)
    assert len(parts) == row['parts']
    for name, finish, motion, count, palette, blob in parts:
        position = Vector(((index % 7 - 3)*4.52, 0, 5.43*(1 - index//7)))
        emit(skin, name, finish, motion, position, *unpack(blob, int(count), json.loads('['+palette+']')))

emit('Tether', 'BalloonString', 'Vinyl', '', Vector((-3*4.52, 0, -5.43)), *tether())
assert len(manifest) == 33
fbx = out / 'Balloons.fbx'
# Texture is uploaded separately and assigned by the client on each MeshPart.
bpy.ops.export_scene.fbx(filepath=str(fbx), object_types={'MESH'}, bake_anim=False,
                         axis_forward='-Z', axis_up='Y', use_triangles=True,
                         bake_space_transform=True, apply_unit_scale=False,
                         mesh_smooth_type='FACE', use_mesh_modifiers=False, use_tspace=True)
# This is a material lookup table, not a color-managed beauty render. Write
# exact byte values and verify them after round-tripping through Blender.
palette = [tuple(v/255 for v in bytes.fromhex(col)) + (1,) for col in swatches]
palette += [(1, 1, 1, 1)] * (grid*grid - len(palette))
resolution = grid * 16
atlas = bpy.data.images.new('BalloonPalette', width=resolution, height=resolution, alpha=False)
atlas.colorspace_settings.name = 'Non-Color'
atlas.pixels[:] = [c for y in range(resolution) for x in range(resolution)
                   for c in palette[y//16*grid + x//16]]
atlas.filepath_raw = str(out/'BalloonPalette.png')
atlas.file_format = 'PNG'
atlas.save()
atlas.reload()
for col, i in swatches.items():
    offset = ((i//grid*16+8)*resolution + (i%grid*16+8))*4
    assert bytes(round(x*255) for x in atlas.pixels[offset:offset+3]) == bytes.fromhex(col)

# Reimport the actual export and compare per-mesh counts, UVs and dimensions.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(fbx), use_custom_normals=True)
assert set(bpy.data.objects.keys()) == set(manifest)
for obj in bpy.data.objects:
    rec = manifest[obj.name]
    mesh = obj.data
    assert len(mesh.polygons) == rec['triangles']
    assert len(mesh.uv_layers) == 1
    assert all(0 < min(loop.uv) <= max(loop.uv) < 1 for loop in mesh.uv_layers.active.data)
    assert all(n.vector.length > .99 for n in mesh.corner_normals)
    bounds = [obj.matrix_world @ Vector(point) for point in obj.bound_box]
    extent = Vector(map(max, zip(*bounds))) - Vector(map(min, zip(*bounds)))
    assert (extent - Vector(abs(x) for x in to_blender(rec['size']))).length < .001, (obj.name, extent, obj.dimensions, rec['size'])

(out/'Balloons.json').write_text(json.dumps(manifest, indent=2)+'\n')
lua = ['-- Authored flight-space bounds from tools/transfer_balloons.py.', 'local v=Vector3.new', 'return {']
for skin, ids in frames.items():
    lua.append(' '+skin+'={')
    for key in ids:
        rec = manifest[key]
        vec = lambda a: 'v('+','.join(f'{x:.9g}' for x in a)+')'
        lua.append('  {Id="%s",Name="%s",Finish="%s",Motion="%s",Position=%s,Size=%s,Triangles=%d},' % (
            key, rec['name'], rec['finish'], rec['motion'], vec(rec['center']), vec(rec['size']), rec['triangles']))
    lua.append(' },')
lua.append('}')
(root / 'src/client/BalloonFrames.lua').write_text('\n'.join(lua)+'\n')
print('Verified',len(manifest),'meshes',sum(rec['triangles'] for rec in manifest.values()),'triangles',len(swatches),'palette entries')
