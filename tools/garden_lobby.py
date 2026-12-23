"""Author the park in Blender. Export an equivalent native layout for restricted clients.
Coordinates below are in Roblox studs. The Blender scene uses Z up and -Y front.
"""
from pathlib import Path
from mathutils import Vector,Matrix
from math import sin,cos,pi,radians,atan2,hypot
from random import Random
import bpy, json
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art/garden'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
rng=Random(267)
C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
T=Vector((0,0,0));R=Matrix.Identity(3)
face=bpy.data.fonts.load('/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf') if Path('/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf').exists() else bpy.data.fonts[0]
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
 n.inputs['Base Color'].default_value=c;n.inputs['Roughness'].default_value=.61
 n.inputs['Specular IOR Level'].default_value=.18
 n.inputs['Emission Color'].default_value=c;n.inputs['Emission Strength'].default_value=1.75 if hex==bulb else .06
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
  n=8 if shape=='Oct' else 32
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
 ob['native']=bool(animated or color==bulb)
 layout.append([folder.name,name,shape,color,compact(size),tr,animated])
 return ob
def sign(name,text,pos,w,h,angle=(0,0,0),color='FFFEED'):
 p,mat,tr=pose(pos,angle)
 labels.append([name,text,w,h,tr,color])
 data=bpy.data.curves.new(name,'FONT');data.body=text;data.align_x='CENTER';data.align_y='CENTER'
 data.font=face;data.size=min(h*1.14,w/(len(text)*.72));data.offset=.046;data.extrude=.042
 obj=bpy.data.objects.new(name,data);folder.objects.link(obj)


 obj.matrix_world=Matrix.Translation(C@p)@(C@mat).to_4x4()
 data.materials.append(paint(color))
 if name!='Mock':
  rim=data.copy();rim.offset=.19;rim.materials.clear();rim.materials.append(paint('272D45'))
  o=bpy.data.objects.new(name+' shadow',rim);folder.objects.link(o);o.matrix_world=obj.matrix_world@Matrix.Translation((0,-.05,-.051))
def line(name,x,z,x2,z2,y,w,h,c,b=.04):
 add(name,((x+x2)/2,y,(z+z2)/2),(hypot(x2-x,z2-z),h,w),c,b,(-atan2(z2-z,x2-x)*180/pi,0,0))
grass='82A552';lawn='799E4A';soil='895631';loam='69452F';wood='854F2D';oak='B87841';honey='CD944D'
leaf='508338';lime='739F45';darkleaf='3F763B';lightleaf='83AC4A'
white='F0EDE5';cream='E5C291';stone='B2B1B8';grout='777986';edge='D1CFCC';gray='777985';ink='444858';slate='53596A';black='333846'
red='E24636';rust='A73E2E';gold='EEB545';aqua='1F9CE1';ocean='165DA8';bulb='FFF1B3'
group('Island')
# A stepped silhouette leaves pockets at the corners and an inset stairway.
add('Earthen bank',(0,-4.65,-5),(146,8,120),soil,.38)
add('Lawn',(0,-.58,-5),(146.2,1.08,120.2),lawn,.12)
solid('Ground',(0,-1,-5),(146,2,120),behavior='Floor')
for s in (-1,1):
 add('Corner bank',(s*40,-4.7,57),(51,7.9,10),loam,.28)
 add('Front grass',(s*40,-.51,57),(51.2,.78,10.2),grass)
 solid('Verge',(s*40,-1,58.5),(51.2,2,7),behavior='Floor')
 for x,w,h in [(s*51,44,8.6),(s*17,25,9.15)]:
  add('Rear bank',(x,h/2-.4,-61.3),(w,h,8.5),soil,.15)
  add('Turf cap',(x,h-.25,-61.3),(w+.1,1,8.8),grass,.14)
 for z,d,h in [(-40,37,6),(-10,23,3.8)]:
  add('Terrace',(s*69,h/2-.24,z),(8,h,d),soil)
  add('Ledge',(s*69,h-.15,z),(8.27,.99,d+.16),grass)
 solid('Terrace',(s*69,3,-29),(8,6,60))
 solid('Boundary',(s*72,9,-3),(2,24,121))
 solid('Fence',(s*40,6,56),(57,16,2))
 solid('Front bank',(s*68,6,53),(10,17,4))
