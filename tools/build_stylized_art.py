"""Original rounded pastel classroom + hero balloon; does not rebuild the camp or other maps."""
from pathlib import Path
import json,math,shutil
ROOT=Path(__file__).resolve().parents[1]
original=(ROOT/'tools/build_art.py').read_text()
exec(original.split("\nroom('Classroom')")[0])
import bmesh
from mathutils import Matrix
backup=OUT/'backups/before-pastel-overhaul';backup.mkdir(parents=True,exist_ok=True)
for name in ('Classroom.glb','Classroom-report.json','Classroom-preview.png','Balloon.glb','Balloon-report.json'):
 if (OUT/name).exists() and not (backup/name).exists():shutil.copy2(OUT/name,backup/name)
old_colliders=json.loads((backup/'Classroom-report.json').read_text())['colliders']
COLORS.update({'cream':'FFF8EC','wall':'FFF0DE','teal':'79E6B2','navy':'34304F','wood':'F4D8B6','darkwood':'CEB496','gold':'FFE477','red':'FF729C','blue':'70CFFF','green':'62B58E','leaf':'79E6B2','white':'FFFDF7','metal':'A7AEC7','steel':'C0DAE3','purple':'AD91FF','pink':'FF86B7','glass':'B8E6FF','black':'34304F','orange':'FFBD8B'})
for name,h in COLORS.items():
 c=[int(h[i:i+2],16)/255 for i in (0,2,4)];mat=M[name];mat.diffuse_color=(*c,1);bsdf=mat.node_tree.nodes.get('Principled BSDF');bsdf.inputs['Base Color'].default_value=(*[srgb(x) for x in c],1);bsdf.inputs['Roughness'].default_value=.32 if name in ('teal','blue','purple','pink','red','white') else .48;bsdf.inputs['Metallic'].default_value=.1 if name in ('metal','steel') else 0
 if name=='glass':bsdf.inputs['Roughness'].default_value=.18;bsdf.inputs['Transmission Weight'].default_value=.35
font=bpy.data.fonts.load('/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf')
def label(n,p,body,size,mat='navy',rotation=(math.pi/2,0,0)):
 bpy.ops.object.text_add(location=v(p));o=bpy.context.object;o.data.body=body;o.data.align_x='CENTER';o.data.font=font;o.data.size=size;o.data.extrude=.003;o.data.bevel_depth=0;o.data.resolution_u=2;o.rotation_euler=rotation;bpy.ops.object.convert(target='MESH');return finish(bpy.context.object,n,mat)

def rounded(n,p,s,r,mat,plane='XZ'):
 w,h,t=(s[0],s[2],s[1]) if plane=='XZ' else s
 r=min(r,w/2-.001,h/2-.001);uv=[]
 for cx,cy,start in [(w/2-r,h/2-r,0),(-w/2+r,h/2-r,math.pi/2),(-w/2+r,-h/2+r,math.pi),(w/2-r,-h/2+r,math.pi*1.5)]:
  for j in range(9):a=start+j*math.pi/16;uv.append((cx+r*math.cos(a),cy+r*math.sin(a)))
 verts=[]
 for depth in (-t/2,t/2):
  for x,y in uv:verts.append(v((p[0]+x,p[1]+depth,p[2]+y) if plane=='XZ' else (p[0]+x,p[1]+y,p[2]+depth)))
 N=len(uv);faces=[tuple(range(N-1,-1,-1)),tuple(range(N,2*N))]
 for i in range(N):j=(i+1)%N;faces.append((i,j,j+N,i+N))
 mesh=bpy.data.meshes.new(n);mesh.from_pydata(verts,[],faces);mesh.update();bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
 mesh.transform(Matrix.Translation(-Vector(v(p))));o=bpy.data.objects.new(n,mesh);o.location=v(p);bpy.context.collection.objects.link(o);finish(o,n,mat)
 bevel=o.modifiers.new('Soft molded lip','BEVEL');bevel.width=min(.055,t*.22);bevel.segments=2;o.modifiers.new('Weighted normals','WEIGHTED_NORMAL');return o

