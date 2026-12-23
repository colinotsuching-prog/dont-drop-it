"""Classroom-only Poly Haven furniture pass. Does not rebuild other arenas or the lobby.
CC0 source: Ethan Place / Poly Haven SchoolDesk_01 and SchoolChair_01.
Preserves all authored collision proxies and desk placement. Saves textured Blender
source, then exports a small color-palette bake for the current UV-free Roblox path.
"""
from pathlib import Path
import json,math,shutil,sys
ROOT=Path(__file__).resolve().parents[1]
original=(ROOT/'tools/build_art.py').read_text()
exec(original.split("\nroom('Classroom')")[0])
import numpy as np
from mathutils import Matrix
BASE=ROOT/'art/third_party/PolyHaven'
BACKUP=ROOT/'art/backups/classroom-before-polyhaven';BACKUP.mkdir(parents=True,exist_ok=True)
for name in ('Classroom.glb','Classroom-report.json','Classroom-preview.png'):
 target=ROOT/'art'/name
 if target.exists() and not (BACKUP/name).exists():shutil.copy2(target,BACKUP/name)
old_report=json.loads((BACKUP/'Classroom-report.json').read_text())
source_objects=[];templates={};fit_report={}
for asset in ('SchoolDesk_01','SchoolChair_01'):
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(BASE/asset/(asset+'_1k.gltf')))
 imported=[o for o in bpy.data.objects if o not in before and o.type=='MESH'];assert len(imported)==1
 obj=imported[0];obj.data.transform(obj.matrix_world);obj.matrix_world=Matrix.Identity(4)
 mesh=obj.data;points=[v.co for v in mesh.vertices];low=Vector(tuple(min(v[i] for v in points) for i in range(3)));high=Vector(tuple(max(v[i] for v in points) for i in range(3)))
 if asset=='SchoolDesk_01':
  # Preserve the established tabletop collider footprint and top height.
  scale=Vector((5.04/(high.x-low.x),2.94/(high.y-low.y),3.3285/(high.z-low.z)))
  for vtx in mesh.vertices:vtx.co=Vector(((vtx.co.x-(low.x+high.x)/2)*scale.x,(vtx.co.y-(low.y+high.y)/2)*scale.y,(vtx.co.z-low.z)*scale.z))
 else:
  # Source chair faces opposite the classroom direction. Align its seat center
  # and back position with the existing 2.31-wide seat / 3.78-high back proxy.
  seat=[v for v in points if .47<v.z<.53];back=[v for v in points if v.z>.70]
  seat_mid=(min(v.y for v in seat)+max(v.y for v in seat))/2
  back_mid=sum(v.y for v in back)/len(back)
  scale=Vector((2.31/(high.x-low.x),.924/(back_mid-seat_mid),3.78/(high.z-low.z)))
  for vtx in mesh.vertices:vtx.co=Vector((-(vtx.co.x-(low.x+high.x)/2)*scale.x,-(vtx.co.y-seat_mid)*scale.y,(vtx.co.z-low.z)*scale.z))
 mesh.update();mesh.calc_loop_triangles();templates[asset]=mesh.copy();templates[asset].use_fake_user=True
 fit_report[asset]={'source_dimensions_m':list(high-low),'source_triangles':len(mesh.loop_triangles),'scale_xyz':list(scale),'target_height_studs':3.3285 if asset=='SchoolDesk_01' else 3.78,'fitted_dimensions_studs':[max(v.co[i] for v in mesh.vertices)-min(v.co[i] for v in mesh.vertices) for i in range(3)]}
 bpy.data.objects.remove(obj,do_unlink=True)

old_desk=desk
furniture_labels=('Maple rounded desk','Teal desk edge','Underdesk tray','Desk bent steel frame','Rubber desk foot','Molded chair seat','Curved chair back','Tubular chair frame','Rear chair leg')
def desk(x,z,i):
 first=len(objects);old_desk(x,z,i)
 for obj in list(objects[first:]):
  if any(obj.name.startswith(label) for label in furniture_labels):objects.remove(obj);bpy.data.objects.remove(obj,do_unlink=True)
 for asset,offset in (('SchoolDesk_01',0),('SchoolChair_01',2.856)):
  obj=bpy.data.objects.new('PolyHaven '+asset,templates[asset]);bpy.context.collection.objects.link(obj);obj.location=v((x,0,z+offset));objects.append(obj);source_objects.append((obj,asset))

# Run exactly the original classroom construction through, but not including, export.
classroom_body=original.split("\nroom('Classroom')",1)[1].split("\nexport('Classroom')",1)[0]
exec("room('Classroom')"+classroom_body)
assert colliders==old_report['colliders'],'Furniture pass must not change any collision proxy'
assert len(source_objects)==24