solid('Rear border',(0,8,-59),(146,22,4))
solid('Steps boundary',(0,3,67.45),(31,21,1.6))
for j in range(7):
 d=55.78+j*1.66
 h=-.69*j
 add('Front stair',(0,(h-8.61)/2,d),(22,8.61+h,1.72),gray,.065,block='Floor')
 add('Tread',(0,h+.016,d+.08),(22,.21,1.78),stone,.05)
 add('Nosing',(0,h+.04,d+.908),(22,.17,.18),edge,.05)
for s in (-1,1):
 x=13*s
 add('Stair post',(x,-2.5,60),(4.6,10,12.5),gray,.22,block='Wall')
 add('Stair cap',(x,2.74,60),(5.1,.84,12.9),stone,.13)
 solid('Stair rail',(x,3,61),(4.6,19,13))
group('Paving')
# Continuous grey grout under individual slabs, with clean mitred corners.
def pave(x,z,w,d,n,m,corner=False):
 add('Grout',(x,-.136,z),(w,.281,d),grout,0)
 for i in range(n):
  for j in range(m):
   add('Limestone',(x-w/2+(i+.5)*w/n,-.048,z-d/2+(j+.5)*d/m),(w/n-.115,.155,d/m-.115),rng.choice([stone,'B4B2B9','ADABB2']),.023)
pave(0,0,56,54,8,8)
pave(0,39,22,24,3,4)
pave(0,53,22,4,3,1)
pave(17.5,-37.5,15,21,2,3)
pave(-18,-36,26,18,4,3)
pave(-38.5,-2,21,14,3,2)
pave(34,6,12,12,2,2)
for s in (-1,1):
 for x,z,x2,z2 in [(11,54,11,27),(11,27,18,27),(28,17,28,12)]:
  line('Stone edging',s*x,z,s*x2,z2,.035,.85,.15,edge)
for side in [-1,1]:
 for front in [1]:
  # Short chamfers bound the open courtyard without narrowing its approaches.
  for k in range(10):
   size=9.5-k
   add('Corner inlay',(side*(28-size/2),.042,front*(26.5-k)),(size,.021,1),lawn,0)
  line('Diagonal kerb',side*18,front*27,side*28,front*17,.127,1.36,.22,edge)
for x,z,x2,z2 in [(-28,5,-28,13),(-28,-9,-28,-17),(-28,-27,-31,-27),(-31,-27,-31,-43),(-5,-27,-5,-43),(-5,-27,10,-27),(10,-27,10,-46),(25,-27,25,-46),(28,-17,28,0)]:
 line('Stone edging',x,z,x2,z2,.035,.88,.15,edge)
# Rounded court centerpiece.
group('Planters')
add('Sculpted border',(0,.69,0),(17,1.36,17),stone,.22,shape='Oct')
add('Planter rim',(0,1.36,0),(17.4,.46,17.4),white,.11,shape='Oct')
add('Grass',(0,1.67,0),(15.4,.34,15.4),grass,.1,shape='Oct')
solid('Planter',(0,1.3,0),(12.8,2.6,12.8),behavior='Vault')
def bush(x,y,z,s,colour=leaf,angle=0,solidbody=False):
 add('Boxwood',(x,y+s*.43,z),(s,s*.91,s*.94),colour,.18,(angle,0,0),block='Wall' if solidbody else '')
def flowers(x,y,z,sz=1):
 sz*=1.14
 for i in range(5):
  a=i*2*pi/5
  add('Petal',(x+.35*sz*cos(a),y+.11,z+.35*sz*sin(a)),(.57*sz,.28*sz,.57*sz),white,.1,shape='Oval')
 add('Pollen',(x,y+.24,z),(.43*sz,.29*sz,.43*sz),gold,.07)
for x,z,r,c in [(-2,0,3.5,leaf),(1.6,-1.1,3.4,lime),(1.4,1.7,2.8,darkleaf),(-.8,2.1,2.1,lime)]:
 bush(x,1.79,z,r,c,8)
bush(0,4.1,.4,3.7,lightleaf,-9)
for i in range(12):
 a=i*pi/6
 r=2.1+(i%3)*.45
 bush(4.91*cos(a),1.77,4.91*sin(a),r,[darkleaf,lime,leaf][(i*5)%3],8)
 if i%2: flowers(5.2*cos(a),1.8+r*.85,5.2*sin(a),rng.uniform(.95,1.21))
