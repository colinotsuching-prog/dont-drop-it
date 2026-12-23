"""Original DON'T DROP environment kit, authored in Blender. Run with Blender --background --python."""
import bpy, math, json, random
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'art'; OUT.mkdir(exist_ok=True)
random.seed(44)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
# Author in studs; GLB source metres are intentional, importer is repaired to this recorded size.
COLORS={'cream':'F6E7CB','wall':'F0CEAA','teal':'277E85','navy':'202B50','wood':'D69A56','darkwood':'84593F','gold':'FFC658','red':'EF365A','blue':'57BFE6','green':'589A68','leaf':'75C47E','white':'FFF5E1','metal':'546377','steel':'A2B5BB','purple':'9861E9','pink':'F3A4BA','glass':'9DE3EF','black':'172335','orange':'F1A350'}
def srgb(v): return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
M={}
for n,h in COLORS.items():
 c=[int(h[i:i+2],16)/255 for i in (0,2,4)]; m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*[srgb(x) for x in c],1);p.inputs['Roughness'].default_value=.36 if n in ('wood','red','teal') else .6
 if n in ('metal','steel'):p.inputs['Metallic'].default_value=.65
 M[n]=m
objects=[]; colliders=[]; groups={}; current='Classroom'
def finish(o,n,mat,collide=False):
 o.name=n;o.data.name=n+'_mesh';o.data.materials.append(M[mat]);objects.append(o)
 if collide:
  colliders.append({'name':n,'p':list(o.location),'s':list(o.dimensions),'r':list(o.rotation_euler),'floor':n.startswith('Floor')})
 return o
# Coordinates use Roblox-like x/y(vertical)/z; convert to Blender x/-z/y.
def v(p):return (p[0],-p[2],p[1])
def box(n,p,s,mat='cream',bevel=.12,collide=False,rz=0):
 bpy.ops.mesh.primitive_cube_add(size=1,location=v(p));o=bpy.context.object;o.dimensions=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.rotation_euler.z=rz
 if bevel:
  b=o.modifiers.new('Soft machined edges','BEVEL');b.width=min(bevel,min(s)*.28);b.segments=3
  o.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL')
 finish(o,n,mat)
 if collide:colliders.append({'name':n,'p':list(p),'s':list(s),'yaw':-rz,'floor':n.startswith('Floor')})
 return o
def ellipsoid(n,p,s,mat='leaf'):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,location=v(p));o=bpy.context.object;o.scale=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 for f in o.data.polygons:f.use_smooth=True
 return finish(o,n,mat)
def tube(n,points,r,mat='metal'):
 c=bpy.data.curves.new(n,'CURVE');c.dimensions='3D';c.resolution_u=10;c.bevel_depth=r;c.bevel_resolution=2
 sp=c.splines.new('BEZIER');sp.bezier_points.add(len(points)-1)
 for pt,p in zip(sp.bezier_points,points):pt.co=v(p);pt.handle_left_type='AUTO';pt.handle_right_type='AUTO'
 o=bpy.data.objects.new(n,c);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target='MESH');o=bpy.context.object;finish(o,n,mat);o.select_set(False);return o
def cyl(n,p,r,h,mat='wood',verts=24):
 bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=h,location=v(p));o=bpy.context.object
 b=o.modifiers.new('Rounded rim','BEVEL');b.width=.10;b.segments=2;o.modifiers.new('Normals','WEIGHTED_NORMAL');return finish(o,n,mat)
def text(n,p,body,size,mat='white',rotation=(math.pi/2,0,0)):
 bpy.ops.object.text_add(location=v(p));o=bpy.context.object;o.name=n;o.data.body=body;o.data.align_x='CENTER';o.data.size=size;o.data.extrude=.005;o.data.bevel_depth=0;o.data.resolution_u=3;o.rotation_euler=rotation
 bpy.ops.object.convert(target='MESH');return finish(o,n,mat)
def book(x,y,z,i=0):
 color=['teal','red','gold','blue','purple'][i%5]
 box('Book cover',(x,y,z),(2.4,.16,3.4),color,.07);box('Book pages',(x,y+.18,z),(2.25,.25,3.2),'cream',.02);box('Book cover',(x,y+.38,z),(2.4,.12,3.4),color,.04)
 box('Book spine label',(x,y+.46,z-.6),(1.6,.02,.18),'gold',.01)