# Real source PBR materials are packed into the authored Blender scene.
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=48;scene.cycles.use_denoising=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.55,.64,.78,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.5
for p,power,size,color in [((-42,27,0),21000,30,(1,.88,.72)),((20,28,10),14000,38,(.82,.9,1)),((0,29,-25),11000,30,(1,.91,.78))]:
 bpy.ops.object.light_add(type='AREA',location=v(p));light=bpy.context.object;light.data.energy=power;light.data.shape='DISK';light.data.size=size;light.data.color=color;light.rotation_euler=(Vector(v((-12,2,0)))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((0,6.6,18)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((-19,2.5,-2)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=26;scene.camera=cam
scene.render.resolution_x=1600;scene.render.resolution_y=1000;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Classroom-Realism-preview.png')
if '--runtime-only' not in sys.argv:
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Classroom-Realism.blend'));bpy.ops.render.render(write_still=True)

# Bake the base-color texture to 6 desk / 4 chair material colors, retaining geometry.
# Triangles keep their UV-derived material colors instead of becoming a single gray mesh.
palette_report={}
for asset,count in (('SchoolDesk_01',6),('SchoolChair_01',4)):
 mesh=templates[asset];image=bpy.data.images.load(str(BASE/asset/'textures'/(asset+'_diff_1k.jpg')),check_existing=False);image.colorspace_settings.name='Non-Color'
 pixels=np.array(image.pixels[:],dtype=np.float32).reshape(image.size[1],image.size[0],4)[:,:,:3];uv=mesh.uv_layers.active.data
 samples=[]
 for poly in mesh.polygons:
  coords=[uv[li].uv for li in poly.loop_indices];coords.append(sum(coords,Vector((0,0)))/len(coords))
  sampled=[pixels[int(float(c.y)%1*(image.size[1]-1)),int(float(c.x)%1*(image.size[0]-1))] for c in coords]
  samples.append(np.mean(sampled,axis=0))
 samples=np.array(samples);order=np.argsort(samples.mean(axis=1));centers=samples[order[np.linspace(0,len(order)-1,count).astype(int)]].copy()
 for _ in range(30):
  labels=((samples[:,None,:]-centers[None,:,:])**2).sum(axis=2).argmin(axis=1)
  for k in range(count):
   if (labels==k).any():centers[k]=samples[labels==k].mean(axis=0)
 baked=mesh.copy();baked.materials.clear();prefix='PH_Desk' if asset=='SchoolDesk_01' else 'PH_Chair';palette=[]
 for k,c in enumerate(centers):
  c=np.clip(c,0,1);name=f'{prefix}_{k:02d}';hexcolor=''.join(f'{round(float(x)*255):02X}' for x in c);COLORS[name]=hexcolor;mat=bpy.data.materials.new(name);mat.diffuse_color=(*c,1);mat.use_nodes=True;bsdf=mat.node_tree.nodes.get('Principled BSDF');bsdf.inputs['Base Color'].default_value=(*[srgb(float(x)) for x in c],1);bsdf.inputs['Roughness'].default_value=.48 if c.mean()<.25 else .67
  if c.mean()<.19:bsdf.inputs['Metallic'].default_value=.45
  baked.materials.append(mat);palette.append(hexcolor)
 for poly,k in zip(baked.polygons,labels):poly.material_index=int(k)
 for obj,a in source_objects:
  if a==asset:obj.data=baked
 palette_report[asset]={'palette':palette,'material_count':count,'method':'UV diffuse sample per source polygon, k-means palette'}
 bpy.data.images.remove(image)

export('Classroom')
report=json.loads((OUT/'Classroom-report.json').read_text());report['external_assets']=[{'asset':a,'source':f'https://polyhaven.com/a/{a}','license':'CC0-1.0','author':'Ethan Place','instances':12} for a in templates];report['external_asset_fit']=fit_report;report['color_bake']=palette_report;report['collision_proxies_unchanged']=True;(OUT/'Classroom-report.json').write_text(json.dumps(report,indent=2))
for collection in groups.values():collection.hide_render=False;collection.hide_viewport=False
scene.render.filepath=str(OUT/'Classroom-preview.png');bpy.ops.render.render(write_still=True)
(ROOT/'art/third_party/PolyHaven/classroom-integration.json').write_text(json.dumps({'fits':fit_report,'palettes':palette_report,'collision_proxies_unchanged':True,'mesh_count':report['mesh_count'],'triangles':sum(m['triangles'] for m in report['meshes'])},indent=2))
print('CLASSROOM REALISM COMPLETE',report['mesh_count'],sum(m['triangles'] for m in report['meshes']),flush=True)