def hedge(x,z,length,n,angle=0):
 move(x,0,z,angle)
 add('Hedge base',(0,.57,0),(length,1.14,4.8),stone,.15,block='Vault')
 add('Garden bed',(0,1.1,0),(length-.6,.32,4),darkleaf,.08)
 for j in range(n):
  dx=length*((j+.5)/n-.5)*.92
  s=min(length/n,3.8)*rng.uniform(.79,.99)
  bush(dx,1.23,0,s,[leaf,lime,darkleaf][j%3],rng.randint(-6,6))
  if j%3==1:flowers(dx,1.23+s*.82,.94,1.18)
  for dz in [-.6,.6]:
   for k in [-.6,.6]:add('Leaf stud',(dx+k,1.23+s*.885,dz),(.48,.13,.48),[leaf,lime,darkleaf][j%3],0,shape='Oct')
 move()
hedge(-19,-29.6,20,6,4)
for s in (-1,1):hedge(s*31,58.6,28,9)
group('Fences')
def fence(x,z,x2,z2,n):
 for j in range(n+1):
  px=x+(x2-x)*j/n;pz=z+(z2-z)*j/n
  add('Cedar post',(px,2,pz),(1.81,4.75,1.81),wood,.102)
  add('Footing',(px,.25,pz),(2.09,.77,2.09),slate)
  if j:
   line('Rail',prevX,prevZ,px,pz,2.96,1.22,1.39,oak,.11)
   line('Lower rail',prevX,prevZ,px,pz,1.22,.74,.68,honey,.07)
  prevX=px;prevZ=pz
for s in [-1,1]:
 fence(s*16,53,s*64,53,5)
 fence(s*64,53,s*70,40,2)
 fence(s*70,40,s*70,0,5)
 solid('Rail',(s*68,2,47),(4,5,14))
group('Park')
for idx,(x,z,h) in enumerate([(-55,-44,1.06),(54,-49,1.03),(-49,39,.81),(45,41,.78)]):
 add('Trunk',(x,5*h,z),(5.45*h,11*h,5.45*h),wood,.16,block='Wall')
 for xx,y,zz,s,c in [(-4,13,.4,8,darkleaf),(3.9,13,.2,8.3,leaf),(.1,14,4,7.65,lime),(0,18.7,0,8.75,lightleaf)]:
  hue=[darkleaf,leaf,lime,lightleaf][([darkleaf,leaf,lime,lightleaf].index(c)+(idx%2 if c!=lightleaf else 0))%4]
  signX=-1 if idx%2==1 else 1
  a=[0,-5,7,-3][idx]
  add('Crown',(x+xx*h*signX+(idx-1)*.49,(y+sin(xx+idx)*.89)*h,z+zz*h),(s*h*(1+.04*idx),s*h*(.89+.045*idx),s*h),hue,.21,(a,0,0),animated='Canopy'+str(idx))
 if idx in (1,2):add('Crown',(x-2*h,13*h,z-3.56*h),(9*h,7.52*h,7*h),darkleaf,.22,(6,0,0),animated='Canopy'+str(idx))
 for dx,dz in [(3.6,2.1),(4.83,1.25),(-2.88,3.5)]:
  flowers(x+dx,.11,z+dz,1.16)
for x,z in [(-56,37),(-36,30),(58,27),(64,38),(37,-25),(33,-30),(58,-42),(-62,-43),(-33,-39),(27,-37),(-48,-33),(-60,8),(32,19),(30,37),(52,45)]:
 for dx,dz,diameter,tone in [(0,0,3.35,leaf),(-2.8,.12,2.45,lime),(-1.6,1.86,1.93,darkleaf)]:
  bush(x+dx,0,z+dz,diameter,tone,0,diameter>2.4)
 flowers(x+1,0,z+2,1.12)
for x,z,y in [(-62,20,0),(57,36,0),(63,-61,8.7),(-62,-61,8.7),(-57,43,0),(-45,-39,0),(56,22,0)]:
 for dx,dz,s in [(-1.38,0,4.5),(2,.81,2.6),(3.6,-1.8,1.6)]:
  rock=add('Boulder',(x+dx,y+s*.24,z+dz),(s,s*.76,s*.86),rng.choice([gray,'ADADB5','9BA2AB']),.32,(rng.randint(-18,18),9,-7),block='Wall' if s>3 else '')
  rock.data=rock.data.copy()
  for v in rock.data.vertices:
   if v.co.z>0:
    v.co.x*=rng.uniform(.5,.91);v.co.y*=rng.uniform(.66,.96);v.co.z*=rng.uniform(.58,1.12)
  rock.modifiers[0].segments=1