def plant(x,z,scale=1):
 cyl('Terracotta planter',(x,1.1*scale,z),1.5*scale,2.2*scale,'orange');cyl('Soil',(x,2.25*scale,z),1.35*scale,.12,'darkwood')
 for i in range(7):
  a=i*2.4;dx=math.cos(a)*1.8*scale;dz=math.sin(a)*1.8*scale;y=(4+(i%3))*scale
  tube('Plant stem',[(x,2*scale,z),(x+dx*.4,y*.75,z+dz*.4),(x+dx,y,z+dz)],.06*scale,'green')
  o=ellipsoid('Glossy leaf',(x+dx,y,z+dz),(.65*scale,1.35*scale,.28*scale),'leaf');o.rotation_euler=(.3,math.sin(a)*.6,a)
def resize_group(first_object,first_collider,origin,factor):
 from mathutils import Matrix
 center=Vector(v(origin));transform=Matrix.Translation(center) @ Matrix.Scale(factor,4) @ Matrix.Translation(-center)
 for obj in objects[first_object:]:obj.matrix_world=transform @ obj.matrix_world
 for collider in colliders[first_collider:]:
  collider['p']=[origin[i]+(collider['p'][i]-origin[i])*factor for i in range(3)]
  collider['s']=[x*factor for x in collider['s']]

def chair(x,z):
 box('Molded chair seat',(x,4.5,z),(5.5,.65,5.2),'teal',.5,True)
 # Swept bent plywood back with bevels, curved upper silhouette.
 verts=[];faces=[]
 for j in range(5):
  for i in range(9):
   xx=(i/8-.5)*5.5;yy=5.5+j*.85;zz=z+2.2+.25*(xx/2.75)**2
   verts.append(v((x+xx,yy,zz)))
 for j in range(4):
  for i in range(8):a=j*9+i;faces.append((a,a+1,a+10,a+9))
 mesh=bpy.data.meshes.new('Curved shell');mesh.from_pydata(verts,[],faces);mesh.update();o=bpy.data.objects.new('Curved chair back',mesh);bpy.context.collection.objects.link(o)
 solid=o.modifiers.new('Plywood thickness','SOLIDIFY');solid.thickness=.35;b=o.modifiers.new('Soft edge','BEVEL');b.width=.18;b.segments=3;finish(o,'Curved chair back','teal')
 colliders.append({'name':'Chair back','p':[x,7,z+2.3],'s':[5.5,4,.6],'yaw':0,'floor':False})
 for side in (-1,1):tube('Tubular chair frame',[(x+side*2.2,.3,z-2),(x+side*2,4.4,z-1.7),(x+side*2,4.4,z+1.7),(x+side*2,8,z+2.2)],.18)
 for side in (-1,1):tube('Rear chair leg',[(x+side*2,.3,z+2.5),(x+side*2,4.4,z+1.6)],.18)
def desk(x,z,i):
 first_object,first_collider=len(objects),len(colliders)
 box('Maple rounded desk',(x,7.5,z),(12,.85,7),'wood',.4,True);box('Teal desk edge',(x,7.04,z),(11.7,.15,6.75),'teal',.1)
 box('Underdesk tray',(x,5.9,z),(9,.3,5),'metal',.12)
 for dx in (-4.8,4.8):
  tube('Desk bent steel frame',[(x+dx,.2,z-2.5),(x+dx,6.8,z-2.5),(x+dx,6.8,z+2.5),(x+dx,.2,z+2.5)],.22)
  for dz in (-2.5,2.5):
   box('Rubber desk foot',(x+dx,.25,z+dz),(.75,.5,.75),'navy',.1)
   colliders.append({'name':'Desk leg','p':[x+dx,3.4,z+dz],'s':[.5,6.8,.5],'yaw':0,'floor':False})
 book(x-2,8.05,z,i);tube('Pencil',[(x+2,8.1,z-1),(x+3.9,8.1,z+1.2)],.12,'gold')
 chair(x,z+6.8)
 # Slumped backpack, zippers and carrying loop.
 ellipsoid('Backpack',(x+5,2.3,z+1.2),(1.3,2,1),'purple');box('Backpack pocket',(x+5,2,z+.25),(1.8,1.6,.5),'pink',.3)
 tube('Bag handle',[(x+4.5,3.9,z+1.2),(x+5,4.5,z+1.2),(x+5.5,3.9,z+1.2)],.12,'navy')
 resize_group(first_object,first_collider,(x,0,z),.42)

