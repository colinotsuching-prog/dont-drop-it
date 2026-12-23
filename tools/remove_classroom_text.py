"""Remove classroom lettering from the authored scene and re-export its art.

The main generator also omits these objects, so a complete rebuild stays text-free.
This targeted update preserves the existing furniture, transforms and colliders.
Run with Blender --background --python tools/remove_classroom_text.py.
"""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
exec((ROOT / 'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
scene_path = OUT / 'Classroom-Reference.blend'
report_path = OUT / 'Classroom-report.json'
before = json.loads(report_path.read_text())
bpy.ops.wm.open_mainfile(filepath=str(scene_path))
collection = bpy.data.collections['Classroom']
names = {
    'Board header', 'Lesson title', 'Lesson text', 'Alphabet letter',
    'Bulletin number', 'Display heading', 'Rear encouragement', 'Poster word',
    'Exit letters', 'Writing line', 'Lesson rule',
}
removed = []
for obj in list(collection.objects):
    if obj.name.split('.')[0] in names or obj.type == 'FONT':
        removed.append(obj.name)
        bpy.data.objects.remove(obj, do_unlink=True)
objects = list(collection.objects)
colliders = before['colliders']
COLORS.update(before['colors'])
groups = {}
export('Classroom')
bpy.data.collections.remove(collection)
groups['Classroom'].name = 'Classroom'
groups['Classroom'].hide_render = False
groups['Classroom'].hide_viewport = False
after = json.loads(report_path.read_text())
for key, value in before.items():
    if key not in ('meshes', 'mesh_count', 'colliders'):
        after[key] = value
after['classroom_text'] = False
report_path.write_text(json.dumps(after, indent=2))
assert after['colliders'] == before['colliders']
assert not any(o.name.split('.')[0] in names or o.type == 'FONT' for o in groups['Classroom'].objects)
scene = bpy.context.scene
scene.render.filepath = str(OUT / 'Classroom-Reference-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(scene_path))
bpy.ops.render.render(write_still=True)
result = {'removed_objects': removed, 'mesh_count': after['mesh_count'],
          'triangles': sum(m['triangles'] for m in after['meshes']),
          'colliders_unchanged': True, 'remaining_text_objects': 0}
(OUT / 'Classroom-text-removal.json').write_text(json.dumps(result, indent=2))
print('CLASSROOM TEXT REMOVED', json.dumps(result), flush=True)