for x,y,z in [(-58,0,16),(-54,0,32),(-33,0,20),(-38,0,17),(-61,0,42),(-31,0,36),(-24,0,32),(58,0,44),(26,0,36),(39,0,31),(52,0,21),(30,0,-20),(35,0,-31),(34,0,-43),(38,0,-47),(-6,0,-34),(-54,0,-34),(-57,0,-32),(-42,0,-36),(0,0,-49),(-60,8.8,-60),(-12,9.4,-62),(41,8.8,-61)]:
 for a in [-29,0,27]:
  blade=add('Meadow grass',(x+a/46,y+.73,z),(.58,(1.67 if a else 2.36),.66),[leaf,lime,darkleaf][int(a/27)],.035,(0,a/2,-a))
  blade.data=blade.data.copy()
  for v in blade.data.vertices:
   if v.co.z>0:v.co.x*=.26;v.co.y*=.68
for x,z,y in [(-69,-36,6.34),(-69,-50,6.34),(-50,-61,8.85),(-23,-61,9.4),(-9,-61,9.4),(37,-61,8.85),(48,-61,8.85),(69,-40,6.34)]:
 for dx,dz,r in [(0,0,3.25),(-1.37,1.72,2.1),(2.39,1.24,2.41)]:
  bush(x+dx,y,z+dz,r,leaf if r>3 else lime)
 flowers(x+.24,y+2.84,z+.71,1.27)
group('Benches')
for x,z,a in [(-23,-13,39),(23,-13,-39),(-17,22,-21),(17,22,21)]:
 move(x,0,z,a)
 for i in (-1,1):
  add('Support',(3.4*i,.88,0),(1.89,1.8,3.22),slate,.12)
  add('Seat slat',(0,2.025,i*.86),(10,.82,1.64),oak if i==1 else honey,.106)
 solid('Bench seat',(0,1.17,0),(10,2.42,3.36),behavior='Vault')
group('Lanterns')
for x,z,base in [(-31,-18,0),(33,-19,0),(-24,24,0),(24,24,0),(2.7,-41,0),(-13,60,3.16),(13,60,3.16)]:
 y=base+1.32 if base else 10.24
 if not base:
  add('Lamp base',(x,.86,z),(3.12,1.94,3.12),gray,block='Wall')
  add('Lamp column',(x,5,z),(1.52,9,1.52),ink,block='Wall')
 add('Lantern plinth',(x,y-1.25,z),(3.11,.54,3.11),black)
 add('Frosted lantern',(x,y,z),(2.53,2.18,2.53),bulb,.12)
 for dx in (-1.26,1.26):
  for dz in (-1.26,1.26):add('Frame',(x+dx,y,z+dz),(.23,2.28,.23),ink,.03)
 add('Lantern cap',(x,y+1.36,z),(3.75,.58,3.75),ink)
 add('Finial',(x,y+1.96,z),(1.83,.75,1.83),black)
group('Records')
add('Dais',(-21,.6,-45.9),(47.6,1.56,7.17),stone,.21,block='Wall')
for x in [-44,2]:
 add('End post',(x,2.22,-45.4),(1.9,3.68,3.78),gray)
 add('Cap',(x,4.06,-45.4),(2.05,.42,3.9),white)
for x,text in [(-36,'STREAK'),(-21,'WINS'),(-6,'PLAYTIME')]:
 add('Score frame',(x,8.05,-46.21),(14.25,14.1,2.18),gray,.17,block='Wall')
 add('Score slate',(x,7.32,-45.19),(13,11.38,.36),ink,.14)
 add('Gold header',(x,14.15,-45.89),(14.48,2.43,1.78),gold,.14)
 # The score faces and names shown here are replaced by live SurfaceGuis.
 sign('Mock',text,(x,14.17,-44.89),12,1.9,color=ink)
 for i,col in enumerate([gold,stone,oak]):
  for pos,sz,c in [((x-4.61,10.45-i*2.82,-44.94),(1.32,1.32,.12),col),((x+1,10.45-i*2.82,-44.94),(6.58,.74,.11),stone)]:
   ob=add('Mock row',pos,sz,c,.06);ob['native']=True;layout.pop()