def shelf(x,z,w=15):
 first_object,first_collider=len(objects),len(colliders)
 box('Bookcase back',(x,7,z),(w,14,.6),'darkwood',.15,True)
 for dx in (-w/2,w/2):box('Bookcase side',(x+dx,7,z-1.8),(.6,14,4.2),'wood',.15,True)
 for y in (.5,4.8,9.1,13.5):
  box('Bookcase shelf',(x,y,z-1.8),(w,.5,4.2),'wood',.12,True)
  if y<13:
   for i in range(int(w/1.25)-1):
    h=2.3+random.random()*1.2;xx=x-w/2+1+i*1.25
    box('Upright book',(xx,y+h/2+.3,z-1.5),(.85,h,2.4),['red','blue','cream','gold','teal'][i%5],.05)
    box('Spine stripe',(xx,y+h*.65,z-2.73),(.65,.12,.03),'cream',.01)
 resize_group(first_object,first_collider,(x,0,z),.5)

def room(name,wall='wall',floor='wood',w=120,d=96):
 global objects,colliders,current
 objects=[];colliders=[];current=name
 box('Floor', (0,-.65,0),(w+2,1.3,d+2),floor,.1,True)
 # Thin plank seams make warm floor read at player scale.
 for z in range(-int(d/2),int(d/2),6):
  box('Floor seam',(0,.012,z),(w,.02,.055),'darkwood',0)
  for x in range(-int(w/2)+(3 if z%12 else 0),int(w/2),18):box('Plank joint',(x,.014,z+3),(.04,.02,6),'darkwood',0)
 box('Rear wall',(0,18,-d/2),(w,36,1.5),wall,.1,True)
 box('Right wall',(w/2,18,0),(1.5,36,d),wall,.1,True)
 box('Front wall',(0,18,d/2),(w,36,1.5),wall,.1,True)
 # Window wall: inset cornice and pilasters, continuous clear pane collision.
 box('Window sill wall',(-w/2,4,0),(1.5,8,d),wall,.1,True);box('Window upper wall',(-w/2,32,0),(1.5,8,d),wall,.1,True)
 colliders.append({'name':'Window collision','p':[-w/2,18,0],'s':[1,36,d],'yaw':0,'floor':False})
 for z in range(-int(d/2)+10,int(d/2),20):
  box('Sky beyond window',(-w/2-.9,18,z),(.12,20,18),'glass',.02)
  for yy in (8,18,28):box('Window horizontal',(-w/2+.2,yy,z),(1,.5,19),'white',.08)
  for zz in (z-9,z,z+9):box('Window mullion',(-w/2+.2,18,zz),(1,20,.5),'white',.08)
  box('Broad window sill',(-w/2+1.3,7.6,z),(4,.65,19),'white',.18)
 for x in (-w/2+1,w/2-1):box('Baseboard',(x,1.2,0),(.6,2.4,d),'teal',.1)
 for z in (-d/2+1,d/2-1):
  box('Baseboard',(0,1.2,z),(w,2.4,.6),'teal',.1)
  box('Cornice',(0,34.2,z),(w,1.8,.8),'cream',.12)
 box('Ceiling',(0,36.5,0),(w+2,1,d+2),'cream',.1,True)
 for x in range(-int(w/2),int(w/2),12):box('Ceiling rail',(x,35.9,0),(.1,.12,d),'white',0)
 for z in range(-int(d/2),int(d/2),12):box('Ceiling rail',(0,35.9,z),(w,.12,.1),'white',0)
 for x in (-30,30):
  for z in (-26,18):
   box('Light fixture',(x,35.6,z),(13,.6,4),'metal',.2);box('Light diffuser',(x,35.2,z),(12,.15,3),'white',.08)
 # No colliding props in center lanes; all decorative geometry uses explicit collision proxies.
