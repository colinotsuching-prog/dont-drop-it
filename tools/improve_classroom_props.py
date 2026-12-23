"""Upgrade pencils/binders in the existing Blender classroom, then re-export."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[1]
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
scene_path=OUT/'Classroom-Reference.blend'
report_path=OUT/'Classroom-report.json'
before=json.loads(report_path.read_text())
bpy.ops.wm.open_mainfile(filepath=str(scene_path))
collection=bpy.data.collections['Classroom']
removed=[]
if before.get('school_supply_layout')!=2:
    for obj in collection.objects:
        if obj.name.split('.')[0] in ('Desk supply caddy base','Caddy side','Caddy end'):
            obj.location.y+=.23  # Move trays toward the rear of their desktops.
for obj in list(collection.objects):
    if obj.name.split('.')[0] in ('Class colored pencil','Student notebook','Teacher document stack') or obj.name.startswith('Supply '):
        removed.append(obj.name);bpy.data.objects.remove(obj,do_unlink=True)
objects=list(collection.objects);colliders=before['colliders'];groups={}
COLORS.update(before['colors']);M={mat.name:mat for mat in bpy.data.materials}
exec((ROOT/'tools/classroom_props.py').read_text())
first=len(objects)
for ci,cx in enumerate((-23,0,23)):
    for row,z in enumerate((-23,-3,17)):
        for side in (-1,1):classroom_desk_props(cx+side*2.72,z,ci,row,side)
classroom_teacher_props()
for obj in objects[first:]:
    if obj.type=='MESH' and obj.data.vertices:
        center=sum((Vector(corner)for corner in obj.bound_box),Vector())/8
        obj.data.transform(Matrix.Translation(-center));obj.matrix_world=obj.matrix_world@Matrix.Translation(center)
export('Classroom')
bpy.data.collections.remove(collection);groups['Classroom'].name='Classroom'
groups['Classroom'].hide_render=False;groups['Classroom'].hide_viewport=False
after=json.loads(report_path.read_text())
for key,value in before.items():
    if key not in ('meshes','mesh_count','colliders','colors'):after[key]=value
after['school_supplies']=PROP_COUNTS
after['school_supply_layout']=2
after['school_supplies_detail']='Hexagonal pencils with wood/graphite tips, ferrules and erasers; layered binders with tabs; open three-ring teacher binder'
report_path.write_text(json.dumps(after,indent=2))
assert after['colliders']==before['colliders']
assert not any(o.type=='FONT' for o in groups['Classroom'].objects)
assert PROP_COUNTS=={'pencils':108,'closed_binders':18,'open_binders':1}
scene=bpy.context.scene;camera=scene.camera
scene.render.filepath=str(OUT/'Classroom-Reference-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(scene_path))
bpy.ops.render.render(write_still=True)
original_matrix=camera.matrix_world.copy();original_lens=camera.data.lens
original_samples=scene.cycles.samples
for filename,position,target in [
    ('Classroom-Supplies-detail.png',(.5,6.5,21),(-2.4,3.7,17)),
    ('Classroom-Binder-detail.png',(.3,5.6,-31.7),(-1.8,3.5,-34)),
]:
    camera.location=v(position);camera.rotation_euler=(Vector(v(target))-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.lens=45;scene.cycles.samples=40
    scene.render.filepath=str(OUT/filename);bpy.ops.render.render(write_still=True)
camera.matrix_world=original_matrix;camera.data.lens=original_lens;scene.cycles.samples=original_samples
scene.render.filepath=str(OUT/'Classroom-Reference-preview.png')
result={'removed_old_objects':len(removed),'new_prop_counts':PROP_COUNTS,
        'mesh_count':after['mesh_count'],'triangles':sum(m['triangles']for m in after['meshes']),
        'colliders_unchanged':True,'classroom_text':False}
(OUT/'Classroom-props-report.json').write_text(json.dumps(result,indent=2))
print('CLASSROOM PROPS IMPROVED',json.dumps(result),flush=True)