group('Match gate')
move(18,0,-52)
add('Back',(0,8,-5.7),(26,16,1.7),gray,.15,block='Wall')
add('Shadowed inset',(0,6,-4.69),(14,12,.57),ink,.12)
add('Threshold',(0,-.08,.28),(14,.26,10.56),stone)
for s in [-1,1]:
 add('Pier',(s*9.6,8,0),(6.9,16,11.4),stone,.16,block='Wall')
 for j in range(4):add('Ashlar',(s*9.7,2+j*3.91,5.73),(6.28,3.77,.38),'BEBABB' if j%2==1 else stone,.055)
 add('Door jamb',(s*6.5,5.66,5.8),(1.25,11.44,1.24),aqua,.15)
 add('Inner edge',(s*5.91,5.58,4.7),(.38,11.1,1.74),ocean,.06)
 add('School flag',(s*10,12.93,6.16),(3.04,5.29,.35),red,.09)
 add('Rod',(s*10,15.54,6.34),(3.98,.33,.39),oak,.08)
 for a in [-1,1]:add('Swallowtail',(s*10+.77*a,10.43,6.18),(1.73,.93,.29),red,.02,(0,0,-a*24))
 add('Sconce',(s*9.79,6.6,6.27),(1.44,2.6,1.06),ink)
 add('Sconce light',(s*9.79,6.6,6.58),(1.23,1.75,.78),bulb)
add('Lintel',(0,13.83,.12),(13.2,5,11.3),stone,.15,block='Wall')
add('Blue arch',(0,11.48,5.81),(14.21,1.46,1.29),aqua,.14)
add('Roof',(0,17,0),(27.6,2,13.14),gray,.2,block='Wall')
add('Roof cap',(0,18,0),(25.8,.21,11.4),grout,.06)
sign('GateSign','PLAY',(0,14.36,6.1),12.78,4.05)
for s in [-1,1]:
 add('Rim light',(s*6,5.53,6.48),(.19,11.06,.18),'9BE9FF',.04)
add('Rim light',(0,11.04,6.48),(12.1,.19,.18),'9BE9FF',.04)
for i in range(2):
 for s in (-1,1):add('Direction',(s*1.21,.069,3.3+i*3.8),(3.15,.042,.75),'9BE9FF',.005,(-s*31,0,0))
group('Shop')
move(-50,0,-10,41)
add('Kiosk floor',(0,.05,0),(24,.34,14),stone,.1)
add('Cream back wall',(0,6.83,-6.47),(24,13.7,1),cream,.18,block='Wall')
add('Cubby',(0,6.44,-5.87),(21,10.74,.51),wood,.11)
for s in (-1,1):
 add('Side panel',(s*10.95,6.7,0),(2.1,13.3,13.8),cream,.2,block='Wall')
 add('Sill',(s*10.93,.93,0),(2.48,1.4,14.13),'DEAC72',.1)
 add('Shelf',(s*6.16,4.34,-4.51),(6.4,.54,2.8),honey)
 add('Awning post',(s*9.65,9.1,6.15),(.66,5.7,.85),cream,.08)
add('Roof',(0,13.95,0),(25.7,2.51,15.6),red,.21,block='Wall')
add('Roof shadow',(0,12.84,.12),(25.1,.48,15.2),rust)
add('Service desk',(0,1.31,5.26),(20,2.63,3.19),cream,.14,block='Wall')
add('Countertop',(0,2.87,5.5),(20.94,.58,4.2),honey,.13,block='Wall')
add('Trim',(0,2.54,5.72),(20.6,.31,3.74),oak,.04)
for j in range(-4,5):
 c=red if j%2==0 else white
 add('Striped awning',(j*2.42,12.7,8.81),(2.42,.66,3.74),c,.064,(0,20,0))
 add('Frill',(j*2.42,11.62,10.55),(2.41,1.35,.65),c,.079)
add('Fascia',(0,16.04,6.98),(19.75,4.11,2.62),rust,.42)
sign('ShopSign','BALLOONS',(0,16.2,8.47),19.82,3.49)
for j,(bx,by,bz) in enumerate([(7.64,17.95,6.82),(-15.2,7,0)]):
 for k,colour in enumerate([ocean,red,gold]):
  tag='Balloon'+str(4+3*j+k)
  dx=(k-1)*1.87;h=5 if k==1 else 3.34
  z=bz+(.84 if k==1 else 0)
  add('Silk ribbon',(bx+dx*.5,by+h*.5,z),(.078,hypot(dx,h),.078),gold,0,(0,0,-atan2(dx,h)*180/pi),animated=tag)
  add('Display balloon',(bx+dx,by+h+1.31,z),(2.57,3.04,2.57),colour,.1,shape='Oval',animated=tag)
  add('Knot',(bx+dx,by+h-.09,z),(.4,.39,.4),colour,.08,animated=tag)
  add('Glint',(bx+dx-.53,by+h+2,z+.98),(.41,.52,.19),white,0,shape='Oval',animated=tag)