def export(name):
 global objects
 bpy.ops.object.select_all(action='DESELECT')
 # Join by material into spatial groups to reduce draw calls, keeping chunks below 20k triangles.
 meshobjs=[o for o in objects if o.type=='MESH']
 for o in meshobjs:
  bpy.context.view_layer.objects.active=o
  for mod in list(o.modifiers):
   try:bpy.ops.object.modifier_apply(modifier=mod.name)
   except RuntimeError:pass
 # Preserve semantic object labels for artist editing, export copies combined by material.
 selected=[]
 buckets={}
 for o in meshobjs:
  key=(o.data.materials[0].name, int(o.location.x//30), int(o.location.y//30))
  buckets.setdefault(key,[]).append(o)
 for index,(key,parts) in enumerate(buckets.items()):
  bpy.ops.object.select_all(action='DESELECT')
  copies=[]
  for o in parts:
   cp=o.copy();cp.data=o.data.copy();bpy.context.collection.objects.link(cp);cp.select_set(True);copies.append(cp)
  bpy.context.view_layer.objects.active=copies[0];bpy.ops.object.join();cp=bpy.context.object;cp.name=f'{name.replace(" ","")}_{key[0]}_{index:03d}';cp.data.name=cp.name;selected.append(cp)
 bpy.ops.object.select_all(action='DESELECT')
 for o in selected:o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name.replace(' ','')+'.glb')),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_yup=True)
 report=[]
 for o in selected:
  o.data.calc_loop_triangles();report.append({'name':o.name,'triangles':len(o.data.loop_triangles),'material':o.data.materials[0].name})
 assert all(x['triangles']<=20000 for x in report),report
 (OUT/(name.replace(' ','')+'-report.json')).write_text(json.dumps({'name':name,'mesh_count':len(report),'meshes':report,'colliders':colliders,'source_units':'stud-sized metres; intended 1 source unit = 1 stud','orientation':'windows at negative X; teaching board at negative Z','colors':COLORS},indent=2))
 for o in selected:bpy.data.objects.remove(o,do_unlink=True)
 # Store each original scene in its own collection for the .blend master.
 collection=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(collection)
 for o in objects:
  for c in list(o.users_collection):c.objects.unlink(o)
  collection.objects.link(o)
 groups[name]=collection;collection.hide_render=True;collection.hide_viewport=True
 print('EXPORTED',name,len(report),sum(r['triangles'] for r in report),flush=True)

room('Classroom')
for x in (-34,-17,17,34):
 for zi,z in enumerate((-18,0,18)):desk(x,z,zi+(x>0))
# Feature teaching wall.
box('Board oak frame',(0,17,-46.7),(51,18,1),'wood',.3)
box('Chalkboard',(0,17,-46),(49,16,.5),'teal',.1)
text('Class slogan',(0,21,-45.65),"DON'T DROP!",4.2)
text('Chalk lesson',(0,16,-45.6),'AIM HIGH.  PLAY TOGETHER.',1.35)
text('Chalk equation',(0,12,-45.6),'TIMING + COURAGE = GREAT RALLIES',.95,'gold')
box('Chalk tray',(0,8.7,-45),(51,.5,1.3),'cream',.1)
for x in (-18,-14,-10):tube('Chalk',[(x,9,-45),(x+1.5,9,-45)],.12,'white')
teacher_start=(len(objects),len(colliders))
box('Teacher desk top',(0,7,-35),(21,1,9),'wood',.4,True)
for x in (-8,8):box('Teacher cabinet',(x,3.3,-35),(4,6.6,7),'teal',.2,True)
for y in (1.4,3.4,5.4):
 for x in (-8,8):box('Drawer handle',(x,y,-31.3),(1.8,.2,.3),'gold',.07)
