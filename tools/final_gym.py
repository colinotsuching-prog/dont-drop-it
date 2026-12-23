"""Build the blue varsity court. Blender 5, one unit per stud, author as X/up/Z.
Use -- --draft for a low-sample framing check before exporting the full kit.
"""
import bpy,json,math,random,sys
from pathlib import Path
from mathutils import Vector,Matrix
from math import sin,cos,pi,tau
OUT=Path(__file__).resolve().parents[1]/'art/reference'
OUT.mkdir(exist_ok=True,parents=True)
draft='--draft' in sys.argv
random.seed(461)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
sc=bpy.context.scene
sc.world=bpy.data.worlds.new('Cool daylight')
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.5,.67,1,1)
sc.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=1.6
def v(a):
 x,y,z=a
 return Vector((x,-z,y))
def lin(c):
 return c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4
M={}
def mat(name,h,rough=.52,metal=0,emit=0,alpha=1):
 c=tuple(lin(int(h[i:i+2],16)/255) for i in (0,2,4))+(1,)
 m=bpy.data.materials.new(name);m.use_nodes=True
 m.diffuse_color=(*c[:3],alpha);m.roughness=rough;m.metallic=metal
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=c
 p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if emit:p.inputs['Emission Color'].default_value=c;p.inputs['Emission Strength'].default_value=emit
 if alpha<1:p.inputs['Alpha'].default_value=alpha;m.surface_render_method='DITHERED'
 M[name]=m
for i,h in enumerate(['da9552','e5a45d','eaad69','e1a160','e7a05d','cd894a']):mat('Maple'+str(i),h,.146+.007*(i%3))
mat('Maple joint','ac713f',.31)
mat('Court ink','0f2861',.2)
mat('Court white','fffefa',.29)
mat('Steel','192d56',.43,.16)
mat('Roof','222e49',.75)
mat('Padded wall','123473',.45)
mat('Cobalt','123691',.41)
mat('Trim','142951',.35)
mat('Upper wall','c6c3c8')
mat('Seam','aeacb2')
mat('Step','d4d4da',.48)
mat('Rail','737a87',.31,.62)
mat('Stanchion','232838',.32,.38)
mat('Rim','fa4118',.33,.18)
mat('Lace','ffffff',.65,0,.54)
mat('glass • tempered','91b9d0',.17,0,0,.125)
mat('light • warm white','fff1d8',.38,0,13)
mat('light • white LED','fafaff',.38,0,1.4)
mat('light • amber LED','ffca54',.38,0,2)
mat('LED housing','101832')
mat('Sky','1593ee',.52,0,1.43)
mat('Tree','5eaa43',.6,0,.55)
mat('Tree bright','80bd4d',.6,0,.45)
mat('Bark','855737')
cols={}
def group(n):
 global active
 active=bpy.data.collections.new(n);sc.collection.children.link(active);cols[n]=active
def add(name,me,pos,mat=None):
 o=bpy.data.objects.new(name,me);active.objects.link(o);o.location=pos
 if mat:o.data.materials.append(M[mat])
 return o
def geo(name,verts,faces,pos,m,b=0):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 o=add(name,me,pos,m)
 uv=me.uv_layers.new(name='Projection')
 for f in me.polygons:
  nx,ny,nz=map(abs,f.normal)
  a,c=(0,1) if nz>=max(nx,ny) else (1,2) if nx>ny else (0,2)
  for i in f.loop_indices:
   p=me.vertices[me.loops[i].vertex_index].co
   uv.data[i].uv=(p[a]/8+.5,p[c]/8+.5)
 if b:
  mod=o.modifiers.new('Edge chamfer','BEVEL');mod.width=b;mod.segments=2 if b>=.1 else 1
  o.modifiers.new('Face weighted normals','WEIGHTED_NORMAL')
 return o
