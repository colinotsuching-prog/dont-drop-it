"""Author the circular indoor club in Blender. Export an equivalent native layout for restricted clients.
Coordinates below are in Roblox studs. The Blender scene uses Z up and -Y front.
"""
from pathlib import Path
from mathutils import Vector,Matrix
from math import sin,cos,pi,radians,atan2,hypot
from random import Random
import bpy, json
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art/club'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
rng=Random(267)
C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
T=Vector((0,0,0));R=Matrix.Identity(3)
face=bpy.data.fonts.load('/System/Library/Fonts/Supplemental/Arial Bold.ttf') if Path('/System/Library/Fonts/Supplemental/Arial Bold.ttf').exists() else bpy.data.fonts[0]
layout=[];colliders=[];labels=[];cache={}
def move(x=0,y=0,z=0,yaw=0):
 global T,R
 T=Vector((x,y,z));R=Matrix.Rotation(radians(yaw),3,'Y')
def group(name):
 global folder
 folder=bpy.data.collections.new(name);scene.collection.children.link(folder)
 move()
def paint(hex):
 if hex in bpy.data.materials:return bpy.data.materials[hex]
 def linear(i):
  s=i/255;return s/12.92 if s<.04045 else ((s+.055)/1.055)**2.4
 c=tuple(linear(i) for i in bytes.fromhex(hex))+(1,)
 m=bpy.data.materials.new(hex);m.diffuse_color=c
 m.use_nodes=True
 n=m.node_tree.nodes.get('Principled BSDF')
 n.inputs['Base Color'].default_value=c;n.inputs['Roughness'].default_value=.28 if hex in wood else .55
 n.inputs['Specular IOR Level'].default_value=.36 if hex in wood else .22
 if hex==glass: n.inputs['Alpha'].default_value=.17
 n.inputs['Emission Color'].default_value=c;n.inputs['Emission Strength'].default_value=3.0 if hex in emissions else .035
 if hasattr(m,'cycles'):m.cycles.emission_sampling='NONE'
 return m
def compact(v):return [round(i,4) for i in v]
def pose(pos,angle):
 y,x,z=angle
 mat=R@Matrix.Rotation(radians(y),3,'Y')@Matrix.Rotation(radians(x),3,'X')@Matrix.Rotation(radians(z),3,'Z')
 p=T+R@Vector(pos)
 return p,mat,compact(p)+compact([v for row in mat for v in row])
