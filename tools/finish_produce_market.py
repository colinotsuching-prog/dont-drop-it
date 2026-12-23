"""Correct the first export's sign direction and regenerate its source/export."""
from pathlib import Path
import json,math
ROOT=Path(__file__).resolve().parents[1]
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
from mathutils import Matrix
before=json.loads((OUT/'Supermarket-report.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(OUT/'Supermarket-Produce.blend'))
collection=bpy.data.collections['Supermarket']
for obj in collection.objects:
 if obj.name.split('.')[0]in('Produce price','Hanging produce title','Hanging price text'):
  if abs(obj.rotation_euler.z)>1:
   origin=obj.location.copy();obj.matrix_world=Matrix.Translation(origin)@Matrix.Rotation(-math.pi,4,'Z')@Matrix.Translation(-origin)@obj.matrix_world
objects=list(collection.objects);colliders=before['colliders'];groups={};COLORS.update(before['colors'])
export('Supermarket')
bpy.data.collections.remove(collection);groups['Supermarket'].name='Supermarket';groups['Supermarket'].hide_render=False;groups['Supermarket'].hide_viewport=False
after=json.loads((OUT/'Supermarket-report.json').read_text())
for key,value in before.items():
 if key not in('meshes','mesh_count','colliders'):after[key]=value
after['sign_orientation']='Faces main entrance'
(OUT/'Supermarket-report.json').write_text(json.dumps(after,indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Supermarket-Produce.blend'))
bpy.ops.render.render(write_still=True)
print('PRODUCE FINISH COMPLETE',after['mesh_count'],sum(m['triangles']for m in after['meshes']),flush=True)