for s in (-1,1):
 add('Cart banner',(12.19*s,8.13,0),(.31,6.91,6.25),red,.09)
 add('Banner rod',(s*12.34,11.63,0),(.45,.53,7.22),oak)
 add('Basket',(12.43*s,8.31,0),(.18,1.85,3.03),white,.07)
 for j in [-1,0,1]:
  add('Slat',(12.55*s,8.31,.92*j),(.1,.86,.38),red,.04)
 for j in [-1,1]:add('Wheel',(12.46*s,6.66,j),(.33,.79,.79),white,.06,shape='Oval')
 add('Handle',(12.48*s,9.61,1.63),(.2,1.61,.34),white,.04,(0,22,0))
for i,(x,y,z,c) in enumerate([(-7.83,7.12,7.87,red),(-4.98,8.76,-.61,gold),(4.77,8.51,-.47,'56DED1'),(7.53,7.29,7.53,'8A76CE')]):
 tag='Balloon'+str(i)
 add('Display balloon',(x,y,z),(3.15,3.65,3.15),c,.1,shape='Oval',animated=tag)
 add('Knot',(x,y-1.78,z),(.44,.53,.44),c,.075,animated=tag)
 add('Shine',(x-.52,y+.84,z+1.29),(.55,.86,.11),white,.08,shape='Oval',animated=tag)
 add('Thread',(x,(y+1.1)/2,z),(.058,y-4.89,.058),cream,0,animated=tag)
 if i==3:
  for a in (-1,1):add('Eyes',(x+a*.52,y+.11,z+1.51),(.23,.47,.17),ink,.09,shape='Oval',animated=tag)
  for j in range(5):add('Smile',(x+(j-2)*.164,y-.49+.037*(j-2)**2,z+1.51),(.2,.164,.18),ink,.06,shape='Oval',animated=tag)
for i,(x,y,z) in enumerate([(-15,1.8,2),(-15,1.8,-2),(-15,5.26,-.38)]):
 add('Delivery crate',(x,y,z),(3.46,3.46,3.46),wood,.12,block='Wall')
 for s in (-1,1):
  for t in (-1,1):
   add('Crate trim',(x+1.55*s,y,z+1.55*t),(.42,3.61,.42),oak,.061)
   add('Battens',(x+1.56*s,y+t*1.55,z),(.42,.4,3.5),oak,.06)
   add('Battens',(x,y+1.55*s,z+t*1.56),(3.5,.4,.42),oak,.06)
for x in (-11,11):
 add('Window box',(x,.56,8.9),(5.06,1.35,4.09),gray,.08,block='Wall')
 for j in (-1,1):
  bush(x+1.04*j,1.14,8.99,2.06,lime)
  flowers(x+1.16*j,2.95,9.73,.96)
# Mannequin to check Pip's sightlines in the DCC. The game supplies its animated R6 vendor.
start=len(layout)
for name,p,d,c in [('Vest',(0,3.78,2),(2.1,2,1.14),ocean),('Head',(0,5.6,2),(2.13,2.03,1.95),white),('Bow',(0,4.25,2.65),(1.1,.51,.31),gold),('Nose',(0,5.47,3.02),(.49,.49,.5),red)]:
 add('Pip '+name,p,d,c,.31)
for k in (-1,1):
 add('Pip glove',(k*1.53,3.53,3.1),(.96,.92,1.13),white,.19)
 add('Pip sleeve',(k*1.53,4.06,2.16),(.99,1.19,1.27),red,.22)
 add('Pip eye',(k*.43,5.8,2.97),(.17,.41,.2),ink,.075)
 for j in range(3):add('Pip wig',(k*(1.31-j*.51),6.02+sin(j)*.97,2),(1.31,1.4,1.93),red,.4)
for o in folder.objects:
 if o.name.startswith('Pip '):o['native']=True
del layout[start:]
group('Training')
move(51,0,-8)
add('Practice surface',(0,-.096,0),(24,.28,52),'D95843',.1)
for k in (-8.6,8.6):
 for j in range(-5,6):add('Lane mark',(j*2,.062,k),(1.56,.035,.28),white,0)
for dz in [-17,0,17]:
 for i,r in enumerate([3.9,3,1.99,.97]):
  add('Target',(0,.058+.017*i,dz),(r*2,.016,r*2),white if i%2==0 else red,0,shape='Disk')
