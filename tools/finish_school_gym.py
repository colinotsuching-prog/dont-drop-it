from pathlib import Path
import bpy,bmesh,json
ROOT=Path(__file__).resolve().parents[1]
# Load shared exporter helpers before opening the authored scene.
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
bpy.ops.wm.open_mainfile(filepath=str(OUT/'Gym-School.blend'))
M={m.name:m for m in bpy.data.materials};report=json.loads((OUT/'Gym-report.json').read_text());COLORS=report['colors'];colliders=report['colliders'];groups={};objects=list(bpy.data.collections['Gym'].objects)
# Closed cuboids use outside-facing normals; flat court markings face upward.
count=0
for o in objects:
 if o.type!='MESH':continue
 boxlike=len(o.data.vertices)==8 and len(o.data.polygons)==6
 planar=o.name.startswith(('Center circle','Center diamond crest','Center crest ring','Free throw circle','Three point arc'))
 # Beveled boxes were already evaluated: their semantic names identify those surfaces.
 beveled=o.name.startswith(('Blue padded wall panel','End wall padding','Blue bleacher seat','High bay housing','Backboard perimeter','Scoreboard frame'))
 if boxlike or planar or beveled:
  mesh=bmesh.new();mesh.from_mesh(o.data);bmesh.ops.reverse_faces(mesh,faces=list(mesh.faces));mesh.to_mesh(o.data);mesh.free();o.data.update();count+=1
# Remove the old collection after export has moved the source meshes.
old=bpy.data.collections['Gym'];old.name='GymPrevious'
export('Gym');bpy.data.collections.remove(old)
new=json.loads((OUT/'Gym-report.json').read_text());new.update({k:v for k,v in report.items()if k not in('meshes','mesh_count','colliders')});(OUT/'Gym-report.json').write_text(json.dumps(new,indent=2))
for g in groups.values():g.hide_viewport=False;g.hide_render=False
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Gym-School.blend'));bpy.ops.render.render(write_still=True)
print('Corrected outward normals',count,flush=True)