def box(n,p,s,m,b=0):
 x,z,y=[a*.5 for a in s]
 vt=[(i*x,j*y,k*z)for k in(-1,1) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 return geo(n,vt,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],v(p),m,min(b,min(s)*.4))
def bar(n,a,b,r=.07,m='Rail',sides=8):
 a,b=v(a),v(b);length=(b-a).length
 if sides==4:o=box(n,(0,0,0),(r*2,length,r*2),m)
 else:
  vt=[(r*cos(i*tau/sides),r*sin(i*tau/sides),j*length/2)for j in(-1,1) for i in range(sides)]
  faces=[tuple(reversed(range(sides))),tuple(range(sides,2*sides))]+[(i,(i+1)%sides,sides+(i+1)%sides,sides+i)for i in range(sides)]
  o=geo(n,vt,faces,(0,0,0),m)
  for f in list(o.data.polygons)[2:]:f.use_smooth=True
 o.location=(a+b)/2;o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
 return o
def arc(n,p,r,w=.15,start=0,end=tau,m='Court white',wall=False):
 steps=96 if end-start>pi else 52
 vt=[]
 for i in range(steps+1):
  t=start+(end-start)*i/steps
  for R in (r-w/2,r+w/2):
   vt.append((R*cos(t),0,R*sin(t)) if wall else (R*cos(t),R*sin(t),0))
 return geo(n,vt,[(2*i,2*i+1,2*i+3,2*i+2)for i in range(steps)],v(p),m)
def area(name,pos,target,w,size,color=(1,.82,.69),h=None):
 l=bpy.data.lights.new(name,'AREA');l.energy=w;l.size=size;l.color=color
 if h:l.shape='RECTANGLE';l.size_y=h
 o=add(name,l,v(pos));o.rotation_euler=(v(target)-o.location).to_track_quat('-Z','Y').to_euler()
coll=json.loads((OUT.parents[1]/'src/shared/CollisionData.lua').read_text().split('[==[')[1].split(']==]')[0])['Gym'][:6]
def physical(n,p,s,floor=False,bench=False):
 d=dict(name=n,p=p,s=s,yaw=0,floor=floor)
 if bench:d['traverse']=True
 coll.append(d)
group('01 • Maple parquet')
box('Subfloor',(0,-.36,0),(112,.7,100),'Maple joint')
for j in range(100):
 z=j-49.5;left=-56
 while left<56:
  right=min(56,left+(random.randrange(5,21) if left==-56 else random.randrange(16,26)))
  box('Lacquered maple',((left+right)/2,-.024,z),(right-left-.017,.049,.98),'Maple'+str(random.randrange(6)))
  left=right
group('02 • Court inlays')
for side in(-1,1):
 box('Sideline band',(0,.009,side*29.6),(103.6,.016,3.2),'Court ink')
 box('Baseline band',(side*50.2,.009,0),(3.2,.016,56),'Court ink')
 box('Sideline',(0,.025,side*28),(97.4,.01,.19),'Court white')
 box('Baseline',(side*48.6,.026,0),(.18,.01,56),'Court white')
 x=side*40.25
 box('Painted key',(x,.009,0),(16.7,.016,14),'Court ink')
 for zz in(-7,7):box('Key border',(x,.027,zz),(16.7,.01,.14),'Court white')
 box('Foul line',(side*31.9,.027,0),(.15,.01,14),'Court white')
 arc('Free throw semicircle',(side*31.9,.034,0),7,.16,-pi/2 if side<0 else pi/2,pi/2 if side<0 else pi*1.5)
 arc('Three point line',(side*43,.034,0),20.2,.17,-pi/2 if side<0 else pi/2,pi/2 if side<0 else pi*1.5)
 for zz in(-20.2,20.2):box('Corner three',(side*45.8,.027,zz),(5.6,.01,.17),'Court white')
 arc('Restricted zone',(side*45,.033,0),3.25,.115,-pi/2 if side<0 else pi/2,pi/2 if side<0 else pi*1.5)
 for zz in(-3.25,3.25):box('Restricted hash',(side*46.8,.027,zz),(3.6,.01,.115),'Court white')