for s in [-1,1]:
 for z,d in ([(-9.9,32.2),(23.1,5.8)] if s<0 else [(0,52)]):
  add('Sideboard',(s*12.55,.84,z),(1.14,1.83,d),stone,.11,block='Wall')
  add('Side stripe',(s*12.57,1.74,z),(1.2,.18,d),gold,.06)
 for z in (-25.72,25.72):
  add('Corner block',(s*12.39,1.55,z),(2.65,3.32,2.65),gray,.13,block='Wall')
  add('Cap',(s*12.39,3.24,z),(2.93,.7,2.92),gold)
 add('Cross rail',(s*8.2,.88,26),(7,1.88,1.14),stone,.1,block='Wall')
 add('Backstop',(s*9.44,5.55,-26.83),(2.44,11.16,2.26),honey,.2,block='Wall')
add('Target wall',(0,5.47,-26.94),(18.15,11.2,1.6),slate,.25,block='Wall')
for i,d in enumerate([6.79,5.86,1.21]):
 add('Crosshair',(0,4.72,-26.074+.075*i),(d,.08,d),white if i!=1 else slate,0,(0,90,0),shape='Disk')
for i in (-1,1):
 add('Notch',(i*3.08,4.72,-25.88),(2.64,.43,.075),white,.03)
 add('Notch',(0,4.72+i*3.08,-25.88),(.43,2.64,.075),white,.03)
add('Training header',(0,11.75,-26.91),(21.82,3.48,2.11),ink,.17)
sign('TrainingSign','TRAINING',(0,11.78,-25.79),20.1,3.17)
for i in (-1,1):add('Vault foot',(-8+i*2.5,1,-6),(.65,2,1),slate)
add('Vault bar',(-8,2.1,-6),(6,.82,1.07),gold,.09)
solid('Practice hurdle',(-8,1.25,-6),(6,2.5,1),behavior='Vault')
move()
# Standalone native primitives share coordinates with their Blender exemplars.
def rows(name,values):
 return name+'='+json.dumps(values,separators=(',',':')).replace('[','{').replace(']','}')
payload='-- Generated by tools/garden_lobby.py from the same objects as Garden.blend\nreturn {'+','.join([rows('Objects',layout),rows('Collision',colliders),rows('Signs',[r for r in labels if r[0]!='Mock'])])+'}\n'
assert len(payload)<199000,len(payload)
(ROOT/'src/server/GardenLayout.lua').write_text(payload)
print('Garden',len(layout),'pieces',len(colliders),'colliders',len(payload),'bytes')
group('Studio lighting')
bpy.ops.mesh.primitive_plane_add(size=600,location=(0,0,-9.48))
floor=bpy.context.object;floor.name='Backdrop';floor.data.materials.append(paint('F0F0F6'));floor['native']=True;floor.hide_render=True
def point(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(38,-250,119))
cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=166
point(cam,(0,0,3.8));scene.camera=cam
scene.world=bpy.data.worlds.new('Clear sky');scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background')
bg.inputs[0].default_value=(.81,.854,.994,1)
nt=scene.world.node_tree
ray=nt.nodes.new('ShaderNodeLightPath')
sky=nt.nodes.new('ShaderNodeMixRGB')
sky.inputs[1].default_value=(.81,.854,.994,1);sky.inputs[2].default_value=(.16,.65,1.6,1)
nt.links.new(ray.outputs['Is Camera Ray'],sky.inputs[0]);nt.links.new(sky.outputs[0],bg.inputs[0])
bg.inputs[1].default_value=.66
# Coherent sky with a low soft cloud bank, visible to the camera only.
tex=nt.nodes.new('ShaderNodeTexCoord')
noise=nt.nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=2.3;noise.inputs['Detail'].default_value=3
nt.links.new(tex.outputs['Window'],noise.inputs[0])
ramp=nt.nodes.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].position=.49;ramp.color_ramp.elements[1].position=.635
ramp.color_ramp.elements[0].color=(.15,.59,1.55,1);ramp.color_ramp.elements[1].color=(1.06,1.37,1.83,1)
nt.links.new(noise.outputs[0],ramp.inputs[0]);nt.links.new(ramp.outputs[0],sky.inputs[2])
bpy.ops.object.light_add(type='SUN',location=(-42,-80,105))
sun=bpy.context.object;point(sun,(0,0,0));sun.data.energy=1.93;sun.data.angle=.185
bpy.ops.object.light_add(type='AREA',location=(20,50,95))
lamp=bpy.context.object;point(lamp,(0,0,0));lamp.data.energy=43000;lamp.data.shape='DISK';lamp.data.size=68
scene.render.engine='CYCLES';scene.cycles.samples=9;scene.cycles.max_bounces=3;scene.cycles.use_denoising=True
scene.render.resolution_x=1600;scene.render.resolution_y=956;scene.render.resolution_percentage=100
scene.view_settings.view_transform='Khronos PBR Neutral'
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.region_3d.view_perspective='CAMERA'
  area.spaces.active.shading.color_type='MATERIAL'