def star(n,x,y,z,r,mat):
 verts=[]
 for zz in (z-.04,z+.04):
  for i in range(10):a=math.pi/2+i*math.pi/5;rr=r if i%2==0 else r*.46;verts.append(v((x+math.cos(a)*rr,y+math.sin(a)*rr,zz)))
 faces=[tuple(range(9,-1,-1)),tuple(range(10,20))]+[(i,(i+1)%10,(i+1)%10+10,i+10) for i in range(10)]
 mesh=bpy.data.meshes.new(n);mesh.from_pydata(verts,[],faces);mesh.update();bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();o=bpy.data.objects.new(n,mesh);bpy.context.collection.objects.link(o);finish(o,n,mat)

old_desk=desk
replace_names=('Maple rounded desk','Teal desk edge','Underdesk tray','Desk bent steel frame','Rubber desk foot','Molded chair seat','Curved chair back','Tubular chair frame','Rear chair leg')
def desk(x,z,i):
 first=len(objects);old_desk(x,z,i)
 for o in list(objects[first:]):
  if any(o.name.startswith(n) for n in replace_names):objects.remove(o);bpy.data.objects.remove(o,do_unlink=True)
 accent=('blue','teal','purple')[(i+(x>0))%3]
 rounded('Molded cream desktop',(x,3.15,z),(5.04,.357,2.94),.46,'cream')
 rounded('Colored desktop bumper',(x,2.985,z),(5.0,.15,2.9),.45,accent)
 rounded('Rounded underdesk tray',(x,2.478,z),(3.78,.126,2.1),.3,accent)
 for dx in (-2.016,2.016):
  tube('Powder-coated desk frame',[(x+dx,.12,z-1.05),(x+dx,2.83,z-.92),(x+dx,2.92,z+.82),(x+dx,.12,z+1.05)],.105,'steel')
  for dz in (-1.05,1.05):ellipsoid('Desk rubber foot',(x+dx,.10,z+dz),(.16,.10,.19),'navy')
 cz=z+2.856
 rounded('Puffy chair seat',(x,1.89,cz),(2.31,.273,2.184),.45,accent)
 rounded('Puffy chair back',(x,2.94,cz+.966),(2.31,1.68,.25),.48,accent,'XY')
 # A small inset panel reads as molded plastic, not a flat slab.
 rounded('Chair back inset',(x,3.04,cz+.82),(1.72,.89,.055),.28,'cream','XY')
 for dx in (-.924,.924):
  tube('Bent chair frame',[(x+dx,.08,cz-.84),(x+dx,1.8,cz-.64),(x+dx,1.8,cz+.71),(x+dx,3.48,cz+.94)],.08,'steel')
  tube('Rear chair foot',[(x+dx,.08,cz+1.04),(x+dx,1.8,cz+.71)],.08,'steel')

body=original.split("\nroom('Classroom')",1)[1].split("\nexport('Classroom')",1)[0]
exec("room('Classroom')"+body)
# Remove visual-only seams and old text layouts; collisions and routes are retained.
remove=('Floor seam','Plank joint','Board oak frame','Chalkboard','Class slogan','Chalk lesson','Chalk equation','Poster frame','Poster print','Poster title','Poster caption')
for o in list(objects):
 if any(o.name.startswith(n) for n in remove):objects.remove(o);bpy.data.objects.remove(o,do_unlink=True)
rounded('Class board rounded frame',(0,17,-46.65),(52,19,1.1),1.5,'cream','XY')
rounded('Class board mint face',(0,17,-45.98),(49.5,16.7,.25),1.2,'teal','XY')
label('Class title',(0,20.7,-45.78),"DON'T DROP IT!",3.65,'navy')
label('Class encouragement',(0,16.5,-45.78),'AIM HIGH.  PLAY TOGETHER.',1.25,'navy')
label('Class lesson',(0,12.5,-45.78),'EVERY RALLY IS A FRESH START',.94,'navy')
for x in (-19.8,19.8):star('Board sparkle',x,20.8,-45.68,1.3,'gold')
# Original sculpted poster graphics: balloon, clouds and sparkles, not image decals.
for x,mat,title,caption in [(-41,'purple','BE CURIOUS','try something new'),(41,'blue','KEEP GOING','one more rally')]:
 rounded('Rounded bulletin frame',(x,20,-46.75),(13.6,17.3,.65),1.2,'cream','XY')
 rounded('Bulletin pastel insert',(x,20,-46.35),(12.3,16,.18),.8,mat,'XY')
 label('Bulletin heading',(x,25.1,-46.17),title,1.15,'navy')
 ellipsoid('Bulletin balloon',(x,20.8,-45.95),(2.0,2.5,.16),'pink' if x<0 else 'gold')
 tube('Bulletin balloon string',[(x,18.5,-45.9),(x+.45,17.5,-45.9),(x-.25,16.3,-45.9)],.065,'cream')
 for xx,yy,r in [(x-3.4,19,1.1),(x+3.3,22.2,.9)]:star('Bulletin sparkle',xx,yy,-45.95,r,'cream')
 label('Bulletin caption',(x,13.3,-46.15),caption,.72,'navy')