arc('Centre circle',(0,.034,0),6.6,.23)
box('Half court',(0,.025,0),(.17,.01,56),'Court white')
group('03 • Enclosed gym shell')
box('Roof',(0,35.15,0),(112,.3,100),'Roof')
for s in (-1,1):
 box('Grandstand wall',(0,17.5,s*50),(112,35,.6),'Upper wall')
 for y in range(3,35,3):box('Reveal',(0,y,s*49.69),(112,.034,.023),'Seam')
 for y,hh in [(10,20),(31,8)]:
  box('End wall',(s*56,y,0),(.6,hh,100),'Upper wall')
  for dy in range(3,hh,3):box('Reveal',(s*55.69,y-hh/2+dy,0),(.023,.034,100),'Seam')
 box('Window glazing',(s*56,23.5,0),(.08,7,99.6),'glass • tempered')
 box('Daylight panel',(s*60,23.5,0),(.18,12,114),'Sky')
 for z in range(-48,49,4):box('Safety padding',(s*55.39,3.68,z),(.58,7.34,3.955),'Padded wall',.084)
 for z in range(-50,51,5):
  box('Jamb',(s*55.54,23.5,z),(.42,7.2,.23),'Trim',.024)
  if z%20==10:box('Steel column',(s*54.95,17.5,z*.973),(1.48,35,1.52),'Steel',.056)
 for y in(20,23.15,27):box('Mullion',(s*55.55,y,0),(.39,.21,100),'Trim',.032)
 for z in(-40,-20,0,20,40):
  box('End sconce',(s*54.98,16.8,z),(1.26,.55,2.9),'Rail',.064)
  box('Warm panel',(s*54.98,16.46,z),(1.12,.13,2.5),'light • warm white')
  area('Wall wash',(s*54.6,16.3,z),(s*55.53,13,z),212,1.46,(1,.48,.19))
 for x in(-50,-34,-17,0,17,34,50):
  box('Stand sconce',(x,24.6,s*49),(2.82,.55,1.34),'Rail',.064)
  box('Warm panel',(x,24.24,s*48.93),(2.51,.19,1.22),'light • warm white')
  area('Bleacher wash',(x,24.09,s*48.52),(x,20.25,s*49.63),390,1.62,(1,.48,.19))
 for a in(-1,1):
  for y in(8,18,28):box('Brace chord',(a*49.9,y,s*48.9),(10,.76,.77),'Steel')
  for y in(8,18):
   for d in(-1,1):bar('X brace',(a*(49.9+d*5),y,s*48.93),(a*(49.9-d*5),y+10,s*48.93),.215,'Steel',4)
  box('Corner upright',(a*44.92,17.5,s*48.91),(1.44,35,1.49),'Steel',.04)
 area('Window fill',(s*54,23.5,0),(0,7,0),3200,90,(.47,.7,1),6)
group('04 • Window treelines')
for s in(-1,1):
 for z in(-46,-32,-23,-13,-2,5,17,26,34,45):
  y=19.6+random.uniform(-.4,1.8)
  box('Trunk',(s*58,17,z),(1,5,1),'Bark')
  for i,(dz,dy)in enumerate([(-1.6,0),(1.35,.36),(.2,1.92)]):
   box('Canopy',(s*58,y+dy,z+dz),(2.95,2.6,3.1),'Tree' if i!=2 else 'Tree bright',.045)
group('05 • Open steel trusses')
for z in(-48,-29,-10,10,29,48):
 for y in(28.65,34.4):box('Box girder',(0,y,z),(111,1.15,.95),'Steel',.036)
 for x in range(-55,55,10):
  for a,b in [(x,28.65),(x+10,28.65)]:bar('Web',(a,b,z),(x+5,34.4,z),.314,'Steel',4)
  box('Truss strut',(x+5,31.4,z),(.59,5.55,.6),'Steel')