bpy.ops.object.select_all(action='DESELECT')
scene.render.filepath=str(OUT/'Garden.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Garden.blend'),compress=True)
bpy.ops.render.render(write_still=True)
for ob in scene.objects:
 ob.select_set(ob.type=='MESH' and ob!=floor and not ob.name.startswith(('Mock','Pip ')))
bpy.ops.export_scene.gltf(filepath=str(OUT/'Garden.glb'),export_format='GLB',export_apply=True,export_yup=True,use_selection=True,export_animations=False)

# An independent reverse-angle set extension to frame the native map picker.
for ob in list(scene.objects):
 if ob.type not in ('LIGHT','CAMERA'):ob.hide_render=True
group('Chooser • plaza outlook')
cam.location=(0,-68,13);cam.data.type='PERSP';cam.data.lens=40;point(cam,(0,0,14.2))
scene.render.resolution_x=1280;scene.render.resolution_y=720
noise.inputs['Scale'].default_value=5.4
ramp.color_ramp.elements[0].position=.583;ramp.color_ramp.elements[1].position=.64
grad=nt.nodes.new('ShaderNodeSeparateXYZ');nt.links.new(tex.outputs['Window'],grad.inputs[0])
color=nt.nodes.new('ShaderNodeMixRGB');color.inputs[1].default_value=(.39,1.19,1.77,1);color.inputs[2].default_value=(.022,.355,1.44,1)
nt.links.new(grad.outputs[1],color.inputs[0])
mix=nt.nodes.new('ShaderNodeMixRGB');mix.inputs[2].default_value=(1.34,1.51,1.96,1)
ramp.color_ramp.elements[0].color=(0,0,0,1);ramp.color_ramp.elements[1].color=(1,1,1,1)
nt.links.new(ramp.outputs[0],mix.inputs[0]);nt.links.new(color.outputs[0],mix.inputs[1]);nt.links.new(mix.outputs[0],sky.inputs[2])
pave(0,3.5,60,31,18,9)
for s in [-1,1]:
 move(s*23,0,10)
 add('Bank',(0,.08,0),(15,2,26),soil)
 add('Turf',(0,1.26,0),(15,.62,26),grass)
 fence(-7*s,-2,7*s,-2,3)
 add('Trunk',(s*5,7,-4),(3,13,3),wood)
 for xx,yy,hh,c in [(-3,13,5,leaf),(2,13,6,darkleaf),(0,16,6,lime)]:add('Crown',(5*s+xx,yy,-4),(hh,hh,hh),c,.17)
 for i in range(3):
  bush(s*(-5+i*1.9),1.55,2,2.56 if i==1 else 1.64,leaf if i==1 else lime)
  flowers(s*(-5+1.96*i),3.12 if i!=1 else 4,2.5,.78)
 for j in range(2):
  add('Stone',(s*(-3+j*2),2.1,6+j),(2.2+j,2+j,2.8),stone,.35,(19,11,-9))
scene.render.filepath=str(OUT/'Chooser.png')
bpy.ops.render.render(write_still=True)

# Matching three-balloon emblem, used on the title in the map selection screen.
for ob in list(scene.objects):
 if ob.type not in ('LIGHT','CAMERA'):ob.hide_render=True
group('Picker emblem')
cam.location=(0,-40,4.32);point(cam,(0,0,4.32));cam.data.type='ORTHO';cam.data.ortho_scale=10.2
scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.film_transparent=True
for i,c in enumerate(('FFB000','FF2948','168BFF')):
 x=(i-1)*2.73
 y=6.79 if i==1 else 5.37
 z=2.3 if i==1 else 0
 m=paint(c);n=m.node_tree.nodes.get('Principled BSDF')
 n.inputs['Roughness'].default_value=.21;n.inputs['Coat Weight'].default_value=.36
 add('Lace',(x*.5,(y-2)*.5,z),(.18,hypot(x,y-2),.18),'FFB000',.04,(0,0,-atan2(x,y-2)*180/pi))
 add('Party balloon',(x,y,z),(4.36,5.02,4.26),c,0,(0,0,12-i*12),shape='Oval')
 add('Knot',(x,y-2.5,z),(.74,.54,.55),c,.14)
 add('Highlight',(x-.81,y+1.26,z+1.61),(.72,1.02,.27),bulb,0,(0,-23,-28),shape='Oval')
scene.render.filepath=str(OUT/'Emblem.png')
bpy.ops.render.render(write_still=True)