# A rounded closed door adds a clear architectural feature without creating an exit.
rounded('Rounded door arch',(16,10,46.9),(13,20,.55),2.3,'purple','XY')
rounded('Rounded door inset',(16,9.7,46.52),(10.6,18.4,.3),1.8,'cream','XY')
rounded('Door window',(16,13.5,46.28),(5.8,5.6,.12),1.5,'glass','XY')
ellipsoid('Door handle',(19.4,7,46.17),(.33,.33,.3),'gold')
# Window-ledge school supplies sit outside movement lanes.
for z,accent in [(-18,'pink'),(22,'purple')]:
 cyl('Pencil cup',(-56.8,9,z),.9,2.0,accent,24)
 for i in range(5):
  xx=-56.8+math.cos(i*1.5)*.5;zz=z+math.sin(i*1.5)*.5;h=3.4+(i%3)*.35
  cyl('Oversized colored pencil',(xx,10+h/2,zz),.13,h,('gold','blue','teal','pink','purple')[i],6)
  bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=.13,radius2=0,depth=.55,location=v((xx,10+h+.275,zz)));finish(bpy.context.object,'Pencil point','darkwood')
assert colliders==old_colliders,'Classroom collisions and traversal routes must stay unchanged'
# Curve meshes were authored in world coordinates with an origin at zero.
# Give every mesh a local origin before spatial batching; its visible vertices
# stay fixed, while frames from opposite ends of the room no longer merge.
for obj in objects:
 if obj.type=='MESH' and obj.data.vertices:
  center=sum((Vector(corner) for corner in obj.bound_box),Vector())/8
  obj.data.transform(Matrix.Translation(-center))
  obj.matrix_world=obj.matrix_world @ Matrix.Translation(center)
