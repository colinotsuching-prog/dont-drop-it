import bpy,json
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1];BASE=ROOT/'art/third_party/PolyHaven'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
summary={}
for asset in ('SchoolDesk_01','SchoolChair_01'):
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(BASE/asset/(asset+'_1k.gltf')));objs=[o for o in bpy.data.objects if o not in before and o.type=='MESH'];allv=[o.matrix_world@v.co for o in objs for v in o.data.vertices]
 bounds=[[min(v[i] for v in allv),max(v[i] for v in allv)] for i in range(3)];summary[asset]={'bounds_blender':bounds,'objects':[]}
 for o in objs:
  o.data.calc_loop_triangles();summary[asset]['objects'].append({'name':o.name,'triangles':len(o.data.loop_triangles),'materials':[m.name for m in o.data.materials],'dimensions':list(o.dimensions),'rotation':list(o.rotation_euler),'world':list(o.location)})
  # Horizontal surface areas by z identify desktop/seat heights in metres.
  areas={}
  for p in o.data.polygons:
   if abs(p.normal.z)>.8:
    z=round((o.matrix_world@p.center).z,2);areas[z]=areas.get(z,0)+p.area
  summary[asset]['horizontal_surfaces_by_area']=sorted(areas.items(),key=lambda v:-v[1])[:10]
 for o in objs:o.location.x+=-1.1 if asset=='SchoolDesk_01' else 1.1
print(json.dumps(summary,indent=2));(BASE/'geometry-inspection.json').write_text(json.dumps(summary,indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(BASE/'SchoolFurniture-Source.blend'))