def mesh(shape,size,color):
 key=(shape,tuple(size),color)
 if key in cache:return cache[key]
 w,h,d=size
 if shape=='Box':
  vs=[(w*x/2,d*y/2,h*z/2) for z in [-1,1] for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
  fs=[(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)]
 elif shape=='Oval':
  bpy.ops.mesh.primitive_uv_sphere_add(segments=8 if h<.6 else 16,ring_count=5 if h<.6 else 10,radius=.5)
  ob=bpy.context.object;data=ob.data;data.transform(Matrix.Diagonal((w,d,h,1)));bpy.data.objects.remove(ob,do_unlink=True)
  for f in data.polygons:f.use_smooth=True
 else:
  n=8 if shape=='Oct' else (96 if w>32 else 24)
  vs=[(w*cos((i+.5)*2*pi/n)/2,d*sin((i+.5)*2*pi/n)/2,z*h/2) for z in (-1,1) for i in range(n)]
  fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 if shape!='Oval':
  data=bpy.data.meshes.new(shape);data.from_pydata(vs,[],fs);data.update()
 if not data.uv_layers:
  uv=data.uv_layers.new(name='Projection')
  for f in data.polygons:
   i=max(range(3),key=lambda a:abs(f.normal[a]))
   for k in f.loop_indices:
    v=data.vertices[data.loops[k].vertex_index].co
    uv.data[k].uv=tuple(.5+v[j]/(w,d,h)[j] for j in range(3) if j!=i)
 data.materials.append(paint(color));cache[key]=data
 return data
def solid(name,pos,size,angle=(0,0,0),behavior='Wall'):
 colliders.append([name,compact(size),pose(pos,angle)[2],behavior])
def add(name,pos,size,color,bev=.1,angle=(0,0,0),shape='Box',block='',animated=''):
 p,mat,tr=pose(pos,angle)
 ob=bpy.data.objects.new(name,mesh(shape,size,color));folder.objects.link(ob)
 ob.matrix_world=Matrix.Translation(C@p)@(C@mat@C.transposed()).to_4x4()
 if bev and shape!='Oval':
  b=ob.modifiers.new('Edge light','BEVEL');b.width=min(bev,min(size)*.425);b.segments=2 if b.width>.2 else 1;b.harden_normals=True
  ob.modifiers.new('Flat shading','WEIGHTED_NORMAL')
 if block:solid(name,pos,size,angle,block)
 ob['native']=bool(animated or name.startswith('Mock'))
 if not name.startswith('Mock') and name not in fine:layout.append([folder.name,name,shape,color,compact(size),tr,animated])
 return ob
def sign(name,text,pos,w,h,angle=(0,0,0),color='FFFEED'):
 p,mat,tr=pose(pos,angle)
 labels.append([name,text,w,h,tr,color])
 data=bpy.data.curves.new(name,'FONT');data.body=text;data.align_x='CENTER';data.align_y='CENTER'
 data.font=face;data.size=min(h*1.14,w/(len(text)*.72));data.offset=.005;data.extrude=.02
 obj=bpy.data.objects.new(name,data);folder.objects.link(obj)


 obj.matrix_world=Matrix.Translation(C@p)@(C@mat).to_4x4()
 data.materials.append(paint(color))

import sys, math
draft='--draft' in sys.argv
fine={'Plank','Ceiling seam','Reveal','Leaf vein','Cement seam','Joint','Stripe','Cord','Ridge','Seam'}
wood=['B87145','BF774B','C47C50','BB774D','C58051','C27C4D']
cream='E9DFD7';white='F6EEE5';trim='E8CCB2';warm='FFCE85';bulb='FFF0CD';ice='ABDDFF'
blue='399AFF';navy='212D48';black='171E2D';iron='34415A';slate='2A3855';copper='A96943';milk='FCFAED'
glass='C4E5F7';sky='62B3EC';stone='DDCFC5';alum='AEADAF';led='FFE0AF';metal='515863'
emissions={warm,bulb,ice,blue,led,'7BFFC4'}
lights=[];anchors=[];fallback=[]
def native(name,pos,size,color,angle=(0,0,0),shape='Box'):
 fallback.append([folder.name,name,shape,color,compact(size),pose(pos,angle)[2],''])
def disk(name,x,y,z,d,h,col,b=.04,block=''):
 return add(name,(x,y,z),(d,h,d),col,b,shape='Disk',block=block)
def rod(name,a,b,w,c,bev=0):
 a=Vector(a);b=Vector(b);q=b-a
 angle=(-math.degrees(math.atan2(q.z,q.x)),0,math.degrees(math.atan2(q.y,math.hypot(q.x,q.z))))
 return add(name,(a+b)/2,(q.length,w,w),c,bev,angle)
def panel(name,pos,size,color,b=.07,block=''):
 return add(name,pos,size,color,b,block=block)
def product(name,pos,angle=(0,0,0)):
 anchors.append([name,pose(pos,angle)[2]])
def light(pos,energy=520,size=7,power=.65,range_=20,tint='FFE4C9',aim=None,style='Down'):
 p,_,_=pose(pos,(0,0,0))
 c=paint(tint).diffuse_color[:3]
 lights.append([compact(p),size,power,range_,tint,style])
 data=bpy.data.lights.new('Diffuse pool','AREA');data.energy=energy;data.shape='DISK';data.size=size;data.color=c
 ob=bpy.data.objects.new('Luminaire',data);folder.objects.link(ob);ob.location=C@p
 if aim:ob.rotation_euler=(C@(T+R@Vector(aim))-ob.location).to_track_quat('-Z','Y').to_euler()
def fixture(x,z,h,r=1.5,drop=2.8):
 y=h-drop
 disk('Suspension socket',x,h-.16,z,.64,.32,black)
 disk('Flex',x,h-drop*.5,z,.1,drop,black,.008)
 disk('Collar',x,y+.86,z,.65,.5,black)
 add('Spun shade',(x,y+.34,z),(r*1.96,1.32,r*1.96),black,0,shape='Oval')
 disk('Rolled rim',x,y-.01,z,2*r,.47,black)
 disk('Diffuser',x,y-.338,z,1.86*r,.07,bulb,.03)
def plant(x,z,h=5):
 disk('Stoneware pot',x,1,z,2,2,cream,.17,'Wall')
 disk('Pot lip',x,1.92,z,2.09,.18,white)
 disk('Compost',x,2.015,z,1.72,.04,'503C35')
 for j in range(8):
  a=radians(j*137);scale=(h-2)*(.72 if j<5 else .99)*rng.uniform(.9,1.14)
  reach=1.68 if j<5 else .78
  col=['44733A','749C43','639042','87A64A'][j%4]
  base=Vector((x,2,z));direction=Vector((cos(a),0,sin(a)))
  side=Vector((-sin(a),0,cos(a)))
  pts=[];faces=[]
  for i in range(6):
   u=i/5;mid=base+direction*(.13+reach*u**1.35)+Vector((0,scale*math.sin(1.52*u),0))
   w=.018+.43*math.sin(pi*u)**.72
   for k in (-1,0,1):pts.append(tuple(C@(mid+side*w*k+direction*(w*.31 if not k else 0))))
   if i:
    m=i*3
    for k in range(2):faces.append((m+k-3,m+k-2,m+k+1,m+k))
  me=bpy.data.meshes.new('Curled blade'); me.from_pydata(pts,[],faces);me.update();me.materials.append(paint(col))
  uv=me.uv_layers.new()
  for i,lo in enumerate(me.loops):uv.data[i].uv=(lo.vertex_index%3*.5,lo.vertex_index//3*.2)
  ob=bpy.data.objects.new('Interior foliage',me);folder.objects.link(ob);ob.matrix_world=Matrix.Translation(C@T)@(C@R@C.transposed()).to_4x4()
  mod=ob.modifiers.new('Leaf edge','SOLIDIFY');mod.thickness=.035
  if j%2==0 or j==7:
   native('Plant',base+direction*(reach*.53)+Vector((0,scale*.46,0)),(.57,scale*1.1,.81),col,(-math.degrees(a),0,-math.degrees(math.atan2(reach,scale))),'Oval')
def bench(x,z,length=11):
 panel('Beech seat',(x,1.86,z),(length,.42,2.25),wood[1],.13,'Vault')
 for i in (-1,1):
  panel('Square steel foot',(x+i*(length/2-1.2),.86,z),(.37,1.72,1.98),black)
  panel('Kick',(x+i*(length/2-1.2),.09,z),(.65,.18,2.12),iron)
 panel('Seat brace',(x,1.49,z),(length-.54,.33,1.18),black)
def rail(name,x,y,z,w,h,d,c):
 panel(name,(x,y,z),(w,h,d),c,min(.05,h/3))
def plank_floor(x,z,w,d,across=False):
 # Limited modular boards over an unbroken deck.
 panel('Subfloor',(x,-.31,z),(w,.52,d),'9C603E',0)
 count=round((d if across else w)/1.44)
 for j in range(count):
  width=(d if across else w)/count;total=w if across else d
  a=-total*.5
  while a<total*.5-.01:
   end=min(total*.5,a+(rng.uniform(4,20) if a==-total*.5 else rng.uniform(16,30)))
   if total*.5-end<3:end=total*.5
   span=end-a;offset=(a+end)/2
   side=(j+.5-count*.5)*width
   panel('Plank',(x+(offset if across else side),-.025,z+(side if across else offset)),(span-.014 if across else width-.012,.08,width-.012 if across else span-.014),rng.choice(wood),.008)
   a=end
 native('Maple flooring',(x,-.022,z),(w,.07,d),wood[1])
 solid('Ground',(x,-.5,z),(w,1,d),behavior='Floor')
def glazing(x,width,y,height,z):
 panel('Glazing',(x,y,z),(width,height,.12),glass,0,'Wall')
 for k in [-1,0,1]:
  panel('Window rail',(x,y+k*height*.5,z),(width,.23,.38),iron,.03)
 for j in range(6):
  panel('Window muntin',(x+width*(j/5-.5),y,z),(.19,height,.34),iron,.02)
 rail('Window ledge',x,y-height/2-.12,z,width+.1,.29,1.2,white)
def exit_doors(z):
 panel('Transom',(0,5.4,z),(10,10.8,.52),iron,.09,'Wall')
 for s in [-1,1]:
  panel('Door leaf',(s*2.25,5.1,z+.28),(4.4,10,.29),metal)
  panel('Smoked pane',(s*2.25,6.85,z+.46),(3.7,5.04,.1),slate)
  panel('Pull',(s*.49,4.55,z+.7),(.16,2.55,.32),bulb,.05)
 panel('Exit casing',(0,12,z),(3.64,1.3,.5),navy)
 sign('Exit','EXIT',(0,12,z+.28),3.1,1.02,color='7BFFC4')
def panelwall(width,h):
 panel('Warm plaster',(0,h*.5,-.35),(width,h,.7),cream,.014,'Wall')
 for j in range(round(width/4)):
  x=(j+.5)*width/round(width/4)-width/2
  panel('Soft navy dado',(x,1.84,.15),(width/round(width/4)-.03,3.68,.38),slate,.059)
  panel('Joint',(x-width/round(width/4)*.5,h/2+2,.009),(.025,h-4,.02),'C2B7B0',0)
 rail('Base light',0,.18,.355,width,.09,.09,warm)
 rail('Cove light',0,3.77,.26,width,.085,.17,led)
 rail('Cornice',0,h-.55,.24,width,1.1,.71,white)
 rail('Cornice light',0,h-1.12,.21,width,.065,.18,warm)
 rail('Seam',0,11,.01,width,.021,.018,'C9BCB4')
def plaque(title,w,h,x,y,z):
 panel('Aluminium bezel',(x,y,z),(w+.38,h+.38,.43),black,.2)
 panel('Porcelain border',(x,y,z+.2),(w,h,.2),led,.085)
 panel('Ink sign',(x,y,z+.32),(w-.25,h-.25,.17),navy,.069)
 sign('Title',title,(x,y,z+.43),w-.95,h*.63)
# Floor plan north is negative Z, the shop is southeast, training west.
group('01 Rotunda • ash and walnut')
disk('Circular base',0,-.32,0,72.55,.54,'A56442')
solid('Ground',(0,-.5,0),(72,1,72),behavior='Floor')
for j in range(-25,25):
 z=(j+.5)*1.44
 half=math.sqrt(36.1**2-z**2)
 n=math.ceil(half/10)
 for i in range(n):panel('Plank',((i+.5)*2*half/n-half,-.02,z),(half*2/n-.013,.09,1.428),rng.choice(wood),.008)
native('Maple flooring',(0,-.015,0),(72,.069,72),wood[2],shape='Disk')
disk('Ribbed ceiling',0,21,0,73,1.3,navy)
solid('Rotunda ceiling',(0,21,0),(72,1.26,72))
for i in range(-34,35):
 panel('Ceiling seam',(i,20.313,0),(.042,.08,2*math.sqrt(36**2-i*i)),black,0)
for a in range(0,360,45):
 move(0,0,0,-a)
 if a!=0:fixture(0,-23.8,20.5,1.65,2.9)
 if a%90==45:light((0,16.6,-21),1250,11,.85,30)
move()
for x in range(-1,2):fixture(x*8,0,20.4,1.44,2.48)
light((0,16.75,0),2100,17,.92,32,'FFE6CB')
for a,b in ((37.4,68.95),(111.05,258.5),(281.5,322.6)):
 n=round((b-a)/7.5)
 for i in range(n):
  t=a+(b-a)*(i+.5)/n;u=radians(t);w=2*36*math.tan(radians(b-a)/n*.5)
  move(36*sin(u),0,-36*cos(u),-t)
  if (140<t<158 or 202<t<228):
   # Glazed high bays between the standings and benches.
   glazing(0,w+.055,10.55,14.2,0)
   panel('Window base',(0,1.72,0),(w+.06,3.44,.62),navy,.02,'Wall')
   panel('Spandrel',(0,19.4,0),(w+.06,3.5,.62),cream,.02,'Wall')
   panel('Outer blue',(0,10,-8),(w+2,.1+17,.18),sky)
  else:panelwall(w+.075,20.6)
  if t<160 or t>200:
   panel('Porcelain border',(0,.014,2),(w+.08,.07,4.1),stone,.009)
   panel('Dark inlay',(0,.014,4.08),(w+.05,.08,.16),iron,.01)
for a in (38.4,68,112,139,158,202,229,258,282,321.6):
 u=radians(a); move(35.4*sin(u),0,-35.4*cos(u),-a)
 panel('Pilaster',(0,10.2,0),(1.24,20.4,1.15),white,.08,'Wall')
for a in (244,295):
 u=radians(a);move(34.65*sin(u),0,-34.65*cos(u),-a)
 bench(0,1.47,11.6)
for x,z in [(-31.3,-8.6),(-31.3,8.6),(-19,-27.6),(19,-27.6),(32,-11.2),(32,11.2),(18,25.8),(-18,25.8)]:
 move();plant(x,z,5.3)
group('02 Player services')
for i,t in enumerate([201,180,159]):
 u=radians(t);move(33.4*sin(u),0,-33.4*cos(u),-t)
 panel('Standings lightbox',(0,8,0),(11.7,12.58,.9),black,.15,'Wall')
 panel('Standings face',(0,8,.5),(11.38,12.26,.2),navy)
 panel('Header',(0,13.02,.64),(11.15,1.97,.13),led)
 sign('Mock',['STREAK','WINS','PLAYTIME'][i],(0,13.09,.74),10,1.21,color=navy)
for t in (53,126):
 u=radians(t);move(34.3*sin(u),0,-34.3*cos(u),-t)
 if t==53:
  panel('Ability backdrop',(0,4.5,0),(16.92,8.88,.81),black,.3,'Wall')
  plaque('ABILITY LAB',16.35,3.94,0,11.52,0)
  rail('Recessed light',0,8.52,.54,15.48,.105,.26,led)
  light((0,8.11,1),350,9,.6,12,'FFCF8A',(0,4,3))
 elif t==126:
  plaque('BALLOONS',13.4,3.17,0,10.36,.35)
  panel('Welcome desk',(0,1.43,5.1),(14,2.86,2.66),navy,.15,'Wall')
  panel('Countertop',(0,2.94,5.1),(14.25,.29,2.9),white,.12)
  rail('Desk light',0,2.65,6.45,13.65,.09,.12,warm)
  rail('Toe rail',0,.2,6.45,13.65,.15,.09,led)
  for i in range(5):panel('Stripe',(i*2.45-4.9,1.46,6.45),(.08,2.17,.036),iron,0)
  for i in (-1,1):panel('Side cabinet',(i*6.21,1.38,2.12),(1.6,2.76,4.4),navy,.08,'Wall')
  solid('Pip',(0,3,1.4),(3.4,6,4.28))
  light((0,9.85,5.24),510,6,.9,14)
group('03 Versus hall • maple court')
plank_floor(0,-78,44,100)
panel('Hall ceiling',(0,27,-78),(45,1.2,101),iron,.04,'Wall')
for j in range(-21,22):panel('Ceiling seam',(j,26.34,-78),(.08,.12,100),black,0)
for i in range(8):
 z=-32-i*12.5
 for s in (-1,1):
  x=s*22.42
  panel('Concrete wall',(x,7.84,z-2.25),(.82,15.68,12.55),cream,.03,'Wall')
  panel('Window lintel',(x,24.72,z-2.25),(.85,4.44,12.56),cream,.05,'Wall')
  panel('Glazing',(x,19.09,z-2.25),(.15,6.87,12.42),glass,0,'Wall')
  for k in (-1,0,1):panel('Sash',(x-s*.32,19.1+3.41*k,z-2.25),(.25,.22,12.6),iron,.025)
  for j in range(4):panel('Mullion',(x-s*.32,19.1,z-8.42+j*3.13),(.35,6.82,.18),iron,.02)
  panel('Slab',(s*21.95,5,z-2.25),(.31,10,12.56),slate)
  for j in range(4):panel('Joint',(s*21.73,5,z+2.55-j*3.13),(.11,10,.06),black,0)
  for y,c in [(1.13,ice),(9.95,led)]:panel('Wall ribbon',(s*21.72,y,z-2.25),(.15,.13,12.5),c)
  panel('Steel pier',(s*21.16,20.45,z+3.73),(1.3,12.4,1.34),iron,.055)
  panel('Return rail',(s*21.72,15.32,z-2.25),(.94,.44,12.54),navy)
  fixture(s*12.6,z,23.45,1.5,3.02)
  if i%2==1:light((s*12.6,19.6,z),1580,10,1.04,34)
  if i%2==0:light((s*21.36,19.25,z),1530,9,.47,27,'B5DCFF',(0,1,z),'Window')
 for y in [22.88,26.07]: panel('Truss chord',(0,y,z),(44,.51,.7),black,.045)
 for j in range(12):
  rod('Truss web',(-22+44*j/12,23+j%2*3,z),(-22+44*(j+1)/12,26-j%2*3,z),.33,iron,.028)
for x in (-16,-8,0,8,16):
 panel('Purlin',(x,25.92,-78),(.37,.54,100),navy)
panel('End elevation',(0,13.5,-128.45),(45,27,.91),cream,.03,'Wall')
panel('Entrance beam',(0,23.5,-28),(44,6.6,.95),navy,.1,'Wall')
plaque('MATCHES',17.5,3.16,0,17.11,-28.2)
panel('Hall banner span',(0,19.28,-28.46),(44,.51,.8),iron)
for i in (-1,1):
 panel('Hanger',(i*7,19,-28.1),(.2,2,.2),navy)
 panel('Entrance column',(i*21.8,10,-28),(1.32,20,1.3),iron,.1,'Wall')
 panel('Sideline',(i*6.7,.06,-78),(.34,.05,100),navy,.01)
 panel('Guide light',(i*7.05,.06,-78),(.09,.06,99.93),warm,.01)
 for j in range(2):add('Hall arrows',(i*1.42,.09,-27+j*3),(3.55,.08,.76),bulb,.03,(-i*30,0,0))
# Each team occupies a single contact deck. Serialize the exact deck and board
# footprints for the authoritative occupancy detector and the two wall screens.
lanes=[dict(Center=z,Width=w,PadWidth=12.1,Depth=d,Offset=14,Height=.36,
            CircleOffset=d/4-.09,CircleRadius=d/4-.43)
       for z,w,d in ((-47,14,11),(-74,18,14),(-103,23,17))]

def inlay(name,x,z,outline,y0,y1,col,bevel=.012):
 # Stamp a closed 2D path into a solid with planar UVs. Keep the origin at
 # the pad centre, so the assembled detail is easy to reposition in Blender.
 n=len(outline)
 if sum(a*v-b*u for (a,b),(u,v) in zip(outline,outline[1:]+outline[:1]))<0:
  outline=outline[::-1]
 verts=[(a,-b,h-y0) for h in (y0,y1) for a,b in outline]
 polys=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 polys.extend((i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n))
 data=bpy.data.meshes.new(name)
 data.from_pydata(verts,[],polys)
 data.update()
 uv=data.uv_layers.new(name='Planar')
 for j,loop in enumerate(data.loops):
  a,b,h=verts[loop.vertex_index]
  uv.data[j].uv=(.5+a/18,.5+b/18)
 data.materials.append(paint(col))
 ob=bpy.data.objects.new(name,data);folder.objects.link(ob)
 ob.location=(x,-z,y0)
 if bevel:
  mod=ob.modifiers.new('Rolled edge','BEVEL');mod.width=bevel;mod.segments=1;mod.harden_normals=True
  ob.modifiers.new('Face normals','WEIGHTED_NORMAL')
 return ob

def pad(x,z,n,lane):
 w,d=lane['PadWidth'],lane['Depth']
 ink='303B52'
 def layer(name,shrink,r,y0,y1,col,b):
  halfX=w/2-shrink;halfZ=d/2-shrink
  contour=[]
  for k,(dx,dz) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
   for i in range(7):
    a=pi/2*(k+i/6)
    contour.append((dx*(halfX-r)+r*cos(a),dz*(halfZ-r)+r*sin(a)))
  inlay(name,x,z,contour,y0,y1,col,b)
  native(name,(x,(y0+y1)/2,z),(2*halfX,y1-y0,2*halfZ),col)
 side='West deck' if x<0 else 'East deck'
 group('03 Match hall • '+side+' '+str(n)+'v'+str(n))
 layer('Rubber base',0,.97,.04,.249,black,.065)
 layer('Deck piping',.08,.9,.23,.326,'8996B5',.03)
 layer('Slate deck',.248,.741,.311,lane['Height'],ink,.018)
 solid('Pad deck',(x,lane['Height']/2,z),(w,lane['Height'],d),behavior='Floor')
 # Face the corresponding scoreboard from the aisle. Blue is always on its left.
 wall=-1 if x<0 else 1
 for sign,team,fill in ((-1,'73B7FC','2B5F9C'),(1,'FF817A','A44250')):
  target(x,z+wall*sign*lane['CircleOffset'],lane['CircleRadius'],team,fill,wall)

def target(x,z,r,team,ink,wall):
 # A pair of concentric lacquer inlays frames the smaller tied balloon.
 # Use separate discs so the rims retain clean edges from grazing angles.
 path=[(cos(i*pi/24),sin(i*pi/24)) for i in range(48)]
 for label,radius,col,top in [('Team circle',r,team,.367),('Porcelain rim',r-.15,'F6F4ED',.375),('Circle face',r-.21,ink,.383)]:
  inlay(label,x,z,[(u*radius,v*radius) for u,v in path],.35,top,col,0)
 # The lower, slightly tapered lobe, tied neck and two glints are separate
 # surfaces. A bent, tapered ribbon completes the silhouette on the floor.
 def print_shape(label,points,col,top=False):
  a=radians(11+90*wall)
  points=[(u*cos(a)-v*sin(a),u*sin(a)+v*cos(a)) for u,v in points]
  factor=r*.195
  inlay(label,x,z,[(u*factor,v*factor) for u,v in points],.392 if top else .378,.411 if top else .399,col,0)
 def oval(label,cx,cz,rx,rz,col,m=20,taper=0,top=True):
  t=[2*pi*i/m for i in range(m)]
  print_shape(label,[(cx+rx*cos(a)*(1-taper*sin(a)),cz+rz*sin(a)) for a in t],col,top)
 whiteInk='F6F4ED'
 oval('Balloon badge',0,-.99,2.16,2.48,whiteInk,48,.136,False)
 print_shape('Tied neck',[(-.13,1.56),(.13,1.56),(.415,2.01),(-.415,2.01)],whiteInk)
 points=[(.35*sin(2*pi*i/19),1.94+i*.096) for i in range(20)]
 print_shape('Curled ribbon',[(u-.11+i*.003,v) for i,(u,v) in enumerate(points)]+[(u+.11-i*.003,v) for i,(u,v) in reversed(list(enumerate(points)))],whiteInk)
 oval('Pin glint',-1.36,-1.18,.155,.159,team,12)
 crescent=[]
 for i in range(14):
  a=pi*(1.11+i*.023)
  crescent.append((1.63*cos(a),-1.04+1.88*sin(a)))
 for i in reversed(range(14)):
  a=pi*(1.11+i*.023)
  crescent.append((1.27*cos(a),-1.04+1.5*sin(a)))
 print_shape('Window glint',crescent,team,True)

exit_doors(-127.84)
for s in (-1,1):
 group('03 Match hall • West' if s<0 else '03 Match hall • East')
 plant(s*19,-122,6.22);plant(s*19,-36,5.63)
 for n,lane in enumerate(lanes,1):
  z,w=lane['Center'],lane['Width']
  pad(s*lane['Offset'],z,n,lane)
  move(s*21.5,0,z,-90*s)
  for y,h,sz in [(5.8,7.6,w),(12,3,8)]:
   panel('VS surround',(0,y,-.05),(sz+.4,h+.4,.68),black,.2)
   panel('VS light',(0,y,.28),(sz+.12,h+.12,.09),iron,.04)
   panel('VS backing',(0,y,.323),(sz-.09,h-.09,.054),black,.026)
  sign('Mock',str(n)+'V'+str(n),(0,12,.42),7.3,2.41)
  sign('Mock','VS',(0,5.8,.42),4,2)
  move()
group("03 Match hall • Skylights")
light((0,19.6,-41),1640,12,1,32)
light((0,19.6,-112),1610,14,.89,32)
for s in (-1,1):
 panel('External light well',(s*33,18,-77),(.5,37,118),sky)
 for j in range(11):
  add('Treetop',(s*28,12+rng.uniform(-4,3),-121+j*9),(7,9,9),rng.choice(['609D55','488858']),1.1,shape='Oval')


# A continuous, solid return at the east side of the rotunda. Keep the
# trim in the native layer for clients using the original baked shell.
group('04 East rotunda')
move(32.75,0,0,-90)
def east(name,x,y,z,w,h,d,c,kind=''):
 add(name,(x,y,z),(w,h,d),c,.04,block=kind,animated='EastWall')
east('East plaster',0,10,0,26.8,20.8,.6,cream,'Wall')
east('Navy dado',0,1.83,.39,26.8,3.7,.22,slate)
for y,h,col in ((.18,.1,warm),(3.76,.115,led),(19.2,1.1,white),(18.55,.09,warm)):
 east('Wall trim',0,y,.53,26.82,h,.18,col)
for x in (-12.25,-7.5,-3.75,0,3.75,7.5,12.25):
 if abs(x)>12:
  east('Pilaster',x,10,.54,.87,20.7,.62,white,'Wall')
 else:
  east('Plaster joint',x,11.15,.31,.04,14.65,.04,'C2B7B0')
east('Stone border',0,.015,1.6,24,.064,2.25,stone)
east('Inlay',0,.02,2.78,24,.071,.14,iron)
east('Beech seat',0,1.86,1.82,14,.42,2.25,wood[1],'Vault')
east('Seat brace',0,1.49,1.82,13.46,.33,1.18,black)
for x in (-5.8,0,5.8):
 east('Steel foot',x,.86,1.82,.37,1.72,1.98,black)
 east('Kick',x,.09,1.82,.65,.18,2.12,iron)
group('05 Training wing • sliding glass')
move(-34,0,0,90)
for s in (-1,1):
 panel('Door jamb',(s*7.31,6,0),(.57,12,.64),black,.07)
 panel('Door return wall',(s*15.52,10,-.33),(16.24,20,.7),cream,.05,'Wall')
 panel('Return skirting',(s*14.5,1.86,.07),(14,3.7,.51),slate)
 name='TrainingDoorLeft' if s==1 else 'TrainingDoorRight'
 def leaf(nameplate,p,dim,col):add(nameplate,p,dim,col,.029,animated=name)
 leaf('Glazing',(s*3.48,5.8,0),(6.84,11.5,.14),glass)
 for a in (-1,1):
  leaf('Door stile',(s*3.48+a*3.37,5.84,.015),(.24,11.58,.29),iron)
  leaf('Door rail',(s*3.48,5.84+a*5.63,.015),(6.81,.29,.29),iron)
 leaf('Aluminium grip',(s*.58,5.26,.38),(.15,2.65,.55),alum)
panel('Training transom',(0,16,0),(15.2,8.16,.94),cream,.055,'Wall')
panel('Track',(0,11.96,.14),(15.22,.51,.92),black,.04)
plaque('TRAINING',13.5,3.37,0,14.53,.49)
move()
panel('Resilient court',(-49,0,0),(30,.14,47),'ADCBE8',.008)
solid('Practice floor',(-49,-.5,0),(30,1,47),behavior='Floor')
for j in range(-7,8):panel('Practice line',(-49,.08,j*3),(30,.034,.066),'5487BB',.006)
for j in range(11):panel('Practice line',(-64+j*3,.08,0),(.066,.034,47),'5487BB',.006)
for s in (-1,1):
 panel('Practice end',(-49,10,s*23.73),(30,20,.64),'BFCFE3',.017,'Wall')
 for j in range(10):panel('Divider',(-62.5+j*3,10,s*23.36),(.053,20,.05),'7E9DBD',0)
 panel('LED strip',(-49,1,s*23.25),(30,.19,.14),ice)
panel('Practice wall',(-64.35,10,0),(.71,20,48),'C6DEEF',.02,'Wall')
for i in range(-7,8):panel('Divider',(-63.92,10,i*3),(.06,20,.085),'7091B3',0)
for y in (1,4,7,10,13,16,19):panel('Divider',(-63.92,y,0),(.07,.07,47),'7091B3',0)
panel('Acoustic ceiling',(-49,20,0),(30,1,47),'9FB4D3',.06,'Wall')
for x in (-58,-48,-39):
 for z in (-17,-8.5,0,8.5,17):
  panel('Ceiling panel',(x,19.4,z),(5.5,.25,4.5),iron,.035)
  panel('Cool white',(x,19.24,z),(5.23,.12,4.25),ice,.032)
for z in (-15,0,15):light((-49,18.68,z),1620,12,1.18,29,'D1E3FF')
for i in (-1,1):
 panel('Hurdle foot',(-54+i*3.2,1,-12),(.46,2,.79),slate)
panel('Hurdle',(-54,2.11,-12),(7,.8,1),blue)
solid('Practice hurdle',(-54,1.25,-12),(7,2.5,1),behavior='Vault')
# Shared scene content. Keep static mesh data and the native fallback independent.
payload=dict(TeamPads=lanes,Objects=layout+fallback,Collision=colliders,Signs=[r for r in labels if r[0]!='Mock'],Lights=lights,Anchors=anchors)
out=ROOT/'src/server/ClubLayout'
out.mkdir(exist_ok=True)
raw=json.dumps(payload,separators=(',',':'))
(OUT/'layout.json').write_text(raw)
parts=[]
for i,k in enumerate(range(0,len(raw),84000)):
 name=f'Section{i+1:02d}';parts.append('require(script.'+name+')')
 (out/(name+'.lua')).write_text('return [==['+raw[k:k+84000]+']==]\n')
(out/'init.lua').write_text('return game:GetService("HttpService"):JSONDecode(table.concat({'+','.join(parts)+'}))\n')
print('Native pieces',len(layout+fallback),'Colliders',len(colliders),'Lights',len(lights),'Display anchors',len(anchors),flush=True)
if '--layout-only' in sys.argv:sys.exit(0)
scene.world=bpy.data.worlds.new('Warm white');scene.world.color=(.42,.52,.72)
scene.render.engine='CYCLES';scene.cycles.samples=5 if draft else 14
scene.cycles.max_bounces=5;scene.cycles.diffuse_bounces=3;scene.cycles.glossy_bounces=2
scene.cycles.use_denoising=True;scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=.4
scene.render.resolution_x=960 if draft else 1400;scene.render.resolution_y=540 if draft else 790
scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
def camera(name,eye,target,lens=23):
 data=bpy.data.cameras.new(name);cam=bpy.data.objects.new(name,data);scene.collection.objects.link(cam)
 cam.location=C@Vector(eye);cam.rotation_euler=(C@(Vector(target)-Vector(eye))).to_track_quat('-Z','Y').to_euler()
 cam.data.lens=lens;cam.data.clip_end=500
 return cam
cams=[camera('Hub',(3,6.5,23),(0,7,-28),18),camera('EastWall',(0,6,6),(30,7,0),20),camera('MatchHall',(-10,6,-32),(-2,6.7,-78),20),camera('Training',(-2,6,0),(-36,6.7,0),26)]
cams.append(camera('TeamPads',(-2,16,-32),(-13,.35,-47),30))
scene.camera=cams[0]
bpy.context.view_layer.update()
if not draft:
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Club.blend'),compress=True)
 bpy.ops.object.select_all(action='DESELECT')
 for ob in scene.objects:
  if ob.type=='MESH' and not ob.name.startswith('Mock'):ob.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(OUT/'Club.glb'),export_format='GLB',export_apply=True,export_yup=True,use_selection=True,export_animations=False)
for cam in cams:
 if '--pads' in sys.argv and cam.name not in ('TeamPads','MatchHall'):continue
 scene.camera=cam;scene.render.filepath=str(OUT/(cam.name+('-draft' if draft else '')+'.png'))
 bpy.ops.render.render(write_still=True)