box('Laptop base',(-2,7.6,-34),(5,.3,3.5),'navy',.15);box('Laptop screen',(-2,9.5,-35.4),(5,3.5,.25),'navy',.12);box('Screen glow',(-2,9.5,-35.2),(4.5,3,.02),'blue',.05)
book(5,7.6,-35,4)
resize_group(*teacher_start,(0,0,-35),.42)
shelf(44,46,23);shelf(-30,46,22)
plant(-52,-36,1.5);plant(-52,36,1.5);plant(53,-36,1.4)
for x,color,title,subtitle in [(-41,'purple','BE CURIOUS','ask a bigger question'),(41,'blue','KEEP GOING','one more try')]:
 box('Poster frame',(x,20,-46.9),(13,17,.4),'cream',.12);box('Poster print',(x,20,-46.6),(12,16,.15),color,.05)
 text('Poster title',(x,22,-46.4),title,1.25);text('Poster caption',(x,17,-46.4),subtitle,.65)
# Clock face perpendicular to wall.
o=cyl('Clock rim',(0,28.5,46.9),3.2,.4,'teal');o.rotation_euler.x=math.pi/2
o=cyl('Clock face',(0,28.5,46.55),2.9,.2,'cream');o.rotation_euler.x=math.pi/2
box('Clock minute',(0,29.5,46.3),(.16,2,.15),'navy',.04);box('Clock hour',(.65,28.5,46.3),(1.4,.16,.15),'navy',.04)
for x in (-19,19):
 tube('Fan stem',[(x,35,0),(x,31,0)],.18);ellipsoid('Fan hub',(x,30.6,0),(1,.4,1),'cream')
 for a in range(4):
  angle=a*math.pi/2;box('Fan blade',(x+math.cos(angle)*3.5,30.6,math.sin(angle)*3.5),(6,.2,1.5),'wood',.2,rz=-angle)
export('Classroom')

room('Living Room','cream')
for x in (-34,34):
 furniture_start=(len(objects),len(colliders))
 box('Sofa base',(x,2.2,3),(17,3.5,30),'teal',1,True)
 box('Sofa back',(x+(-7 if x<0 else 7),6,3),(3,8,30),'teal',1,True)
 for z in (-9,1,11):
  box('Seat cushion',(x,4.6,z),(12,2,8.8),'blue',.8,True)
  box('Pillow',(x+(-4 if x<0 else 4),7,z),(3,5,6),['gold','pink','cream'][int((z+9)/10)],.9)
 for z in (-13,19):box('Sofa rolled arm',(x,6,z),(17,5,3),'teal',1,True)
 resize_group(*furniture_start,(x,0,3),.42)
box('Living rug',(0,.08,0),(46,.12,44),'purple',.15)
coffee_start=(len(objects),len(colliders))
box('Coffee table',(0,4,0),(18,.8,14),'wood',.6,True)
for x in (-7,7):
 for z in (-5,5):cyl('Table leg',(x,2,z),.35,4,'darkwood')
book(-3,4.5,0,2);cyl('Tea cup',(5,5,0),.8,1,'cream')
resize_group(*coffee_start,(0,0,0),.5)
box('TV cabinet',(0,4,-42),(34,8,7),'wood',.4,True);box('Television',(0,15,-43),(34,18,1.1),'navy',.5);box('TV display',(0,15,-42.4),(32,16,.05),'purple',.05)
text('TV logo',(0,17,-42.3),"DON'T DROP!",3);text('TV channel',(0,11,-42.3),'AFTER SCHOOL CLUB',1)
shelf(42,46,22);plant(-52,-36,1.7);plant(52,-30,1.6)
for x in (-48,48):
 cyl('Lamp base',(x,.4,32),2,.8,'gold');cyl('Lamp stem',(x,6,32),.2,12,'gold')
 bpy.ops.mesh.primitive_cone_add(vertices=32,radius1=3.6,radius2=2.3,depth=4,location=v((x,13,32)));finish(bpy.context.object,'Fabric lampshade','cream')
export('Living Room')