for x in range(-54,55,9):box('Purlin',(x,34.14,0),(.56,1.35,100),'Steel')
for x in(-45,-22.5,0,22.5,45):
 box('Tie beam',(x,29.8,0),(.96,1.2,100),'Steel',.033)
 for z in(-29,-10,10,29):
  box('Suspended housing',(x,27.73,z),(4.3,.68,3.91),'Stanchion',.076)
  box('LED diffuser',(x,27.36,z),(3.89,.12,3.53),'light • warm white',.043)
  area('Overhead softbox',(x,27.15,z),(x,0,z),1450,4.2,(1,.75,.59))
for side in(-1,1):
 group('06 • North bleachers' if side<0 else '07 • South bleachers')
 # Eight full seating terraces split by half-rise aisles.
 for tier in range(8):
  z=side*(35.43+tier*1.86);level=.56+tier*1.08
  p=(0,level/2,z);s=(90,level,1.86)
  box('Concrete terrace',p,s,'Step',.036);physical('Bleacher terrace',p,s,True)
  for x in(-28,0,28):
   p=(x,level+.54,z+side*.11);s=(23.36,1.08,1.62)
   box('Cobalt seat',p,s,'Cobalt',.095);physical('Bleacher bench',p,s,bench=True)
  for x in (-42,-14,14,42):
   p=(x,level+.27,z+side*.46);s=(4.5,.54,.94)
   box('Aisle half step',p,s,'Step',.035);physical('Bleacher aisle step',p,s,True)
 for x in (-44,-16,12,44):
  for i in range(9):
   z=34.65+i*1.75;y=3.43+i*1.016
   bar('Steel post',(x,y-3.55 if i else 0,side*z),(x,y,side*z),.086)
  bar('Handrail',(x,3.43,side*34.65),(x,11.56,side*48.65),.119)
  if abs(x)>40:bar('Guard rail',(x,2.33,side*34.65),(x,10.46,side*48.65),.081)
  physical('Aisle rail',(x,5.96,side*41.65),(.24,2.87,16.26))
  coll[-1]['rotation']=[-side*math.atan2(8.13,14),0,0]
 for sx in(-1,1) if side<0 else ():
  for z in(36,39,42,45,48):
   y=4.12+.58*(z-36)
   bar('End post',(sx*44.86,y-3.25,side*z),(sx*44.86,y,side*z),.088)
  bar('End rail',(sx*44.86,4.12,side*36),(sx*44.86,11.08,side*48),.102)
 if side>0:
  for x in(-28,0,28):
   for dx in range(-12,13,3):
    bar('Front post',(x+dx,0,33.72),(x+dx,3.38,33.72),.135,'Rail',4)
   box('Round guard',(x,3.45,33.72),(24.32,.51,.51),'Rail',.092)
   physical('Front guardrail',(x,1.79,33.72),(24.32,3.58,.38),bench=True)