export('Classroom')
report=json.loads((OUT/'Classroom-report.json').read_text());report.update({'style':'Original bubbly pastel party-game classroom','external_assets':[],'collision_proxies_unchanged':True,'avatar_reference_height':5.6,'desk_top_height':3.3285,'chair_seat_top_height':2.0265});(OUT/'Classroom-report.json').write_text(json.dumps(report,indent=2))
for c in groups.values():c.hide_render=False;c.hide_viewport=False
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=48;scene.cycles.use_denoising=True;scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.6,.72,.9,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.55
for p,power,size,color in [((-42,25,0),18000,32,(1,.91,.79)),((20,29,10),13500,42,(.86,.93,1)),((0,27,-24),9500,30,(1,.95,.86))]:
 bpy.ops.object.light_add(type='AREA',location=v(p));light=bpy.context.object;light.data.energy=power;light.data.shape='DISK';light.data.size=size;light.data.color=color;light.rotation_euler=(Vector(v((0,3,0)))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((34,15,34)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((-6,11,-18)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=22;scene.camera=cam
scene.render.resolution_x=1700;scene.render.resolution_y=1100;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Classroom-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Classroom-Stylized.blend'));bpy.ops.render.render(write_still=True)
# Keep a closer furniture view for avatar-scale inspection.
cam.location=v((0,6.6,18));cam.rotation_euler=(Vector(v((-19,2.5,-2)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=26;scene.render.filepath=str(OUT/'Classroom-Stylized-detail.png');bpy.ops.render.render(write_still=True)

# Hero balloon: separate sculpted body, tied neck, string and curved highlight patch.
for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
objects=[];colliders=[];groups={};current='Balloon'
M['red'].node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.16
M['red'].node_tree.nodes.get('Principled BSDF').inputs['Coat Weight'].default_value=.4
verts=[];faces=[];rings=32;segments=64
for j in range(rings+1):
 t=math.pi*j/rings;y=math.cos(t)*1.88;radius=math.sin(t)*1.48*(1+.16*math.cos(t))
 for i in range(segments):a=i*math.tau/segments;verts.append(v((radius*math.cos(a),y,radius*math.sin(a))))
for j in range(rings):
 for i in range(segments):a=j*segments+i;b=j*segments+(i+1)%segments;faces.append((a,b,b+segments,a+segments))
mesh=bpy.data.meshes.new('Inflated pear balloon');mesh.from_pydata(verts,[],faces);mesh.update();bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();body_obj=bpy.data.objects.new('BalloonBody',mesh);bpy.context.collection.objects.link(body_obj);finish(body_obj,'BalloonBody','red')
for p in mesh.polygons:p.use_smooth=True
knot_start=len(objects);ellipsoid('Balloon neck',(0,-1.93,0),(.17,.22,.17),'red')
bpy.ops.mesh.primitive_cone_add(vertices=24,radius1=.25,radius2=.09,depth=.31,location=v((0,-2.16,0)));finish(bpy.context.object,'Balloon tied end','red')
ellipsoid('Balloon tie fold',(.03,-2.27,0),(.21,.055,.15),'red')
bpy.ops.object.select_all(action='DESELECT')
for o in objects[knot_start:]:o.select_set(True)
bpy.context.view_layer.objects.active=objects[knot_start];bpy.ops.object.join();knot=bpy.context.object;knot.name='BalloonKnot';objects=objects[:knot_start]+[knot]
string=tube('BalloonString',[(0,-2.31,0),(.12,-3.02,.03),(-.10,-3.85,.08),(.19,-4.75,.09)],.022,'cream')
# One oval patch is sampled directly on the curved upper front surface.
verts=[];faces=[]
for ring in range(7):
 rr=ring/6
 for i in range(32):
  a=i*math.tau/32;t=.80+math.sin(a)*.33*rr;phi=.76+math.cos(a)*.16*rr
  radius=math.sin(t)*1.48*(1+.16*math.cos(t))+.012
  verts.append(v((radius*math.cos(phi),math.cos(t)*1.88,radius*math.sin(phi))))
for j in range(6):
 for i in range(32):a=j*32+i;b=j*32+(i+1)%32;faces.append((a,b,b+32,a+32))
mesh=bpy.data.meshes.new('Curved balloon glint');mesh.from_pydata(verts,[],[tuple(reversed(face)) for face in faces]);mesh.update();bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001);bm.to_mesh(mesh);bm.free();o=bpy.data.objects.new('BalloonGlint',mesh);bpy.context.collection.objects.link(o);finish(o,'BalloonGlint','white')
for p in mesh.polygons:p.use_smooth=True
# Preserve semantic part names; material batching would merge the red knot into the body.
bpy.ops.object.select_all(action='DESELECT')
for o in objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(OUT/'Balloon.glb'),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_yup=True)
meshes=[]
for o in objects:o.data.calc_loop_triangles();meshes.append({'name':o.name,'triangles':len(o.data.loop_triangles),'material':o.data.materials[0].name})
(OUT/'Balloon-report.json').write_text(json.dumps({'name':'Balloon','mesh_count':len(objects),'meshes':meshes,'colliders':[],'colors':COLORS,'source_units':'1 source unit = 1 stud','body_origin':[0,0,0],'body_radius':1.5,'body_half_height':1.88,'parts':{'body':'BalloonBody','knot':'BalloonKnot','string':'BalloonString','glint':'BalloonGlint'}},indent=2))
scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.35,.44,.65,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.5
for p,power,size in [((4,5,6),650,4),((-3,2,3),420,3),((1,3,-4),700,3)]:
 bpy.ops.object.light_add(type='AREA',location=v(p));light=bpy.context.object;light.data.energy=power;light.data.size=size;light.rotation_euler=(Vector(v((0,-.8,0)))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((6,2.3,9)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((0,-1.2,0)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=7.4;scene.camera=cam
scene.render.resolution_x=1000;scene.render.resolution_y=1200;scene.render.filepath=str(OUT/'Balloon-Stylized-preview.png');bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Balloon-Stylized.blend'));bpy.ops.render.render(write_still=True)
print('PASTEL ART COMPLETE',report['mesh_count'],sum(m['triangles'] for m in report['meshes']),'balloon',sum(m['triangles'] for m in meshes),flush=True)
