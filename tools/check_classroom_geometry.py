"""Compare the two classroom masters before and after a materials-only revision.
Pass two .blend paths after Blender's -- separator, relative to the project.
"""
from pathlib import Path
import bpy
import hashlib
import struct
import sys

root = Path(__file__).resolve().parents[1]

def signature(path):
    bpy.ops.wm.open_mainfile(filepath=str(root / path), load_ui=False)
    result = {}
    for obj in bpy.context.scene.objects:
        digest = hashlib.sha256()
        digest.update(obj.type.encode())
        for row in obj.matrix_world:
            digest.update(struct.pack('<4f', *row))
        if obj.type == 'MESH':
            for vertex in obj.data.vertices:
                digest.update(struct.pack('<3f', *vertex.co))
            for face in obj.data.polygons:
                digest.update(struct.pack('<I',len(face.vertices)))
                digest.update(struct.pack('<%dI' % len(face.vertices), *face.vertices))
        result[obj.name] = digest.hexdigest()
    return result

a, b = sys.argv[sys.argv.index('--')+1:]
before, after = signature(a), signature(b)
changed = [name for name in set(before) | set(after) if before.get(name) != after.get(name)]
assert not changed, (len(changed), sorted(changed)[:10])
print(f"Verified {len(before)} object names, types, transforms and all mesh coordinates and faces.")