for side in(-1,1):
 group('08 • West basket' if side<0 else '09 • East basket')
 x=side*46.6
 box('Weighted base',(side*51.45,1.23,0),(3.95,2.45,3.59),'Padded wall',.095)
 box('Stanchion pad',(side*50.8,4.5,0),(2.48,4.2,3.07),'Padded wall',.094)
 physical('Basket support',(side*51.45,3.3,0),(3.95,6.6,3.59))
 box('Upright',(side*51.4,7.39,0),(1.66,3.42,1.3),'Stanchion',.063)
 bar('Counterbrace',(side*53,2.4,0),(side*51.37,8.8,0),.38,'Stanchion',4)
 bar('Boom',(side*51.8,8.98,0),(x,11.28,0),.54,'Stanchion',4)
 for a in(-1,1):
  bar('Backboard diagonal',(side*48.7,10.4,0),(x,16.58,a*4.8),.116,'Stanchion',4)
  box('Upright border',(x,12.72,a*3.97),(.27,5.45,.29),'Step',.054)
  box('Side guard',(x,11.14,a*4.03),(.46,2.29,.39),'Padded wall',.07)
  box('Square side',(x-side*.18,11.89,a*1.35),(.095,1.93,.15),'Lace')
 for y in(10.91,12.85):box('Square crossbar',(x-side*.18,y,0),(.095,.15,2.84),'Lace')
 box('Top rail',(x,15.45,0),(.28,.29,8.2),'Step',.06)
 box('Glass',(x,12.81,0),(.134,5.14,7.74),'glass • tempered')
 box('Bottom rail',(x,10,0),(.55,.41,8.33),'Padded wall',.077)
 rim=x-side*1.64
 box('Bracket',(x-side*.39,10.57,0),(.75,.21,.82),'Rim',.044)
 # Smooth lathed rim and interwoven two-stage net.
 vt=[];faces=[]
 for i in range(36):
  for j in range(8):
   r=1.16+.083*cos(j*tau/8)
   vt.append((r*cos(i*tau/36),r*sin(i*tau/36),.083*sin(j*tau/8)))
   k=i*8+j;kn=i*8+(j+1)%8
   faces.append((k,(k+8)%288,(kn+8)%288,kn))
 o=geo('Enamel rim',vt,faces,v((rim,10.58,0)),'Rim')
 for f in o.data.polygons:f.use_smooth=True
 for i in range(12):
  for d in(-1,1):
   def point(t,r,y):return (rim+r*cos(t*tau/12),y,r*sin(t*tau/12))
   a=point(i,1.15,10.56);b=point(i+.88*d,.7,9.5);c=point(i+1.5*d,.54,8.63)
   bar('Net warp',a,b,.024,'Lace',6);bar('Net weft',b,c,.023,'Lace',6)
 # Enlarge board and rim relative to the baseline post for the blocky avatar scale.
 pivot=v((x,10.58,0))
 for o in active.objects:
  if o.name.startswith(('Upright border','Side guard','Square ','Top rail','Bottom rail','Glass','Bracket','Enamel rim','Net ')):
   o.location=pivot+(o.location-pivot)*1.25
   o.scale*=1.25
group('10 • Varsity scoreboard')
box('Case',(0,16.3,-49.11),(25.3,8.52,1.11),'Stanchion',.32)
box('Illuminated edge',(0,16.3,-48.52),(25.03,8.26,.28),'light • white LED',.107)
box('Blue panel',(0,16.3,-48.34),(24.82,8.04,.21),'Trim',.083)
box('Clock',(0,18.5,-48.18),(8.35,3.04,.19),'LED housing',.074)
def digit(x,y,h,m,one=False):
 w=.52*h;t=h*.112
 for d in(-1,1):
  if not one:box('Segment',(x,y+d*h*.44,-48.027),(w-t,t,.102),m,.033)
  for i in ((1,)if one else(-1,1)):
   box('Segment',(x+i*w/2,y+d*h*.231,-48.027),(t,h*.404,.102),m,.033)
for i,x in enumerate((-3.3,-1.36,1.3,3.04)):digit(x,18.5,2.36,'light • amber LED',i==0)
for d in(-1,1):
 box('Colon',(0,18.5+d*.437,-48.03),(.277,.28,.097),'light • amber LED',.03)
 x=d*8.15
 box('Score recess',(x,15.35,-48.18),(4.37,3.49,.19),'LED housing',.07)
 digit(x,15.35,2.73,'light • white LED')
 box('Score line',(x,13.18,-48.13),(4.46,.075,.094),'light • white LED')
 font=bpy.data.curves.new('Team label','FONT');font.body='HOME' if d<0 else 'AWAY';font.align_x='CENTER';font.align_y='CENTER';font.size=1.96;font.extrude=.028;font.resolution_u=3
 o=add('Team '+font.body,font,v((x,18.65,-48.18)),'light • white LED');o.rotation_euler.x=pi/2