room('Supermarket','cream','cream')
for x in (-34,34):
 for z in (-18,18):
  box('Grocery gondola',(x,6,z),(11,12,21),'teal',.2,True)
  for y in (1,4.5,8,11.5):
   box('Shelf lip',(x,y,z),(12,.4,22),'cream',.1)
   if y<10:
    for dz in range(-8,9,3):
     for dx in (-5,5):
      col=['red','gold','blue','purple','green'][(dz+8)//3%5]
      box('Grocery carton',(x+dx,y+1.6,z+dz),(1.4,2.6,2),col,.12)
      box('Carton label',(x+dx+(.72 if dx>0 else -.72),y+1.8,z+dz),(.02,1.2,1.3),'cream',.01)
  box('Hanging aisle sign',(x,22,z),(15,4,.4),'navy',.2);text('Aisle name',(x,21,z+.25),'FRESH FINDS',1.4)
for x in (-25,0,25):
 checkout_start=(len(objects),len(colliders))
 box('Checkout body',(x,3,-38),(17,6,8),'teal',.4,True);box('Conveyor belt',(x,6.2,-38),(14,.4,6),'navy',.1)
 box('Register',(x+5,7.5,-38),(3,2,2),'steel',.2)
 resize_group(*checkout_start,(x,0,-38),.5)
plant(-52,37,1.5);plant(52,37,1.5)
export('Supermarket')

room('Kitchen','cream','steel')
for x in (-34,34):
 for z in (-16,18):
  prep_start=(len(objects),len(colliders))
  box('Prep island',(x,4,z),(19,8,14),'steel',.5,True);box('Steel countertop',(x,8.4,z),(20,.7,15),'cream',.3,True)
  box('Cutting board',(x,8.9,z),(7,.3,5),'wood',.2)
  for i in range(4):ellipsoid('Fresh tomato',(x-2+i,9.5,z),(.6,.6,.6),'red')
  for dx in (-6,6):box('Cabinet pull',(x+dx,6,z+7.2),(2,.3,.5),'navy',.08)
  resize_group(*prep_start,(x,0,z),.4)
for x in (-33,-11,11,33):
 cooker_start=(len(objects),len(colliders))
 box('Cooker',(x,5,-42),(20,10,10),'steel',.4,True);box('Oven glass',(x,5,-36.9),(15,6,.2),'navy',.3)
 for dx in (-5,5):
  for dz in (-2,2):cyl('Stove burner',(x+dx,10.2,-42+dz),1.6,.3,'navy')
 box('Extraction hood',(x,26,-42),(21,6,12),'steel',.5)
 tube('Pan rail',[(x-8,18,-39),(x+8,18,-39)],.15)
 for dx in (-5,0,5):
  o=cyl('Hanging skillet',(x+dx,15,-39),1.8,.3,'navy');o.rotation_euler.x=math.pi/2
  tube('Pan handle',[(x+dx,16.5,-39),(x+dx,18,-39)],.15)
 resize_group(*cooker_start,(x,0,-42),.36)
shelf(0,46,26);export('Kitchen')

room('Gym','cream','wood',140,112)
for x in (-58,58):
 for y in (1.5,4.5,7.5):box('Bleacher row',(x,y,20),(13,1,38),'wood',.2,True)
 for z in range(-42,42,12):box('Wall padding',(x+10 if x>0 else x-10,5,z),(1.3,10,10),'teal',.4,True)
for z in (-44,44):
 box('Backboard',(0,22,z),(20,12,.5),'cream',.2);box('Backboard target',(0,21,z+(-.3 if z>0 else .3)),(7,5,.2),'red',.05)
 ring=[]
 for i in range(33):a=i*math.tau/32;ring.append((math.cos(a)*3,17,z+(-4 if z>0 else 4)+math.sin(a)*3))
 tube('Basketball rim',ring,.16,'orange')
 for i in range(12):a=i*math.tau/12;tube('Basket net',[(math.cos(a)*3,17,z+(-4 if z>0 else 4)+math.sin(a)*3),(math.cos(a)*2,13,z+(-4 if z>0 else 4)+math.sin(a)*2)],.055,'white')
for x in (-43,43):box('Court sidelines',(x,.03,0),(.18,.05,86),'cream',0)
for z in (-43,0,43):box('Court crossline',(0,.03,z),(86,.05,.18),'cream',0)
tube('Center circle',[(math.cos(i*math.tau/64)*14,.06,math.sin(i*math.tau/64)*14) for i in range(65)],.10,'cream')
for x in (-34,34):
 box('Team banner',(x,24,-55),(12,15,.25),'purple',.1);text('Banner title',(x,27,-54.8),'DROP',2);text('Banner year',(x,21,-54.8),'CLUB',2)
box('Scoreboard',(0,29,55),(28,9,.5),'navy',.3);text('Score text',(0,29,54.65),'00    00',3,'gold',rotation=(math.pi/2,0,math.pi))
export('Gym')

room('Lobby','cream','cream',100,80)
for r,mat,y in ((16,'purple',.2),(13,'teal',.4),(10,'navy',.6)):cyl('Play dais',(0,y,0),r,.4,mat,64)
text('Lobby hero',(0,21,-38),"DON'T DROP!",6,'red');text('Lobby strapline',(0,16,-37.9),'ONE BALLOON.  EVERYBODY IN.',1.6,'navy')
for x,z,col,title,sub in [(-32,-16,'purple','ABILITIES','100 COINS / ROLL'),(32,-16,'teal','THE SHOP','MAKE IT YOURS'),(-32,22,'blue','DAILY QUESTS','A LITTLE EVERY DAY'),(32,22,'orange','LEADERBOARD','THE DROP CLUB')]:
 box('Kiosk plinth',(x,2,z),(16,4,10),col,.8,True);box('Kiosk screen',(x,10,z),(18,12,1),'navy',.6)
 text('Kiosk heading',(x,12,z+.6),title,1.5);text('Kiosk detail',(x,8,z+.6),sub,.7,'gold')
 for dx in (-7,7):tube('Kiosk support',[(x+dx,2,z),(x+dx,15,z)],.2,col)
for x in (-44,44):
 for z in (-29,30):plant(x,z,1.2)
export('Lobby')

# Hand-shaped balloon: upper fullness, tapered neck, tied knot, glossy highlight.
objects=[];colliders=[]
verts=[];faces=[];rings=24;segments=48
for j in range(rings+1):
 t=math.pi*j/rings;y=math.cos(t)*1.9
 radius=math.sin(t)*1.47*(1+.13*math.cos(t))
 for i in range(segments):
  a=i*math.tau/segments;verts.append(v((radius*math.cos(a),y,radius*math.sin(a))))
for j in range(rings):
 for i in range(segments):a=j*segments+i;b=j*segments+(i+1)%segments;faces.append((a,b,b+segments,a+segments))
m=bpy.data.meshes.new('Balloon sculpt');m.from_pydata(verts,[],faces);m.update();o=bpy.data.objects.new('BalloonBody',m);bpy.context.collection.objects.link(o);finish(o,'BalloonBody','red')
for f in o.data.polygons:f.use_smooth=True
ellipsoid('Tied neck',(0,-1.95,0),(.22,.18,.22),'red')
bpy.ops.mesh.primitive_cone_add(vertices=16,radius1=.28,radius2=.10,depth=.4,location=v((0,-2.2,0)));finish(bpy.context.object,'Tied knot','red')
tube('Silk string',[(0,-2.4,0),(.15,-3.2,0),(-.13,-4.1,.1),(.23,-4.9,.1)],.025,'cream')
export('Balloon')

# A warm classroom preview, with render-only lighting.
for name,c in groups.items():c.hide_render=name!='Classroom';c.hide_viewport=name!='Classroom'
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=32
scene.world.color=(.35,.40,.5)
def area(p,power,size,color):
 bpy.ops.object.light_add(type='AREA',location=v(p));o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color;o.rotation_euler=(Vector(v((0,5,0)))-o.location).to_track_quat('-Z','Y').to_euler()
area((-42,28,0),15000,35,(1,.79,.58));area((20,30,10),10000,45,(.78,.88,1));area((0,28,-22),8000,30,(1,.88,.7))
bpy.ops.object.camera_add(location=v((45,21,40)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((-4,11,-12)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=20;scene.camera=cam
scene.render.resolution_x=1600;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.render.filepath=str(OUT/'Classroom-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'DontDrop-Environments.blend'));bpy.ops.render.render(write_still=True)