arc('Ball motif',(0,14.67,-48.053),1.49,.117,m='light • white LED',wall=True)
for a in (0,pi/4,pi/2,3*pi/4):
 o=box('Ball seam',(0,14.67,-48.08),(2.95,.086,.079),'light • white LED');o.rotation_euler.y=a
for o in active.objects:
 o.location.x*=1.12;o.location.z+=1.5
 if o.name.startswith(('Case','Illuminated edge','Blue panel')):o.scale.x*=1.12
for x in (-32,0,32):
 area('Ceiling bounce',(x,18,0),(x,33,0),2200,32,(.39,.6,1),55)
group('11 • Camera')
cam=add('Courtside',bpy.data.cameras.new('Courtside'),v((48.5,8.64,41.75)))
sc.camera=cam;cam.rotation_euler=(v((-1.5,8.64,-16.75))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=20.76;cam.data.shift_y=.026;cam.data.clip_end=800
sc.render.engine='CYCLES';sc.cycles.samples=4 if draft else 32;sc.cycles.use_denoising=True
sc.cycles.max_bounces=4;sc.cycles.diffuse_bounces=2;sc.cycles.transparent_max_bounces=6
sc.render.resolution_x=1600;sc.render.resolution_y=900;sc.render.resolution_percentage=50 if draft else 100
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - High Contrast';sc.view_settings.exposure=.62
sc.render.image_settings.file_format='PNG'
sc.render.filepath=str(OUT/('Gym-draft.png' if draft else 'Gym.png'))
if not draft:
 # Convert only the two scoreboard captions to meshes for Studio's geometry importer.
 bpy.ops.object.select_all(action='DESELECT')
 for o in list(sc.objects):
  if o.type=='FONT':
   bpy.context.view_layer.objects.active=o;o.select_set(True)
   bpy.ops.object.convert(target='MESH')
   o.data.uv_layers.new(name='Projection')
   for poly in o.data.polygons:
    for j in poly.loop_indices:
     p=o.data.vertices[o.data.loops[j].vertex_index].co
     o.data.uv_layers.active.data[j].uv=(.5+p.x/10,.5+p.y/10)
   o.select_set(False)
 for screen in bpy.data.screens:
  for view in screen.areas:
   if view.type=='VIEW_3D':
    view.spaces.active.region_3d.view_perspective='CAMERA'
    view.spaces.active.overlay.show_overlays=False
    view.spaces.active.shading.color_type='MATERIAL'
 (OUT/'Gym-collision.json').write_text(json.dumps(coll,indent=2))
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Gym.blend'),compress=True)
bpy.ops.render.render(write_still=True)
if not draft:
 # Batch evaluated geometry only for GLB. Source retains non-destructive bevels.
 batches={}
 dg=bpy.context.evaluated_depsgraph_get()
 ntri=0
 for col in cols.values():
  for obj in list(col.objects):
   if obj.type!='MESH':continue
   ev=obj.evaluated_get(dg)
   me=bpy.data.meshes.new_from_object(ev,preserve_all_data_layers=True,depsgraph=dg)
   assert len(me.uv_layers),obj.name
   ntri+=sum(len(f.vertices)-2 for f in me.polygons)
   batches.setdefault((col.name,me.materials[0].name),[]).append((obj,me))
 for key,items in batches.items():
  bpy.ops.object.select_all(action='DESELECT')
  for obj,me in items:
   obj.modifiers.clear();obj.data=me;obj.select_set(True)
  obj=items[0][0];bpy.context.view_layer.objects.active=obj
  if len(items)>1:bpy.ops.object.join()
  obj.name=key[0]+' / '+key[1]
  bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
 bpy.ops.export_scene.gltf(filepath=str(OUT/'Gym.glb'),export_format='GLB',export_yup=True,export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False)
 print('GYM COMPLETE',ntri,'triangles',len(batches),'batches',len(coll),'colliders',flush=True)
